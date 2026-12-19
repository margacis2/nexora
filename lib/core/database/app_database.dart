import 'dart:convert';

import 'package:drift/drift.dart';

import 'database_connection.dart';

part 'app_database.g.dart';

@TableIndex(name: 'idx_dashboard_order', columns: {#isHidden, #sortOrder})
class DashboardModules extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get subtitle => text()();
  TextColumn get category => text()();
  TextColumn get route => text()();
  TextColumn get iconKey => text()();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isBuiltIn => boolean().withDefault(const Constant(true))();
  BoolColumn get offlineReady => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@TableIndex(name: 'idx_activity_created', columns: {#createdAt})
class ActivityLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get moduleId => text()();
  TextColumn get actionTitle => text()();
  TextColumn get subtitle => text().withDefault(const Constant(''))();
  TextColumn get route => text()();
  DateTimeColumn get createdAt => dateTime()();
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@TableIndex(name: 'idx_miniapp_enabled', columns: {#isEnabled})
class InstalledMiniApps extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get version => text()();
  TextColumn get previousVersion => text().nullable()();
  TextColumn get developer => text()();
  TextColumn get description => text()();
  TextColumn get type => text()();
  TextColumn get entry => text()();
  TextColumn get minimumHostVersion => text()();
  TextColumn get permissionsJson => text().withDefault(const Constant('[]'))();
  BoolColumn get networkAllowed => boolean().withDefault(const Constant(false))();
  BoolColumn get offlineCapable => boolean().withDefault(const Constant(true))();
  TextColumn get iconPath => text().nullable()();
  TextColumn get license => text()();
  TextColumn get installPath => text()();
  TextColumn get backupPath => text().nullable()();
  TextColumn get sha256 => text()();
  TextColumn get sourceUrl => text().nullable()();
  TextColumn get manifestJson => text().withDefault(const Constant('{}'))();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get installedAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class MiniAppStorage extends Table {
  TextColumn get appId => text()();
  TextColumn get storageKey => text()();
  TextColumn get storageValue => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {appId, storageKey};
}

class MiniAppPermissions extends Table {
  TextColumn get appId => text()();
  TextColumn get permission => text()();
  BoolColumn get granted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {appId, permission};
}

class MiniAppPermissionGrants extends Table {
  TextColumn get appId => text()();
  TextColumn get permission => text()();
  TextColumn get state => text().withDefault(const Constant('ask'))(); // 'ask' | 'allow' | 'deny'
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get lastUsedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {appId, permission};
}

@TableIndex(name: 'idx_install_logs_app', columns: {#appId, #createdAt})
class MiniAppInstallLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get appId => text()();
  TextColumn get action => text()();
  TextColumn get version => text()();
  BoolColumn get success => boolean()();
  TextColumn get message => text()();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(name: 'idx_miniapp_recents_updated', columns: {#updatedAt})
class MiniAppRecents extends Table {
  TextColumn get appId => text()();
  TextColumn get appName => text()();
  TextColumn get appType => text()();
  TextColumn get iconPath => text().nullable()();
  TextColumn get lastUrl => text().nullable()();
  TextColumn get snapshotPath => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {appId};
}

class MiniAppCssOverrides extends Table {
  TextColumn get appId => text()();
  TextColumn get cssVersion => text()();
  TextColumn get cssContent => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {appId};
}

@TableIndex(name: 'idx_registry_category', columns: {#category, #isFeatured})
class RegistryCacheEntries extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get developer => text()();
  TextColumn get description => text()();
  TextColumn get category => text()();
  TextColumn get appType => text().withDefault(const Constant('native'))();
  TextColumn get version => text()();
  TextColumn get cssVersion => text().nullable()();
  TextColumn get cssUrl => text().nullable()();
  TextColumn get packageUrl => text()();
  TextColumn get sha256 => text()();
  IntColumn get packageSizeBytes => integer().withDefault(const Constant(0))();
  TextColumn get permissionsJson => text().withDefault(const Constant('[]'))();
  BoolColumn get networkRequired => boolean().withDefault(const Constant(false))();
  BoolColumn get offlineCapable => boolean().withDefault(const Constant(true))();
  TextColumn get license => text()();
  TextColumn get sourceRepo => text().nullable()();
  TextColumn get screenshotsJson => text().withDefault(const Constant('[]'))();
  BoolColumn get isFeatured => boolean().withDefault(const Constant(false))();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@TableIndex(name: 'idx_notifications_state', columns: {#isRead, #createdAt})
class NotificationEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get moduleId => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get route => text().nullable()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  BoolColumn get showOnLockScreen => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(name: 'idx_notes_updated', columns: {#isPinned, #updatedAt})
class NoteEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get content => text()();
  TextColumn get tags => text().withDefault(const Constant(''))();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

@TableIndex(name: 'idx_calendar_start', columns: {#startTime})
class CalendarEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime()();
  IntColumn get reminderMinutes => integer().nullable()();
  TextColumn get recurrenceRule => text().withDefault(const Constant('none'))();
  TextColumn get category => text().withDefault(const Constant('general'))();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(name: 'idx_calendar_history_viewed', columns: {#viewedAt})
class CalendarHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()(); // 'date' | 'event'
  IntColumn get eventId => integer().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get targetDate => dateTime()();
  DateTimeColumn get viewedAt => dateTime()();
}

class CalendarBookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()(); // 'date' | 'event'
  IntColumn get eventId => integer().nullable()();
  TextColumn get label => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get targetDate => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(name: 'idx_expenses_occurred', columns: {#occurredAt, #category})
class ExpenseEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  RealColumn get amount => real()();
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  TextColumn get category => text()();
  BoolColumn get isIncome => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
}

class BrowserBookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get url => text()();
  TextColumn get folder => text().withDefault(const Constant('General'))();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(name: 'idx_browser_history_visited', columns: {#visitedAt})
class BrowserHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get url => text()();
  DateTimeColumn get visitedAt => dateTime()();
}

class MapBookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant('Saved'))();
  DateTimeColumn get createdAt => dateTime()();
}

class AiProviders extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind => text()();
  TextColumn get baseUrl => text().nullable()();
  TextColumn get modelName => text().nullable()();
  TextColumn get packageName => text().nullable()();
  TextColumn get apiKeyRef => text().nullable()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get requiresConsent => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalAiModels extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get filePath => text()();
  TextColumn get format => text()();
  IntColumn get sizeBytes => integer()();
  IntColumn get estimatedRamBytes => integer()();
  TextColumn get quantization => text().withDefault(const Constant('unknown'))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class MediaPlaylists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get itemsJson => text().withDefault(const Constant('[]'))();
  DateTimeColumn get updatedAt => dateTime()();
}

class MediaPlaybackStates extends Table {
  TextColumn get uri => text()();
  TextColumn get title => text()();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {uri};
}

class CommunicationShortcuts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get label => text()();
  TextColumn get actionType => text()();
  TextColumn get target => text()();
  TextColumn get packageName => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(name: 'idx_converter_created', columns: {#isFavorite, #createdAt})
class ConverterRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get category => text()();
  TextColumn get fromUnit => text()();
  TextColumn get toUnit => text()();
  RealColumn get inputValue => real()();
  RealColumn get outputValue => real()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(
  name: 'idx_pdf_library_recent',
  columns: {#isStarred, #lastOpenedAt, #modifiedAt},
)
class PdfLibraryItems extends Table {
  TextColumn get path => text()();
  TextColumn get name => text()();
  TextColumn get folder => text()();
  IntColumn get sizeBytes => integer()();
  DateTimeColumn get modifiedAt => dateTime()();
  IntColumn get pageCount => integer().nullable()();
  TextColumn get thumbnailPath => text().nullable()();
  BoolColumn get isStarred => boolean().withDefault(const Constant(false))();
  IntColumn get lastPage => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastOpenedAt => dateTime().nullable()();
  DateTimeColumn get indexedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {path};
}

@TableIndex(
  name: 'idx_media_library_kind',
  columns: {#kind, #modifiedAt},
)
class MediaLibraryItems extends Table {
  TextColumn get uri => text()();
  TextColumn get path => text()();
  TextColumn get kind => text()(); // 'video' | 'audio'
  TextColumn get title => text()();
  TextColumn get artist => text().withDefault(const Constant(''))();
  TextColumn get album => text().withDefault(const Constant(''))();
  TextColumn get albumId => text().withDefault(const Constant(''))();
  TextColumn get folderId => text().withDefault(const Constant(''))();
  TextColumn get folderName => text().withDefault(const Constant(''))();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  IntColumn get width => integer().withDefault(const Constant(0))();
  IntColumn get height => integer().withDefault(const Constant(0))();
  IntColumn get trackNumber => integer().withDefault(const Constant(0))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get modifiedAt => dateTime()();
  DateTimeColumn get indexedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {uri};
}

@DriftDatabase(
  tables: [
    DashboardModules,
    ActivityLogs,
    AppSettings,
    InstalledMiniApps,
    MiniAppStorage,
    MiniAppPermissions,
    MiniAppPermissionGrants,
    MiniAppInstallLogs,
    MiniAppRecents,
    MiniAppCssOverrides,
    RegistryCacheEntries,
    NotificationEntries,
    NoteEntries,
    CalendarEvents,
    CalendarHistory,
    CalendarBookmarks,
    ExpenseEntries,
    BrowserBookmarks,
    BrowserHistory,
    MapBookmarks,
    AiProviders,
    LocalAiModels,
    MediaPlaylists,
    MediaPlaybackStates,
    CommunicationShortcuts,
    ConverterRecords,
    PdfLibraryItems,
    MediaLibraryItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? openPersistentExecutor());

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(
              installedMiniApps,
              installedMiniApps.manifestJson,
            );
            await m.addColumn(
              registryCacheEntries,
              registryCacheEntries.appType,
            );
            await m.addColumn(
              registryCacheEntries,
              registryCacheEntries.cssVersion,
            );
            await m.addColumn(
              registryCacheEntries,
              registryCacheEntries.cssUrl,
            );
            await m.createTable(miniAppRecents);
            await m.createTable(miniAppCssOverrides);
            await m.createIndex(idxMiniappRecentsUpdated);
          }
          if (from < 3) {
            await m.createTable(pdfLibraryItems);
            await m.createIndex(idxPdfLibraryRecent);
          }
          if (from < 4) {
            await m.createTable(calendarHistory);
            await m.createTable(calendarBookmarks);
            await m.createIndex(idxCalendarHistoryViewed);
          }
          if (from < 5) {
            await m.createTable(mediaLibraryItems);
            await m.createIndex(idxMediaLibraryKind);
          }
          if (from < 6) {
            await m.createTable(miniAppPermissionGrants);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  // ---------------------------------------------------------------------------
  // Settings helpers
  // ---------------------------------------------------------------------------

  Future<String?> getSetting(String key) async {
    final row = await (select(appSettings)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) async {
    await into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(
        key: key,
        value: value,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Dashboard modules & recent activity
  // ---------------------------------------------------------------------------

  Stream<List<DashboardModule>> watchDashboardModules({bool includeHidden = false}) {
    final query = select(dashboardModules)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isPinned, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.sortOrder, mode: OrderingMode.asc),
      ]);
    if (!includeHidden) {
      query.where((t) => t.isHidden.equals(false));
    }
    return query.watch();
  }

  Future<List<DashboardModule>> getAllDashboardModules() {
    return (select(dashboardModules)
          ..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder, mode: OrderingMode.asc),
          ]))
        .get();
  }

  Future<void> upsertDashboardModule(DashboardModulesCompanion entry) async {
    await into(dashboardModules).insertOnConflictUpdate(entry);
  }

  Future<void> setModulePinned(String id, bool pinned) async {
    await (update(dashboardModules)..where((t) => t.id.equals(id))).write(
      DashboardModulesCompanion(
        isPinned: Value(pinned),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> setModuleHidden(String id, bool hidden) async {
    await (update(dashboardModules)..where((t) => t.id.equals(id))).write(
      DashboardModulesCompanion(
        isHidden: Value(hidden),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> reorderModules(List<String> orderedIds) async {
    await transaction(() async {
      final now = DateTime.now().toUtc();
      for (var i = 0; i < orderedIds.length; i++) {
        await (update(dashboardModules)
              ..where((t) => t.id.equals(orderedIds[i])))
            .write(
          DashboardModulesCompanion(
            sortOrder: Value(i),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Stream<List<ActivityLog>> watchRecentActivities({int limit = 12}) {
    return (select(activityLogs)
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ])
          ..limit(limit))
        .watch();
  }

  Future<void> recordActivity({
    required String moduleId,
    required String actionTitle,
    String subtitle = '',
    required String route,
  }) async {
    await into(activityLogs).insert(
      ActivityLogsCompanion.insert(
        moduleId: moduleId,
        actionTitle: actionTitle,
        subtitle: Value(subtitle),
        route: route,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Notifications
  // ---------------------------------------------------------------------------

  Stream<List<NotificationEntry>> watchNotifications({int limit = 100}) {
    return (select(notificationEntries)
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ])
          ..limit(limit))
        .watch();
  }

  Stream<int> watchUnreadNotificationCount() {
    final countExp = notificationEntries.id.count();
    final query = selectOnly(notificationEntries)
      ..addColumns([countExp])
      ..where(notificationEntries.isRead.equals(false));
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  Future<int> insertNotification({
    required String moduleId,
    required String title,
    required String body,
    String? route,
    bool showOnLockScreen = false,
  }) {
    return into(notificationEntries).insert(
      NotificationEntriesCompanion.insert(
        moduleId: moduleId,
        title: title,
        body: body,
        route: Value(route),
        showOnLockScreen: Value(showOnLockScreen),
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> markNotificationRead(int id) async {
    await (update(notificationEntries)..where((t) => t.id.equals(id))).write(
      const NotificationEntriesCompanion(isRead: Value(true)),
    );
  }

  Future<void> markAllNotificationsRead() async {
    await update(notificationEntries).write(
      const NotificationEntriesCompanion(isRead: Value(true)),
    );
  }

  Future<void> clearNotifications() async {
    await delete(notificationEntries).go();
  }

  // ---------------------------------------------------------------------------
  // Mini-app storage & permissions (isolated per appId)
  // ---------------------------------------------------------------------------

  Future<String?> getMiniAppValue(String appId, String key) async {
    final row = await (select(miniAppStorage)
          ..where((t) => t.appId.equals(appId) & t.storageKey.equals(key)))
        .getSingleOrNull();
    return row?.storageValue;
  }

  Future<void> setMiniAppValue(String appId, String key, String value) async {
    await into(miniAppStorage).insertOnConflictUpdate(
      MiniAppStorageCompanion.insert(
        appId: appId,
        storageKey: key,
        storageValue: value,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> removeMiniAppValue(String appId, String key) async {
    await (delete(miniAppStorage)
          ..where((t) => t.appId.equals(appId) & t.storageKey.equals(key)))
        .go();
  }

  Future<List<String>> listMiniAppKeys(String appId) async {
    final rows = await (select(miniAppStorage)
          ..where((t) => t.appId.equals(appId)))
        .get();
    return rows.map((r) => r.storageKey).toList(growable: false);
  }

  Future<void> clearMiniAppData(String appId) async {
    await transaction(() async {
      await (delete(miniAppStorage)..where((t) => t.appId.equals(appId))).go();
      await (delete(miniAppPermissions)..where((t) => t.appId.equals(appId))).go();
      await (delete(miniAppRecents)..where((t) => t.appId.equals(appId))).go();
      await (delete(miniAppCssOverrides)..where((t) => t.appId.equals(appId)))
          .go();
    });
  }

  // ---------------------------------------------------------------------------
  // Mini-app Recents & remote CSS overrides
  // ---------------------------------------------------------------------------

  Stream<List<MiniAppRecent>> watchMiniAppRecents() {
    return (select(miniAppRecents)
          ..orderBy([
            (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Future<List<MiniAppRecent>> getMiniAppRecents() {
    return (select(miniAppRecents)
          ..orderBy([
            (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
          ]))
        .get();
  }

  Future<MiniAppRecent?> getMiniAppRecent(String appId) {
    return (select(miniAppRecents)..where((t) => t.appId.equals(appId)))
        .getSingleOrNull();
  }

  Future<void> upsertMiniAppRecent({
    required String appId,
    required String appName,
    required String appType,
    String? iconPath,
    String? lastUrl,
    String? snapshotPath,
  }) {
    return into(miniAppRecents).insertOnConflictUpdate(
      MiniAppRecentsCompanion.insert(
        appId: appId,
        appName: appName,
        appType: appType,
        iconPath: Value(iconPath),
        lastUrl: Value(lastUrl),
        snapshotPath: Value(snapshotPath),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> deleteMiniAppRecent(String appId) {
    return (delete(miniAppRecents)..where((t) => t.appId.equals(appId))).go();
  }

  Future<void> clearMiniAppRecents() {
    return delete(miniAppRecents).go();
  }

  Future<MiniAppCssOverride?> getMiniAppCssOverride(String appId) {
    return (select(miniAppCssOverrides)..where((t) => t.appId.equals(appId)))
        .getSingleOrNull();
  }

  Future<void> setMiniAppCssOverride({
    required String appId,
    required String cssVersion,
    required String cssContent,
  }) {
    return into(miniAppCssOverrides).insertOnConflictUpdate(
      MiniAppCssOverridesCompanion.insert(
        appId: appId,
        cssVersion: cssVersion,
        cssContent: cssContent,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PDF Library index helpers
  // ---------------------------------------------------------------------------

  Stream<List<PdfLibraryItem>> watchPdfLibraryItems() {
    return (select(pdfLibraryItems)
          ..orderBy([
            (t) => OrderingTerm(expression: t.modifiedAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Future<List<PdfLibraryItem>> getPdfLibraryItems() {
    return select(pdfLibraryItems).get();
  }

  Future<void> setPdfStarred(String path, bool starred) {
    return (update(pdfLibraryItems)..where((t) => t.path.equals(path))).write(
      PdfLibraryItemsCompanion(isStarred: Value(starred)),
    );
  }

  Future<void> updatePdfLastPage(String path, int pageIndex) {
    return (update(pdfLibraryItems)..where((t) => t.path.equals(path))).write(
      PdfLibraryItemsCompanion(
        lastPage: Value(pageIndex),
        lastOpenedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> updatePdfMetadata(
    String path, {
    int? pageCount,
    String? thumbnailPath,
  }) {
    return (update(pdfLibraryItems)..where((t) => t.path.equals(path))).write(
      PdfLibraryItemsCompanion(
        pageCount: Value.absentIfNull(pageCount),
        thumbnailPath: Value.absentIfNull(thumbnailPath),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Calendar History & Bookmarks helpers
  // ---------------------------------------------------------------------------

  Stream<List<CalendarHistoryData>> watchCalendarHistory({int limit = 200}) {
    return (select(calendarHistory)
          ..orderBy([
            (t) => OrderingTerm(expression: t.viewedAt, mode: OrderingMode.desc),
          ])
          ..limit(limit))
        .watch();
  }

  Future<int> logCalendarHistory({
    required String kind,
    int? eventId,
    required String title,
    required DateTime targetDate,
  }) {
    return into(calendarHistory).insert(
      CalendarHistoryCompanion.insert(
        kind: kind,
        eventId: Value(eventId),
        title: title,
        targetDate: targetDate.toUtc(),
        viewedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<int> deleteCalendarHistoryEntry(int id) {
    return (delete(calendarHistory)..where((t) => t.id.equals(id))).go();
  }

  Future<int> clearCalendarHistory() => delete(calendarHistory).go();

  Stream<List<CalendarBookmark>> watchCalendarBookmarks() {
    return (select(calendarBookmarks)
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Future<int> addCalendarBookmark({
    required String kind,
    int? eventId,
    required String label,
    String note = '',
    required DateTime targetDate,
  }) {
    return into(calendarBookmarks).insert(
      CalendarBookmarksCompanion.insert(
        kind: kind,
        eventId: Value(eventId),
        label: label,
        note: Value(note),
        targetDate: targetDate.toUtc(),
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<int> updateCalendarBookmark(
    int id, {
    required String label,
    required String note,
  }) {
    return (update(calendarBookmarks)..where((t) => t.id.equals(id))).write(
      CalendarBookmarksCompanion(
        label: Value(label),
        note: Value(note),
      ),
    );
  }

  Future<int> deleteCalendarBookmark(int id) {
    return (delete(calendarBookmarks)..where((t) => t.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Media Library helpers
  // ---------------------------------------------------------------------------

  Stream<List<MediaLibraryItem>> watchMediaLibrary(String kind) {
    return (select(mediaLibraryItems)
          ..where((t) => t.kind.equals(kind))
          ..orderBy([
            (t) => OrderingTerm(expression: t.modifiedAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Stream<List<MediaPlaybackState>> watchMediaPlaybackStates() =>
      select(mediaPlaybackStates).watch();

  Future<void> syncMediaLibraryKind(
    String kind,
    List<MediaLibraryItemsCompanion> rows,
  ) async {
    await transaction(() async {
      final existingFavs = <String, bool>{};
      final existingRows = await (select(mediaLibraryItems)
            ..where((t) => t.kind.equals(kind)))
          .get();
      for (final row in existingRows) {
        if (row.isFavorite) existingFavs[row.uri] = true;
      }
      await (delete(mediaLibraryItems)..where((t) => t.kind.equals(kind))).go();
      for (final r in rows) {
        final fav = existingFavs[r.uri.value] ?? false;
        await into(mediaLibraryItems).insertOnConflictUpdate(
          r.copyWith(isFavorite: Value(fav)),
        );
      }
    });
  }

  Future<void> setMediaFavorite(String uri, bool favorite) {
    return (update(mediaLibraryItems)..where((t) => t.uri.equals(uri))).write(
      MediaLibraryItemsCompanion(isFavorite: Value(favorite)),
    );
  }

  // ---------------------------------------------------------------------------
  // Export / Backup / Wipe user data
  // ---------------------------------------------------------------------------

  Future<String> exportUserBackupJson() async {
    final payload = <String, Object?>{
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'settings': [
        for (final s in await select(appSettings).get())
          {'key': s.key, 'value': s.value}
      ],
      'dashboardModules': [
        for (final m in await select(dashboardModules).get())
          {
            'id': m.id,
            'isPinned': m.isPinned,
            'isHidden': m.isHidden,
            'sortOrder': m.sortOrder,
          }
      ],
      'notes': [
        for (final n in await select(noteEntries).get())
          {
            'title': n.title,
            'content': n.content,
            'tags': n.tags,
            'isPinned': n.isPinned,
            'createdAt': n.createdAt.toIso8601String(),
            'updatedAt': n.updatedAt.toIso8601String(),
          }
      ],
      'calendarEvents': [
        for (final c in await select(calendarEvents).get())
          {
            'title': c.title,
            'description': c.description,
            'startTime': c.startTime.toIso8601String(),
            'endTime': c.endTime.toIso8601String(),
            'reminderMinutes': c.reminderMinutes,
            'recurrenceRule': c.recurrenceRule,
            'category': c.category,
          }
      ],
      'expenses': [
        for (final e in await select(expenseEntries).get())
          {
            'title': e.title,
            'amount': e.amount,
            'currency': e.currency,
            'category': e.category,
            'isIncome': e.isIncome,
            'note': e.note,
            'occurredAt': e.occurredAt.toIso8601String(),
          }
      ],
      'bookmarks': [
        for (final b in await select(browserBookmarks).get())
          {'title': b.title, 'url': b.url, 'folder': b.folder}
      ],
      'mapBookmarks': [
        for (final mb in await select(mapBookmarks).get())
          {
            'name': mb.name,
            'latitude': mb.latitude,
            'longitude': mb.longitude,
            'notes': mb.notes,
            'category': mb.category,
          }
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importUserBackupJson(String backupJson) async {
    final decoded = jsonDecode(backupJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup JSON');
    }
    await transaction(() async {
      final now = DateTime.now().toUtc();
      final settingsList = decoded['settings'] as List<dynamic>? ?? const [];
      for (final raw in settingsList.whereType<Map<String, dynamic>>()) {
        final key = raw['key'] as String?;
        final value = raw['value'] as String?;
        if (key != null && value != null) {
          await setSetting(key, value);
        }
      }

      final modList =
          decoded['dashboardModules'] as List<dynamic>? ?? const [];
      for (final raw in modList.whereType<Map<String, dynamic>>()) {
        final id = raw['id'] as String?;
        if (id == null) continue;
        await (update(dashboardModules)..where((t) => t.id.equals(id))).write(
          DashboardModulesCompanion(
            isPinned: Value((raw['isPinned'] as bool?) ?? false),
            isHidden: Value((raw['isHidden'] as bool?) ?? false),
            sortOrder: Value((raw['sortOrder'] as int?) ?? 0),
            updatedAt: Value(now),
          ),
        );
      }

      final notesList = decoded['notes'] as List<dynamic>? ?? const [];
      for (final raw in notesList.whereType<Map<String, dynamic>>()) {
        await into(noteEntries).insert(
          NoteEntriesCompanion.insert(
            title: (raw['title'] as String?) ?? 'Untitled',
            content: (raw['content'] as String?) ?? '',
            tags: Value((raw['tags'] as String?) ?? ''),
            isPinned: Value((raw['isPinned'] as bool?) ?? false),
            createdAt: DateTime.tryParse(raw['createdAt'] as String? ?? '') ??
                now,
            updatedAt: DateTime.tryParse(raw['updatedAt'] as String? ?? '') ??
                now,
          ),
        );
      }

      final eventsList =
          decoded['calendarEvents'] as List<dynamic>? ?? const [];
      for (final raw in eventsList.whereType<Map<String, dynamic>>()) {
        final start =
            DateTime.tryParse(raw['startTime'] as String? ?? '') ?? now;
        final end =
            DateTime.tryParse(raw['endTime'] as String? ?? '') ?? start;
        await into(calendarEvents).insert(
          CalendarEventsCompanion.insert(
            title: (raw['title'] as String?) ?? 'Event',
            description: Value((raw['description'] as String?) ?? ''),
            startTime: start,
            endTime: end,
            reminderMinutes: Value(raw['reminderMinutes'] as int?),
            recurrenceRule: Value((raw['recurrenceRule'] as String?) ?? 'none'),
            category: Value((raw['category'] as String?) ?? 'general'),
            createdAt: now,
          ),
        );
      }

      final expList = decoded['expenses'] as List<dynamic>? ?? const [];
      for (final raw in expList.whereType<Map<String, dynamic>>()) {
        await into(expenseEntries).insert(
          ExpenseEntriesCompanion.insert(
            title: (raw['title'] as String?) ?? 'Expense',
            amount: ((raw['amount'] as num?) ?? 0).toDouble(),
            currency: Value((raw['currency'] as String?) ?? 'USD'),
            category: (raw['category'] as String?) ?? 'General',
            isIncome: Value((raw['isIncome'] as bool?) ?? false),
            note: Value((raw['note'] as String?) ?? ''),
            occurredAt:
                DateTime.tryParse(raw['occurredAt'] as String? ?? '') ?? now,
            createdAt: now,
          ),
        );
      }

      final bmkList = decoded['bookmarks'] as List<dynamic>? ?? const [];
      for (final raw in bmkList.whereType<Map<String, dynamic>>()) {
        final url = raw['url'] as String?;
        if (url == null || url.isEmpty) continue;
        await into(browserBookmarks).insert(
          BrowserBookmarksCompanion.insert(
            title: (raw['title'] as String?) ?? url,
            url: url,
            folder: Value((raw['folder'] as String?) ?? 'General'),
            createdAt: now,
          ),
        );
      }

      final mapList = decoded['mapBookmarks'] as List<dynamic>? ?? const [];
      for (final raw in mapList.whereType<Map<String, dynamic>>()) {
        final lat = (raw['latitude'] as num?)?.toDouble();
        final lon = (raw['longitude'] as num?)?.toDouble();
        if (lat == null || lon == null) continue;
        await into(mapBookmarks).insert(
          MapBookmarksCompanion.insert(
            name: (raw['name'] as String?) ?? 'Saved place',
            latitude: lat,
            longitude: lon,
            notes: Value((raw['notes'] as String?) ?? ''),
            category: Value((raw['category'] as String?) ?? 'Saved'),
            createdAt: now,
          ),
        );
      }
    });
  }

  /// Erases user-created data across all tables while keeping schema intact.
  Future<void> clearAllUserData() async {
    await transaction(() async {
      await delete(activityLogs).go();
      await delete(notificationEntries).go();
      await delete(noteEntries).go();
      await delete(calendarEvents).go();
      await delete(calendarHistory).go();
      await delete(calendarBookmarks).go();
      await delete(expenseEntries).go();
      await delete(browserBookmarks).go();
      await delete(browserHistory).go();
      await delete(mapBookmarks).go();
      await delete(miniAppStorage).go();
      await delete(miniAppPermissions).go();
      await delete(miniAppInstallLogs).go();
      await delete(miniAppRecents).go();
      await delete(miniAppCssOverrides).go();
      await delete(installedMiniApps).go();
      await delete(aiProviders).go();
      await delete(localAiModels).go();
      await delete(mediaPlaylists).go();
      await delete(mediaPlaybackStates).go();
      await delete(mediaLibraryItems).go();
      await delete(communicationShortcuts).go();
      await delete(converterRecords).go();
      await delete(pdfLibraryItems).go();
      await delete(appSettings).go();
    });
  }
}
