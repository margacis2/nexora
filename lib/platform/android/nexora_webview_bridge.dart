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
typedef WebViewLongPressCallback = void Function(
  WebViewLongPressPayload payload,
);
typedef WebViewAdBlockedCallback = void Function(
  int tabBlocked,
  int totalBlocked,
);
typedef WebViewRenderGoneCallback = void Function(
  bool didCrash,
  int priority,
);
typedef WebViewInteractionCallback = void Function(bool active);

class WebViewLongPressPayload {
  const WebViewLongPressPayload({
    required this.linkUrl,
    required this.linkText,
    required this.imageUrl,
    required this.imageAlt,
  });

  final String linkUrl;
  final String linkText;
  final String imageUrl;
  final String imageAlt;
}

class WebViewDebugInfo {
  const WebViewDebugInfo({
    required this.cookieCount,
    required this.acceptCookies,
    required this.acceptThirdPartyCookies,
    required this.userAgent,
    required this.profileName,
    this.domStorageEnabled = true,
    this.databaseEnabled = true,
    this.mixedContentMode = 0,
  });

  final int cookieCount;
  final bool acceptCookies;
  final bool acceptThirdPartyCookies;
  final String userAgent;
  final String profileName;
  final bool domStorageEnabled;
  final bool databaseEnabled;
  final int mixedContentMode;
}

class DohTestResult {
  const DohTestResult({
    required this.success,
    required this.latencyMs,
    this.ips = const [],
    this.error,
  });

  final bool success;
  final int latencyMs;
  final List<String> ips;
  final String? error;
}

/// Flutter wrapper over `NexoraWebViewPlugin` (`com.nexora.app/webview_ext`).
///
/// Provides isolated native WebView profiles (`WebViewFeature.MULTI_PROFILE`),
/// `window.open` / `target=_blank` interception, native download callbacks,
/// dark-mode synchronization, scaled PNG snapshot capture, AdBlock `shouldInterceptRequest`,
/// loopback DoH proxy via `ProxyController`, long-press HitTest, and Downloads/Clipboard I/O.
class NexoraWebViewBridge {
  NexoraWebViewBridge._() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static final NexoraWebViewBridge instance = NexoraWebViewBridge._();
  static const MethodChannel _channel =
      MethodChannel('com.nexora.app/webview_ext');

  final Map<int, WebViewWindowOpenCallback> _windowOpenListeners = {};
  final Map<int, WebViewDownloadCallback> _downloadListeners = {};
  final Map<int, WebViewLongPressCallback> _longPressListeners = {};
  final Map<int, WebViewAdBlockedCallback> _adBlockedListeners = {};
  final Map<int, WebViewRenderGoneCallback> _renderGoneListeners = {};
  final Map<int, WebViewInteractionCallback> _interactionListeners = {};

