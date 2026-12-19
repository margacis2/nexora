package com.nexora.app

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    companion object {
        private const val SECURITY_CHANNEL = "com.nexora.app/security"
        private const val PLATFORM_CHANNEL = "com.nexora.app/platform"
        private const val WEBSHELL_CHANNEL = "com.nexora.app/webshell"
        private const val ANDROID_KEYSTORE = "AndroidKeyStore"
        private const val MASTER_KEY_ALIAS = "nexora_master_aes_key_v1"
        private const val GCM_TAG_BITS = 128
    }

    private lateinit var pdfToolboxPlugin: PdfToolboxPlugin
    private lateinit var storagePlugin: NexoraStoragePlugin
    private lateinit var fileServicePlugin: NexoraFileServicePlugin
    private lateinit var webViewPlugin: NexoraWebViewPlugin
    private lateinit var mediaPlugin: NexoraMediaPlugin
    private lateinit var locationPlugin: NexoraLocationPlugin
    private lateinit var sharePlugin: NexoraSharePlugin
    private lateinit var platformChannel: MethodChannel
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingRequestedPermissions: List<String> = emptyList()
    private val permissionRequestCode = 9001
    private var initialViewPdfUri: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initialViewPdfUri = extractPdfViewUri(intent)
        pdfToolboxPlugin = PdfToolboxPlugin(applicationContext, flutterEngine.renderer).also {
            it.register(flutterEngine.dartExecutor.binaryMessenger)
        }
        storagePlugin = NexoraStoragePlugin(this).also {
            it.register(flutterEngine.dartExecutor.binaryMessenger)
        }
        fileServicePlugin = NexoraFileServicePlugin(this).also {
            it.register(flutterEngine.dartExecutor.binaryMessenger)
        }
        webViewPlugin = NexoraWebViewPlugin(flutterEngine, applicationContext).also {
            it.register()
        }
        mediaPlugin = NexoraMediaPlugin(this).also {
            it.register(flutterEngine.dartExecutor.binaryMessenger)
        }
        locationPlugin = NexoraLocationPlugin(applicationContext).also {
            it.register(flutterEngine.dartExecutor.binaryMessenger)
        }
        sharePlugin = NexoraSharePlugin(applicationContext).also {
            it.register(flutterEngine.dartExecutor.binaryMessenger)
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WEBSHELL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "launchWebShell" -> {
                        val appId = call.argument<String>("appId")?.trim().orEmpty()
                        val name = call.argument<String>("name")?.trim().orEmpty()
                        val startUrl = call.argument<String>("startUrl")?.trim().orEmpty()
                        val allowedHosts = call.argument<List<String>>("allowedHosts") ?: emptyList()
                        if (appId.isEmpty() || !startUrl.startsWith("https://", ignoreCase = true) || allowedHosts.isEmpty()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val accentColor = call.argument<String>("accentColor")
                        val userAgent = call.argument<String>("userAgent") ?: "mobile"
                        val maxWarm = (call.argument<Number>("maxWarmShells")?.toInt() ?: 2).coerceIn(1, 4)
                        val grantsMap = call.argument<Map<String, String>>("grants") ?: emptyMap()
                        val grantsBundle = Bundle().apply {
                            for ((k, v) in grantsMap) putString(k, v)
                        }
                        val launchIntent = Intent(this, WebShellActivity::class.java).apply {
                            data = Uri.parse("nexora-shell://$appId")
                            addFlags(Intent.FLAG_ACTIVITY_NEW_DOCUMENT)
                            putExtra(WebShellActivity.EXTRA_APP_ID, appId)
                            putExtra(WebShellActivity.EXTRA_NAME, name.ifEmpty { appId })
                            putExtra(WebShellActivity.EXTRA_START_URL, startUrl)
                            putStringArrayListExtra(
                                WebShellActivity.EXTRA_ALLOWED_HOSTS,
                                ArrayList(allowedHosts),
                            )
                            putExtra(WebShellActivity.EXTRA_ACCENT_COLOR, accentColor)
                            putExtra(WebShellActivity.EXTRA_USER_AGENT, userAgent)
                            putExtra(WebShellActivity.EXTRA_MAX_WARM, maxWarm)
                            putExtra(WebShellActivity.EXTRA_GRANTS_JSON, grantsBundle)
                        }
                        startActivity(launchIntent)
                        result.success(true)
                    }
                    "getUnreadBadges" -> {
                        val prefs = getSharedPreferences(WebShellActivity.PREFS_BADGES, Context.MODE_PRIVATE)
                        val map = mutableMapOf<String, Int>()
                        for ((k, v) in prefs.all) {
                            if (v is Int && v > 0) map[k] = v
                        }
                        result.success(map)
                    }
                    "clearWebShellSession" -> {
                        val appId = call.argument<String>("appId")?.trim().orEmpty()
                        if (appId.isNotEmpty()) {
                            getSharedPreferences(WebShellActivity.PREFS_STATE, Context.MODE_PRIVATE)
                                .edit()
                                .remove("${appId}_url")
                                .remove("${appId}_scroll")
                                .apply()
                            getSharedPreferences(WebShellActivity.PREFS_BADGES, Context.MODE_PRIVATE)
                                .edit()
                                .remove(appId)
                                .apply()
                            if (androidx.webkit.WebViewFeature.isFeatureSupported(
                                    androidx.webkit.WebViewFeature.MULTI_PROFILE,
                                )
                            ) {
                                runCatching {
                                    androidx.webkit.ProfileStore.getInstance()
                                        .deleteProfile(WebShellActivity.sanitizeProfileId(appId))
                                }
                            }
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isKeystoreAvailable" -> {
                        result.success(ensureKeystoreKeyExists())
                    }
                    "encryptWithKeystore" -> {
                        val plaintext = call.argument<String>("plaintext")
                        if (plaintext == null) {
                            result.error("INVALID_ARGS", "Missing plaintext", null)
                            return@setMethodCallHandler
                        }
                        try {
                            result.success(encryptString(plaintext))
                        } catch (e: Exception) {
                            result.error("KEYSTORE_ENCRYPT_ERROR", e.message, null)
                        }
                    }
                    "decryptWithKeystore" -> {
                        val payload = call.argument<String>("payload")
                        if (payload == null) {
                            result.error("INVALID_ARGS", "Missing payload", null)
                            return@setMethodCallHandler
                        }
                        try {
                            result.success(decryptString(payload))
                        } catch (e: Exception) {
                            result.error("KEYSTORE_DECRYPT_ERROR", e.message, null)
                        }
                    }
                    "getSecurityMetadata" -> {
                        val info = mapOf(
                            "keystoreBacked" to ensureKeystoreKeyExists(),
                            "apiLevel" to Build.VERSION.SDK_INT,
                            "securityPatch" to (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) Build.VERSION.SECURITY_PATCH else "unknown"),
                            "hardwareBackedExpected" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)
                        )
                        result.success(info)
                    }
                    else -> result.notImplemented()
                }
            }

        platformChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PLATFORM_CHANNEL)
        platformChannel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "isPackageInstalled" -> {
                        val pkg = call.argument<String>("packageName")
                        if (pkg.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        result.success(isAppInstalled(pkg))
                    }
                    "launchExternalIntent" -> {
                        val uriString = call.argument<String>("uri")
                        val pkg = call.argument<String>("packageName")
                        if (uriString.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "Missing uri", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val parsed = Uri.parse(uriString)
                            val scheme = parsed.scheme?.lowercase() ?: ""
                            val allowedSchemes = setOf("https", "http", "tel", "sms", "smsto", "mailto", "geo")
                            if (scheme !in allowedSchemes) {
                                result.error("DISALLOWED_SCHEME", "URI scheme '$scheme' is not allowed", null)
                                return@setMethodCallHandler
                            }
                            val intent = Intent(Intent.ACTION_VIEW, parsed).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                if (!pkg.isNullOrBlank()) {
                                    setPackage(pkg)
                                }
                            }
                            if (intent.resolveActivity(packageManager) != null) {
                                startActivity(intent)
                                result.success(true)
                            } else {
                                result.success(false)
                            }
                        } catch (e: Exception) {
                            result.error("INTENT_ERROR", e.message, null)
                        }
                    }
                    "enterPictureInPicture" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            try {
                                val entered = enterPictureInPictureMode(
                                    android.app.PictureInPictureParams.Builder().build()
                                )
                                result.success(entered)
                            } catch (e: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    "hasPermissions" -> {
                        val perms = call.argument<List<String>>("permissions") ?: emptyList()
                        val grantedMap = perms.associateWith { p ->
                            checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED
                        }
                        result.success(grantedMap)
                    }
                    "requestPermissions" -> {
                        val perms = call.argument<List<String>>("permissions") ?: emptyList()
                        if (perms.isEmpty()) {
                            result.success(emptyMap<String, Boolean>())
                            return@setMethodCallHandler
                        }
                        val missing = perms.filter { p ->
                            checkSelfPermission(p) != PackageManager.PERMISSION_GRANTED
                        }
                        if (missing.isEmpty()) {
                            result.success(perms.associateWith { true })
                            return@setMethodCallHandler
                        }
                        if (pendingPermissionResult != null) {
                            pendingPermissionResult?.error("CANCELLED", "Superseded by newer permission request", null)
                        }
                        pendingPermissionResult = result
                        pendingRequestedPermissions = perms
                        requestPermissions(missing.toTypedArray(), permissionRequestCode)
                    }
                    "getDeviceMemoryInfo" -> {
                        val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                        val info = ActivityManager.MemoryInfo()
                        am.getMemoryInfo(info)
                        result.success(
                            mapOf(
                                "totalMemBytes" to info.totalMem,
                                "availMemBytes" to info.availMem,
                                "lowMemory" to info.lowMemory,
                            ),
                        )
                    }
                    "consumePendingPdfIntent" -> {
                        val uri = initialViewPdfUri
                        initialViewPdfUri = null
                        result.success(uri)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequestCode) {
            val res = pendingPermissionResult
            val allRequested = pendingRequestedPermissions
            pendingPermissionResult = null
            pendingRequestedPermissions = emptyList()
            if (res != null) {
                val map = if (allRequested.isNotEmpty()) {
                    allRequested.associateWith { p ->
                        checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED
                    }
                } else {
                    permissions.mapIndexed { i, p ->
                        p to (i < grantResults.size && grantResults[i] == PackageManager.PERMISSION_GRANTED)
                    }.toMap()
                }
                res.success(map)
            }
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (::storagePlugin.isInitialized && storagePlugin.handleActivityResult(requestCode, resultCode, data)) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val uri = extractPdfViewUri(intent)
        if (uri != null && ::platformChannel.isInitialized) {
            platformChannel.invokeMethod("onOpenPdfUri", mapOf("uri" to uri))
        }
    }

    private fun extractPdfViewUri(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) return null
        val data = intent.data ?: return null
        val mime = intent.type?.lowercase() ?: ""
        val uriStr = data.toString()
        if (mime == "application/pdf" || uriStr.lowercase().endsWith(".pdf") || uriStr.startsWith("content://")) {
            return uriStr
        }
        return null
    }

    override fun onDestroy() {
        if (::pdfToolboxPlugin.isInitialized) {
            pdfToolboxPlugin.dispose()
        }
        if (::fileServicePlugin.isInitialized) {
            fileServicePlugin.dispose()
        }
        if (::locationPlugin.isInitialized) {
            locationPlugin.dispose()
        }
        super.onDestroy()
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        if (::platformChannel.isInitialized) {
            try {
                platformChannel.invokeMethod("onTrimMemory", mapOf("level" to level))
            } catch (_: Exception) {
            }
        }
    }

    private fun isAppInstalled(packageName: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun getOrCreateKey(): SecretKey {
        val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        val existing = keyStore.getKey(MASTER_KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing

        val keyGenerator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        val builder = KeyGenParameterSpec.Builder(
            MASTER_KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
        keyGenerator.init(builder.build())
        return keyGenerator.generateKey()
    }

    private fun ensureKeystoreKeyExists(): Boolean {
        return try {
            getOrCreateKey()
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun encryptString(plaintext: String): String {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        val iv = cipher.iv
        val ciphertext = cipher.doFinal(plaintext.toByteArray(Charsets.UTF_8))
        val combined = ByteArray(iv.size + ciphertext.size)
        System.arraycopy(iv, 0, combined, 0, iv.size)
        System.arraycopy(ciphertext, 0, combined, iv.size, ciphertext.size)
        return Base64.encodeToString(combined, Base64.NO_WRAP)
    }

    override fun onPause() {
        if (::webViewPlugin.isInitialized) {
            webViewPlugin.flushAllCookies()
        }
        super.onPause()
    }

    private fun decryptString(payload: String): String {
        val combined = Base64.decode(payload, Base64.NO_WRAP)
        require(combined.size > 12) { "Invalid encrypted payload" }
        val iv = combined.copyOfRange(0, 12)
        val ciphertext = combined.copyOfRange(12, combined.size)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        val spec = GCMParameterSpec(GCM_TAG_BITS, iv)
        cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), spec)
        return String(cipher.doFinal(ciphertext), Charsets.UTF_8)
    }
}
