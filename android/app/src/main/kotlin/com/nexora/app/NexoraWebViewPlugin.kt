package com.nexora.app

import android.app.DownloadManager
import android.content.ClipData
import android.content.ClipboardManager
import android.content.ContentValues
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.net.http.SslError
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.Message
import android.provider.MediaStore
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.webkit.ConsoleMessage
import android.webkit.CookieManager
import android.webkit.GeolocationPermissions
import android.webkit.HttpAuthHandler
import android.webkit.JsPromptResult
import android.webkit.JsResult
import android.webkit.PermissionRequest
import android.webkit.RenderProcessGoneDetail
import android.webkit.SslErrorHandler
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.core.content.FileProvider
import androidx.webkit.ProfileStore
import androidx.webkit.WebSettingsCompat
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Native Android extensions over `webview_flutter_android` WebView instances:
 * - Isolated Chromium profiles (`WebViewFeature.MULTI_PROFILE`) per mini-app & incognito session
 * - Third-party cookies & DOM storage for full-featured `"webapp"` mini-apps
 * - `onCreateWindow` (`window.open` / `target=_blank`) forwarding back to Dart navigation policy
 * - `DownloadListener` hook forwarding download requests to Dart
 * - Live scaled bitmap snapshot capture for Recents cards
 * - Algorithmic / web theme dark-mode synchronization (`prefers-color-scheme`)
 * - DNS-over-HTTPS loopback proxy (`NexoraDohProxy` + `ProxyController`) for browser WebViews
 * - High-speed native AdBlock `shouldInterceptRequest` filter & per-tab counter
 * - Long-press link/image hit-test + `requestFocusNodeHref` / JS fallback
 * - `ClipboardManager` image copy & `MediaStore` save to `Downloads/Nexora`
 */
