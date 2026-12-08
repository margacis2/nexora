import 'package:drift/drift.dart';

import '../database/app_database.dart';

/// Category tag for unified local-first search results.
enum SearchResultCategory {
  module('Module'),
  miniApp('Mini-App'),
  note('Note'),
  calendar('Calendar'),
  expense('Expense'),
  bookmark('Bookmark'),
  map('Place'),
  activity('Activity');

  const SearchResultCategory(this.label);
  final String label;
}

/// Immutable unified search hit pointing to a navigable route inside NEXORA.
class UniversalSearchResult {
  const UniversalSearchResult({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.route,
    this.timestamp,
  });

  final String id;
  final String title;
  final String subtitle;
  final SearchResultCategory category;
  final String route;
  final DateTime? timestamp;
}

/// Performs local-first full-text/substring search across all NEXORA tables
/// without sending queries off-device.
class UniversalSearchService {
  const UniversalSearchService(this._db);

  final AppDatabase _db;

  /// Searches local modules, mini-apps, notes, calendar events, expenses,
  /// browser bookmarks, map bookmarks, and recent activity logs.
  Future<List<UniversalSearchResult>> search(
    String rawQuery, {
    SearchResultCategory? categoryFilter,
    int limitPerGroup = 10,
  }) async {
    final query = rawQuery.trim();
    if (query.isEmpty) {
      return _recentQuickResults();
    }
    final pattern = '%$query%';
    final results = <UniversalSearchResult>[];

    bool shouldQuery(SearchResultCategory cat) =>
        categoryFilter == null || categoryFilter == cat;

    if (shouldQuery(SearchResultCategory.module)) {
      final rows = await (_db.select(_db.dashboardModules)
            ..where(
              (t) =>
                  t.title.like(pattern) |
                  t.subtitle.like(pattern) |
                  t.category.like(pattern),
            )
            ..limit(limitPerGroup))
          .get();
      for (final row in rows) {
        results.add(
          UniversalSearchResult(
            id: 'mod:${row.id}',
            title: row.title,
            subtitle: '${row.category} • ${row.subtitle}',
            category: SearchResultCategory.module,
            route: row.route,
            timestamp: row.updatedAt,
          ),
        );
      }
    }

    if (shouldQuery(SearchResultCategory.miniApp)) {
      final rows = await (_db.select(_db.installedMiniApps)
            ..where(
              (t) =>
                  t.name.like(pattern) |
                  t.description.like(pattern) |
                  t.developer.like(pattern),
            )
            ..limit(limitPerGroup))
          .get();
      for (final row in rows) {
        results.add(
          UniversalSearchResult(
            id: 'miniapp:${row.id}',
            title: row.name,
            subtitle: 'v${row.version} • ${row.developer}',
            category: SearchResultCategory.miniApp,
            route: '/miniapp/${Uri.encodeComponent(row.id)}',
            timestamp: row.updatedAt,
          ),
        );
      }
    }

    if (shouldQuery(SearchResultCategory.note)) {
      final rows = await (_db.select(_db.noteEntries)
            ..where(
              (t) =>
                  t.title.like(pattern) |
                  t.content.like(pattern) |
                  t.tags.like(pattern),
            )
            ..orderBy([
              (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
            ])
            ..limit(limitPerGroup))
          .get();
      for (final row in rows) {
        results.add(
          UniversalSearchResult(
            id: 'note:${row.id}',
            title: row.title,
            subtitle: row.content.replaceAll('\n', ' '),
            category: SearchResultCategory.note,
            route: '/tools/notes',
            timestamp: row.updatedAt,
          ),
        );
      }
    }

    if (shouldQuery(SearchResultCategory.calendar)) {
      final rows = await (_db.select(_db.calendarEvents)
            ..where((t) => t.title.like(pattern) | t.description.like(pattern))
            ..orderBy([
              (t) => OrderingTerm(expression: t.startTime, mode: OrderingMode.desc),
            ])
            ..limit(limitPerGroup))
          .get();
      for (final row in rows) {
        results.add(
          UniversalSearchResult(
            id: 'cal:${row.id}',
            title: row.title,
            subtitle: '${row.category} • ${row.startTime.toLocal()}',
            category: SearchResultCategory.calendar,
            route: '/tools/calendar',
            timestamp: row.startTime,
          ),
        );
      }
    }

    if (shouldQuery(SearchResultCategory.expense)) {
      final rows = await (_db.select(_db.expenseEntries)
            ..where(
              (t) =>
                  t.title.like(pattern) |
                  t.category.like(pattern) |
                  t.note.like(pattern),
            )
            ..orderBy([
              (t) => OrderingTerm(expression: t.occurredAt, mode: OrderingMode.desc),
            ])
            ..limit(limitPerGroup))
          .get();
      for (final row in rows) {
        final sign = row.isIncome ? '+' : '-';
        results.add(
          UniversalSearchResult(
            id: 'exp:${row.id}',
            title: row.title,
            subtitle: '$sign${row.amount.toStringAsFixed(2)} ${row.currency} • ${row.category}',
            category: SearchResultCategory.expense,
            route: '/tools/expenses',
            timestamp: row.occurredAt,
          ),
        );
      }
    }

    if (shouldQuery(SearchResultCategory.bookmark)) {
      final rows = await (_db.select(_db.browserBookmarks)
            ..where((t) => t.title.like(pattern) | t.url.like(pattern))
            ..limit(limitPerGroup))
          .get();
      for (final row in rows) {
        results.add(
          UniversalSearchResult(
            id: 'bmk:${row.id}',
            title: row.title,
            subtitle: row.url,
            category: SearchResultCategory.bookmark,
            route: '/tools/browser',
            timestamp: row.createdAt,
          ),
        );
      }
    }

    if (shouldQuery(SearchResultCategory.map)) {
      final rows = await (_db.select(_db.mapBookmarks)
            ..where((t) => t.name.like(pattern) | t.notes.like(pattern))
            ..limit(limitPerGroup))
          .get();
      for (final row in rows) {
        results.add(
          UniversalSearchResult(
            id: 'map:${row.id}',
            title: row.name,
            subtitle:
                '${row.latitude.toStringAsFixed(4)}, ${row.longitude.toStringAsFixed(4)}',
            category: SearchResultCategory.map,
            route: '/maps',
            timestamp: row.createdAt,
          ),
        );
      }
    }

    if (shouldQuery(SearchResultCategory.activity)) {
      final rows = await (_db.select(_db.activityLogs)
            ..where((t) => t.actionTitle.like(pattern) | t.subtitle.like(pattern))
            ..orderBy([
              (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
            ])
            ..limit(limitPerGroup))
          .get();
      for (final row in rows) {
        results.add(
          UniversalSearchResult(
            id: 'act:${row.id}',
            title: row.actionTitle,
            subtitle: row.subtitle,
            category: SearchResultCategory.activity,
            route: row.route,
            timestamp: row.createdAt,
          ),
        );
      }
    }

    return results;
  }

  Future<List<UniversalSearchResult>> _recentQuickResults() async {
    final activities = await (_db.select(_db.activityLogs)
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ])
          ..limit(8))
        .get();
    return [
      for (final a in activities)
        UniversalSearchResult(
          id: 'act:${a.id}',
          title: a.actionTitle,
          subtitle: a.subtitle.isEmpty ? 'Recent activity' : a.subtitle,
          category: SearchResultCategory.activity,
          route: a.route,
          timestamp: a.createdAt,
        ),
    ];
  }
}
