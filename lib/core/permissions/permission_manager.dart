import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../miniapp_installer/miniapp_manifest.dart';

/// Persists and enforces per-mini-app runtime permissions.
class PermissionManager {
  const PermissionManager(this._db);

  final AppDatabase _db;

  /// Returns `true` only if [permission] is both declared in [declaredPermissions]
  /// and explicitly granted by the user in SQLite.
  Future<bool> isPermissionGranted({
    required String appId,
    required String permission,
    required List<String> declaredPermissions,
  }) async {
    if (!MiniAppPermissionCatalog.allowedPermissions.contains(permission)) {
      return false;
    }
    if (!declaredPermissions.contains(permission)) {
      return false;
    }
    final row = await (_db.select(_db.miniAppPermissions)
          ..where((t) => t.appId.equals(appId) & t.permission.equals(permission)))
        .getSingleOrNull();
    return row?.granted ?? false;
  }

  /// Checks whether the user has already made an allow/deny decision for [permission].
  Future<bool?> getSavedDecision(String appId, String permission) async {
    final row = await (_db.select(_db.miniAppPermissions)
          ..where((t) => t.appId.equals(appId) & t.permission.equals(permission)))
        .getSingleOrNull();
    return row?.granted;
  }

  /// Records a grant or denial decision for [appId] and [permission].
  Future<void> setPermission({
    required String appId,
    required String permission,
    required bool granted,
  }) async {
    await _db.into(_db.miniAppPermissions).insertOnConflictUpdate(
      MiniAppPermissionsCompanion.insert(
        appId: appId,
        permission: permission,
        granted: Value(granted),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  /// Returns all stored permission grants for [appId].
  Future<Map<String, bool>> getPermissionsMap(String appId) async {
    final rows = await (_db.select(_db.miniAppPermissions)
          ..where((t) => t.appId.equals(appId)))
        .get();
    return {for (final r in rows) r.permission: r.granted};
  }

  /// Returns list of granted permission names for [appId].
  Future<List<String>> getGrantedPermissions(String appId) async {
    final map = await getPermissionsMap(appId);
    return map.entries.where((e) => e.value).map((e) => e.key).toList();
  }
}
