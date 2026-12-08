import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/core/modules/module_registry.dart';
import 'package:nexora/core/search/universal_search_service.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late UniversalSearchService search;

  setUp(() async {
    db = createTestDatabase();
    search = UniversalSearchService(db);
    await ModuleRegistry.ensureSeeded(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('universal search matches across modules, notes, events, and expenses',
      () async {
    final now = DateTime.now().toUtc();
    await db.into(db.noteEntries).insert(
          NoteEntriesCompanion.insert(
            title: 'Travel Checklist',
            content: 'Passport and solar charger',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.calendarEvents).insert(
          CalendarEventsCompanion.insert(
            title: 'Travel Flight',
            startTime: now,
            endTime: now.add(const Duration(hours: 2)),
            createdAt: now,
          ),
        );
    await db.into(db.expenseEntries).insert(
          ExpenseEntriesCompanion.insert(
            title: 'Travel Ticket',
            amount: 140.0,
            category: 'Transport',
            occurredAt: now,
            createdAt: now,
          ),
        );

    final hits = await search.search('Travel');
    expect(hits.map((h) => h.category), containsAll([
      SearchResultCategory.note,
      SearchResultCategory.calendar,
      SearchResultCategory.expense,
    ]));

    final notesOnly = await search.search(
      'Travel',
      categoryFilter: SearchResultCategory.note,
    );
    expect(notesOnly.length, 1);
    expect(notesOnly.first.title, 'Travel Checklist');
  });
}
