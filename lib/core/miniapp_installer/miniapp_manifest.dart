import 'dart:convert';

/// Central User-Agent constants shared across WebView mini-apps and browser.
class NexoraUserAgents {
  const NexoraUserAgents._();

  /// Current Chrome Android mobile User-Agent string kept in one constant.
  static const String mobileChromeAndroid =
      'Mozilla/5.0 (Linux; Android 15; Pixel 8) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/134.0.0.0 Mobile Safari/537.36';

  /// Android Tablet Chrome User-Agent fallback (omits `Mobile` token so sites
  /// that gate phone browsers to a landing page—such as web.whatsapp.com—serve
  /// the full web client while retaining Android Chrome engine parity).
  static const String tabletChromeAndroid =
      'Mozilla/5.0 (Linux; Android 15; Pixel Tablet) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/134.0.0.0 Safari/537.36';

  /// Desktop Linux x86_64 Chrome User-Agent fallback for desktop-only webapps
  /// (e.g. when the user explicitly requests Desktop Site).
  static const String desktopChromeLinux =
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/134.0.0.0 Safari/537.36';

  /// Sentinel passed to Android `NexoraWebViewPlugin.configureWebView` so it
  /// derives the mobile Chrome UA directly from `WebSettings.getDefaultUserAgent`
  /// (stripping `; wv` and `Version/x.y` only), ensuring 100% alignment with
  /// Chromium `Sec-CH-UA` Client Hints & `navigator.userAgentData`.
  static const String mobileChromeMatchedSentinel =
      '__NEXORA_MOBILE_CHROME_MATCHED__';

  /// Sentinel passed to Android `NexoraWebViewPlugin.configureWebView` so it
  /// strips `; wv`, `Version/x.y`, AND the `Mobile` token while preserving the
  /// host device's authentic Android Chrome version.
  static const String tabletChromeMatchedSentinel =
      '__NEXORA_TABLET_CHROME_MATCHED__';

  /// Sentinel passed to Android `NexoraWebViewPlugin.configureWebView` so it
  /// builds a Chromium-version-matched desktop UA (`X11; Linux x86_64`) without
  /// `; wv` or `Mobile` tokens.
  static const String desktopChromeMatchedSentinel =
      '__NEXORA_DESKTOP_CHROME_MATCHED__';

