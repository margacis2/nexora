import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../database/app_database.dart';
import '../logging/nexora_logger.dart';
import '../miniapp_installer/miniapp_manifest.dart';
import '../notifications/notification_service.dart';
import '../permissions/permission_manager.dart';
import 'miniapp_navigation_policy.dart';

/// Host callback that requests explicit user approval for [permission] when
/// not yet saved for the active mini-app.
typedef PermissionPromptCallback = Future<bool> Function(String permission);

/// Host callback invoked when a mini-app asks to navigate externally or close.
typedef NavigationActionCallback = Future<bool> Function(String? externalTarget);

/// Processes permission-gated `Nexora.*` JavaScript bridge calls coming from
/// `window.NexoraBridge`.
class MiniAppBridgeHandler {
  MiniAppBridgeHandler({
    required this.app,
    this.manifest,
    required this.declaredPermissions,
    required this.expectedOrigin,
    required this.sessionToken,
    required AppDatabase database,
    required PermissionManager permissionManager,
    required NotificationService notificationService,
    required this.onRequestPermission,
    required this.onThemeRequest,
    required this.onNavigateExternal,
    required this.onCloseMiniApp,
  })  : _db = database,
        _permissions = permissionManager,
        _notifications = notificationService;

  final InstalledMiniApp app;
  final MiniAppManifest? manifest;
  final List<String> declaredPermissions;
  final String expectedOrigin;
  final String sessionToken;
  final AppDatabase _db;
  final PermissionManager _permissions;
  final NotificationService _notifications;
  final PermissionPromptCallback onRequestPermission;
  final Map<String, String> Function() onThemeRequest;
  final NavigationActionCallback onNavigateExternal;
  final VoidCallback onCloseMiniApp;

