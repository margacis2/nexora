package com.nexora.app

import android.Manifest
import android.app.Activity
import android.app.DownloadManager
import android.content.ComponentCallbacks2
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Message
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.webkit.CookieManager
import android.webkit.GeolocationPermissions
import android.webkit.PermissionRequest
import android.webkit.RenderProcessGoneDetail
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.webkit.ProfileStore
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import java.lang.ref.WeakReference
import java.util.Locale

/**
 * Isolated native Android Activity running web-shell mini-apps in the `:web`
 * process with per-app `androidx.webkit` Profile sessions, strict security
 * defaults, zero `NexoraBridge` exposure, instant resume, and unread badge parsing.
 */
class WebShellActivity : Activity() {
    companion object {
        const val PREFS_STATE = "nexora_webshell_state"
        const val PREFS_BADGES = "nexora_webshell_badges"
        const val EXTRA_APP_ID = "appId"
        const val EXTRA_NAME = "name"
        const val EXTRA_START_URL = "startUrl"
        const val EXTRA_ALLOWED_HOSTS = "allowedHosts"
        const val EXTRA_ACCENT_COLOR = "accentColor"
        const val EXTRA_USER_AGENT = "userAgent"
        const val EXTRA_GRANTS_JSON = "grants"
        const val EXTRA_MAX_WARM = "maxWarmShells"

        private const val REQ_FILE_CHOOSER = 4101
        private const val REQ_RUNTIME_PERMS = 4102
        private val LEADING_BADGE_REGEX = Regex("^\\((\\d+)\\)\\s+")

        // Tracks live shells in the `:web` process to enforce max warm cap.
        private val activeShells = mutableListOf<WeakReference<WebShellActivity>>()

        fun sanitizeProfileId(appId: String): String {
            return "nexora_${appId.replace(Regex("[^a-zA-Z0-9._-]"), "_")}"
        }

        fun parseLeadingUnreadCount(title: String?): Int {
            if (title.isNullOrBlank()) return 0
            val m = LEADING_BADGE_REGEX.find(title.trim()) ?: return 0
            return m.groupValues.getOrNull(1)?.toIntOrNull()?.coerceIn(0, 999) ?: 0
        }
    }

    private lateinit var appId: String
    private lateinit var appName: String
    private lateinit var startUrl: String
    private var allowedHosts: List<String> = emptyList()
    private var accentColor: Int = Color.parseColor("#4F46E5")
    private var userAgentMode: String = "mobile"
    private var grants: Map<String, String> = emptyMap()
    private var maxWarmShells: Int = 2
    private var usingSharedSession = false

    private lateinit var rootLayout: FrameLayout
    private lateinit var contentContainer: FrameLayout
    private lateinit var topBar: LinearLayout
    private lateinit var subtitleView: TextView
    private lateinit var progressBar: ProgressBar
    private lateinit var splashOverlay: LinearLayout
    private lateinit var offlineOverlay: LinearLayout
    private lateinit var fullscreenContainer: FrameLayout

