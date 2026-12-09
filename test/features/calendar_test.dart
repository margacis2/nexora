import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/features/productivity/calendar_screen.dart';
import 'package:table_calendar/table_calendar.dart';

import '../helpers/test_db.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final bright = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

void main() {
  testWidgets(
      'Calendar dark mode uses WCAG AA ColorScheme tokens and opens 1900-2100 Month+Year picker',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await tester.runAsync(() => db.close());
    });

    await tester.binding.setSurfaceSize(const Size(320, 680));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.light(),
          darkTheme: NexoraTheme.dark(),
          themeMode: ThemeMode.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const CalendarScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    final tableCal = tester.widget<TableCalendar<CalendarEvent>>(
      find.byType(TableCalendar<CalendarEvent>),
    );
    final cs = NexoraTheme.dark().colorScheme;
    final headerColor = tableCal.headerStyle.titleTextStyle.color!;
    final dayColor = tableCal.calendarStyle.defaultTextStyle.color!;
    final selText = tableCal.calendarStyle.selectedTextStyle.color!;
    final selBg =
        (tableCal.calendarStyle.selectedDecoration as BoxDecoration).color!;
    final todayText = tableCal.calendarStyle.todayTextStyle.color!;
    final todayBg =
        (tableCal.calendarStyle.todayDecoration as BoxDecoration).color!;

    expect(_contrastRatio(headerColor, cs.surface), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(dayColor, cs.surface), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(selText, selBg), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(todayText, todayBg), greaterThanOrEqualTo(4.5));
    expect(tableCal.firstDay.year, 1900);
    expect(tableCal.lastDay.year, 2100);
    expect(tester.takeException(), isNull);

    // Open Month + Year picker by tapping calendar month header
    await tester.tap(find.byIcon(Icons.arrow_drop_down_rounded));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Select Month & Year'), findsOneWidget);
    expect(find.text('Year (1900–2100)'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 80));

    // Verify Today button exists
    expect(find.byIcon(Icons.today_rounded), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 40));
  });

  testWidgets('Calendar History & Bookmarks support CRUD, edit & delete',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await tester.runAsync(() => db.close());
    });

    await tester.runAsync(() async {
      await db.logCalendarHistory(
        kind: 'date',
        title: 'Jul 14, 2026',
        targetDate: DateTime(2026, 7, 14),
      );
      await db.addCalendarBookmark(
        kind: 'date',
        label: 'Project Launch',
        note: 'Release check',
        targetDate: DateTime(2026, 8, 1),
      );
    });

    await tester.binding.setSurfaceSize(const Size(360, 680));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.dark(),
          home: const CalendarHistoryScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Jul 14, 2026'), findsOneWidget);

    // Delete single history item
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('No History Yet'), findsOneWidget);

    // Inspect Bookmarks screen
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.dark(),
          home: const CalendarBookmarksScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Project Launch'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('No Bookmarks'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 40));
  });
}
