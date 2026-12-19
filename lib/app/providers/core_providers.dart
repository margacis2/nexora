import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/design/nexora_tokens_extension.dart';
import '../../core/feature_flags.dart';
import '../../core/miniapp_installer/miniapp_installer_service.dart';
import '../../core/miniapp_registry/miniapp_registry_service.dart';
import '../../core/miniapp_runtime/miniapp_session_manager.dart';
import '../../core/modules/module_registry.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/permissions/permission_manager.dart';
import '../../core/permissions/permission_service.dart';
import '../../core/recents/app_recents_service.dart';
import '../../core/search/universal_search_service.dart';
import '../../core/security/security_service.dart';
import '../../core/updates/github_update_service.dart';
import '../../core/storage/storage_permission_service.dart';
import '../../platform/android/android_platform_bridge.dart';

/// Singleton Drift database instance provider (override in tests with in-memory DB).
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final androidPlatformBridgeProvider = Provider<AndroidPlatformBridge>((ref) {
  return const AndroidPlatformBridge();
});

final storagePermissionServiceProvider = Provider<StoragePermissionService>((ref) {
  return const StoragePermissionService();
});

final securityServiceProvider = Provider<SecurityService>((ref) {
  return SecurityService(
    platformBridge: ref.watch(androidPlatformBridgeProvider),
  );
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(database: ref.watch(appDatabaseProvider));
});

final universalSearchServiceProvider = Provider<UniversalSearchService>((ref) {
  return UniversalSearchService(ref.watch(appDatabaseProvider));
});

final permissionManagerProvider = Provider<PermissionManager>((ref) {
  return PermissionManager(ref.watch(appDatabaseProvider));
});

final permissionServiceProvider = Provider<PermissionService>((ref) {
  return PermissionService(ref.watch(appDatabaseProvider));
});

final miniAppInstallerProvider = Provider<MiniAppInstallerService>((ref) {
  return MiniAppInstallerService(
    database: ref.watch(appDatabaseProvider),
    securityService: ref.watch(securityServiceProvider),
    storageRootProvider: getApplicationSupportDirectory,
  );
});

final miniAppRegistryProvider = Provider<MiniAppRegistryService>((ref) {
  return MiniAppRegistryService(database: ref.watch(appDatabaseProvider));
});

final githubUpdateServiceProvider = Provider<GitHubUpdateService>((ref) {
  return GitHubUpdateService(
    database: ref.watch(appDatabaseProvider),
    registryService: ref.watch(miniAppRegistryProvider),
  );
});

final miniAppSessionManagerProvider = Provider<MiniAppSessionManager>((ref) {
  final mgr = MiniAppSessionManager(
    database: ref.watch(appDatabaseProvider),
    snapshotRootProvider: getTemporaryDirectory,
  );
  ref.watch(androidPlatformBridgeProvider).setTrimMemoryListener((level) {
    mgr.handleTrimMemory(level);
  });
  ref.onDispose(mgr.dispose);
  return mgr;
});

final appRecentsServiceProvider = Provider<AppRecentsService>((ref) {
  final svc = AppRecentsService(database: ref.watch(appDatabaseProvider));
  ref.onDispose(svc.dispose);
  return svc;
});

final featureFlagsProvider =
    NotifierProvider<FeatureFlagsNotifier, FeatureFlags>(
  () => FeatureFlagsNotifier((ref) => ref.read(appDatabaseProvider)),
);

/// Manages persisted Aurora theme selection & custom JSON themes.
class AuroraThemeNotifier extends Notifier<NexoraTokensExt> {
  static const _keyPreset = 'aurora_theme_preset';
  static const _keyCustomJson = 'aurora_theme_custom_json';

  @override
  NexoraTokensExt build() {
    _hydrate();
    return NexoraTokensExt.midnight;
  }

  Future<void> _hydrate() async {
    final db = ref.read(appDatabaseProvider);
    final customRaw = await db.getSetting(_keyCustomJson);
    if (!ref.mounted) return;
    if (customRaw != null && customRaw.isNotEmpty) {
      try {
        state = NexoraTokensExt.fromThemeJson(customRaw);
        return;
      } catch (_) {}
    }
    final presetRaw = await db.getSetting(_keyPreset);
    if (!ref.mounted) return;
    state = NexoraTokensExt.forPreset(NexoraThemePresetId.parse(presetRaw));
  }

  Future<void> selectPreset(NexoraThemePresetId preset) async {
    final db = ref.read(appDatabaseProvider);
    await db.setSetting(_keyCustomJson, '');
    await db.setSetting(_keyPreset, preset.name);
    state = NexoraTokensExt.forPreset(preset);
  }

  Future<void> setAccent(Color accent) async {
    final updated = state.copyWith(accent: accent);
    await applyCustomTheme(updated);
  }

  Future<void> applyCustomTheme(NexoraTokensExt custom) async {
    final db = ref.read(appDatabaseProvider);
    await db.setSetting(_keyCustomJson, custom.encodeJson());
    state = custom;
  }
}

final auroraThemeProvider =
    NotifierProvider<AuroraThemeNotifier, NexoraTokensExt>(
  AuroraThemeNotifier.new,
);

/// Initializes core database seed data and local notification subsystem once.
final appBootstrapProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final notifications = ref.watch(notificationServiceProvider);
  await ModuleRegistry.ensureSeeded(db);
  await notifications.initialize();
});

/// Manages and persists the active [ThemeMode] in SQLite (`app_settings`).
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _settingKey = 'theme_mode';

  @override
  ThemeMode build() {
    _loadPersisted();
    return ThemeMode.system;
  }

  Future<void> _loadPersisted() async {
    final db = ref.read(appDatabaseProvider);
    final raw = await db.getSetting(_settingKey);
    final loaded = switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    if (loaded != state) {
      state = loaded;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final db = ref.read(appDatabaseProvider);
    final encoded = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await db.setSetting(_settingKey, encoded);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Watches visible dashboard modules ordered by pin status and custom sort order.
final dashboardModulesProvider = StreamProvider<List<DashboardModule>>((ref) {
  return ref.watch(appDatabaseProvider).watchDashboardModules();
});

/// Watches all dashboard modules (including hidden) for customization UI.
final allDashboardModulesProvider =
    StreamProvider<List<DashboardModule>>((ref) {
  return ref
      .watch(appDatabaseProvider)
      .watchDashboardModules(includeHidden: true);
});

/// Watches recent user activities across modules.
final recentActivitiesProvider = StreamProvider<List<ActivityLog>>((ref) {
  return ref.watch(appDatabaseProvider).watchRecentActivities();
});

/// Watches notification entries in the shared notification center.
final notificationsStreamProvider =
    StreamProvider<List<NotificationEntry>>((ref) {
  return ref.watch(appDatabaseProvider).watchNotifications();
});

/// Watches unread notification count for navigation/header badges.
final unreadNotificationCountProvider = StreamProvider<int>((ref) {
  return ref.watch(appDatabaseProvider).watchUnreadNotificationCount();
});

/// Watches installed mini-apps (persisted in Drift).
final installedMiniAppsProvider =
    StreamProvider<List<InstalledMiniApp>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.installedMiniApps).watch();
});

final aiProvidersProvider = StreamProvider<List<AiProvider>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.aiProviders).watch();
});

final localAiModelsProvider = StreamProvider<List<LocalAiModel>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.localAiModels).watch();
});
