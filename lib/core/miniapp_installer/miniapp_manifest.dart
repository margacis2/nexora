import 'dart:convert';

/// Supported mini-app runtime categories.
enum MiniAppType {
  web,
  native,
  external;

  static MiniAppType parse(String value) {
    return switch (value.trim().toLowerCase()) {
      'web' => MiniAppType.web,
      'native' => MiniAppType.native,
      'external' => MiniAppType.external,
      _ => throw FormatException('Unsupported mini-app type: $value'),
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

  bool operator >=(SemVer other) => compareTo(other) >= 0;
  bool operator <(SemVer other) => compareTo(other) < 0;

  @override
  String toString() => '$major.$minor.$patch';
}

/// Allowlisted bridge permissions that mini-apps may declare in `manifest.json`.
class MiniAppPermissionCatalog {
  const MiniAppPermissionCatalog._();

  static const Set<String> allowedPermissions = {
    'storage',
    'files.read',
    'share',
    'clipboard.read',
    'clipboard.write',
    'notifications',
    'navigation',
    'camera',
  };

  static String labelFor(String permission) {
    return switch (permission) {
      'storage' => 'Isolated Mini-App Storage',
      'files.read' => 'Pick Local File (User Prompt)',
      'share' => 'System Share Sheet',
      'clipboard.read' => 'Read Clipboard',
      'clipboard.write' => 'Copy to Clipboard',
      'notifications' => 'Post Local Notifications',
      'navigation' => 'Open Verified External Links',
      'camera' => 'Camera Access (Explicit Permission)',
      _ => permission,
    };
  }

  static String descriptionFor(String permission) {
    return switch (permission) {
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
    this.icon,
    this.externalPackage,
    this.signature,
  });

  static const String currentHostVersion = '0.1.0';
  static final RegExp _idPattern =
      RegExp(r'^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$');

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
  final String? icon;
  final String? externalPackage;
  final String? signature;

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

    final developer = _requireString(decoded, 'developer');
    final description = _requireString(decoded, 'description');
    final type = MiniAppType.parse(_requireString(decoded, 'type'));
    final entry = _requireString(decoded, 'entry');
    final minHostRaw =
        (decoded['minimumHostVersion'] as String?)?.trim() ?? '0.1.0';
    final minHost = SemVer.parse(minHostRaw);
    final hostVer = SemVer.parse(currentHostVersion);
    if (hostVer < minHost) {
      throw FormatException(
        'Mini-app requires NEXORA host $minHostRaw (current: $currentHostVersion)',
      );
    }

    if (type != MiniAppType.external) {
      _validateRelativeEntryPath(entry);
    } else {
      final parsedUri = Uri.tryParse(entry);
      if (parsedUri == null ||
          !{'https', 'http', 'geo', 'tel', 'mailto'}
              .contains(parsedUri.scheme.toLowerCase())) {
        throw FormatException('Invalid external entry URI: "$entry"');
      }
    }

    final rawPerms = decoded['permissions'];
    if (rawPerms != null && rawPerms is! List) {
      throw const FormatException('permissions must be a list of strings');
    }
    final permissions = <String>[];
    for (final item in (rawPerms as List<dynamic>? ?? const [])) {
      if (item is! String ||
          !MiniAppPermissionCatalog.allowedPermissions.contains(item)) {
        throw FormatException('Disallowed or invalid permission: "$item"');
      }
      if (!permissions.contains(item)) {
        permissions.add(item);
      }
    }

    final network = decoded['network'] is bool ? decoded['network'] as bool : false;
    final offline = decoded['offline'] is bool ? decoded['offline'] as bool : true;
    final license = (decoded['license'] as String?)?.trim();
    if (license == null || license.isEmpty) {
      throw const FormatException('manifest.json must specify a non-empty license');
    }

    final icon = (decoded['icon'] as String?)?.trim();
    if (icon != null && icon.isNotEmpty) {
      _validateRelativeEntryPath(icon);
    }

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
      icon: (icon == null || icon.isEmpty) ? null : icon,
      externalPackage: (decoded['externalPackage'] as String?)?.trim(),
      signature: (decoded['signature'] as String?)?.trim(),
    );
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