    private var webView: WebView? = null
    private var filePathCallback: ValueCallback<Array<Uri>>? = null
    private var pendingPermRequest: PermissionRequest? = null
    private var customView: View? = null
    private var customViewCallback: WebChromeClient.CustomViewCallback? = null
    private var lastUrl: String? = null
    private var firstPaintDone = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestWindowFeature(Window.FEATURE_NO_TITLE)
        actionBar?.hide()
        readIntentArgs(intent)
        @Suppress("DEPRECATION")
        window.statusBarColor = accentColor
        registerShellAndEnforceCap()
        buildUi()
        initWebView(restoreSavedState = true)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        readIntentArgs(intent)
        val url = lastUrl ?: startUrl
        if (webView == null) {
            initWebView(restoreSavedState = false)
        } else if (webView?.url.isNullOrBlank()) {
            webView?.loadUrl(url)
        }
    }

    private fun readIntentArgs(i: Intent) {
        appId = i.getStringExtra(EXTRA_APP_ID)?.takeIf { it.isNotBlank() }
            ?: "unknown"
        appName = i.getStringExtra(EXTRA_NAME)?.takeIf { it.isNotBlank() }
            ?: appId
        startUrl = i.getStringExtra(EXTRA_START_URL)
            ?.takeIf { it.startsWith("https://", ignoreCase = true) }
            ?: "about:blank"
        allowedHosts = i.getStringArrayListExtra(EXTRA_ALLOWED_HOSTS) ?: emptyList()
        userAgentMode = i.getStringExtra(EXTRA_USER_AGENT) ?: "mobile"
        maxWarmShells = i.getIntExtra(EXTRA_MAX_WARM, 2).coerceIn(1, 4)

        val rawColor = i.getStringExtra(EXTRA_ACCENT_COLOR)
        accentColor = if (!rawColor.isNullOrBlank()) {
            runCatching { Color.parseColor(rawColor) }
                .getOrDefault(Color.parseColor("#4F46E5"))
        } else {
            Color.parseColor("#4F46E5")
        }

        val grantsBundle = i.getBundleExtra(EXTRA_GRANTS_JSON)
        if (grantsBundle != null) {
            val map = mutableMapOf<String, String>()
            for (k in grantsBundle.keySet()) {
                map[k] = grantsBundle.getString(k) ?: "ask"
            }
            grants = map
        }
    }

    private fun registerShellAndEnforceCap() {
        activeShells.removeAll { it.get() == null || it.get()?.isFinishing == true }
        activeShells.removeAll { it.get() === this }
        activeShells.add(WeakReference(this))
        while (activeShells.size > maxWarmShells) {
            val oldest = activeShells.removeAt(0).get()
            if (oldest != null && oldest !== this && !oldest.isFinishing) {
                oldest.saveShellState()
                oldest.finish()
            }
        }
    }

    private fun buildUi() {
        rootLayout = FrameLayout(this)

        val mainCol = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }

        topBar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(accentColor)
            val padH = dp(10)
            val padV = dp(8)
            setPadding(padH, padV, padH, padV)
        }

        val backBtn = ImageButton(this).apply {
            setImageDrawable(ShellIconDrawable(isClose = false))
            contentDescription = "Back"
            background = null
            val size = dp(40)
            layoutParams = LinearLayout.LayoutParams(size, size)
            setPadding(dp(10), dp(10), dp(10), dp(10))
            setOnClickListener { onBackPressed() }
        }

        val titleCol = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
            setPadding(dp(4), 0, dp(4), 0)
        }
        val titleView = TextView(this).apply {
            text = appName
            setTextColor(Color.WHITE)
            textSize = 15f
            maxLines = 1
        }
        subtitleView = TextView(this).apply {
            text = if (usingSharedSession) "Shared session" else "Isolated session"
            setTextColor(Color.parseColor("#E0E7FF"))
            textSize = 11f
            maxLines = 1
        }
        titleCol.addView(titleView)
        titleCol.addView(subtitleView)

        val closeBtn = ImageButton(this).apply {
            setImageDrawable(ShellIconDrawable(isClose = true))
            contentDescription = "Close"
            background = null
            val size = dp(40)
            layoutParams = LinearLayout.LayoutParams(size, size)
            setPadding(dp(10), dp(10), dp(10), dp(10))
            setOnClickListener {
                saveShellState()
                finish()
            }
        }

        topBar.addView(backBtn)
        topBar.addView(titleCol)
        topBar.addView(closeBtn)

        progressBar = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 100
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(3),
            )
            visibility = View.GONE
        }

        contentContainer = FrameLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                0,
                1f,
            )
        }

        mainCol.addView(topBar)
        mainCol.addView(progressBar)
        mainCol.addView(contentContainer)
        rootLayout.addView(mainCol)

        splashOverlay = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(accentColor)
            addView(TextView(this@WebShellActivity).apply {
                text = appName
                setTextColor(Color.WHITE)
                textSize = 24f
            })
        }
        rootLayout.addView(
            splashOverlay,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        offlineOverlay = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#0B0D14"))
            setPadding(dp(24), dp(24), dp(24), dp(24))
            visibility = View.GONE
            addView(TextView(this@WebShellActivity).apply {
                text = "Offline or unreachable"
                setTextColor(Color.WHITE)
                textSize = 18f
            })
            addView(Button(this@WebShellActivity).apply {
                text = "Retry"
                setOnClickListener {
                    offlineOverlay.visibility = View.GONE
                    webView?.loadUrl(lastUrl ?: startUrl)
                }
            })
        }
        rootLayout.addView(
            offlineOverlay,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        fullscreenContainer = FrameLayout(this).apply {
            setBackgroundColor(Color.BLACK)
            visibility = View.GONE
        }
        rootLayout.addView(
            fullscreenContainer,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        setContentView(rootLayout)
    }

    private fun initWebView(restoreSavedState: Boolean) {
        val wv = WebView(this)
        webView = wv

        if (runCatching { WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE) }
                .getOrDefault(false)
        ) {
            try {
                val profileName = sanitizeProfileId(appId)
                WebViewCompat.setProfile(wv, profileName)
                val cookies = WebViewCompat.getProfile(wv).cookieManager
                cookies.setAcceptCookie(true)
                cookies.setAcceptThirdPartyCookies(wv, true)
                usingSharedSession = false
            } catch (_: Throwable) {
                usingSharedSession = true
                CookieManager.getInstance().setAcceptCookie(true)
            }
        } else {
            usingSharedSession = true
            CookieManager.getInstance().setAcceptCookie(true)
        }
        subtitleView.text = if (usingSharedSession) "Shared session" else "Isolated session"

        val s = wv.settings
        s.javaScriptEnabled = true
        s.domStorageEnabled = true
        s.mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
        s.allowFileAccess = false
        s.allowContentAccess = false
        s.setSupportMultipleWindows(true)
        s.javaScriptCanOpenWindowsAutomatically = true
        s.mediaPlaybackRequiresUserGesture = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            s.safeBrowsingEnabled = true
        }
        wv.setLayerType(View.LAYER_TYPE_HARDWARE, null)

        val defaultUa = WebSettings.getDefaultUserAgent(this)
        s.userAgentString = if (userAgentMode == "desktop") {
            val m = Regex("Chrome/(\\d+(?:\\.\\d+)*)").find(defaultUa)
            val ver = m?.groupValues?.getOrNull(1) ?: "134.0.0.0"
            "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/$ver Safari/537.36"
        } else {
            defaultUa
                .replace(Regex(";\\s*wv\\b", RegexOption.IGNORE_CASE), "")
                .replace(Regex("Version/\\d+(?:\\.\\d+)*\\s*", RegexOption.IGNORE_CASE), "")
                .replace(Regex("\\s{2,}"), " ")
                .trim()
        }

        // Security rule: NEVER add NexoraBridge or any JS interface to external web-shell pages.
        wv.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(
                view: WebView?,
                request: WebResourceRequest?,
            ): Boolean {
                val uri = request?.url ?: return true
                val scheme = uri.scheme?.lowercase(Locale.US) ?: return true
                if (scheme == "intent" || scheme == "market" || scheme == "javascript" || scheme == "file") {
                    return true
                }
                if (scheme != "https" && scheme != "http") {
                    return true
                }
                val host = uri.host?.lowercase(Locale.US) ?: return true
                if (scheme == "https" && isHostAllowed(host)) {
                    return false
                }
                openExternalLink(uri)
                return true
            }

            override fun onPageCommitVisible(view: WebView?, url: String?) {
                hideSplash()
            }

            override fun onPageFinished(view: WebView?, url: String?) {
                hideSplash()
                if (!url.isNullOrBlank() && url.startsWith("https://")) {
                    lastUrl = url
                }
                flushProfileCookies()
            }

            override fun onReceivedError(
                view: WebView?,
                request: WebResourceRequest?,
                error: WebResourceError?,
            ) {
                if (request?.isForMainFrame == true) {
                    hideSplash()
                    offlineOverlay.visibility = View.VISIBLE
                }
            }

            override fun onRenderProcessGone(
                view: WebView?,
                detail: RenderProcessGoneDetail?,
            ): Boolean {
                val restoreUrl = lastUrl ?: startUrl
                contentContainer.removeAllViews()
                webView?.destroy()
                webView = null
                initWebView(restoreSavedState = false)
                webView?.loadUrl(restoreUrl)
                return true
            }
        }

        wv.webChromeClient = object : WebChromeClient() {
            override fun onProgressChanged(view: WebView?, newProgress: Int) {
                progressBar.progress = newProgress
                progressBar.visibility = if (newProgress in 1..99) View.VISIBLE else View.GONE
            }

            override fun onReceivedTitle(view: WebView?, title: String?) {
                val badge = parseLeadingUnreadCount(title)
                getSharedPreferences(PREFS_BADGES, Context.MODE_PRIVATE)
                    .edit()
                    .putInt(appId, badge)
                    .apply()
            }

            override fun onShowFileChooser(
                webView: WebView?,
                callback: ValueCallback<Array<Uri>>?,
                params: FileChooserParams?,
            ): Boolean {
                val fileGrant = grants["files.pick"] ?: "ask"
                if (fileGrant == "deny") {
                    callback?.onReceiveValue(null)
                    return true
                }
                filePathCallback?.onReceiveValue(null)
                filePathCallback = callback
                val intent = params?.createIntent() ?: Intent(Intent.ACTION_GET_CONTENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "*/*"
                }
                return try {
                    startActivityForResult(intent, REQ_FILE_CHOOSER)
                    true
                } catch (_: Exception) {
                    filePathCallback = null
                    false
                }
            }

            override fun onPermissionRequest(request: PermissionRequest?) {
                if (request == null) return
                val needed = mutableListOf<String>()
                var allowedByManifest = true
                for (res in request.resources) {
                    when (res) {
                        PermissionRequest.RESOURCE_VIDEO_CAPTURE -> {
                            if (grants["camera"] == "deny") allowedByManifest = false
                            needed.add(Manifest.permission.CAMERA)
                        }
                        PermissionRequest.RESOURCE_AUDIO_CAPTURE -> {
                            if (grants["microphone"] == "deny") allowedByManifest = false
                            needed.add(Manifest.permission.RECORD_AUDIO)
                        }
                    }
                }
                if (!allowedByManifest || needed.isEmpty()) {
                    request.deny()
                    return
                }
                val missing = needed.filter {
                    ContextCompat.checkSelfPermission(this@WebShellActivity, it) !=
                        PackageManager.PERMISSION_GRANTED
                }
                if (missing.isEmpty()) {
                    request.grant(request.resources)
                } else {
                    pendingPermRequest = request
                    ActivityCompat.requestPermissions(
                        this@WebShellActivity,
                        missing.toTypedArray(),
                        REQ_RUNTIME_PERMS,
                    )
                }
            }

            override fun onGeolocationPermissionsShowPrompt(
                origin: String?,
                callback: GeolocationPermissions.Callback?,
            ) {
                val allowed = grants["location"] == "allow" &&
                    ContextCompat.checkSelfPermission(
                        this@WebShellActivity,
                        Manifest.permission.ACCESS_FINE_LOCATION,
                    ) == PackageManager.PERMISSION_GRANTED
                callback?.invoke(origin, allowed, allowed)
            }

            override fun onCreateWindow(
                view: WebView?,
                isDialog: Boolean,
                isUserGesture: Boolean,
                resultMsg: Message?,
            ): Boolean {
                val transport = resultMsg?.obj as? WebView.WebViewTransport ?: return false
                val temp = WebView(this@WebShellActivity)
                temp.webViewClient = object : WebViewClient() {
                    override fun shouldOverrideUrlLoading(
                        v: WebView?,
                        req: WebResourceRequest?,
                    ): Boolean {
                        val target = req?.url
                        if (target != null && target.scheme == "https" && isHostAllowed(target.host ?: "")) {
                            wv.loadUrl(target.toString())
                        } else if (target != null) {
                            openExternalLink(target)
                        }
                        temp.destroy()
                        return true
                    }
                }
                transport.webView = temp
                resultMsg.sendToTarget()
                return true
            }

            override fun onShowCustomView(view: View?, callback: CustomViewCallback?) {
                if (view == null) return
                customView = view
                customViewCallback = callback
                fullscreenContainer.removeAllViews()
                fullscreenContainer.addView(view)
                fullscreenContainer.visibility = View.VISIBLE
            }

            override fun onHideCustomView() {
                fullscreenContainer.removeAllViews()
                fullscreenContainer.visibility = View.GONE
                customView = null
                customViewCallback = null
            }
        }

        wv.setDownloadListener { url, ua, _, mime, _ ->
            if (url.startsWith("https://", ignoreCase = true)) {
                runCatching {
                    val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                    val req = DownloadManager.Request(Uri.parse(url)).apply {
                        setMimeType(mime)
                        addRequestHeader("User-Agent", ua)
                        setNotificationVisibility(
                            DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED,
                        )
                        setDestinationInExternalPublicDir(
                            Environment.DIRECTORY_DOWNLOADS,
                            "Nexora/download_${System.currentTimeMillis()}",
                        )
                    }
                    dm.enqueue(req)
                }
            }
        }

        contentContainer.removeAllViews()
        contentContainer.addView(
            wv,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        val prefs = getSharedPreferences(PREFS_STATE, Context.MODE_PRIVATE)
        val savedUrl = if (restoreSavedState) prefs.getString("${appId}_url", null) else null
        val savedScrollY = if (restoreSavedState) prefs.getInt("${appId}_scroll", 0) else 0
        val target = if (!savedUrl.isNullOrBlank() && savedUrl.startsWith("https://")) savedUrl else startUrl
        lastUrl = target
        wv.loadUrl(target)
        if (savedScrollY > 0) {
            wv.postDelayed({ wv.scrollTo(0, savedScrollY) }, 800L)
        }
    }

    private fun hideSplash() {
        if (!firstPaintDone) {
            firstPaintDone = true
            splashOverlay.visibility = View.GONE
        }
    }

    private fun isHostAllowed(host: String): Boolean {
        val h = host.lowercase(Locale.US)
        for (raw in allowedHosts) {
            val pat = raw.trim().lowercase(Locale.US)
            if (pat.startsWith("*.")) {
                val base = pat.substring(2)
                if (h == base || h.endsWith(".$base")) return true
            } else if (h == pat) {
                return true
            }
        }
        return false
    }

    private fun openExternalLink(uri: Uri) {
        runCatching {
            val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        }
    }

    private fun flushProfileCookies() {
        val wv = webView ?: return
        runCatching {
            if (!usingSharedSession &&
                WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE)
            ) {
                WebViewCompat.getProfile(wv).cookieManager.flush()
            } else {
                CookieManager.getInstance().flush()
            }
        }
    }

    private fun saveShellState() {
        val wv = webView
        val urlToSave = wv?.url?.takeIf { it.startsWith("https://") } ?: lastUrl
        val scroll = wv?.scrollY ?: 0
        if (!urlToSave.isNullOrBlank()) {
            getSharedPreferences(PREFS_STATE, Context.MODE_PRIVATE)
                .edit()
                .putString("${appId}_url", urlToSave)
                .putInt("${appId}_scroll", scroll)
                .apply()
        }
        flushProfileCookies()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (customView != null) {
            customViewCallback?.onCustomViewHidden()
            fullscreenContainer.removeAllViews()
            fullscreenContainer.visibility = View.GONE
            customView = null
            customViewCallback = null
            return
        }
        if (webView?.canGoBack() == true) {
            webView?.goBack()
            return
        }
        saveShellState()
        moveTaskToBack(true)
    }

    override fun onResume() {
        super.onResume()
        webView?.onResume()
        webView?.resumeTimers()
    }

    override fun onPause() {
        saveShellState()
        webView?.onPause()
        webView?.pauseTimers()
        super.onPause()
    }

    override fun onStop() {
        saveShellState()
        super.onStop()
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        if (level >= ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN) {
            saveShellState()
        }
        if (level >= ComponentCallbacks2.TRIM_MEMORY_BACKGROUND) {
            if (activeShells.size > 1) {
                val oldest = activeShells.firstOrNull()?.get()
                if (oldest != null && oldest === this && !isFinishing) {
                    saveShellState()
                    finish()
                }
            }
        }
    }

    override fun onDestroy() {
        saveShellState()
        activeShells.removeAll { it.get() === this || it.get() == null }
        webView?.destroy()
        webView = null
        super.onDestroy()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQ_FILE_CHOOSER) {
            val res = WebChromeClient.FileChooserParams.parseResult(resultCode, data)
            filePathCallback?.onReceiveValue(res)
            filePathCallback = null
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == REQ_RUNTIME_PERMS) {
            val req = pendingPermRequest
            pendingPermRequest = null
            if (req != null) {
                val allGranted = grantResults.isNotEmpty() &&
                    grantResults.all { it == PackageManager.PERMISSION_GRANTED }
                if (allGranted) req.grant(req.resources) else req.deny()
            }
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun dp(value: Int): Int {
        return (value * resources.displayMetrics.density).toInt()
    }

    private class ShellIconDrawable(private val isClose: Boolean) : Drawable() {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        private val path = Path()

        override fun draw(canvas: Canvas) {
            val b = bounds
            val w = b.width().toFloat()
            val h = b.height().toFloat()
            paint.strokeWidth = (minOf(w, h) * 0.11f).coerceAtLeast(3f)
            path.reset()
            if (isClose) {
                val p = minOf(w, h) * 0.22f
                path.moveTo(b.left + p, b.top + p)
                path.lineTo(b.right - p, b.bottom - p)
                path.moveTo(b.right - p, b.top + p)
                path.lineTo(b.left + p, b.bottom - p)
            } else {
                val cy = b.exactCenterY()
                path.moveTo(b.right - w * 0.18f, cy)
                path.lineTo(b.left + w * 0.22f, cy)
                path.moveTo(b.left + w * 0.46f, cy - h * 0.26f)
                path.lineTo(b.left + w * 0.20f, cy)
                path.lineTo(b.left + w * 0.46f, cy + h * 0.26f)
            }
            canvas.drawPath(path, paint)
        }

        override fun setAlpha(alpha: Int) {
            paint.alpha = alpha
        }

        override fun setColorFilter(colorFilter: ColorFilter?) {
            paint.colorFilter = colorFilter
        }

        @Deprecated("Deprecated in Java")
        override fun getOpacity(): Int = PixelFormat.TRANSLUCENT
    }
}