  /// Handles a single JSON request sent via JavaScriptChannel, enforcing
  /// origin pinning, session capability token, and per-mini-app permissions.
  Future<String> handleMessage({
    required String rawMessage,
    required String? currentPageUrl,
  }) async {
    String requestId = '';
    try {
      final decoded = jsonDecode(rawMessage);
      if (decoded is! Map<String, dynamic>) {
        return _error(requestId, 'BAD_REQUEST', 'Bridge message must be JSON object');
      }
      requestId = (decoded['id'] as String?) ?? '';
      final token = decoded['token'] as String?;
      final method = decoded['method'] as String?;
      final params =
          (decoded['params'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

      // 1. Origin isolation & capability token gate: external pages never inherit bridge access.
      if (!_isOriginTrusted(currentPageUrl) || token != sessionToken) {
        NexoraLogger.warn(
          'MiniAppBridge',
          'Rejected untrusted bridge origin/token for ${app.id}',
        );
        return _error(
          requestId,
          'ORIGIN_DENIED',
          'Bridge access is restricted to the mini-app local origin.',
        );
      }

      if (method == null || method.isEmpty) {
        return _error(requestId, 'INVALID_METHOD', 'Missing bridge method');
      }

      switch (method) {
        case 'app.getInfo':
          final granted = await _permissions.getGrantedPermissions(app.id);
          return _ok(requestId, {
            'id': app.id,
            'name': app.name,
            'version': app.version,
            'developer': app.developer,
            'type': app.type,
            'hostVersion': MiniAppManifest.currentHostVersion,
            'offline': app.offlineCapable,
            'network': app.networkAllowed,
            'grantedPermissions': granted,
          });

        case 'theme.get':
          return _ok(requestId, onThemeRequest());

        case 'navigation.close':
          onCloseMiniApp();
          return _ok(requestId, true);

        case 'navigation.open':
          if (!await _ensurePermission(requestId, 'navigation')) {
            return _error(
              requestId,
              'PERMISSION_DENIED',
              'Permission "navigation" denied for ${app.name}.',
            );
          }
          if (!app.networkAllowed) {
            return _error(
              requestId,
              'NETWORK_DISABLED',
              'This offline mini-app is not permitted to open external URLs.',
            );
          }
          final target = (params['target'] as String?)?.trim() ?? '';
          final uri = Uri.tryParse(target);
          if (uri == null || uri.scheme.toLowerCase() != 'https') {
            return _error(
              requestId,
              'DISALLOWED_URL',
              'Only HTTPS targets can be opened externally.',
            );
          }
          final opened = await onNavigateExternal(target);
          return _ok(requestId, opened);

        case 'storage.get':
          if (!await _ensurePermission(requestId, 'storage')) {
            return _permissionError(requestId, 'storage');
          }
          final key = params['key'] as String? ?? '';
          if (key.isEmpty) {
            return _error(requestId, 'INVALID_ARGS', 'Missing storage key');
          }
          final value = await _db.getMiniAppValue(app.id, key);
          return _ok(requestId, value);

        case 'storage.set':
          if (!await _ensurePermission(requestId, 'storage')) {
            return _permissionError(requestId, 'storage');
          }
          final key = params['key'] as String? ?? '';
          final value = params['value'] as String? ?? '';
          if (key.isEmpty || value.length > 256 * 1024) {
            return _error(
              requestId,
              'INVALID_ARGS',
              'Invalid storage key or value exceeds 256 KB limit.',
            );
          }
          await _db.setMiniAppValue(app.id, key, value);
          return _ok(requestId, true);

        case 'storage.remove':
          if (!await _ensurePermission(requestId, 'storage')) {
            return _permissionError(requestId, 'storage');
          }
          final key = params['key'] as String? ?? '';
          await _db.removeMiniAppValue(app.id, key);
          return _ok(requestId, true);

        case 'storage.keys':
          if (!await _ensurePermission(requestId, 'storage')) {
            return _permissionError(requestId, 'storage');
          }
          final keys = await _db.listMiniAppKeys(app.id);
          return _ok(requestId, keys);

        case 'clipboard.read':
          if (!await _ensurePermission(requestId, 'clipboard.read')) {
            return _permissionError(requestId, 'clipboard.read');
          }
          final data = await Clipboard.getData(Clipboard.kTextPlain);
          return _ok(requestId, data?.text ?? '');

        case 'clipboard.write':
          if (!await _ensurePermission(requestId, 'clipboard.write')) {
            return _permissionError(requestId, 'clipboard.write');
          }
          final text = params['text'] as String? ?? '';
          await Clipboard.setData(ClipboardData(text: text));
          return _ok(requestId, true);

        case 'share.open':
          if (!await _ensurePermission(requestId, 'share')) {
            return _permissionError(requestId, 'share');
          }
          final text = (params['text'] as String?)?.trim() ?? '';
          final title = (params['title'] as String?)?.trim();
          if (text.isEmpty) {
            return _error(requestId, 'INVALID_ARGS', 'Nothing to share');
          }
          await SharePlus.instance.share(
            ShareParams(text: text, title: title),
          );
          return _ok(requestId, true);

        case 'files.pick':
          if (!await _ensurePermission(requestId, 'files.read')) {
            return _permissionError(requestId, 'files.read');
          }
          final rawExts = (params['allowedExtensions'] as List<dynamic>?)
              ?.whereType<String>()
              .toList();
          final picked = await FilePicker.pickFile(
            type: (rawExts != null && rawExts.isNotEmpty)
                ? FileType.custom
                : FileType.any,
            allowedExtensions: rawExts,
          );
          if (picked == null) {
            return _ok(requestId, null);
          }
          final fileSize = (await picked.length()) ?? 0;
          String? textPreview;
          final readPreview = (params['readTextPreview'] as bool?) ?? false;
          if (readPreview && fileSize <= 512 * 1024) {
            try {
              final bytes = await picked.readAsBytes();
              textPreview = utf8.decode(bytes);
            } catch (_) {}
          }
          return _ok(requestId, {
            'name': picked.name,
            'sizeBytes': fileSize,
            'extension': picked.extension,
            'textContent': ?textPreview,
          });

        case 'notifications.request':
          if (!await _ensurePermission(requestId, 'notifications')) {
            return _permissionError(requestId, 'notifications');
          }
          final title = (params['title'] as String?)?.trim() ?? app.name;
          final body = (params['body'] as String?)?.trim() ?? '';
          await _notifications.notify(
            moduleId: 'miniapp:${app.id}',
            title: '${app.name}: $title',
            body: body,
            route: '/miniapp/${Uri.encodeComponent(app.id)}',
          );
          return _ok(requestId, true);

        default:
          return _error(
            requestId,
            'UNKNOWN_METHOD',
            'Bridge method "$method" is not supported.',
          );
      }
    } catch (e) {
      NexoraLogger.error('MiniAppBridge', 'Bridge call failed for ${app.id}', e);
      return _error(requestId, 'INTERNAL_ERROR', 'Bridge call failed');
    }
  }

  bool _isOriginTrusted(String? currentPageUrl) {
    final parsedManifest = manifest;
    if (parsedManifest != null) {
      return MiniAppNavigationPolicy.isBridgeOriginAllowed(
        manifest: parsedManifest,
        currentPageUrl: currentPageUrl,
        localOrigin: expectedOrigin,
      );
    }
    if (app.type == MiniAppType.webapp.name) {
      // Fail closed for remote webapp origins unless parsed manifest explicitly opts in.
      return false;
    }
    if (currentPageUrl == null || currentPageUrl.isEmpty) return false;
    final parsed = Uri.tryParse(currentPageUrl);
    if (parsed == null) return false;
    final currentOrigin = '${parsed.scheme}://${parsed.host}:${parsed.port}';
    return currentOrigin == expectedOrigin;
  }

  Future<bool> _ensurePermission(String requestId, String permission) async {
    if (!declaredPermissions.contains(permission)) {
      return false;
    }
    final existing = await _permissions.getSavedDecision(app.id, permission);
    if (existing != null) return existing;
    final granted = await onRequestPermission(permission);
    await _permissions.setPermission(
      appId: app.id,
      permission: permission,
      granted: granted,
    );
    return granted;
  }

  String _permissionError(String requestId, String permission) => _error(
        requestId,
        'PERMISSION_DENIED',
        'Permission "$permission" is not granted for ${app.name}.',
      );

  String _ok(String id, Object? data) => jsonEncode({
        'id': id,
        'ok': true,
        'data': data,
      });

  String _error(String id, String code, String message) => jsonEncode({
        'id': id,
        'ok': false,
        'code': code,
        'error': message,
      });
}