  static String buildTabletChromeUserAgent([String? systemDefaultUa]) {
    if (systemDefaultUa == null || systemDefaultUa.trim().isEmpty) {
      return tabletChromeAndroid;
    }
    final cleaned = buildMobileChromeUserAgent(systemDefaultUa)
        .replaceAll(RegExp(r'\bMobile\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
    return cleaned.isEmpty ? tabletChromeAndroid : cleaned;
  }

  static String buildDesktopChromeUserAgent([String? systemDefaultUa]) {
    final m = RegExp(r'Chrome/(\d+(?:\.\d+)*)', caseSensitive: false)
        .firstMatch(systemDefaultUa ?? '');
    if (m == null) return desktopChromeLinux;
    return 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/${m.group(1)} Safari/537.36';
  }

  /// Builds a clean Chrome mobile User-Agent string from [systemDefaultUa] by
  /// stripping `; wv` and `Version/x.y` tokens, falling back to
  /// [mobileChromeAndroid] when [systemDefaultUa] is null or blank.
  static String buildMobileChromeUserAgent([String? systemDefaultUa]) {
    if (systemDefaultUa == null || systemDefaultUa.trim().isEmpty) {
      return mobileChromeAndroid;
    }
    final cleaned = systemDefaultUa
        .replaceAll(RegExp(r';\s*wv\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\bwv\s*;', caseSensitive: false), '')
        .replaceAll(
          RegExp(r'Version/\d+(?:\.\d+)*\s*', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
    return cleaned.isEmpty ? mobileChromeAndroid : cleaned;
  }
}

/// Supported manifest v2 mini-app execution kinds.
enum MiniAppKind {
  package,
  webShell,
  native,
  external;

  String get serializedName => switch (this) {
        MiniAppKind.webShell => 'web-shell',
        _ => name,
      };

  static MiniAppKind parse(Object? raw, {required MiniAppType fallbackType}) {
    if (raw == null || (raw is String && raw.trim().isEmpty)) {
      return switch (fallbackType) {
        MiniAppType.webapp => MiniAppKind.webShell,
        MiniAppType.native => MiniAppKind.native,
        MiniAppType.external => MiniAppKind.external,
        _ => MiniAppKind.package,
      };
    }
    if (raw is! String) {
      throw const FormatException(
        'kind must be "package", "web-shell", "native", or "external"',
      );
    }
    return switch (raw.trim().toLowerCase()) {
      'package' => MiniAppKind.package,
      'web-shell' || 'webshell' => MiniAppKind.webShell,
      'native' => MiniAppKind.native,
      'external' => MiniAppKind.external,
      _ => throw FormatException(
          'Unsupported manifest kind "$raw": expected package, web-shell, native, or external',
        ),
    };
  }
}

/// Supported mini-app runtime categories.
enum MiniAppType {
  web,
  staticApp,
  native,
  webapp,
  game,
  external;

  /// Canonical manifest string name (`static` for [staticApp], `name` otherwise).
  String get serializedName => switch (this) {
        MiniAppType.staticApp => 'static',
        _ => name,
      };

  /// Whether this mini-app executes locally bundled HTML/CSS/JS assets.
  bool get isStaticLocal =>
      this == MiniAppType.web ||
      this == MiniAppType.staticApp ||
      this == MiniAppType.native ||
      this == MiniAppType.game;

  /// Whether this mini-app loads an origin-allowlisted remote HTTPS web app.
  bool get isWebApp => this == MiniAppType.webapp;

  /// Whether this mini-app is an HTML5/Canvas/WebGL game package.
  bool get isGame => this == MiniAppType.game;

  static MiniAppType parse(String value) {
    return switch (value.trim().toLowerCase()) {
      'web' => MiniAppType.web,
      'static' => MiniAppType.staticApp,
      'native' => MiniAppType.native,
      'webapp' => MiniAppType.webapp,
      'game' => MiniAppType.game,
      'external' => MiniAppType.external,
      _ => throw FormatException('Unsupported mini-app type: $value'),
    };
  }
}

/// Supported User-Agent modes for `"type": "webapp"` mini-apps.
enum MiniAppUserAgentMode {
  mobile,
  tablet,
  desktop,
  default_;

  String get serializedName => switch (this) {
        MiniAppUserAgentMode.default_ => 'default',
        MiniAppUserAgentMode.tablet => 'tablet',
        MiniAppUserAgentMode.desktop => 'desktop',
        MiniAppUserAgentMode.mobile => 'mobile',
      };

  static MiniAppUserAgentMode parse(Object? raw, {MiniAppType? type}) {
    if (raw == null) {
      return type == MiniAppType.webapp
          ? MiniAppUserAgentMode.mobile
          : MiniAppUserAgentMode.default_;
    }
    if (raw is! String) {
      throw const FormatException(
        'userAgent must be "mobile", "tablet", "desktop", or "default"',
      );
    }
    return switch (raw.trim().toLowerCase()) {
      'mobile' => MiniAppUserAgentMode.mobile,
      'tablet' => MiniAppUserAgentMode.tablet,
      'desktop' => MiniAppUserAgentMode.desktop,
      'default' => MiniAppUserAgentMode.default_,
      _ => throw FormatException(
          'Unsupported userAgent "$raw": expected "mobile", "tablet", "desktop", or "default"',
        ),
    };
  }
}

/// Strict semantic version parser (`MAJOR.MINOR.PATCH`).
class SemVer implements Comparable<SemVer> {
  const SemVer(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  static final RegExp _pattern = RegExp(r'^(\d+)\.(\d+)\.(\d+)$');

  static SemVer parse(String raw) {
    final trimmed = raw.trim().split('+').first.split('-').first;
    final match = _pattern.firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid semantic version: "$raw"');
    }
    return SemVer(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  @override
  int compareTo(SemVer other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  /// Compares numeric or dot-separated version strings such as `cssVersion` (`"5"` vs `"4"`).
  /// Returns `> 0` when [a] is newer than [b], `0` if equal/unparseable, `< 0` if older.
  static int compareTagVersions(String? a, String? b) {
    final sa = (a ?? '').trim();
    final sb = (b ?? '').trim();
    if (sa.isEmpty && sb.isEmpty) return 0;
    if (sa.isEmpty) return -1;
    if (sb.isEmpty) return 1;
    final pa = sa.split('.');
    final pb = sb.split('.');
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? int.tryParse(pa[i]) : 0;
      final vb = i < pb.length ? int.tryParse(pb[i]) : 0;
      if (va == null || vb == null) {
        return sa.compareTo(sb);
      }
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  bool operator >=(SemVer other) => compareTo(other) >= 0;
  bool operator <(SemVer other) => compareTo(other) < 0;

  @override
  String toString() => '$major.$minor.$patch';
}

/// Allowlisted bridge & runtime permissions a mini-app may declare in `manifest.json`.
class MiniAppPermissionCatalog {
  const MiniAppPermissionCatalog._();

  static const Set<String> v2Permissions = {
    'internet',
    'camera',
    'microphone',
    'location',
    'files.pick',
    'files.save',
    'clipboard',
    'notifications',
    'share',
  };

  /// Reserved capability IDs rejected unconditionally in v0.1.1.
  static const Set<String> reservedPermissions = {
    'payments',
  };

  static const Set<String> allowedPermissions = {
    ...v2Permissions,
    'storage',
    'files.read',
    'clipboard.read',
    'clipboard.write',
    'navigation',
    'downloads',
    'media picker',
    'media_picker',
  };

  /// Risk level for consent UI badges (`low`, `medium`, `high`).
  static String riskLevelFor(String permission) {
    return switch (permission) {
      'camera' || 'microphone' || 'location' => 'high',
      'files.pick' ||
      'files.save' ||
      'files.read' ||
      'downloads' ||
      'media picker' ||
      'media_picker' ||
      'clipboard' ||
      'clipboard.read' ||
      'clipboard.write' ||
      'notifications' =>
        'medium',
      _ => 'low',
    };
  }

  static String labelFor(String permission) {
    return switch (permission) {
      'internet' => 'Internet Access',
      'files.pick' => 'Pick Photos, Videos & Files',
      'files.save' => 'Save Downloads & Files',
      'clipboard' => 'Clipboard Access',
      'storage' => 'Isolated Mini-App Storage',
      'files.read' => 'Pick Local File (User Prompt)',
      'share' => 'System Share Sheet',
      'clipboard.read' => 'Read Clipboard',
      'clipboard.write' => 'Copy to Clipboard',
      'notifications' => 'Post Local Notifications',
      'navigation' => 'Open Verified External Links',
      'camera' => 'Camera Access (Explicit Permission)',
      'microphone' => 'Microphone Access (Explicit Permission)',
      'location' => 'Device Location (Explicit Permission)',
      'downloads' => 'Save Downloads to Device',
      'media picker' || 'media_picker' => 'Media Picker (Photos & Videos)',
      _ => permission,
    };
  }

  static String descriptionFor(String permission) {
    return switch (permission) {
      'internet' => 'Connect to HTTPS endpoints permitted for this mini-app.',
      'files.pick' => 'Choose photos, videos, or documents via the Android picker.',
      'files.save' => 'Save files downloaded by this mini-app to device storage.',
      'clipboard' => 'Read or copy clipboard text when triggered by you.',
      'storage' =>
        'Save key-value settings inside a private namespace unreachable by other mini-apps.',
      'files.read' =>
        'Request a file chosen explicitly by you through the Android file picker.',
      'share' => 'Open the Android share dialog with text supplied by this mini-app.',
      'clipboard.read' => 'Read current clipboard text when you trigger a paste action.',
      'clipboard.write' => 'Place text onto the system clipboard.',
      'notifications' => 'Display alerts in NEXORA Notification Center.',
      'navigation' => 'Launch external HTTPS links outside the mini-app sandbox.',
      'camera' => 'Request WebView camera hardware access when permitted.',
      'microphone' => 'Request WebView microphone access when permitted.',
      'location' => 'Request coarse or fine location inside this mini-app.',
      'downloads' => 'Download files initiated by this mini-app into local storage.',
      'media picker' || 'media_picker' =>
        'Pick photos or videos via the Android media chooser.',
      _ => 'Requested native bridge capability.',
    };
  }
}

/// Parsed and strictly validated `manifest.json` from a `.nexora` package.
class MiniAppManifest {
  const MiniAppManifest({
    required this.id,
    required this.name,
    required this.version,
    required this.developer,
    required this.description,
    required this.type,
    required this.entry,
    required this.minimumHostVersion,
    required this.permissions,
    required this.network,
    required this.offline,
    required this.license,
    this.startUrl,
    this.allowedHosts = const [],
    this.userAgent = MiniAppUserAgentMode.default_,
    this.injectCssFiles = const [],
    this.injectJsFiles = const [],
    String? injectCss,
    String? injectJs,
    this.cssVersion,
    this.exposeBridge = false,
    this.icon,
    this.externalPackage,
    this.signature,
    this.category,
    this.themeColor,
    this.storageLimitMb,
    this.schemaVersion = 1,
    this.kind,
    this.externalLinks = 'customTab',
    this.homepage,
    this.keepWarm = false,
  })  : _legacyInjectCss = injectCss,
        _legacyInjectJs = injectJs;

  final String? _legacyInjectCss;
  final String? _legacyInjectJs;
  final List<String> injectCssFiles;
  final List<String> injectJsFiles;

  String? get injectCss =>
      _legacyInjectCss ?? (injectCssFiles.isNotEmpty ? injectCssFiles.first : null);
  String? get injectJs =>
      _legacyInjectJs ?? (injectJsFiles.isNotEmpty ? injectJsFiles.first : null);

  static const String currentHostVersion = '0.1.1';
  static const int maxInjectAssetBytes = 256 * 1024;
  static final RegExp _idPattern =
      RegExp(r'^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$');
  static final RegExp _hostLabelPattern =
      RegExp(r'^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$');
  static final RegExp _ipv4Pattern = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');
  static const Set<String> _blockedShorteners = {
    'bit.ly',
    'tinyurl.com',
    't.co',
    'goo.gl',
    'ow.ly',
    'is.gd',
    'rb.gy',
    'shorturl.at',
    'cutt.ly',
    'buff.ly',
    'tiny.cc',
  };

  /// Validates that [host] is not an IP address, `localhost`, or known URL shortener.
  static void validateWebShellHostSafety(String host) {
    final normalized = host.trim().toLowerCase().replaceFirst(RegExp(r'^\*\.'), '');
    if (normalized.isEmpty ||
        normalized == 'localhost' ||
        normalized.endsWith('.localhost') ||
        normalized.endsWith('.local') ||
        _ipv4Pattern.hasMatch(normalized) ||
        normalized.contains(':')) {
      throw FormatException(
        'Disallowed web-shell host "$host": IP addresses and localhost are forbidden.',
      );
    }
    if (_blockedShorteners.contains(normalized)) {
      throw FormatException(
        'Disallowed web-shell host "$host": URL shorteners are forbidden.',
      );
    }
  }

  final String id;
  final String name;
  final String version;
  final String developer;
  final String description;
  final MiniAppType type;
  final String entry;
  final String minimumHostVersion;
  final List<String> permissions;
  final bool network;
  final bool offline;
  final String license;
  final String? startUrl;
  final List<String> allowedHosts;
  final MiniAppUserAgentMode userAgent;
  final String? cssVersion;
  final bool exposeBridge;
  final String? icon;
  final String? externalPackage;
  final String? signature;
  final String? category;
  final String? themeColor;
  final int? storageLimitMb;
  final int schemaVersion;
  final MiniAppKind? kind;
  final String externalLinks;
  final String? homepage;
  final bool keepWarm;

  MiniAppKind get resolvedKind =>
      kind ?? MiniAppKind.parse(null, fallbackType: type);

  bool get isWebShell => resolvedKind == MiniAppKind.webShell;
  bool get isWebApp => type.isWebApp || isWebShell;
  bool get isStaticLocal => type.isStaticLocal && !isWebShell;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'version': version,
        'developer': developer,
        'description': description,
        'type': type.serializedName,
        'entry': entry,
        'minimumHostVersion': minimumHostVersion,
        'permissions': permissions,
        'network': network,
        'offline': offline,
        'license': license,
        if (startUrl != null) 'startUrl': startUrl,
        if (allowedHosts.isNotEmpty) 'allowedHosts': allowedHosts,
        'userAgent': userAgent.serializedName,
        if (injectCssFiles.isNotEmpty)
          'injectCss': injectCssFiles.length == 1
              ? injectCssFiles.first
              : injectCssFiles
        else if (injectCss != null)
          'injectCss': injectCss,
        if (injectJsFiles.isNotEmpty)
          'injectJs':
              injectJsFiles.length == 1 ? injectJsFiles.first : injectJsFiles
        else if (injectJs != null)
          'injectJs': injectJs,
        if (cssVersion != null) 'cssVersion': cssVersion,
        'exposeBridge': exposeBridge,
        if (icon != null) 'icon': icon,
        if (externalPackage != null) 'externalPackage': externalPackage,
        if (signature != null) 'signature': signature,
        if (category != null) 'category': category,
        if (themeColor != null) 'themeColor': themeColor,
        if (storageLimitMb != null) 'storageLimitMb': storageLimitMb,
        if (schemaVersion > 1) 'schemaVersion': schemaVersion,
        if (kind != null) 'kind': kind!.serializedName,
        if (externalLinks != 'customTab') 'externalLinks': externalLinks,
        if (homepage != null) 'homepage': homepage,
        if (keepWarm) 'memory': {'keepWarm': keepWarm},
      };

  /// Validates a single `allowedHosts` entry (exact host or single-level
  /// subdomain wildcard `*.example.com`). Rejects `"*"`, `"*.*"`, and TLD-only wildcards.
  static String validateAllowedHostPattern(String rawPattern) {
    final pattern = rawPattern.trim().toLowerCase();
    if (pattern.isEmpty) {
      throw const FormatException('allowedHosts must not contain empty entries');
    }
    if (pattern == '*' || pattern == '*.*') {
      throw FormatException('Wildcard "$pattern" is forbidden in allowedHosts');
    }
    if (pattern.contains('://') ||
        pattern.contains('/') ||
        pattern.contains(':') ||
        pattern.contains(RegExp(r'\s'))) {
      throw FormatException(
        'allowedHosts pattern must be a hostname or "*.domain.tld": "$pattern"',
      );
    }

    final isWildcard = pattern.startsWith('*.');
    if (pattern.contains('*') && !isWildcard) {
      throw FormatException(
        'Wildcards are only allowed as a leading "*." prefix: "$pattern"',
      );
    }

    final baseHost = isWildcard ? pattern.substring(2) : pattern;
    if (baseHost.contains('*')) {
      throw FormatException('Multiple wildcards disallowed in "$pattern"');
    }
    final labels = baseHost.split('.');
    if (labels.length < 2) {
      throw FormatException(
        'Host pattern must specify at least a domain and TLD: "$pattern"',
      );
    }
    for (final label in labels) {
      if (!_hostLabelPattern.hasMatch(label)) {
        throw FormatException('Invalid hostname label "$label" in "$pattern"');
      }
    }
    return pattern;
  }

  /// Checks whether [host] matches one of the validated [allowedHosts] patterns.
  static bool isHostAllowed(String host, List<String> allowedHosts) {
    final normalized = host.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    for (final patternRaw in allowedHosts) {
      final pattern = patternRaw.trim().toLowerCase();
      if (pattern.startsWith('*.')) {
        final suffix = pattern.substring(2);
        if (normalized == suffix || normalized.endsWith('.$suffix')) {
          return true;
        }
      } else if (normalized == pattern) {
        return true;
      }
    }
    return false;
  }

  /// Parses and validates a JSON string against NEXORA's manifest schema.
  static MiniAppManifest parseJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('manifest.json must be a JSON object');
    }

    final id = _requireString(decoded, 'id');
    if (!_idPattern.hasMatch(id) || id.length > 100) {
      throw FormatException('Invalid reverse-DNS mini-app id: "$id"');
    }

    final name = _requireString(decoded, 'name');
    if (name.length > 80) {
      throw const FormatException('Mini-app name exceeds 80 characters');
    }

    final version = _requireString(decoded, 'version');
    SemVer.parse(version);

    final rawSchema = decoded['schemaVersion'];
    final schemaVersion = rawSchema is int && rawSchema >= 1 ? rawSchema : 1;
    final rawType = (decoded['type'] as String?)?.trim();
    final rawKind = decoded['kind'];
    final parsedType = (rawType != null && rawType.isNotEmpty)
        ? MiniAppType.parse(rawType)
        : (rawKind?.toString().trim().toLowerCase() == 'web-shell'
            ? MiniAppType.webapp
            : (rawKind?.toString().trim().toLowerCase() == 'external'
                ? MiniAppType.external
                : (rawKind?.toString().trim().toLowerCase() == 'native'
                    ? MiniAppType.native
                    : MiniAppType.web)));
    final type = parsedType;
    final explicitKind =
        rawKind != null ? MiniAppKind.parse(rawKind, fallbackType: type) : null;
    final isStrictV2 =
        schemaVersion >= 2 || explicitKind == MiniAppKind.webShell;
    final developer = ((decoded['developer'] as String?)?.trim().isNotEmpty == true)
        ? (decoded['developer'] as String).trim()
        : ((decoded['author'] as String?)?.trim().isNotEmpty == true
            ? (decoded['author'] as String).trim()
            : 'Community Developer');
    final description = ((decoded['description'] as String?)?.trim()) ?? '';
    final minHostRaw =
        (decoded['minimumHostVersion'] as String?)?.trim() ?? '0.1.0';
    final minHost = SemVer.parse(minHostRaw);
    final hostVer = SemVer.parse(currentHostVersion);
    if (hostVer < minHost) {
      throw FormatException(
        'Mini-app requires NEXORA host $minHostRaw (current: $currentHostVersion)',
      );
    }

    String? startUrl;
    var allowedHosts = <String>[];
    String entry;

    if (type == MiniAppType.webapp) {
      final rawStart = _requireString(decoded, 'startUrl');
      final uri = Uri.tryParse(rawStart);
      if (uri == null ||
          uri.scheme.toLowerCase() != 'https' ||
          uri.host.isEmpty) {
        throw FormatException(
          'Webapp startUrl must use HTTPS with a valid host: "$rawStart"',
        );
      }
      startUrl = rawStart;

      final rawHosts = decoded['allowedHosts'];
      if (rawHosts is! List || rawHosts.isEmpty) {
        throw const FormatException(
          'Webapp manifest must specify a non-empty allowedHosts list',
        );
      }
      allowedHosts = rawHosts.map((e) {
        if (e is! String) {
          throw const FormatException('allowedHosts entries must be strings');
        }
        return validateAllowedHostPattern(e);
      }).toList(growable: false);

      if (isStrictV2) {
        validateWebShellHostSafety(uri.host);
        for (final h in allowedHosts) {
          validateWebShellHostSafety(h);
        }
      }
      if (!isHostAllowed(uri.host, allowedHosts)) {
        throw FormatException(
          'Webapp startUrl host "${uri.host}" must be included in allowedHosts',
        );
      }

      final rawEntry = (decoded['entry'] as String?)?.trim();
      if (rawEntry != null && rawEntry.isNotEmpty) {
        final entryUri = Uri.tryParse(rawEntry);
        if (entryUri == null ||
            entryUri.scheme.toLowerCase() != 'https' ||
            entryUri.host.isEmpty) {
          throw FormatException(
            'Webapp entry URL (if provided) must use HTTPS: "$rawEntry"',
          );
        }
        entry = rawEntry;
      } else {
        entry = rawStart;
      }
    } else if (type == MiniAppType.external) {
      entry = _requireString(decoded, 'entry');
      final parsedUri = Uri.tryParse(entry);
      if (parsedUri == null ||
          !{'https', 'http', 'geo', 'tel', 'mailto'}
              .contains(parsedUri.scheme.toLowerCase())) {
        throw FormatException('Invalid external entry URI: "$entry"');
      }
    } else {
      entry = _requireString(decoded, 'entry');
      _validateRelativeEntryPath(entry);
    }

    final rawPerms = decoded['permissions'];
    if (rawPerms != null && rawPerms is! List) {
      throw const FormatException('permissions must be a list of strings');
    }
    final permissions = <String>[];
    for (final item in (rawPerms as List<dynamic>? ?? const [])) {
      if (item is! String) {
        throw FormatException('Disallowed or invalid permission: "$item"');
      }
      final trimmed = item.trim();
      if (MiniAppPermissionCatalog.reservedPermissions.contains(trimmed)) {
        throw FormatException(
          'Permission "$trimmed" is reserved and rejected in v0.1.1.',
        );
      }
      final validSet = isStrictV2
          ? MiniAppPermissionCatalog.v2Permissions
          : MiniAppPermissionCatalog.allowedPermissions;
      if (!validSet.contains(trimmed)) {
        throw FormatException('Disallowed or invalid permission: "$item"');
      }
      if (!permissions.contains(trimmed)) {
        permissions.add(trimmed);
      }
    }

    final userAgent = MiniAppUserAgentMode.parse(
      decoded['userAgent'],
      type: type,
    );

    final injectCssList = _parseAssetPathList(decoded['injectCss'], 'injectCss');
    for (final path in injectCssList) {
      _validateRelativeEntryPath(path);
    }
    final injectJsList = _parseAssetPathList(decoded['injectJs'], 'injectJs');
    for (final path in injectJsList) {
      _validateRelativeEntryPath(path);
    }
    final rawCssVer = decoded['cssVersion'];
    final cssVersion = rawCssVer?.toString().trim();

    if (type == MiniAppType.webapp && decoded['bridge'] == true) {
      throw const FormatException(
        'Webapp manifest must not set "bridge": true for remote origins without explicit consent',
      );
    }
    final exposeBridge = decoded['exposeBridge'] is bool
        ? decoded['exposeBridge'] as bool
        : false;

    final network = type == MiniAppType.webapp
        ? (decoded['network'] is bool ? decoded['network'] as bool : true)
        : (decoded['network'] is bool ? decoded['network'] as bool : false);
    final offline = type == MiniAppType.webapp
        ? (decoded['offline'] is bool ? decoded['offline'] as bool : false)
        : (decoded['offline'] is bool ? decoded['offline'] as bool : true);

    final license = (decoded['license'] as String?)?.trim();
    if (license == null || license.isEmpty) {
      throw const FormatException('manifest.json must specify a non-empty license');
    }

    final icon = (decoded['icon'] as String?)?.trim();
    if (icon != null && icon.isNotEmpty) {
      _validateRelativeEntryPath(icon);
    }

    final category = (decoded['category'] as String?)?.trim();
    final themeColor = (decoded['themeColor'] as String?)?.trim() ??
        ((decoded['theme'] is Map)
            ? ((decoded['theme'] as Map)['accent'] as String?)?.trim()
            : null);
    final externalLinks =
        (decoded['externalLinks'] as String?)?.trim().isNotEmpty == true
            ? (decoded['externalLinks'] as String).trim()
            : 'customTab';
    final homepage = (decoded['homepage'] as String?)?.trim();
    final keepWarm = (decoded['memory'] is Map)
        ? ((decoded['memory'] as Map)['keepWarm'] == true)
        : (decoded['keepWarm'] == true);
    final rawStorageLimit = decoded['storageLimitMb'];
    final storageLimitMb = rawStorageLimit is int && rawStorageLimit > 0
        ? rawStorageLimit
        : null;

    return MiniAppManifest(
      id: id,
      name: name,
      version: version,
      developer: developer,
      description: description,
      type: type,
      entry: entry,
      minimumHostVersion: minHostRaw,
      permissions: List.unmodifiable(permissions),
      network: network,
      offline: offline,
      license: license,
      startUrl: startUrl,
      allowedHosts: List.unmodifiable(allowedHosts),
      userAgent: userAgent,
      injectCssFiles: List.unmodifiable(injectCssList),
      injectJsFiles: List.unmodifiable(injectJsList),
      cssVersion:
          (cssVersion == null || cssVersion.isEmpty) ? null : cssVersion,
      exposeBridge: exposeBridge,
      icon: (icon == null || icon.isEmpty) ? null : icon,
      externalPackage: (decoded['externalPackage'] as String?)?.trim(),
      signature: (decoded['signature'] as String?)?.trim(),
      category: (category == null || category.isEmpty) ? null : category,
      themeColor: (themeColor == null || themeColor.isEmpty) ? null : themeColor,
      storageLimitMb: storageLimitMb,
      schemaVersion: schemaVersion,
      kind: explicitKind,
      externalLinks: externalLinks,
      homepage: (homepage == null || homepage.isEmpty) ? null : homepage,
      keepWarm: keepWarm,
    );
  }

  static List<String> _parseAssetPathList(Object? raw, String field) {
    if (raw == null) return const [];
    if (raw is String) {
      final t = raw.trim();
      return t.isEmpty ? const [] : [t];
    }
    if (raw is List) {
      return raw
          .map((e) {
            if (e is! String) {
              throw FormatException('$field entries must be strings');
            }
            return e.trim();
          })
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
    }
    throw FormatException('$field must be a string or list of strings');
  }

  static String _requireString(Map<String, dynamic> map, String key) {
    final val = map[key];
    if (val is! String || val.trim().isEmpty) {
      throw FormatException('Missing required manifest field "$key"');
    }
    return val.trim();
  }

  static void _validateRelativeEntryPath(String relPath) {
    if (relPath.startsWith('/') ||
        relPath.startsWith('\\') ||
        relPath.contains('..') ||
        relPath.contains(':') ||
        relPath.contains('\x00')) {
      throw FormatException('Unsafe relative path in manifest: "$relPath"');
    }
  }
}
