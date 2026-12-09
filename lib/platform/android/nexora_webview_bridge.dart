import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

typedef WebViewWindowOpenCallback = void Function(String url);
typedef WebViewDownloadCallback = void Function(
  String url,
  String? contentDisposition,
  String? mimetype,
  int contentLength,
);

/// Flutter wrapper over `NexoraWebViewPlugin` (`com.nexora.app/webview_ext`).
///
/// Provides isolated native WebView profiles (`WebViewFeature.MULTI_PROFILE`),
/// `window.open` / `target=_blank` interception, native download callbacks,
/// dark-mode synchronization, and scaled PNG snapshot capture for Recents.
class NexoraWebViewBridge {
  NexoraWebViewBridge._() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static final NexoraWebViewBridge instance = NexoraWebViewBridge._();
  static const MethodChannel _channel =
      MethodChannel('com.nexora.app/webview_ext');

  final Map<int, WebViewWindowOpenCallback> _windowOpenListeners = {};
  final Map<int, WebViewDownloadCallback> _downloadListeners = {};

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    final args = call.arguments as Map<dynamic, dynamic>? ?? const {};
    final id = (args['webViewId'] as num?)?.toInt();
    if (id == null) return null;

    switch (call.method) {
      case 'onWindowOpen':
        final url = args['url'] as String?;
        if (url != null && url.isNotEmpty) {
          _windowOpenListeners[id]?.call(url);
        }
        return null;
      case 'onDownloadStart':
        final url = args['url'] as String?;
        if (url != null && url.isNotEmpty) {
          _downloadListeners[id]?.call(
            url,
            args['contentDisposition'] as String?,
            args['mimetype'] as String?,
            (args['contentLength'] as num?)?.toInt() ?? -1,
          );
        }
        return null;
      default:
        return null;
    }
  }

  void attachCallbacks({
    required int webViewId,
    WebViewWindowOpenCallback? onWindowOpen,
    WebViewDownloadCallback? onDownloadStart,
  }) {
    if (onWindowOpen != null) {
      _windowOpenListeners[webViewId] = onWindowOpen;
    }
    if (onDownloadStart != null) {
      _downloadListeners[webViewId] = onDownloadStart;
    }
  }

  void detachCallbacks(int webViewId) {
    _windowOpenListeners.remove(webViewId);
    _downloadListeners.remove(webViewId);
  }

  Future<bool> configureWebView({
    required int webViewId,
    String? profileName,
    bool acceptCookies = true,
    bool acceptThirdPartyCookies = true,
    bool darkMode = false,
    bool interceptPopups = true,
    bool interceptDownloads = false,
    String? userAgent,
  }) async {
    if (!_isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('configureWebView', {
        'webViewId': webViewId,
        'profileName': profileName,
        'acceptCookies': acceptCookies,
        'acceptThirdPartyCookies': acceptThirdPartyCookies,
        'darkMode': darkMode,
        'interceptPopups': interceptPopups,
        'interceptDownloads': interceptDownloads,
        'userAgent': userAgent,
      });
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<Uint8List?> captureSnapshot(
    int webViewId, {
    int maxWidth = 360,
  }) async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMethod<Uint8List>('captureSnapshot', {
        'webViewId': webViewId,
        'maxWidth': maxWidth,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> clearProfile(String profileName) async {
    if (!_isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('clearProfile', {
        'profileName': profileName,
      });
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