class NexoraWebViewPlugin(
    private val flutterEngine: FlutterEngine,
    private val context: Context,
) {
    companion object {
        const val CHANNEL = "com.nexora.app/webview_ext"
        const val MOBILE_CHROME_MATCHED_SENTINEL = "__NEXORA_MOBILE_CHROME_MATCHED__"
        const val TABLET_CHROME_MATCHED_SENTINEL = "__NEXORA_TABLET_CHROME_MATCHED__"
        const val DESKTOP_CHROME_MATCHED_SENTINEL = "__NEXORA_DESKTOP_CHROME_MATCHED__"
    }

    private lateinit var channel: MethodChannel
    private val dohProxy = NexoraDohProxy(context)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val bgExecutor = Executors.newCachedThreadPool()

    // Shared AdBlock matcher state read on WebView IO threads
    @Volatile
    private var blockedHostSet: Set<String> = emptySet()

    @Volatile
    private var blockedTokenList: List<String> = emptyList()

    @Volatile
    private var allowlistHostSet: Set<String> = emptySet()

    private val adBlockEnabledByView = ConcurrentHashMap<Long, Boolean>()
    private val mainFrameHostByView = ConcurrentHashMap<Long, String>()
    private val profileNameByView = ConcurrentHashMap<Long, String>()
    private val blockedCountByView = ConcurrentHashMap<Long, AtomicInteger>()
    private val totalBlockedCount = AtomicInteger(0)

    fun register() {
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "configureWebView" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    val profileName = call.argument<String>("profileName")
                    val acceptCookies = call.argument<Boolean>("acceptCookies") ?: true
                    val acceptThirdPartyCookies =
                        call.argument<Boolean>("acceptThirdPartyCookies") ?: true
                    val darkMode = call.argument<Boolean>("darkMode") ?: false
                    val interceptPopups = call.argument<Boolean>("interceptPopups") ?: true
                    val interceptDownloads = call.argument<Boolean>("interceptDownloads") ?: false
                    val userAgent = call.argument<String>("userAgent")
                    val adBlockEnabled = call.argument<Boolean>("adBlockEnabled") ?: false
                    val enableLongPress = call.argument<Boolean>("enableLongPress") ?: false
                    val loadWithOverviewMode =
                        call.argument<Boolean>("loadWithOverviewMode") ?: false

                    val webView = WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, webViewId)
                    if (webView == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    configureWebView(
                        webView = webView,
                        webViewId = webViewId,
                        profileName = profileName,
                        acceptCookies = acceptCookies,
                        acceptThirdPartyCookies = acceptThirdPartyCookies,
                        darkMode = darkMode,
                        interceptPopups = interceptPopups,
                        interceptDownloads = interceptDownloads,
                        userAgent = userAgent,
                        adBlockEnabled = adBlockEnabled,
                        enableLongPress = enableLongPress,
                        loadWithOverviewMode = loadWithOverviewMode,
                    )
                    result.success(true)
                }

                "captureSnapshot" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    val maxWidth = call.argument<Number>("maxWidth")?.toInt() ?: 480
                    val webView = WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, webViewId)
                    if (webView == null || webView.width <= 0 || webView.height <= 0) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    result.success(captureScaledPng(webView, maxWidth))
                }

                "clearProfile" -> {
                    val profileName = call.argument<String>("profileName")
                    var deleted = false
                    if (!profileName.isNullOrBlank() &&
                        WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE)
                    ) {
                        try {
                            deleted = ProfileStore.getInstance().deleteProfile(profileName)
                        } catch (_: Exception) {
                            deleted = false
                        }
                    }
                    result.success(deleted)
                }

                "setWebViewAdBlock" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    adBlockEnabledByView[webViewId] = enabled
                    result.success(true)
                }

                "updateAdBlockRules" -> {
                    val hosts = call.argument<List<String>>("blockedHosts") ?: emptyList()
                    val tokens = call.argument<List<String>>("urlTokens") ?: emptyList()
                    val allow = call.argument<List<String>>("allowlistedHosts") ?: emptyList()
                    blockedHostSet = hosts.map { it.lowercase(Locale.US).trim() }
                        .filter { it.isNotEmpty() }.toHashSet()
                    blockedTokenList = tokens.map { it.lowercase(Locale.US).trim() }
                        .filter { it.length >= 4 }
                    allowlistHostSet = allow.map { it.lowercase(Locale.US).trim() }
                        .filter { it.isNotEmpty() }.toHashSet()
                    result.success(blockedHostSet.size)
                }

                "getAdBlockStats" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    result.success(
                        mapOf(
                            "tabBlocked" to (blockedCountByView[webViewId]?.get() ?: 0),
                            "totalBlocked" to totalBlockedCount.get(),
                        ),
                    )
                }

                "startDohProxy" -> {
                    val dohUrl = call.argument<String>("dohUrl") ?: ""
                    val fallbackSystem = call.argument<Boolean>("fallbackSystem") ?: true
                    dohProxy.start(dohUrl, fallbackSystem) { ok, port, err ->
                        mainHandler.post {
                            result.success(
                                mapOf(
                                    "success" to ok,
                                    "port" to port,
                                    "error" to err,
                                ),
                            )
                        }
                    }
                }

                "stopDohProxy" -> {
                    dohProxy.stop {
                        mainHandler.post { result.success(true) }
                    }
                }

                "getDohStatus" -> {
                    result.success(dohProxy.status())
                }

                "testDohResolution" -> {
                    val dohUrl = call.argument<String>("dohUrl") ?: ""
                    val domain = call.argument<String>("domain") ?: "example.com"
                    bgExecutor.execute {
                        val res = dohProxy.testResolve(dohUrl, domain)
                        mainHandler.post { result.success(res) }
                    }
                }

                "copyImageBytesToClipboard" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "image.png"
                    if (bytes == null || bytes.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    result.success(copyImageToClipboard(bytes, fileName))
                }

                "saveBytesToDownloadsNexora" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "download.bin"
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    if (bytes == null || bytes.isEmpty()) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    bgExecutor.execute {
                        val saved = saveToDownloadsNexora(bytes, fileName, mimeType)
                        mainHandler.post { result.success(saved) }
                    }
                }

                "flushCookies" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    if (webViewId >= 0) {
                        val webView = WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, webViewId)
                        flushCookiesForView(webView, webViewId)
                    } else {
                        flushAllCookies()
                    }
                    result.success(true)
                }

                "getWebViewDebugInfo" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    val domain = call.argument<String>("domain") ?: "https://www.instagram.com"
                    val webView = WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, webViewId)
                    if (webView == null) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    result.success(readWebViewDebugInfo(webView, webViewId, domain))
                }

                "setWebViewUserAgent" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    val userAgent = call.argument<String>("userAgent")
                    val webView = WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, webViewId)
                    if (webView == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val defaultUa = WebSettings.getDefaultUserAgent(webView.context)
                    webView.settings.userAgentString = when (userAgent) {
                        DESKTOP_CHROME_MATCHED_SENTINEL -> buildDesktopChromeUserAgent(defaultUa)
                        TABLET_CHROME_MATCHED_SENTINEL -> buildTabletChromeUserAgent(defaultUa)
                        MOBILE_CHROME_MATCHED_SENTINEL -> buildCleanMobileChromeUserAgent(defaultUa)
                        null, "" -> defaultUa
                        else -> buildCleanMobileChromeUserAgent(userAgent)
                    }
                    result.success(true)
                }

                "setWebViewViewportMode" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    val overview = call.argument<Boolean>("loadWithOverviewMode") ?: false
                    val webView = WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, webViewId)
                    if (webView == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    webView.settings.useWideViewPort = true
                    webView.settings.loadWithOverviewMode = overview
                    result.success(true)
                }

                "clearWebCache" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    val webView = WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, webViewId)
                    if (webView == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    // Clear only HTTP disk cache; preserve cookies & IndexedDB login session.
                    webView.clearCache(true)
                    result.success(true)
                }

                "startSystemDownload" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    val url = call.argument<String>("url") ?: ""
                    val fileName = call.argument<String>("fileName") ?: "download.bin"
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val webView = WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, webViewId)
                    if (url.isBlank() || !url.startsWith("https://", ignoreCase = true)) {
                        result.success(-1L)
                        return@setMethodCallHandler
                    }
                    result.success(enqueueSystemDownload(webView, webViewId, url, fileName, mimeType))
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun configureWebView(
        webView: WebView,
        webViewId: Long,
        profileName: String?,
        acceptCookies: Boolean,
        acceptThirdPartyCookies: Boolean,
        darkMode: Boolean,
        interceptPopups: Boolean,
        interceptDownloads: Boolean,
        userAgent: String?,
        adBlockEnabled: Boolean,
        enableLongPress: Boolean,
        loadWithOverviewMode: Boolean = false,
    ) {
        if (!profileName.isNullOrBlank() &&
            profileName != "nexora_browser" &&
            runCatching { WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE) }.getOrDefault(false)
        ) {
            profileNameByView[webViewId] = profileName
            try {
                WebViewCompat.setProfile(webView, profileName)
            } catch (_: Throwable) {
            }
        } else {
            profileNameByView.remove(webViewId)
        }

        val settings = webView.settings
        settings.javaScriptEnabled = true
        settings.domStorageEnabled = true
        settings.databaseEnabled = true
        settings.allowContentAccess = true
        settings.useWideViewPort = true
        settings.loadWithOverviewMode = loadWithOverviewMode
        settings.setSupportZoom(true)
        settings.builtInZoomControls = true
        settings.displayZoomControls = false
        settings.cacheMode = WebSettings.LOAD_DEFAULT
        settings.mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
        settings.mediaPlaybackRequiresUserGesture = false
        settings.setSupportMultipleWindows(interceptPopups)
        settings.javaScriptCanOpenWindowsAutomatically = interceptPopups
        webView.setLayerType(View.LAYER_TYPE_HARDWARE, null)
        webView.isScrollbarFadingEnabled = true
        webView.overScrollMode = View.OVER_SCROLL_IF_CONTENT_SCROLLS
        if (userAgent == DESKTOP_CHROME_MATCHED_SENTINEL) {
            val defaultUa = WebSettings.getDefaultUserAgent(webView.context)
            settings.userAgentString = buildDesktopChromeUserAgent(defaultUa)
        } else if (userAgent == TABLET_CHROME_MATCHED_SENTINEL) {
            val defaultUa = WebSettings.getDefaultUserAgent(webView.context)
            settings.userAgentString = buildTabletChromeUserAgent(defaultUa)
        } else if (userAgent == MOBILE_CHROME_MATCHED_SENTINEL) {
            val defaultUa = WebSettings.getDefaultUserAgent(webView.context)
            settings.userAgentString = buildCleanMobileChromeUserAgent(defaultUa)
        } else if (!userAgent.isNullOrBlank()) {
            settings.userAgentString = buildCleanMobileChromeUserAgent(userAgent)
        }

        val isIncognito = profileName?.startsWith("nexora_incognito_") == true
        try {
            val cookies = cookieManagerForView(webView, profileName)
            cookies.setAcceptCookie(acceptCookies)
            cookies.setAcceptThirdPartyCookies(
                webView,
                acceptCookies && acceptThirdPartyCookies && !isIncognito,
            )
            cookies.flush()
        } catch (_: Throwable) {
        }

        try {
            applyDarkModeSetting(webView, darkMode)
        } catch (_: Throwable) {
        }

        adBlockEnabledByView[webViewId] = adBlockEnabled

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                val currentClient = webView.webViewClient
                if (currentClient !is AdBlockForwardingWebViewClient) {
                    webView.webViewClient = AdBlockForwardingWebViewClient(
                        delegate = currentClient,
                        webViewId = webViewId,
                        channel = channel,
                        mainHandler = mainHandler,
                        isAdBlockEnabled = { adBlockEnabledByView[webViewId] == true },
                        mainHostTracker = mainFrameHostByView,
                        isRequestBlocked = ::shouldBlockUrl,
                        onPageFinishedFlush = { view -> flushCookiesForView(view, webViewId) },
                        onBlocked = {
                            val tabCount = blockedCountByView
                                .getOrPut(webViewId) { AtomicInteger(0) }
                                .incrementAndGet()
                            val total = totalBlockedCount.incrementAndGet()
                            mainHandler.post {
                                runCatching {
                                    channel.invokeMethod(
                                        "onAdBlocked",
                                        mapOf(
                                            "webViewId" to webViewId,
                                            "tabBlocked" to tabCount,
                                            "totalBlocked" to total,
                                        ),
                                    )
                                }
                            }
                        },
                    )
                }
            } catch (_: Throwable) {
            }

            try {
                val currentChrome = webView.webChromeClient
                if (currentChrome !is ForwardingWebChromeClient) {
                    webView.webChromeClient = ForwardingWebChromeClient(
                        delegate = currentChrome,
                        webViewId = webViewId,
                        channel = channel,
                        mainHandler = mainHandler,
                    )
                }
            } catch (_: Throwable) {
            }
        }

        if (interceptDownloads) {
            webView.setDownloadListener { url, ua, contentDisposition, mimetype, contentLength ->
                runCatching {
                    channel.invokeMethod(
                        "onDownloadStart",
                        mapOf(
                            "webViewId" to webViewId,
                            "url" to url,
                            "userAgent" to ua,
                            "contentDisposition" to contentDisposition,
                            "mimetype" to mimetype,
                            "contentLength" to contentLength,
                        ),
                    )
                }
            }
        }

        if (enableLongPress) {
            runCatching { installLongPressHandler(webView, webViewId) }
        } else {
            runCatching { installPassiveInteractionMonitor(webView, webViewId) }
        }
    }

    private fun buildTabletChromeUserAgent(rawUa: String): String {
        val cleaned = buildCleanMobileChromeUserAgent(rawUa)
            .replace(Regex("\\bMobile\\b", RegexOption.IGNORE_CASE), "")
            .replace(Regex("\\s{2,}"), " ")
            .trim()
        if (cleaned.isNotEmpty()) return cleaned
        val m = Regex("Chrome/(\\d+(?:\\.\\d+)*)", RegexOption.IGNORE_CASE).find(rawUa)
        val ver = m?.groupValues?.getOrNull(1) ?: "134.0.0.0"
        return "Mozilla/5.0 (Linux; Android 15; Pixel Tablet) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/$ver Safari/537.36"
    }

    private fun installPassiveInteractionMonitor(webView: WebView, webViewId: Long) {
        var downX = 0f
        var downY = 0f
        var dragging = false
        var lastSentMs = 0L
        val releaseRunnable = Runnable {
            dragging = false
            runCatching {
                channel.invokeMethod(
                    "onWebInteraction",
                    mapOf("webViewId" to webViewId, "active" to false),
                )
            }
        }
        webView.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    downX = event.x
                    downY = event.y
                    dragging = false
                    mainHandler.removeCallbacks(releaseRunnable)
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = kotlin.math.abs(event.x - downX)
                    val dy = kotlin.math.abs(event.y - downY)
                    if (!dragging && (dx > 16f || dy > 16f)) {
                        dragging = true
                        val now = System.currentTimeMillis()
                        if (now - lastSentMs > 300L) {
                            lastSentMs = now
                            runCatching {
                                channel.invokeMethod(
                                    "onWebInteraction",
                                    mapOf("webViewId" to webViewId, "active" to true),
                                )
                            }
                        }
                    }
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    if (dragging) {
                        mainHandler.removeCallbacks(releaseRunnable)
                        mainHandler.postDelayed(releaseRunnable, 900L)
                    }
                }
            }
            // Return false strictly so every touch/scroll event flows untouched to WebView.
            false
        }
    }

    private fun buildDesktopChromeUserAgent(rawUa: String): String {
        val m = Regex("Chrome/(\\d+(?:\\.\\d+)*)", RegexOption.IGNORE_CASE).find(rawUa)
        val ver = m?.groupValues?.getOrNull(1) ?: "134.0.0.0"
        return "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/$ver Safari/537.36"
    }

    private fun enqueueSystemDownload(
        webView: WebView?,
        webViewId: Long,
        url: String,
        fileName: String,
        mimeType: String,
    ): Long {
        return try {
            val dm = context.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
            val safeName = fileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
            val req = DownloadManager.Request(Uri.parse(url)).apply {
                setTitle(safeName)
                setDescription("NEXORA Mini-App Download")
                setMimeType(mimeType)
                setNotificationVisibility(
                    DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED,
                )
                setDestinationInExternalPublicDir(
                    Environment.DIRECTORY_DOWNLOADS,
                    "Nexora/$safeName",
                )
                if (webView != null) {
                    val profile = profileNameByView[webViewId]
                    val cookieStr = runCatching {
                        cookieManagerForView(webView, profile).getCookie(url)
                    }.getOrNull()
                    if (!cookieStr.isNullOrBlank()) {
                        addRequestHeader("Cookie", cookieStr)
                    }
                    val ua = webView.settings.userAgentString
                    if (!ua.isNullOrBlank()) {
                        addRequestHeader("User-Agent", ua)
                    }
                }
            }
            dm.enqueue(req)
        } catch (_: Exception) {
            -1L
        }
    }

    private fun buildCleanMobileChromeUserAgent(rawUa: String): String {
        return rawUa
            .replace(Regex(";\\s*wv\\b", RegexOption.IGNORE_CASE), "")
            .replace(Regex("\\bwv\\s*;", RegexOption.IGNORE_CASE), "")
            .replace(Regex("Version/\\d+(?:\\.\\d+)*\\s*", RegexOption.IGNORE_CASE), "")
            .replace(Regex("\\s{2,}"), " ")
            .trim()
    }

    private fun cookieManagerForView(webView: WebView, profileName: String?): CookieManager {
        return if (!profileName.isNullOrBlank() &&
            profileName != "nexora_browser" &&
            runCatching { WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE) }.getOrDefault(false)
        ) {
            runCatching { WebViewCompat.getProfile(webView).cookieManager }.getOrNull()
                ?: CookieManager.getInstance()
        } else {
            CookieManager.getInstance()
        }
    }

    fun flushAllCookies() {
        try {
            CookieManager.getInstance().flush()
        } catch (_: Throwable) {
        }
        for ((webViewId, profile) in profileNameByView) {
            if (profile.startsWith("nexora_incognito_")) continue
            try {
                val webView = WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, webViewId)
                if (webView != null) {
                    cookieManagerForView(webView, profile).flush()
                }
            } catch (_: Throwable) {
            }
        }
    }

    private fun readWebViewDebugInfo(
        webView: WebView,
        webViewId: Long,
        domain: String,
    ): Map<String, Any?> {
        val profile = profileNameByView[webViewId]
        val cookies = cookieManagerForView(webView, profile)
        val rawCookie = runCatching { cookies.getCookie(domain) }.getOrNull().orEmpty()
        val count = if (rawCookie.isBlank()) {
            0
        } else {
            rawCookie.split(';').count { it.trim().isNotEmpty() }
        }
        val acceptThirdParty = runCatching {
            cookies.acceptThirdPartyCookies(webView)
        }.getOrDefault(false)
        return mapOf(
            "cookieCount" to count,
            "acceptCookies" to runCatching { cookies.acceptCookie() }.getOrDefault(false),
            "acceptThirdPartyCookies" to acceptThirdParty,
            "userAgent" to (webView.settings.userAgentString ?: ""),
            "profileName" to (profile ?: "default"),
            "domStorageEnabled" to webView.settings.domStorageEnabled,
            "databaseEnabled" to webView.settings.databaseEnabled,
            "mixedContentMode" to webView.settings.mixedContentMode,
        )
    }

    private fun flushCookiesForView(webView: WebView?, webViewId: Long) {
        if (webView == null) return
        try {
            val profile = profileNameByView[webViewId]
            cookieManagerForView(webView, profile).flush()
        } catch (_: Throwable) {
        }
    }

    private fun shouldBlockUrl(url: Uri, mainPageHost: String?): Boolean {
        if (!mainPageHost.isNullOrBlank() && isHostInSet(mainPageHost, allowlistHostSet)) {
            return false
        }
        val reqHost = url.host?.lowercase(Locale.US) ?: return false
        if (isHostInSet(reqHost, blockedHostSet)) {
            return true
        }
        val fullLower = url.toString().lowercase(Locale.US)
        for (tok in blockedTokenList) {
            if (fullLower.contains(tok)) return true
        }
        return false
    }

    private fun isHostInSet(host: String, hostSet: Set<String>): Boolean {
        if (hostSet.isEmpty()) return false
        var current = host.lowercase(Locale.US)
        while (true) {
            if (hostSet.contains(current)) return true
            val dot = current.indexOf('.')
            if (dot < 0 || dot >= current.length - 1) return false
            current = current.substring(dot + 1)
        }
    }

    private fun installLongPressHandler(webView: WebView, webViewId: Long) {
        var lastX = 0f
        var lastY = 0f
        webView.setOnTouchListener { _, event ->
            if (event.actionMasked == MotionEvent.ACTION_DOWN) {
                lastX = event.x
                lastY = event.y
            }
            false
        }

        webView.setOnLongClickListener {
            val hit = webView.hitTestResult
            val hitType = hit.type
            val hitExtra = hit.extra ?: ""
            val isInteresting = hitType == WebView.HitTestResult.SRC_ANCHOR_TYPE ||
                hitType == WebView.HitTestResult.IMAGE_TYPE ||
                hitType == WebView.HitTestResult.SRC_IMAGE_ANCHOR_TYPE ||
                hitType == WebView.HitTestResult.ANCHOR_TYPE

            val density = webView.resources.displayMetrics.density.coerceAtLeast(1f)
            val cssX = (lastX / density).roundToInt()
            val cssY = (lastY / density).roundToInt()

            val msg = mainHandler.obtainMessage()
            webView.requestFocusNodeHref(msg)

            val js = """
                (function(x,y){
                  var el=document.elementFromPoint(x,y);
                  if(!el)return '{}';
                  var a=el.closest('a');
                  var img=(el.tagName==='IMG')?el:(el.closest('img')||(a?a.querySelector('img'):null));
                  return JSON.stringify({
                    linkUrl: a ? (a.href || '') : '',
                    linkText: a ? ((a.innerText || a.getAttribute('aria-label') || a.title || '').trim()) : '',
                    imageUrl: img ? (img.currentSrc || img.src || '') : '',
                    imageAlt: img ? (img.alt || '') : ''
                  });
                })($cssX,$cssY);
            """.trimIndent()

            webView.evaluateJavascript(js) { rawJson ->
                val data = runCatching {
                    val trimmed = rawJson?.trim() ?: "{}"
                    val unwrapped = if (trimmed.startsWith("\"") && trimmed.endsWith("\"")) {
                        JSONObject("{\"v\":$trimmed}").getString("v")
                    } else {
                        trimmed
                    }
                    JSONObject(unwrapped)
                }.getOrNull()

                val msgBundle = msg.data
                val hrefUrl = msgBundle?.getString("url") ?: ""
                val hrefTitle = msgBundle?.getString("title") ?: ""
                val hrefSrc = msgBundle?.getString("src") ?: ""

                var linkUrl = data?.optString("linkUrl").orEmpty()
                if (linkUrl.isEmpty() && hrefUrl.isNotEmpty()) linkUrl = hrefUrl
                if (linkUrl.isEmpty() &&
                    (hitType == WebView.HitTestResult.SRC_ANCHOR_TYPE ||
                        hitType == WebView.HitTestResult.ANCHOR_TYPE)
                ) {
                    linkUrl = hitExtra
                }

                var linkText = data?.optString("linkText").orEmpty()
                if (linkText.isEmpty() && hrefTitle.isNotEmpty()) linkText = hrefTitle

                var imageUrl = data?.optString("imageUrl").orEmpty()
                if (imageUrl.isEmpty() && hrefSrc.isNotEmpty()) imageUrl = hrefSrc
                if (imageUrl.isEmpty() &&
                    (hitType == WebView.HitTestResult.IMAGE_TYPE ||
                        hitType == WebView.HitTestResult.SRC_IMAGE_ANCHOR_TYPE)
                ) {
                    imageUrl = hitExtra
                }

                if (linkUrl.isNotEmpty() || imageUrl.isNotEmpty()) {
                    channel.invokeMethod(
                        "onWebViewLongPress",
                        mapOf(
                            "webViewId" to webViewId,
                            "linkUrl" to linkUrl,
                            "linkText" to linkText,
                            "imageUrl" to imageUrl,
                            "imageAlt" to (data?.optString("imageAlt") ?: ""),
                        ),
                    )
                }
            }
            isInteresting
        }
    }

    private fun copyImageToClipboard(bytes: ByteArray, fileName: String): Boolean {
        return try {
            val dir = File(context.cacheDir, "clipboard")
            if (!dir.exists()) dir.mkdirs()
            val safeName = fileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
            val file = File(dir, safeName)
            FileOutputStream(file).use { it.write(bytes) }
            val uri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                file,
            )
            val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            clipboard.setPrimaryClip(ClipData.newUri(context.contentResolver, "Image", uri))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun saveToDownloadsNexora(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
    ): String? {
        return try {
            val safeName = fileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                    put(MediaStore.Downloads.MIME_TYPE, mimeType)
                    put(
                        MediaStore.Downloads.RELATIVE_PATH,
                        "${Environment.DIRECTORY_DOWNLOADS}/Nexora",
                    )
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val uri = context.contentResolver.insert(
                    MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                    values,
                ) ?: return null
                context.contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                context.contentResolver.update(uri, values, null, null)
                uri.toString()
            } else {
                @Suppress("DEPRECATION")
                val baseDir = Environment.getExternalStoragePublicDirectory(
                    Environment.DIRECTORY_DOWNLOADS,
                )
                val targetDir = File(baseDir, "Nexora")
                if (!targetDir.exists()) targetDir.mkdirs()
                val outFile = File(targetDir, safeName)
                FileOutputStream(outFile).use { it.write(bytes) }
                outFile.absolutePath
            }
        } catch (_: Exception) {
            null
        }
    }

    @Suppress("DEPRECATION")
    private fun applyDarkModeSetting(webView: WebView, darkMode: Boolean) {
        val settings = webView.settings
        if (WebViewFeature.isFeatureSupported(WebViewFeature.ALGORITHMIC_DARKENING)) {
            WebSettingsCompat.setAlgorithmicDarkeningAllowed(settings, darkMode)
        } else if (WebViewFeature.isFeatureSupported(WebViewFeature.FORCE_DARK)) {
            WebSettingsCompat.setForceDark(
                settings,
                if (darkMode) WebSettingsCompat.FORCE_DARK_ON else WebSettingsCompat.FORCE_DARK_OFF,
            )
        }
    }

    private fun captureScaledPng(webView: WebView, maxWidth: Int): ByteArray? {
        return try {
            val w = webView.width
            val h = webView.height
            val scale = if (w > maxWidth) maxWidth.toFloat() / w.toFloat() else 1f
            val targetW = max(1, (w * scale).roundToInt())
            val targetH = max(1, (h * scale).roundToInt())
            val bmp = Bitmap.createBitmap(targetW, targetH, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            canvas.scale(scale, scale)
            canvas.translate(-webView.scrollX.toFloat(), -webView.scrollY.toFloat())
            webView.draw(canvas)
            val out = ByteArrayOutputStream()
            bmp.compress(Bitmap.CompressFormat.PNG, 90, out)
            bmp.recycle()
            out.toByteArray()
        } catch (_: Exception) {
            null
        }
    }

    private class AdBlockForwardingWebViewClient(
        private val delegate: WebViewClient?,
        private val webViewId: Long,
        private val channel: MethodChannel,
        private val mainHandler: Handler,
        private val isAdBlockEnabled: () -> Boolean,
        private val mainHostTracker: ConcurrentHashMap<Long, String>,
        private val isRequestBlocked: (Uri, String?) -> Boolean,
        private val onPageFinishedFlush: (WebView?) -> Unit,
        private val onBlocked: () -> Unit,
    ) : WebViewClient() {

        override fun shouldInterceptRequest(
            view: WebView?,
            request: WebResourceRequest?,
        ): WebResourceResponse? {
            if (isAdBlockEnabled() && request != null && !request.isForMainFrame) {
                val mainHost = mainHostTracker[webViewId]
                if (isRequestBlocked(request.url, mainHost)) {
                    onBlocked()
                    return WebResourceResponse(
                        "text/plain",
                        "utf-8",
                        ByteArrayInputStream(ByteArray(0)),
                    )
                }
            }
            return delegate?.shouldInterceptRequest(view, request)
                ?: super.shouldInterceptRequest(view, request)
        }

        override fun onPageStarted(view: WebView?, url: String?, favicon: Bitmap?) {
            val host = runCatching { Uri.parse(url ?: "").host?.lowercase(Locale.US) }.getOrNull()
            if (!host.isNullOrBlank()) {
                mainHostTracker[webViewId] = host
            }
            delegate?.onPageStarted(view, url, favicon) ?: super.onPageStarted(view, url, favicon)
        }

        override fun onPageFinished(view: WebView?, url: String?) {
            onPageFinishedFlush(view)
            delegate?.onPageFinished(view, url) ?: super.onPageFinished(view, url)
        }

        override fun shouldOverrideUrlLoading(
            view: WebView?,
            request: WebResourceRequest?,
        ): Boolean {
            return delegate?.shouldOverrideUrlLoading(view, request)
                ?: super.shouldOverrideUrlLoading(view, request)
        }

        @Suppress("DEPRECATION")
        override fun shouldOverrideUrlLoading(view: WebView?, url: String?): Boolean {
            return delegate?.shouldOverrideUrlLoading(view, url)
                ?: super.shouldOverrideUrlLoading(view, url)
        }

        override fun onReceivedError(
            view: WebView?,
            request: WebResourceRequest?,
            error: WebResourceError?,
        ) {
            delegate?.onReceivedError(view, request, error)
                ?: super.onReceivedError(view, request, error)
        }

        override fun onReceivedHttpError(
            view: WebView?,
            request: WebResourceRequest?,
            errorResponse: WebResourceResponse?,
        ) {
            delegate?.onReceivedHttpError(view, request, errorResponse)
                ?: super.onReceivedHttpError(view, request, errorResponse)
        }

        override fun onReceivedSslError(
            view: WebView?,
            handler: SslErrorHandler?,
            error: SslError?,
        ) {
            delegate?.onReceivedSslError(view, handler, error)
                ?: super.onReceivedSslError(view, handler, error)
        }

        override fun doUpdateVisitedHistory(view: WebView?, url: String?, isReload: Boolean) {
            delegate?.doUpdateVisitedHistory(view, url, isReload)
                ?: super.doUpdateVisitedHistory(view, url, isReload)
        }

        override fun onPageCommitVisible(view: WebView?, url: String?) {
            delegate?.onPageCommitVisible(view, url)
                ?: super.onPageCommitVisible(view, url)
        }

        override fun onScaleChanged(view: WebView?, oldScale: Float, newScale: Float) {
            delegate?.onScaleChanged(view, oldScale, newScale)
                ?: super.onScaleChanged(view, oldScale, newScale)
        }

        override fun onFormResubmission(
            view: WebView?,
            dontResend: Message?,
            resend: Message?,
        ) {
            delegate?.onFormResubmission(view, dontResend, resend)
                ?: super.onFormResubmission(view, dontResend, resend)
        }

        override fun onReceivedHttpAuthRequest(
            view: WebView?,
            handler: HttpAuthHandler?,
            host: String?,
            realm: String?,
        ) {
            delegate?.onReceivedHttpAuthRequest(view, handler, host, realm)
                ?: super.onReceivedHttpAuthRequest(view, handler, host, realm)
        }

        override fun onUnhandledKeyEvent(view: WebView?, event: KeyEvent?) {
            delegate?.onUnhandledKeyEvent(view, event)
                ?: super.onUnhandledKeyEvent(view, event)
        }

        override fun onRenderProcessGone(
            view: WebView?,
            detail: RenderProcessGoneDetail?,
        ): Boolean {
            val didCrash = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                detail?.didCrash() ?: true
            } else {
                true
            }
            val priority = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                detail?.rendererPriorityAtExit() ?: 0
            } else {
                0
            }
            mainHandler.post {
                runCatching {
                    channel.invokeMethod(
                        "onRenderProcessGone",
                        mapOf(
                            "webViewId" to webViewId,
                            "didCrash" to didCrash,
                            "priority" to priority,
                        ),
                    )
                }
            }
            // Return true so Chromium renderer death never terminates the NEXORA host app.
            return true
        }
    }

    private class ForwardingWebChromeClient(
        private val delegate: WebChromeClient?,
        private val webViewId: Long,
        private val channel: MethodChannel,
        private val mainHandler: Handler,
    ) : WebChromeClient() {
        override fun onProgressChanged(view: WebView?, newProgress: Int) {
            delegate?.onProgressChanged(view, newProgress)
        }

        override fun onReceivedTitle(view: WebView?, title: String?) {
            delegate?.onReceivedTitle(view, title)
        }

        override fun onShowCustomView(view: View?, callback: CustomViewCallback?) {
            delegate?.onShowCustomView(view, callback)
        }

        override fun onHideCustomView() {
            delegate?.onHideCustomView()
        }

        override fun onShowFileChooser(
            webView: WebView?,
            filePathCallback: ValueCallback<Array<Uri>>?,
            fileChooserParams: FileChooserParams?,
        ): Boolean {
            return delegate?.onShowFileChooser(webView, filePathCallback, fileChooserParams) ?: false
        }

        override fun onPermissionRequest(request: PermissionRequest?) {
            delegate?.onPermissionRequest(request) ?: request?.deny()
        }

        override fun onGeolocationPermissionsShowPrompt(
            origin: String?,
            callback: GeolocationPermissions.Callback?,
        ) {
            delegate?.onGeolocationPermissionsShowPrompt(origin, callback)
                ?: callback?.invoke(origin, false, false)
        }

        override fun onConsoleMessage(consoleMessage: ConsoleMessage?): Boolean {
            return delegate?.onConsoleMessage(consoleMessage) ?: false
        }

        override fun onJsAlert(
            view: WebView?,
            url: String?,
            message: String?,
            result: JsResult?,
        ): Boolean {
            return delegate?.onJsAlert(view, url, message, result) ?: false
        }

        override fun onJsConfirm(
            view: WebView?,
            url: String?,
            message: String?,
            result: JsResult?,
        ): Boolean {
            return delegate?.onJsConfirm(view, url, message, result) ?: false
        }

        override fun onJsPrompt(
            view: WebView?,
            url: String?,
            message: String?,
            defaultValue: String?,
            result: JsPromptResult?,
        ): Boolean {
            return delegate?.onJsPrompt(view, url, message, defaultValue, result)
                ?: super.onJsPrompt(view, url, message, defaultValue, result)
        }

        override fun onCreateWindow(
            view: WebView?,
            isDialog: Boolean,
            isUserGesture: Boolean,
            resultMsg: Message?,
        ): Boolean {
            if (view == null || resultMsg == null) return false
            val transport = resultMsg.obj as? WebView.WebViewTransport ?: return false
            val tempWebView = WebView(view.context)
            tempWebView.webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(
                    v: WebView?,
                    request: WebResourceRequest?,
                ): Boolean {
                    val targetUrl = request?.url?.toString()
                    if (!targetUrl.isNullOrBlank()) {
                        mainHandler.post {
                            runCatching {
                                channel.invokeMethod(
                                    "onWindowOpen",
                                    mapOf("webViewId" to webViewId, "url" to targetUrl),
                                )
                            }
                        }
                    }
                    mainHandler.post { runCatching { tempWebView.destroy() } }
                    return true
                }
            }
            transport.webView = tempWebView
            resultMsg.sendToTarget()
            return true
        }
    }
}
