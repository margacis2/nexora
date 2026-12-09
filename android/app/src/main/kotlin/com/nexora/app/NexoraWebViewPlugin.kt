package com.nexora.app

import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Build
import android.os.Message
import android.view.View
import android.webkit.ConsoleMessage
import android.webkit.CookieManager
import android.webkit.GeolocationPermissions
import android.webkit.JsPromptResult
import android.webkit.JsResult
import android.webkit.PermissionRequest
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.webkit.ProfileStore
import androidx.webkit.WebSettingsCompat
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi
import java.io.ByteArrayOutputStream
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
 */
class NexoraWebViewPlugin(private val flutterEngine: FlutterEngine) {
    companion object {
        const val CHANNEL = "com.nexora.app/webview_ext"
    }

    private lateinit var channel: MethodChannel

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
                    )
                    result.success(true)
                }

                "captureSnapshot" -> {
                    val webViewId = (call.argument<Number>("webViewId") ?: -1).toLong()
                    val maxWidth = (call.argument<Number>("maxWidth") ?: 360).toInt().coerceIn(120, 720)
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
    ) {
        if (!profileName.isNullOrBlank() &&
            WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE)
        ) {
            try {
                WebViewCompat.setProfile(webView, profileName)
            } catch (_: Exception) {
                // Keep default profile on older/incompatible system WebView builds.
            }
        }

        val settings = webView.settings
        settings.domStorageEnabled = true
        settings.databaseEnabled = true
        settings.javaScriptCanOpenWindowsAutomatically = interceptPopups
        settings.setSupportMultipleWindows(interceptPopups)
        if (!userAgent.isNullOrBlank()) {
            settings.userAgentString = userAgent
        }

        val cookies = CookieManager.getInstance()
        cookies.setAcceptCookie(acceptCookies)
        cookies.setAcceptThirdPartyCookies(webView, acceptCookies && acceptThirdPartyCookies)

        applyDarkModeSetting(webView, darkMode)

        if (interceptPopups) {
            val currentChrome = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                webView.webChromeClient
            } else {
                null
            }
            if (currentChrome !is ForwardingWebChromeClient) {
                webView.webChromeClient = ForwardingWebChromeClient(
                    delegate = currentChrome,
                    webViewId = webViewId,
                    channel = channel,
                )
            }
        }

        if (interceptDownloads) {
            webView.setDownloadListener { url, ua, contentDisposition, mimetype, contentLength ->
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

    private class ForwardingWebChromeClient(
        private val delegate: WebChromeClient?,
        private val webViewId: Long,
        private val channel: MethodChannel,
    ) : WebChromeClient() {
        override fun onProgressChanged(view: WebView?, newProgress: Int) {
            delegate?.onProgressChanged(view, newProgress)
        }

        override fun onShowCustomView(view: View?, callback: CustomViewCallback?) {
            delegate?.onShowCustomView(view, callback)
        }

        override fun onHideCustomView() {
            delegate?.onHideCustomView()
        }

        override fun onGeolocationPermissionsShowPrompt(
            origin: String?,
            callback: GeolocationPermissions.Callback?,
        ) {
            delegate?.onGeolocationPermissionsShowPrompt(origin, callback)
        }

        override fun onGeolocationPermissionsHidePrompt() {
            delegate?.onGeolocationPermissionsHidePrompt()
        }

        override fun onShowFileChooser(
            webView: WebView?,
            filePathCallback: ValueCallback<Array<Uri>>?,
            fileChooserParams: FileChooserParams?,
        ): Boolean {
            return delegate?.onShowFileChooser(webView, filePathCallback, fileChooserParams) ?: false
        }

        override fun onPermissionRequest(request: PermissionRequest?) {
            delegate?.onPermissionRequest(request)
        }

        override fun onConsoleMessage(consoleMessage: ConsoleMessage?): Boolean {
            return delegate?.onConsoleMessage(consoleMessage) ?: super.onConsoleMessage(consoleMessage)
        }

        override fun onJsAlert(
            view: WebView?,
            url: String?,
            message: String?,
            result: JsResult?,
        ): Boolean {
            return delegate?.onJsAlert(view, url, message, result) ?: super.onJsAlert(view, url, message, result)
        }

        override fun onJsConfirm(
            view: WebView?,
            url: String?,
            message: String?,
            result: JsResult?,
        ): Boolean {
            return delegate?.onJsConfirm(view, url, message, result)
                ?: super.onJsConfirm(view, url, message, result)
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
                        channel.invokeMethod(
                            "onWindowOpen",
                            mapOf("webViewId" to webViewId, "url" to targetUrl),
                        )
                    }
                    tempWebView.destroy()
                    return true
                }
            }
            transport.webView = tempWebView
            resultMsg.sendToTarget()
            return true
        }
    }
}
