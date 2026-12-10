import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Offline notes workspace with tags, pinning, local search, and plain/Markdown
/// structured viewing.
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  String _query = '';

  Future<void> _openEditor({NoteEntry? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    final tagsCtrl = TextEditingController(text: existing?.tags ?? '');
    var pinned = existing?.isPinned ?? false;
    var previewMode = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: NexoraTokens.spaceMd,
            right: NexoraTokens.spaceMd,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + NexoraTokens.spaceMd,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        existing == null ? 'New Note' : 'Edit Note',
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: previewMode ? 'Edit' : 'Markdown Preview',
                      icon: Icon(
                        previewMode
                            ? Icons.edit_outlined
                            : Icons.preview_outlined,
                      ),
                      onPressed: () =>
                          setModalState(() => previewMode = !previewMode),
                    ),
                    IconButton(
                      tooltip: pinned ? 'Unpin' : 'Pin',
                      icon: Icon(
                        pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                      ),
                      onPressed: () => setModalState(() => pinned = !pinned),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (previewMode) ...[
                  Text(
                    titleCtrl.text.isEmpty ? 'Untitled' : titleCtrl.text,
                    style: Theme.of(ctx).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  _SimpleMarkdownPreview(markdown: contentCtrl.text),
                ] else ...[
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: tagsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tags (comma-separated)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: contentCtrl,
                    maxLines: 8,
                    decoration: const InputDecoration(
                      labelText: 'Content (Markdown supported)',
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final title = titleCtrl.text.trim();
    final content = contentCtrl.text;
    final tags = tagsCtrl.text.trim();
    titleCtrl.dispose();
    contentCtrl.dispose();
    tagsCtrl.dispose();
    if (saved != true) return;

    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now().toUtc();
    if (existing == null) {
      await db.into(db.noteEntries).insert(
            NoteEntriesCompanion.insert(
              title: title.isEmpty ? 'Untitled Note' : title,
              content: content,
              tags: Value(tags),
              isPinned: Value(pinned),
              createdAt: now,
              updatedAt: now,
            ),
          );
    } else {
      await (db.update(db.noteEntries)..where((t) => t.id.equals(existing.id)))
          .write(
        NoteEntriesCompanion(
          title: Value(title.isEmpty ? 'Untitled Note' : title),
          content: Value(content),
          tags: Value(tags),
          isPinned: Value(pinned),
          updatedAt: Value(now),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final stream = (db.select(db.noteEntries)
          ..orderBy([
            (t) => OrderingTerm(expression: t.isPinned, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
          ]))
        .watch();

    return NexoraScaffold(
      moduleId: 'notes',
      title: 'Notes',
      subtitle: 'Encrypted local Markdown notes',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Note'),
      ),
      body: SafeArea(
        child: ResponsivePageContainer(
          child: Column(
            children: [
              const SizedBox(height: 8),
              TextField(
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Search notes or tags...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: StreamBuilder<List<NoteEntry>>(
                  stream: stream,
                  builder: (context, snap) {
                    final all = snap.data ?? const [];
                    final filtered = _query.isEmpty
                        ? all
                        : all
                            .where(
                              (n) =>
                                  n.title.toLowerCase().contains(_query) ||
                                  n.content.toLowerCase().contains(_query) ||
                                  n.tags.toLowerCase().contains(_query),
                            )
                            .toList();
                    if (filtered.isEmpty) {
                      return const Center(
                        child: NexoraEmptyState(
                          icon: Icons.sticky_note_2_outlined,
                          title: 'No notes yet',
                          message:
                              'Create offline notes with Markdown formatting, tags, and local search indexing.',
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 84),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final note = filtered[idx];
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              note.isPinned
                                  ? Icons.push_pin_rounded
                                  : Icons.notes_rounded,
                              color: note.isPinned
                                  ? Theme.of(context).colorScheme.primary
                                  : null,
                            ),
                            title: Text(
                              note.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${note.tags.isEmpty ? '' : '[${note.tags}] '}${note.content.replaceAll('\n', ' ')}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (act) async {
                                if (act == 'share') {
                                  await SharePlus.instance.share(
                                    ShareParams(
                                      title: note.title,
                                      text: '${note.title}\n\n${note.content}',
                                    ),
                                  );
                                } else if (act == 'delete') {
                                  await (db.delete(db.noteEntries)
                                        ..where((t) => t.id.equals(note.id)))
                                      .go();
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'share', child: Text('Share')),
                                PopupMenuItem(value: 'delete', child: Text('Delete')),
                              ],
                            ),
                            onTap: () => _openEditor(existing: note),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SimpleMarkdownPreview extends StatelessWidget {
  const _SimpleMarkdownPreview({required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lines = markdown.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          if (line.startsWith('# '))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                line.substring(2),
                style: theme.textTheme.titleLarge,
              ),
            )
          else if (line.startsWith('## '))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                line.substring(3),
                style: theme.textTheme.titleMedium,
              ),
            )
          else if (line.startsWith('- ') || line.startsWith('* '))
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 2),
              child: Text('• ${line.substring(2)}'),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(line),
            ),
      ],
    );
  }
}
