import 'package:drift/drift.dart' show Migrator;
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

  test('database schemaVersion is 1 and indexes exist', () async {
    await ModuleRegistry.ensureSeeded(db);
    final indexes = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
        .get();
    final names = indexes.map((r) => r.read<String>('name')).toSet();
    expect(names, contains('idx_dashboard_order'));
    expect(names, contains('idx_activity_created'));
    expect(names, contains('idx_notifications_state'));
  });

  test('beforeOpen enables foreign_keys and onUpgrade preserves existing data',
      () async {
    await ModuleRegistry.ensureSeeded(db);
    await db.setSetting('theme_mode', 'dark');

    expect(db.schemaVersion, 1);

    final userVersionRow =
        await db.customSelect('PRAGMA user_version').getSingle();
    expect(userVersionRow.read<int>('user_version'), 1);

    final fkRow = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fkRow.read<int>('foreign_keys'), 1);

    // Exercise MigrationStrategy.onUpgrade and verify existing data stays intact.
    await db.migration.onUpgrade(Migrator(db), 1, 2);

    expect(await db.getSetting('theme_mode'), 'dark');
    final modules = await db.getAllDashboardModules();
    expect(modules.length, ModuleRegistry.builtInModules.length);
  });
}
