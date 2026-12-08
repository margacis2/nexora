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

/// Offline calendar supporting Month, Two-Week/Week, and Day views, recurring
/// events, local notification reminders, search, and `.ics` import/export.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  CalendarFormat _format = CalendarFormat.month;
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

  Future<void> _showEventEditor({CalendarEvent? existing}) async {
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

    if (reminderMinutes != null) {
      final fireAt = start.subtract(Duration(minutes: reminderMinutes!));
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

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final eventsStream = db.select(db.calendarEvents).watch();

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
                tooltip: 'Import .ics',
                onPressed: _importIcs,
                icon: const Icon(Icons.file_open_outlined),
              ),
              IconButton(
                tooltip: 'Export .ics',
                onPressed: () => _exportIcs(allEvents),
                icon: const Icon(Icons.ios_share_rounded),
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
                      final fmtBtn = SegmentedButton<CalendarFormat>(
                        segments: const [
                          ButtonSegment(
                            value: CalendarFormat.month,
                            label: Text('Month'),
                          ),
                          ButtonSegment(
                            value: CalendarFormat.twoWeeks,
                            label: Text('2W'),
                          ),
                          ButtonSegment(
                            value: CalendarFormat.week,
                            label: Text('Week'),
                          ),
                        ],
                        selected: {_format},
                        onSelectionChanged: (s) =>
                            setState(() => _format = s.first),
                      );
                      if (constraints.maxWidth < 500) {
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
                  const SizedBox(height: 6),
                  legacy_material.Material(
                    type: legacy_material.MaterialType.transparency,
                    child: TableCalendar<CalendarEvent>(
                      firstDay: DateTime.utc(2020, 1, 1),
                      lastDay: DateTime.utc(2035, 12, 31),
                      focusedDay: _focusedDay,
                      calendarFormat: _format,
                      selectedDayPredicate: (day) =>
                          isSameDay(_selectedDay, day),
                      eventLoader: (day) =>
                          allEvents.where((e) => _occursOnDay(e, day)).toList(),
                      onDaySelected: (selected, focused) {
                        setState(() {
                          _selectedDay = selected;
                          _focusedDay = focused;
                        });
                      },
                      onFormatChanged: (fmt) => setState(() => _format = fmt),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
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
                            trailing: IconButton(
                              tooltip: 'Delete event',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => (db.delete(db.calendarEvents)
                                    ..where((t) => t.id.equals(ev.id)))
                                  .go(),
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
