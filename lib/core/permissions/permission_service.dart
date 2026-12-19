import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../miniapp_installer/miniapp_manifest.dart';

/// Tri-state permission grant stored in Drift `mini_app_permission_grants`.
enum PermissionGrantState {
  ask,
  allow,
  deny;

  static PermissionGrantState parse(String? raw) {
    return switch ((raw ?? '').trim().toLowerCase()) {
      'allow' => PermissionGrantState.allow,
      'deny' => PermissionGrantState.deny,
      _ => PermissionGrantState.ask,
    };
  }
}

/// Manages v2 manifest permission grants (`ask | allow | deny`), usage
/// timestamps, and Android runtime permission mappings.
class PermissionService {
  const PermissionService(this._db);

  final AppDatabase _db;

  /// Maps a manifest v2 permission ID to the Android runtime permission(s)
  /// required before granting access to native hardware/services.
  static List<String> androidRuntimePermissionsFor(String permission) {
    return switch (permission) {
      'camera' => const ['android.permission.CAMERA'],
      'microphone' => const ['android.permission.RECORD_AUDIO'],
      'location' => const [
          'android.permission.ACCESS_FINE_LOCATION',
          'android.permission.ACCESS_COARSE_LOCATION',
        ],
      'notifications' => const ['android.permission.POST_NOTIFICATIONS'],
      _ => const [],
    };
  }

  /// Reads the saved [PermissionGrantState] for [appId] and [permission].
  /// Returns [PermissionGrantState.ask] if no explicit decision exists yet.
  Future<PermissionGrantState> getGrantState(
    String appId,
    String permission,
  ) async {
    final row = await (_db.select(_db.miniAppPermissionGrants)
          ..where(
            (t) => t.appId.equals(appId) & t.permission.equals(permission),
          ))
        .getSingleOrNull();
    return PermissionGrantState.parse(row?.state);
  }

  /// Persists an explicit [state] decision for [appId] and [permission].
  /// Rejects reserved IDs such as `payments`.
  Future<void> setGrantState({
    required String appId,
    required String permission,
    required PermissionGrantState state,
  }) async {
    if (MiniAppPermissionCatalog.reservedPermissions.contains(permission)) {
      throw ArgumentError.value(
        permission,
        'permission',
        'Reserved permission cannot be granted in v0.1.1.',
      );
    }
    final now = DateTime.now().toUtc();
    await _db.into(_db.miniAppPermissionGrants).insertOnConflictUpdate(
          MiniAppPermissionGrantsCompanion.insert(
            appId: appId,
            permission: permission,
            state: Value(state.name),
            updatedAt: now,
          ),
        );
  }

  /// Updates `lastUsedAt` when a granted capability is actually invoked.
  Future<void> recordUsage(String appId, String permission) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.miniAppPermissionGrants)
          ..where(
            (t) => t.appId.equals(appId) & t.permission.equals(permission),
          ))
        .write(MiniAppPermissionGrantsCompanion(lastUsedAt: Value(now)));
  }

  /// Returns all grants stored for [appId].
  Future<Map<String, PermissionGrantState>> getGrantsForApp(String appId) async {
    final rows = await (_db.select(_db.miniAppPermissionGrants)
          ..where((t) => t.appId.equals(appId)))
        .get();
    return {
      for (final r in rows) r.permission: PermissionGrantState.parse(r.state),
    };
  }

  /// Returns raw serialized grants map (`permission -> 'ask'|'allow'|'deny'`)
  /// suitable for passing to the native Kotlin `WebShellActivity`.
  Future<Map<String, String>> getSerializedGrantsForApp(
    String appId,
    List<String> declaredPermissions,
  ) async {
    final stored = await getGrantsForApp(appId);
    return {
      for (final p in declaredPermissions)
        p: (stored[p] ?? PermissionGrantState.ask).name,
    };
  }

  /// Resets all stored permission grants for [appId] back to default (`ask`).
  Future<void> resetGrantsForApp(String appId) async {
    await (_db.delete(_db.miniAppPermissionGrants)
          ..where((t) => t.appId.equals(appId)))
        .go();
  }
}