  @visibleForTesting
  Future<bool> Function(int? webViewId)? testFlushOverride;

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
      case 'onWebViewLongPress':
        _longPressListeners[id]?.call(
          WebViewLongPressPayload(
            linkUrl: (args['linkUrl'] as String?) ?? '',
            linkText: (args['linkText'] as String?) ?? '',
            imageUrl: (args['imageUrl'] as String?) ?? '',
            imageAlt: (args['imageAlt'] as String?) ?? '',
          ),
        );
        return null;
      case 'onAdBlocked':
        _adBlockedListeners[id]?.call(
          (args['tabBlocked'] as num?)?.toInt() ?? 0,
          (args['totalBlocked'] as num?)?.toInt() ?? 0,
        );
        return null;
      case 'onRenderProcessGone':
        _renderGoneListeners[id]?.call(
          (args['didCrash'] as bool?) ?? true,
          (args['priority'] as num?)?.toInt() ?? 0,
        );
        return null;
      case 'onWebInteraction':
        _interactionListeners[id]?.call((args['active'] as bool?) ?? false);
        return null;
      default:
        return null;
    }
  }

  void attachCallbacks({
    required int webViewId,
    WebViewWindowOpenCallback? onWindowOpen,
    WebViewDownloadCallback? onDownloadStart,
    WebViewLongPressCallback? onLongPress,
    WebViewAdBlockedCallback? onAdBlocked,
    WebViewRenderGoneCallback? onRenderProcessGone,
    WebViewInteractionCallback? onInteraction,
  }) {
    if (onWindowOpen != null) {
      _windowOpenListeners[webViewId] = onWindowOpen;
    }
    if (onDownloadStart != null) {
      _downloadListeners[webViewId] = onDownloadStart;
    }
    if (onLongPress != null) {
      _longPressListeners[webViewId] = onLongPress;
    }
    if (onAdBlocked != null) {
      _adBlockedListeners[webViewId] = onAdBlocked;
    }
    if (onRenderProcessGone != null) {
      _renderGoneListeners[webViewId] = onRenderProcessGone;
    }
    if (onInteraction != null) {
      _interactionListeners[webViewId] = onInteraction;
    }
  }

  void detachCallbacks(int webViewId) {
    _windowOpenListeners.remove(webViewId);
    _downloadListeners.remove(webViewId);
    _longPressListeners.remove(webViewId);
    _adBlockedListeners.remove(webViewId);
    _renderGoneListeners.remove(webViewId);
    _interactionListeners.remove(webViewId);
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
    bool adBlockEnabled = false,
    bool enableLongPress = false,
    bool loadWithOverviewMode = false,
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
        'adBlockEnabled': adBlockEnabled,
        'enableLongPress': enableLongPress,
        'loadWithOverviewMode': loadWithOverviewMode,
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

  Future<bool> setWebViewUserAgent(int webViewId, String? userAgent) async {
    if (!_isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('setWebViewUserAgent', {
        'webViewId': webViewId,
        'userAgent': userAgent,
      });
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> setWebViewViewportMode(
    int webViewId, {
    required bool loadWithOverviewMode,
  }) async {
    if (!_isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('setWebViewViewportMode', {
        'webViewId': webViewId,
        'loadWithOverviewMode': loadWithOverviewMode,
      });
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> clearWebCache(int webViewId) async {
    if (!_isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('clearWebCache', {
        'webViewId': webViewId,
      });
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<int> startSystemDownload({
    required int webViewId,
    required String url,
    required String fileName,
    String mimeType = 'application/octet-stream',
  }) async {
    if (!_isAndroid) return -1;
    try {
      final res = await _channel.invokeMethod<num>('startSystemDownload', {
        'webViewId': webViewId,
        'url': url,
        'fileName': fileName,
        'mimeType': mimeType,
      });
      return res?.toInt() ?? -1;
    } on PlatformException {
      return -1;
    } on MissingPluginException {
      return -1;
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

  /// Flushes pending WebView cookies to persistent storage for [webViewId]
  /// (or all active profiles when [webViewId] is null).
  Future<bool> flushCookies([int? webViewId]) async {
    final override = testFlushOverride;
    if (override != null) {
      return override(webViewId);
    }
    if (!_isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('flushCookies', {
        'webViewId': ?webViewId,
      });
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Reads live cookie count, third-party cookie state, and active User-Agent.
  Future<WebViewDebugInfo?> getWebViewDebugInfo(
    int webViewId, {
    String domain = 'https://www.instagram.com',
  }) async {
    if (!_isAndroid) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getWebViewDebugInfo',
        {'webViewId': webViewId, 'domain': domain},
      );
      if (raw == null) return null;
      return WebViewDebugInfo(
        cookieCount: (raw['cookieCount'] as num?)?.toInt() ?? 0,
        acceptCookies: raw['acceptCookies'] as bool? ?? false,
        acceptThirdPartyCookies:
            raw['acceptThirdPartyCookies'] as bool? ?? false,
        userAgent: raw['userAgent'] as String? ?? '',
        profileName: raw['profileName'] as String? ?? 'default',
        domStorageEnabled: raw['domStorageEnabled'] as bool? ?? true,
        databaseEnabled: raw['databaseEnabled'] as bool? ?? true,
        mixedContentMode: (raw['mixedContentMode'] as num?)?.toInt() ?? 0,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> setWebViewAdBlock(int webViewId, bool enabled) async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('setWebViewAdBlock', {
            'webViewId': webViewId,
            'enabled': enabled,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<int> updateAdBlockRules({
    required List<String> blockedHosts,
    required List<String> urlTokens,
    required List<String> allowlistedHosts,
  }) async {
    if (!_isAndroid) return 0;
    try {
      return await _channel.invokeMethod<int>('updateAdBlockRules', {
            'blockedHosts': blockedHosts,
            'urlTokens': urlTokens,
            'allowlistedHosts': allowlistedHosts,
          }) ??
          0;
    } catch (_) {
      return 0;
    }
  }

  Future<({bool success, int port, String? error})> startDohProxy({
    required String dohUrl,
    bool fallbackSystem = true,
  }) async {
    if (!_isAndroid) {
      return (success: false, port: -1, error: 'Android only');
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'startDohProxy',
        {'dohUrl': dohUrl, 'fallbackSystem': fallbackSystem},
      );
      return (
        success: (raw?['success'] as bool?) ?? false,
        port: (raw?['port'] as num?)?.toInt() ?? -1,
        error: raw?['error'] as String?,
      );
    } catch (e) {
      return (success: false, port: -1, error: e.toString());
    }
  }

  Future<bool> stopDohProxy() async {
    if (!_isAndroid) return true;
    try {
      return await _channel.invokeMethod<bool>('stopDohProxy') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<DohTestResult> testDohResolution({
    required String dohUrl,
    String domain = 'example.com',
  }) async {
    if (!_isAndroid) {
      return const DohTestResult(
        success: false,
        latencyMs: 0,
        error: 'DoH proxy testing requires Android runtime.',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'testDohResolution',
        {'dohUrl': dohUrl, 'domain': domain},
      );
      return DohTestResult(
        success: (raw?['success'] as bool?) ?? false,
        latencyMs: (raw?['latencyMs'] as num?)?.toInt() ?? 0,
        ips: (raw?['ips'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        error: raw?['error'] as String?,
      );
    } catch (e) {
      return DohTestResult(success: false, latencyMs: 0, error: e.toString());
    }
  }

  Future<bool> copyImageBytesToClipboard(
    Uint8List bytes, {
    String fileName = 'copied_image.png',
  }) async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'copyImageBytesToClipboard',
            {'bytes': bytes, 'fileName': fileName},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> saveBytesToDownloadsNexora({
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'application/octet-stream',
  }) async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>(
        'saveBytesToDownloadsNexora',
        {'bytes': bytes, 'fileName': fileName, 'mimeType': mimeType},
      );
    } catch (_) {
      return null;
    }
  }
}
