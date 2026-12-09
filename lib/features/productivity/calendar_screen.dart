import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy_material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/nexora_ui_components.dart';

enum _CalendarViewMode {
  month('Month'),
  week('Week'),
  day('Day');

  const _CalendarViewMode(this.label);
  final String label;
}

/// Offline calendar supporting Month/Week/Day views, WCAG-AA dark mode via
/// ColorScheme tokens, 1900-2100 Month+Year & Go-to-date pickers, view history,
/// bookmarks with notes, local notification reminders, and `.ics` import/export.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  static final _minDate = DateTime.utc(1900, 1, 1);
  static final _maxDate = DateTime.utc(2100, 12, 31);

  _CalendarViewMode _viewMode = _CalendarViewMode.month;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  String _searchQuery = '';

  bool _occursOnDay(CalendarEvent event, DateTime day) {
    final start = DateTime(
      event.startTime.toLocal().year,
      event.startTime.toLocal().month,
      event.startTime.toLocal().day,
    );
    final target = DateTime(day.year, day.month, day.day);
    if (target.isBefore(start)) return false;
    return switch (event.recurrenceRule) {
      'daily' => true,
      'weekly' => target.weekday == start.weekday,
      'monthly' => target.day == start.day,
      'yearly' => target.month == start.month && target.day == start.day,
      _ => isSameDay(start, target),
    };
  }

  Future<void> _selectDay(DateTime day, {bool logHistory = true}) async {
    final clamped = _clampToBounds(day);
    setState(() {
      _selectedDay = clamped;
      _focusedDay = clamped;
    });
    if (logHistory) {
      await ref.read(appDatabaseProvider).logCalendarHistory(
            kind: 'date',
            title: DateFormat('yMMMd').format(clamped),
            targetDate: clamped,
          );
    }
  }

  DateTime _clampToBounds(DateTime d) {
    if (d.year < 1900) return DateTime(1900, 1, 1);
    if (d.year > 2100) return DateTime(2100, 12, 31);
    return DateTime(d.year, d.month, d.day);
  }

  Future<void> _jumpToToday() => _selectDay(DateTime.now());

  Future<void> _openMonthYearPicker() async {
    var pickedYear = _focusedDay.year.clamp(1900, 2100);
    var pickedMonth = _focusedDay.month;
    final years = List<int>.generate(201, (i) => 1900 + i);
    final yearCtrl = ScrollController(
      initialScrollOffset: ((pickedYear - 1900) * 44.0).clamp(0.0, 9000.0),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return StatefulBuilder(
          builder: (ctx, setDlg) => AlertDialog(
            title: Text(
              'Select Month & Year',
              style: TextStyle(color: cs.onSurface),
            ),
            content: SizedBox(
              width: 340,
              height: 330,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Month',
                    style: Theme.of(ctx)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      childAspectRatio: 2.2,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemCount: 12,
                    itemBuilder: (_, idx) {
                      final m = idx + 1;
                      final selected = m == pickedMonth;
                      return ChoiceChip(
                        label: Text(DateFormat('MMM').format(DateTime(2024, m))),
                        selected: selected,
                        onSelected: (_) => setDlg(() => pickedMonth = m),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Year (1900–2100)',
                    style: Theme.of(ctx)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: cs.outlineVariant),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ListView.builder(
                        controller: yearCtrl,
                        itemExtent: 44,
                        itemCount: years.length,
                        itemBuilder: (_, idx) {
                          final y = years[idx];
                          final selected = y == pickedYear;
                          return ListTile(
                            dense: true,
                            selected: selected,
                            selectedTileColor: cs.primaryContainer,
                            title: Text(
                              '$y',
                              style: TextStyle(
                                color: selected
                                    ? cs.onPrimaryContainer
                                    : cs.onSurface,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                            trailing: selected
                                ? Icon(
                                    Icons.check_rounded,
                                    color: cs.onPrimaryContainer,
                                    size: 18,
                                  )
                                : null,
                            onTap: () => setDlg(() => pickedYear = y),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx, false);
                  _openGoToDateDialog();
                },
                child: const Text('Go to date…'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Apply'),
              ),
            ],
          ),
        );
      },
    );

    yearCtrl.dispose();
    if (confirmed == true && mounted) {
      final maxDay = DateTime(pickedYear, pickedMonth + 1, 0).day;
      final day = _selectedDay.day.clamp(1, maxDay);
      await _selectDay(DateTime(pickedYear, pickedMonth, day));
    }
  }

  Future<void> _openGoToDateDialog() async {
    final ctrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(_selectedDay),
    );
    String? errorText;

    final chosen = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Go to Date'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: 'Date (YYYY-MM-DD)',
                  hintText: '1900-01-01 to 2100-12-31',
                  errorText: errorText,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: _selectedDay,
                      firstDate: DateTime(1900, 1, 1),
                      lastDate: DateTime(2100, 12, 31),
                    );
                    if (picked != null) {
                      ctrl.text = DateFormat('yyyy-MM-dd').format(picked);
                      setDlg(() => errorText = null);
                    }
                  },
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: const Text('Pick from calendar'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = DateTime.tryParse(ctrl.text.trim());
                if (parsed == null || parsed.year < 1900 || parsed.year > 2100) {
                  setDlg(
                    () => errorText = 'Enter valid date (1900 to 2100)',
                  );
                  return;
                }
                Navigator.pop(ctx, parsed);
              },
              child: const Text('Go'),
            ),
          ],
        ),
      ),
    );

    ctrl.dispose();
    if (chosen != null && mounted) {
      await _selectDay(chosen);
    }
  }

  Future<void> _bookmarkDateOrEvent({
    required String kind,
    int? eventId,
    required String defaultLabel,
    required DateTime targetDate,
  }) async {
    final labelCtrl = TextEditingController(text: defaultLabel);
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Bookmark'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(
                labelText: 'Bookmark Label',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final label = labelCtrl.text.trim();
    final note = noteCtrl.text.trim();
    labelCtrl.dispose();
    noteCtrl.dispose();

    if (ok == true && label.isNotEmpty) {
      await ref.read(appDatabaseProvider).addCalendarBookmark(
            kind: kind,
            eventId: eventId,
            label: label,
            note: note,
            targetDate: targetDate,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bookmarked "$label"')),
        );
      }
    }
  }

  Future<void> _showEventEditor({CalendarEvent? existing}) async {
    if (existing != null) {
      await ref.read(appDatabaseProvider).logCalendarHistory(
            kind: 'event',
            eventId: existing.id,
            title: existing.title,
            targetDate: existing.startTime.toLocal(),
          );
    }
    if (!mounted) return;

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    var start = existing?.startTime.toLocal() ??
        DateTime(
          _selectedDay.year,
          _selectedDay.month,
          _selectedDay.day,
          9,
          0,
        );
    var recurrence = existing?.recurrenceRule ?? 'none';
    int? reminderMinutes = existing?.reminderMinutes ?? 10;

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'New Event' : 'Edit Event'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.access_time),
                  title: Text(DateFormat('yMMMd • HH:mm').format(start)),
                  onTap: () async {
                    final pickedTime = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.fromDateTime(start),
                    );
                    if (pickedTime != null) {
                      setModalState(() {
                        start = DateTime(
                          start.year,
                          start.month,
                          start.day,
                          pickedTime.hour,
                          pickedTime.minute,
                        );
                      });
                    }
                  },
                ),
                DropdownButtonFormField<String>(
                  initialValue: recurrence,
                  decoration: const InputDecoration(labelText: 'Repeat'),
                  items: const [
                    DropdownMenuItem(value: 'none', child: Text('Does not repeat')),
                    DropdownMenuItem(value: 'daily', child: Text('Daily')),
                    DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                    DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => recurrence = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  initialValue: reminderMinutes,
                  decoration: const InputDecoration(labelText: 'Reminder'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('No reminder')),
                    DropdownMenuItem(value: 0, child: Text('At start time')),
                    DropdownMenuItem(value: 10, child: Text('10 minutes before')),
                    DropdownMenuItem(value: 30, child: Text('30 minutes before')),
                    DropdownMenuItem(value: 60, child: Text('1 hour before')),
                  ],
                  onChanged: (v) => setModalState(() => reminderMinutes = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final title = titleCtrl.text.trim();
    final desc = descCtrl.text.trim();
    titleCtrl.dispose();
    descCtrl.dispose();
    if (save != true || title.isEmpty) return;

    final db = ref.read(appDatabaseProvider);
    final end = start.add(const Duration(hours: 1));
    int eventId;
    if (existing == null) {
      eventId = await db.into(db.calendarEvents).insert(
            CalendarEventsCompanion.insert(
              title: title,
              description: Value(desc),
              startTime: start.toUtc(),
              endTime: end.toUtc(),
              reminderMinutes: Value(reminderMinutes),
              recurrenceRule: Value(recurrence),
              createdAt: DateTime.now().toUtc(),
            ),
          );
    } else {
      eventId = existing.id;
      await (db.update(db.calendarEvents)..where((t) => t.id.equals(existing.id)))
          .write(
        CalendarEventsCompanion(
          title: Value(title),
          description: Value(desc),
          startTime: Value(start.toUtc()),
          endTime: Value(end.toUtc()),
          reminderMinutes: Value(reminderMinutes),
          recurrenceRule: Value(recurrence),
        ),
      );
    }

    final mins = reminderMinutes;
    if (mins != null) {
      final fireAt = start.subtract(Duration(minutes: mins));
      await ref.read(notificationServiceProvider).scheduleReminder(
            id: 5000 + eventId,
            moduleId: 'calendar',
            title: title,
            body: DateFormat('yMMMd HH:mm').format(start),
            scheduledAt: fireAt,
            route: '/tools/calendar',
          );
    }
  }

  Future<void> _exportIcs(List<CalendarEvent> events) async {
    final buf = StringBuffer()
      ..writeln('BEGIN:VCALENDAR')
      ..writeln('VERSION:2.0')
      ..writeln('PRODID:-//NEXORA//Calendar//EN');
    final fmt = DateFormat("yyyyMMdd'T'HHmmss'Z'");
    for (final e in events) {
      buf
        ..writeln('BEGIN:VEVENT')
        ..writeln('UID:nexora-${e.id}@nexora.local')
        ..writeln('DTSTART:${fmt.format(e.startTime.toUtc())}')
        ..writeln('DTEND:${fmt.format(e.endTime.toUtc())}')
        ..writeln('SUMMARY:${e.title.replaceAll('\n', ' ')}')
        ..writeln('DESCRIPTION:${e.description.replaceAll('\n', ' ')}')
        ..writeln('END:VEVENT');
    }
    buf.writeln('END:VCALENDAR');

    final docs = await getApplicationDocumentsDirectory();
    final outDir = Directory(p.join(docs.path, 'exports', 'calendar'));
    await outDir.create(recursive: true);
    final file = File(p.join(outDir.path, 'nexora_calendar.ics'));
    await file.writeAsString(buf.toString());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported ${events.length} events -> ${file.path}')),
      );
    }
  }

  Future<void> _importIcs() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Import .ics calendar file',
      type: FileType.custom,
      allowedExtensions: const ['ics'],
    );
    if (picked == null) return;
    final content = String.fromCharCodes(await picked.readAsBytes());
    final lines = content.split(RegExp(r'\r?\n'));
    final db = ref.read(appDatabaseProvider);

    String? summary;
    DateTime? dtStart;
    var count = 0;
    for (final line in lines) {
      if (line.startsWith('SUMMARY:')) {
        summary = line.substring('SUMMARY:'.length).trim();
      } else if (line.startsWith('DTSTART')) {
        final raw = line.split(':').last.trim();
        dtStart = DateTime.tryParse(raw.replaceFirstMapped(
          RegExp(r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})'),
          (m) => '${m[1]}-${m[2]}-${m[3]}T${m[4]}:${m[5]}:${m[6]}',
        ));
      } else if (line.trim() == 'END:VEVENT' && summary != null && dtStart != null) {
        await db.into(db.calendarEvents).insert(
              CalendarEventsCompanion.insert(
                title: summary,
                startTime: dtStart.toUtc(),
                endTime: dtStart.add(const Duration(hours: 1)).toUtc(),
                createdAt: DateTime.now().toUtc(),
              ),
            );
        count++;
        summary = null;
        dtStart = null;
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported $count event(s) from .ics')),
      );
    }
  }

  Future<void> _openHistoryScreen() async {
    final chosenDate = await Navigator.of(context).push<DateTime>(
      MaterialPageRoute<DateTime>(
        builder: (_) => const CalendarHistoryScreen(),
      ),
    );
    if (chosenDate != null && mounted) {
      await _selectDay(chosenDate, logHistory: false);
    }
  }

  Future<void> _openBookmarksScreen() async {
    final chosenDate = await Navigator.of(context).push<DateTime>(
      MaterialPageRoute<DateTime>(
        builder: (_) => const CalendarBookmarksScreen(),
      ),
    );
    if (chosenDate != null && mounted) {
      await _selectDay(chosenDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final eventsStream = db.select(db.calendarEvents).watch();
    final cs = Theme.of(context).colorScheme;

    return StreamBuilder<List<CalendarEvent>>(
      stream: eventsStream,
      builder: (context, snap) {
        final allEvents = snap.data ?? const <CalendarEvent>[];
        final dayEvents = allEvents.where((e) {
          final matchesDay = _occursOnDay(e, _selectedDay);
          if (!matchesDay) return false;
          if (_searchQuery.isEmpty) return true;
          return e.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              e.description.toLowerCase().contains(_searchQuery.toLowerCase());
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Calendar'),
            actions: [
              IconButton(
                tooltip: 'Today',
                onPressed: _jumpToToday,
                icon: const Icon(Icons.today_rounded),
              ),
              IconButton(
                tooltip: 'Go to date',
                onPressed: _openGoToDateDialog,
                icon: const Icon(Icons.event_repeat_rounded),
              ),
              IconButton(
                tooltip: 'Bookmarks',
                onPressed: _openBookmarksScreen,
                icon: const Icon(Icons.bookmarks_outlined),
              ),
              IconButton(
                tooltip: 'History',
                onPressed: _openHistoryScreen,
                icon: const Icon(Icons.history_rounded),
              ),
              PopupMenuButton<String>(
                tooltip: 'ICS tools',
                onSelected: (v) {
                  if (v == 'import') _importIcs();
                  if (v == 'export') _exportIcs(allEvents);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'import', child: Text('Import .ics')),
                  PopupMenuItem(value: 'export', child: Text('Export .ics')),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showEventEditor(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Event'),
          ),
          body: SafeArea(
            child: ResponsivePageContainer(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 84),
                children: [
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (ctx, constraints) {
                      final searchField = TextField(
                        onChanged: (v) =>
                            setState(() => _searchQuery = v.trim()),
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Search events...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      );
                      final fmtBtn = SegmentedButton<_CalendarViewMode>(
                        segments: [
                          for (final mode in _CalendarViewMode.values)
                            ButtonSegment<_CalendarViewMode>(
                              value: mode,
                              label: Text(mode.label),
                            ),
                        ],
                        selected: {_viewMode},
                        onSelectionChanged: (s) =>
                            setState(() => _viewMode = s.first),
                      );
                      if (constraints.maxWidth < 540) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            searchField,
                            const SizedBox(height: 8),
                            fmtBtn,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: searchField),
                          const SizedBox(width: 8),
                          fmtBtn,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  if (_viewMode != _CalendarViewMode.day)
                    legacy_material.Material(
                      type: legacy_material.MaterialType.transparency,
                      child: TableCalendar<CalendarEvent>(
                        firstDay: _minDate,
                        lastDay: _maxDate,
                        focusedDay: _focusedDay,
                        calendarFormat: _viewMode == _CalendarViewMode.week
                            ? CalendarFormat.week
                            : CalendarFormat.month,
                        selectedDayPredicate: (day) =>
                            isSameDay(_selectedDay, day),
                        eventLoader: (day) => allEvents
                            .where((e) => _occursOnDay(e, day))
                            .toList(),
                        onDaySelected: (selected, focused) =>
                            _selectDay(selected),
                        onPageChanged: (focused) =>
                            setState(() => _focusedDay = focused),
                        onHeaderTapped: (_) => _openMonthYearPicker(),
                        headerStyle: HeaderStyle(
                          formatButtonVisible: false,
                          titleCentered: true,
                          titleTextStyle: TextStyle(
                            color: cs.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                          leftChevronIcon: Icon(
                            Icons.chevron_left_rounded,
                            color: cs.onSurface,
                          ),
                          rightChevronIcon: Icon(
                            Icons.chevron_right_rounded,
                            color: cs.onSurface,
                          ),
                        ),
                        daysOfWeekStyle: DaysOfWeekStyle(
                          weekdayStyle: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                          weekendStyle: TextStyle(
                            color: cs.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        calendarStyle: CalendarStyle(
                          defaultTextStyle: TextStyle(color: cs.onSurface),
                          weekendTextStyle:
                              TextStyle(color: cs.onSurfaceVariant),
                          outsideTextStyle: TextStyle(
                            color: cs.onSurfaceVariant.withValues(alpha: 0.45),
                          ),
                          selectedDecoration: BoxDecoration(
                            color: cs.primary,
                            shape: BoxShape.circle,
                          ),
                          selectedTextStyle: TextStyle(
                            color: cs.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          todayDecoration: BoxDecoration(
                            color: cs.secondaryContainer,
                            shape: BoxShape.circle,
                          ),
                          todayTextStyle: TextStyle(
                            color: cs.onSecondaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                          markerDecoration: BoxDecoration(
                            color: cs.tertiary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        calendarBuilders: CalendarBuilders(
                          headerTitleBuilder: (context, day) => InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _openMonthYearPicker,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      DateFormat('MMMM yyyy').format(day),
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: cs.onSurface,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_drop_down_rounded,
                                    color: cs.primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            InkWell(
                              onTap: _openMonthYearPicker,
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Text(
                                  DateFormat('EEEE, yMMMd')
                                      .format(_selectedDay),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(color: cs.onSurface),
                                ),
                              ),
                            ),
                            Wrap(
                              spacing: 4,
                              children: [
                                IconButton(
                                  tooltip: 'Previous day',
                                  onPressed: () => _selectDay(
                                    _selectedDay.subtract(
                                      const Duration(days: 1),
                                    ),
                                  ),
                                  icon: const Icon(Icons.chevron_left_rounded),
                                ),
                                IconButton(
                                  tooltip: 'Next day',
                                  onPressed: () => _selectDay(
                                    _selectedDay.add(const Duration(days: 1)),
                                  ),
                                  icon:
                                      const Icon(Icons.chevron_right_rounded),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          DateFormat('EEE, yMMMd').format(_selectedDay),
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(color: cs.onSurface),
                        ),
                        TextButton.icon(
                          onPressed: () => _bookmarkDateOrEvent(
                            kind: 'date',
                            defaultLabel:
                                DateFormat('yMMMd').format(_selectedDay),
                            targetDate: _selectedDay,
                          ),
                          icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                          label: const Text('Bookmark Date'),
                        ),
                      ],
                    ),
                  ),
                  if (dayEvents.isEmpty)
                    NexoraEmptyState(
                      icon: Icons.event_available_outlined,
                      title: DateFormat('yMMMd').format(_selectedDay),
                      message: 'No events scheduled for this day.',
                    )
                  else
                    for (final ev in dayEvents)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: const Icon(Icons.event_note_outlined),
                            title: Text(ev.title),
                            subtitle: Text(
                              '${DateFormat('HH:mm').format(ev.startTime.toLocal())}'
                              '${ev.recurrenceRule != 'none' ? ' • ${ev.recurrenceRule}' : ''}'
                              '${ev.description.isEmpty ? '' : ' • ${ev.description}'}',
                            ),
                            trailing: Wrap(
                              spacing: 0,
                              children: [
                                IconButton(
                                  tooltip: 'Bookmark event',
                                  icon: const Icon(Icons.bookmark_add_outlined),
                                  onPressed: () => _bookmarkDateOrEvent(
                                    kind: 'event',
                                    eventId: ev.id,
                                    defaultLabel: ev.title,
                                    targetDate: ev.startTime.toLocal(),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete event',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => (db.delete(db.calendarEvents)
                                        ..where((t) => t.id.equals(ev.id)))
                                      .go(),
                                ),
                              ],
                            ),
                            onTap: () => _showEventEditor(existing: ev),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// History view listing previously inspected calendar dates & events.
class CalendarHistoryScreen extends ConsumerWidget {
  const CalendarHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    final cs = Theme.of(context).colorScheme;
    return StreamBuilder<List<CalendarHistoryData>>(
      stream: db.watchCalendarHistory(),
      builder: (context, snap) {
        final items = snap.data ?? const <CalendarHistoryData>[];
        return Scaffold(
          appBar: AppBar(
            title: const Text('Calendar History'),
            actions: [
              if (items.isNotEmpty)
                IconButton(
                  tooltip: 'Clear all history',
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Clear all history?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Clear All'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) await db.clearCalendarHistory();
                  },
                ),
            ],
          ),
          body: items.isEmpty
              ? const NexoraEmptyState(
                  icon: Icons.history_rounded,
                  title: 'No History Yet',
                  message:
                      'Dates you select and events you inspect appear here with timestamps.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Dismissible(
                      key: ValueKey('cal_hist_${item.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(
                          color: cs.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.delete_outline,
                          color: cs.onErrorContainer,
                        ),
                      ),
                      onDismissed: (_) =>
                          db.deleteCalendarHistoryEntry(item.id),
                      child: Card(
                        child: ListTile(
                          leading: Icon(
                            item.kind == 'event'
                                ? Icons.event_note_outlined
                                : Icons.calendar_today_outlined,
                          ),
                          title: Text(item.title),
                          subtitle: Text(
                            'Viewed ${DateFormat('yMMMd • HH:mm').format(item.viewedAt.toLocal())}',
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove item',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () =>
                                db.deleteCalendarHistoryEntry(item.id),
                          ),
                          onTap: () => Navigator.pop(
                            context,
                            item.targetDate.toLocal(),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// Bookmarked dates & events with rename, notes, and delete support.
class CalendarBookmarksScreen extends ConsumerWidget {
  const CalendarBookmarksScreen({super.key});

  Future<void> _editBookmark(
    BuildContext context,
    AppDatabase db,
    CalendarBookmark bookmark,
  ) async {
    final labelCtrl = TextEditingController(text: bookmark.label);
    final noteCtrl = TextEditingController(text: bookmark.note);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Bookmark'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(
                labelText: 'Label',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Note',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final label = labelCtrl.text.trim();
    final note = noteCtrl.text.trim();
    labelCtrl.dispose();
    noteCtrl.dispose();
    if (saved == true && label.isNotEmpty) {
      await db.updateCalendarBookmark(bookmark.id, label: label, note: note);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    final cs = Theme.of(context).colorScheme;
    return StreamBuilder<List<CalendarBookmark>>(
      stream: db.watchCalendarBookmarks(),
      builder: (context, snap) {
        final bookmarks = snap.data ?? const <CalendarBookmark>[];
        return Scaffold(
          appBar: AppBar(title: const Text('Calendar Bookmarks')),
          body: bookmarks.isEmpty
              ? const NexoraEmptyState(
                  icon: Icons.bookmarks_outlined,
                  title: 'No Bookmarks',
                  message:
                      'Bookmark important dates or events from the Calendar screen.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: bookmarks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final bm = bookmarks[index];
                    return Dismissible(
                      key: ValueKey('cal_bm_${bm.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(
                          color: cs.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.delete_outline,
                          color: cs.onErrorContainer,
                        ),
                      ),
                      onDismissed: (_) => db.deleteCalendarBookmark(bm.id),
                      child: Card(
                        child: ListTile(
                          leading: const Icon(Icons.bookmark_rounded),
                          title: Text(bm.label),
                          subtitle: Text(
                            '${DateFormat('yMMMd').format(bm.targetDate.toLocal())}'
                            '${bm.note.isEmpty ? '' : ' • ${bm.note}'}',
                          ),
                          trailing: Wrap(
                            spacing: 0,
                            children: [
                              IconButton(
                                tooltip: 'Rename / Edit note',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () =>
                                    _editBookmark(context, db, bm),
                              ),
                              IconButton(
                                tooltip: 'Delete bookmark',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    db.deleteCalendarBookmark(bm.id),
                              ),
                            ],
                          ),
                          onTap: () => Navigator.pop(
                            context,
                            bm.targetDate.toLocal(),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
