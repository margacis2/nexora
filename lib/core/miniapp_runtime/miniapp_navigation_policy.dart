import '../miniapp_installer/miniapp_manifest.dart';

/// Resulting action for a WebView navigation request inside a mini-app.
enum MiniAppNavDecision {
  /// Stay inside the mini-app WebView cleanly.
  allowInWebView,

  /// Custom scheme (`intent://`, `market://`, `instagram://`, `fb://`, etc.):
  /// block automatic app switching and keep the user on the current page.
  blockCustomScheme,

  /// External HTTPS link outside `allowedHosts`: prompt to open in NEXORA Browser.
  openInBrowserOrConfirm,

  /// Blocked offline or insecure (`http://`) request.
  blockDisallowed,
}

/// Action taken when the Android Back button / gesture is invoked in a mini-app.
enum MiniAppBackAction {
  /// First priority: close any open overlay (dialog, sheet, or fullscreen video).
  dismissOverlay,

  /// Second priority: navigate back within the WebView's own history stack.
  webViewGoBack,

  /// Third priority: minimize to Recents with live controller & snapshot intact.
  minimizeToRecents,
}

/// Pure-Dart policy engine enforcing mini-app navigation isolation, custom-scheme
/// blocking, bridge origin gating, and deterministic back-stack resolution.
class MiniAppNavigationPolicy {
  const MiniAppNavigationPolicy._();

  static const Set<String> _knownCustomAppSchemes = {
    'intent',
    'market',
    'instagram',
    'fb',
    'fb-messenger',
    'whatsapp',
    'tg',
    'twitter',
    'x',
    'tiktok',
    'tel',
    'sms',
    'smsto',
    'mailto',
    'geo',
  };

  /// Decides how a navigation attempt to [uri] should be handled for [manifest].
  static MiniAppNavDecision evaluateNavigation({
    required MiniAppManifest manifest,
    required Uri uri,
    String? localOrigin,
  }) {
    final scheme = uri.scheme.toLowerCase();

    if (scheme == 'about' || scheme == 'blob' || scheme == 'data') {
      return MiniAppNavDecision.allowInWebView;
    }

    // Never auto-launch external apps on custom schemes (intent://, instagram://, etc.).
    if (scheme != 'https' && scheme != 'http') {
      return MiniAppNavDecision.blockCustomScheme;
    }

    if (manifest.isWebApp) {
      // Webapps require HTTPS; plaintext http:// outside localhost is blocked.
      if (scheme != 'https') {
        return MiniAppNavDecision.blockDisallowed;
      }
      if (MiniAppManifest.isHostAllowed(uri.host, manifest.allowedHosts)) {
        return MiniAppNavDecision.allowInWebView;
      }
      return MiniAppNavDecision.openInBrowserOrConfirm;
    }

    // Static/web/native local mini-apps: strict origin check.
    if (localOrigin != null) {
      final portPart = uri.hasPort ? ':${uri.port}' : '';
      final reqOrigin = '$scheme://${uri.host}$portPart';
      if (reqOrigin == localOrigin) {
        return MiniAppNavDecision.allowInWebView;
      }
    }

    if (!manifest.network) {
      return MiniAppNavDecision.blockDisallowed;
    }

    if (scheme == 'https') {
      return MiniAppNavDecision.openInBrowserOrConfirm;
    }

    return MiniAppNavDecision.blockDisallowed;
  }

  /// Checks whether [rawUrl] uses a blocked custom scheme (`intent://`, etc.).
  static bool isCustomAppSchemeUri(Uri uri) {
    final s = uri.scheme.toLowerCase();
    return s.isNotEmpty &&
        (s != 'http' && s != 'https' && s != 'about' && s != 'blob' && s != 'data' ||
            _knownCustomAppSchemes.contains(s));
  }

  /// Determines whether `NexoraBridge` calls may execute from [currentPageUrl].
  ///
  /// For `"webapp"` mini-apps, bridge access is disabled by default unless
  /// `manifest.exposeBridge == true` AND the host matches `manifest.allowedHosts`.
  static bool isBridgeOriginAllowed({
    required MiniAppManifest manifest,
    required String? currentPageUrl,
    String? localOrigin,
  }) {
    if (currentPageUrl == null || currentPageUrl.isEmpty) return false;
    final uri = Uri.tryParse(currentPageUrl);
    if (uri == null) return false;

    if (manifest.isWebApp) {
      if (!manifest.exposeBridge) return false;
      if (uri.scheme.toLowerCase() != 'https') return false;
      return MiniAppManifest.isHostAllowed(uri.host, manifest.allowedHosts);
    }

    if (localOrigin == null || localOrigin.isEmpty) return false;
    final expected = Uri.tryParse(localOrigin);
    if (expected == null) return false;
    return uri.scheme == expected.scheme &&
        uri.host == expected.host &&
        uri.port == expected.port;
  }

  /// Enforces the 3-tier back navigation priority:
  /// (1) dismiss overlay -> (2) WebView goBack -> (3) minimize to Recents.
  static MiniAppBackAction resolveBackAction({
    required bool hasOpenOverlay,
    required bool canGoBack,
  }) {
    if (hasOpenOverlay) {
      return MiniAppBackAction.dismissOverlay;
    }
    if (canGoBack) {
      return MiniAppBackAction.webViewGoBack;
    }
    return MiniAppBackAction.minimizeToRecents;
  }
}
