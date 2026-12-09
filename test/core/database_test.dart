import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/core/modules/module_registry.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = createTestDatabase();
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds built-in modules once and preserves user pin/hide/reorder',
      () async {
    await ModuleRegistry.ensureSeeded(db);
    final initial = await db.getAllDashboardModules();
    expect(initial.length, ModuleRegistry.builtInModules.length);

    await db.setModulePinned('notes', true);
    await db.setModuleHidden('browser', true);
    await db.reorderModules(['notes', 'converter', 'miniapp_store']);

    // Re-running seed must not overwrite customizations.
    await ModuleRegistry.ensureSeeded(db);
    final after = await db.getAllDashboardModules();
    final notes = after.firstWhere((m) => m.id == 'notes');
    final browser = after.firstWhere((m) => m.id == 'browser');
    expect(notes.isPinned, isTrue);
    expect(notes.sortOrder, 0);
    expect(browser.isHidden, isTrue);
  });

  test('persists theme setting and enforces mini-app storage isolation',
      () async {
    await db.setSetting('theme_mode', 'dark');
    expect(await db.getSetting('theme_mode'), 'dark');

    await db.setMiniAppValue('app.one', 'token', 'alpha');
    await db.setMiniAppValue('app.two', 'token', 'beta');

    expect(await db.getMiniAppValue('app.one', 'token'), 'alpha');
    expect(await db.getMiniAppValue('app.two', 'token'), 'beta');

    await db.clearMiniAppData('app.one');
    expect(await db.getMiniAppValue('app.one', 'token'), isNull);
    expect(await db.getMiniAppValue('app.two', 'token'), 'beta');
  });

  test('exports and restores user backup cleanly', () async {
    await ModuleRegistry.ensureSeeded(db);
    await db.setSetting('theme_mode', 'light');
    final now = DateTime.now().toUtc();
    await db.into(db.noteEntries).insert(
          NoteEntriesCompanion.insert(
            title: 'Architecture Note',
            content: 'Offline-first storage verified',
            createdAt: now,
            updatedAt: now,
          ),
        );

    final exported = await db.exportUserBackupJson();
    await db.clearAllUserData();
    expect(await db.select(db.noteEntries).get(), isEmpty);

    await db.importUserBackupJson(exported);
    expect(await db.getSetting('theme_mode'), 'light');
    final notes = await db.select(db.noteEntries).get();
    expect(notes.length, 1);
    expect(notes.first.title, 'Architecture Note');
  });

  test('database schemaVersion is 5 and indexes exist', () async {
    await ModuleRegistry.ensureSeeded(db);
    final indexes = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
        .get();
    final names = indexes.map((r) => r.read<String>('name')).toSet();
    expect(names, contains('idx_dashboard_order'));
    expect(names, contains('idx_activity_created'));
    expect(names, contains('idx_notifications_state'));
    expect(names, contains('idx_miniapp_recents_updated'));
    expect(names, contains('idx_pdf_library_recent'));
    expect(names, contains('idx_calendar_history_viewed'));
    expect(names, contains('idx_media_library_kind'));
  });

  test('beforeOpen enables foreign_keys and v1->v5 migration preserves data',
      () async {
    await ModuleRegistry.ensureSeeded(db);
    await db.setSetting('theme_mode', 'dark');

    expect(db.schemaVersion, 5);

    final userVersionRow =
        await db.customSelect('PRAGMA user_version').getSingle();
    expect(userVersionRow.read<int>('user_version'), 5);

    final fkRow = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fkRow.read<int>('foreign_keys'), 1);

    // Real v1 -> v2 schema migration test.
    final legacyDb = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
            CREATE TABLE installed_mini_apps (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              version TEXT NOT NULL,
              previous_version TEXT NULL,
              developer TEXT NOT NULL,
              description TEXT NOT NULL,
              type TEXT NOT NULL,
              entry TEXT NOT NULL,
              minimum_host_version TEXT NOT NULL,
              permissions_json TEXT NOT NULL DEFAULT '[]',
              network_allowed INTEGER NOT NULL DEFAULT 0,
              offline_capable INTEGER NOT NULL DEFAULT 1,
              icon_path TEXT NULL,
              license TEXT NOT NULL,
              install_path TEXT NOT NULL,
              backup_path TEXT NULL,
              sha256 TEXT NOT NULL,
              source_url TEXT NULL,
              is_enabled INTEGER NOT NULL DEFAULT 1,
              installed_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          raw.execute('''
            CREATE TABLE registry_cache_entries (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              developer TEXT NOT NULL,
              description TEXT NOT NULL,
              category TEXT NOT NULL,
              version TEXT NOT NULL,
              package_url TEXT NOT NULL,
              sha256 TEXT NOT NULL,
              package_size_bytes INTEGER NOT NULL DEFAULT 0,
              permissions_json TEXT NOT NULL DEFAULT '[]',
              network_required INTEGER NOT NULL DEFAULT 0,
              offline_capable INTEGER NOT NULL DEFAULT 1,
              license TEXT NOT NULL,
              source_repo TEXT NULL,
              screenshots_json TEXT NOT NULL DEFAULT '[]',
              is_featured INTEGER NOT NULL DEFAULT 0,
              added_at INTEGER NOT NULL,
              cached_at INTEGER NOT NULL
            )
          ''');
          raw.execute('''
            INSERT INTO installed_mini_apps (
              id, name, version, developer, description, type, entry,
              minimum_host_version, license, install_path, sha256,
              installed_at, updated_at
            ) VALUES (
              'com.legacy.app', 'Legacy App', '1.0.0', 'Dev', 'Desc', 'web',
              'index.html', '0.1.0', 'MIT', '/tmp/a', '0000', 1000, 1000
            )
          ''');
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(legacyDb.close);

    final upgraded = await legacyDb.select(legacyDb.installedMiniApps).get();
    expect(upgraded.length, 1);
    expect(upgraded.first.id, 'com.legacy.app');
    expect(upgraded.first.manifestJson, '{}');
    await legacyDb.upsertMiniAppRecent(
      appId: 'com.legacy.app',
      appName: 'Legacy App',
      appType: 'web',
      lastUrl: 'http://127.0.0.1:9000/index.html',
    );
    final recents = await legacyDb.getMiniAppRecents();
    expect(recents.length, 1);
    await legacyDb.logCalendarHistory(
      kind: 'date',
      title: 'Migrated date',
      targetDate: DateTime(2026, 1, 1),
    );
    expect(await legacyDb.select(legacyDb.calendarHistory).get(), hasLength(1));
  });
}
