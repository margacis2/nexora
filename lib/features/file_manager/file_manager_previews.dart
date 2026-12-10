import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/design/design_system.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'file_manager_models.dart';

/// Shared colored badge + lazy cached native thumbnail visual for any [NativeFileEntry].
class FileEntryVisual extends StatefulWidget {
  const FileEntryVisual({
    super.key,
    required this.entry,
    required this.thumbnailLoader,
    this.size = 40,
    this.preferThumbnail = true,
  });

  final NativeFileEntry entry;
  final Future<Uint8List?> Function(String path) thumbnailLoader;
  final double size;
  final bool preferThumbnail;

  @override
  State<FileEntryVisual> createState() => _FileEntryVisualState();
}

class _FileEntryVisualState extends State<FileEntryVisual> {
  Uint8List? _bytes;

  bool get _supportsThumb =>
      widget.preferThumbnail &&
      !widget.entry.isDirectory &&
      (widget.entry.kind == FileEntryKind.image ||
          widget.entry.kind == FileEntryKind.video ||
          widget.entry.kind == FileEntryKind.pdf ||
          widget.entry.kind == FileEntryKind.apk);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(FileEntryVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry.path != widget.entry.path ||
        oldWidget.preferThumbnail != widget.preferThumbnail) {
      _bytes = null;
      _load();
    }
  }

  Future<void> _load() async {
    if (!_supportsThumb) return;
    final bytes = await widget.thumbnailLoader(widget.entry.path);
    if (mounted && bytes != null && bytes.isNotEmpty) {
      setState(() => _bytes = bytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = iconAndColorForEntry(widget.entry);
    if (_bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          _bytes!,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _iconBadge(icon, color),
        ),
      );
    }
    return _iconBadge(icon, color);
  }

  Widget _iconBadge(IconData icon, Color color) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, color: color, size: widget.size * 0.56),
          if (widget.entry.isRestricted)
            Positioned(
              right: 2,
              bottom: 2,
              child: Icon(
                Icons.lock_rounded,
                size: widget.size * 0.3,
                color: color,
              ),
            )
          else if (widget.entry.isSymlink)
            Positioned(
              right: 2,
              bottom: 2,
              child: Icon(
                Icons.link_rounded,
                size: widget.size * 0.3,
                color: color,
              ),
            ),
        ],
      ),
    );
  }
}

(IconData, Color) iconAndColorForEntry(NativeFileEntry entry) {
  if (entry.isDirectory) {
    return (
      entry.isRestricted ? Icons.folder_off_outlined : Icons.folder_rounded,
      const Color(0xFF0EA5E9),
    );
  }
  return switch (entry.kind) {
    FileEntryKind.image => (Icons.image_outlined, const Color(0xFFEC4899)),
    FileEntryKind.video => (Icons.movie_outlined, const Color(0xFF8B5CF6)),
    FileEntryKind.audio => (Icons.music_note_outlined, const Color(0xFF06B6D4)),
    FileEntryKind.pdf => (Icons.picture_as_pdf_outlined, const Color(0xFFEA580C)),
    FileEntryKind.archive => (Icons.folder_zip_outlined, const Color(0xFFE11D48)),
    FileEntryKind.apk => (Icons.android_rounded, const Color(0xFF65A30D)),
    FileEntryKind.code => (Icons.code_rounded, const Color(0xFF10B981)),
    FileEntryKind.document => (Icons.description_outlined, const Color(0xFFF59E0B)),
    _ => (Icons.insert_drive_file_outlined, const Color(0xFF64748B)),
  };
}

/// Swipeable in-app Image Gallery Preview with pinch-zoom, wallpaper, share & info.
class FileImageGalleryScreen extends StatefulWidget {
  const FileImageGalleryScreen({
    super.key,
    required this.images,
    required this.initialIndex,
    required this.onShare,
    required this.onSetWallpaper,
    required this.onShowProperties,
  });

  final List<NativeFileEntry> images;
  final int initialIndex;
  final ValueChanged<NativeFileEntry> onShare;
  final ValueChanged<NativeFileEntry> onSetWallpaper;
  final ValueChanged<NativeFileEntry> onShowProperties;

  @override
  State<FileImageGalleryScreen> createState() => _FileImageGalleryScreenState();
}

class _FileImageGalleryScreenState extends State<FileImageGalleryScreen> {
  late final PageController _pageCtrl =
      PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.images[_index.clamp(0, widget.images.length - 1)];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Text(
          current.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Set as Wallpaper',
            onPressed: () => widget.onSetWallpaper(current),
            icon: const Icon(Icons.wallpaper_rounded),
          ),
          IconButton(
            tooltip: 'Properties & EXIF',
            onPressed: () => widget.onShowProperties(current),
            icon: const Icon(Icons.info_outline_rounded),
          ),
          IconButton(
            tooltip: 'Share',
            onPressed: () => widget.onShare(current),
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pageCtrl,
        itemCount: widget.images.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) {
          final item = widget.images[i];
          return InteractiveViewer(
            minScale: 1.0,
            maxScale: 5.0,
            child: Center(
              child: Image.file(
                File(item.path),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Text(
                  'Unable to decode image.',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Built-in lightweight text / code / markdown / JSON viewer and editor.
class FileTextEditorScreen extends StatefulWidget {
  const FileTextEditorScreen({
    super.key,
    required this.entry,
    required this.initialContent,
  });

  final NativeFileEntry entry;
  final String initialContent;

  @override
  State<FileTextEditorScreen> createState() => _FileTextEditorScreenState();
}

class _FileTextEditorScreenState extends State<FileTextEditorScreen> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialContent);
  bool _dirty = false;
  bool _saving = false;
  String? _status;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await File(widget.entry.path).writeAsString(_ctrl.text);
      if (mounted) {
        setState(() {
          _dirty = false;
          _status = 'Saved changes';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Save failed: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry.name),
        actions: [
          if (_dirty)
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Save'),
            ),
        ],
      ),
      body: Column(
        children: [
          if (_status != null)
            MaterialBanner(
              content: Text(_status!),
              actions: [
                TextButton(
                  onPressed: () => setState(() => _status = null),
                  child: const Text('OK'),
                ),
              ],
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _ctrl,
                maxLines: null,
                expands: true,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) {
                  if (!_dirty) setState(() => _dirty = true);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive Storage Search view powered by background native `searchFiles`
/// with progress stream, cancel, kind/size filters, and recent searches.
class FileSearchView extends StatefulWidget {
  const FileSearchView({
    super.key,
    required this.state,
    required this.onRunSearch,
    required this.onCancelSearch,
    required this.onTapResult,
    required this.thumbnailLoader,
  });

  final FileManagerState state;
  final void Function({
    required String query,
    FileEntryKind? kind,
    int minSizeBytes,
  }) onRunSearch;
  final VoidCallback onCancelSearch;
  final ValueChanged<NativeFileEntry> onTapResult;
  final Future<Uint8List?> Function(String path) thumbnailLoader;

  @override
  State<FileSearchView> createState() => _FileSearchViewState();
}

class _FileSearchViewState extends State<FileSearchView> {
  final TextEditingController _queryCtrl = TextEditingController();
  FileEntryKind? _kind;
  int _minSize = 0;

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mod = ModuleTheme.of(context).paletteFor('file_manager');
    return ResponsivePageContainer(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _queryCtrl,
                        decoration: InputDecoration(
                          hintText: 'Search files & folders...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _queryCtrl.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _queryCtrl.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.clear_rounded),
                                )
                              : null,
                        ),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (q) => widget.onRunSearch(
                          query: q,
                          kind: _kind,
                          minSizeBytes: _minSize,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: widget.state.searching
                          ? widget.onCancelSearch
                          : () => widget.onRunSearch(
                                query: _queryCtrl.text,
                                kind: _kind,
                                minSizeBytes: _minSize,
                              ),
                      child: Text(widget.state.searching ? 'Cancel' : 'Find'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      NexoraChip(
                        label: 'All',
                        selected: _kind == null && _minSize == 0,
                        onSelected: () => setState(() {
                          _kind = null;
                          _minSize = 0;
                        }),
                      ),
                      const SizedBox(width: 6),
                      NexoraChip(
                        label: 'Images',
                        selected: _kind == FileEntryKind.image,
                        onSelected: () => setState(() => _kind = FileEntryKind.image),
                      ),
                      const SizedBox(width: 6),
                      NexoraChip(
                        label: 'Videos',
                        selected: _kind == FileEntryKind.video,
                        onSelected: () => setState(() => _kind = FileEntryKind.video),
                      ),
                      const SizedBox(width: 6),
                      NexoraChip(
                        label: 'Docs',
                        selected: _kind == FileEntryKind.document,
                        onSelected: () => setState(() => _kind = FileEntryKind.document),
                      ),
                      const SizedBox(width: 6),
                      NexoraChip(
                        label: 'APKs',
                        selected: _kind == FileEntryKind.apk,
                        onSelected: () => setState(() => _kind = FileEntryKind.apk),
                      ),
                      const SizedBox(width: 6),
                      NexoraChip(
                        label: '> 10 MB',
                        selected: _minSize > 0,
                        onSelected: () => setState(
                          () => _minSize = _minSize > 0 ? 0 : 10 * 1024 * 1024,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.state.recentSearches.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: widget.state.recentSearches
                        .map(
                          (r) => ActionChip(
                            avatar: Icon(Icons.history_rounded, size: 15, color: mod.accent),
                            label: Text(r),
                            onPressed: () {
                              _queryCtrl.text = r;
                              widget.onRunSearch(
                                query: r,
                                kind: _kind,
                                minSizeBytes: _minSize,
                              );
                            },
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (widget.state.searching) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(),
                  const SizedBox(height: 4),
                  Text(
                    'Scanning on native thread: ${widget.state.searchScannedCount} entries checked...',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: widget.state.searchResults.isEmpty
                ? Center(
                    child: NexoraEmptyState(
                      icon: Icons.manage_search_rounded,
                      title: widget.state.searching
                          ? 'Searching storage...'
                          : 'Search Everything',
                      message:
                          'Search across folders by filename, file type, or size in a native background thread.',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 88),
                    itemCount: widget.state.searchResults.length,
                    itemBuilder: (ctx, i) {
                      final entry = widget.state.searchResults[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: NexoraTile(
                          leading: FileEntryVisual(
                            entry: entry,
                            thumbnailLoader: widget.thumbnailLoader,
                          ),
                          title: entry.name,
                          subtitle:
                              '${formatFileBytes(entry.sizeBytes)} • ${entry.path}',
                          onTap: () => widget.onTapResult(entry),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Storage Analyzer + SHA-256 Duplicate Finder + Review-Before-Delete Junk Cleaner.
class FileAnalyzerView extends StatefulWidget {
  const FileAnalyzerView({
    super.key,
    required this.state,
    required this.onRunAnalyze,
    required this.onCancelAnalyze,
    required this.onMovePathsToTrash,
    required this.onOpenEntry,
    required this.thumbnailLoader,
  });

  final FileManagerState state;
  final VoidCallback onRunAnalyze;
  final VoidCallback onCancelAnalyze;
  final ValueChanged<List<String>> onMovePathsToTrash;
  final ValueChanged<NativeFileEntry> onOpenEntry;
  final Future<Uint8List?> Function(String path) thumbnailLoader;

  @override
  State<FileAnalyzerView> createState() => _FileAnalyzerViewState();
}

class _FileAnalyzerViewState extends State<FileAnalyzerView> {
  final Set<String> _selectedCleanupPaths = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mod = ModuleTheme.of(context).paletteFor('file_manager');
    final res = widget.state.analyzeResult;

    return ResponsivePageContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 92),
        children: [
          NexoraCard(
            accentColor: mod.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.analytics_outlined, color: mod.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Storage Analyzer & Junk Cleaner',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  res == null
                      ? 'Scan for largest folders, duplicate files (SHA-256), and safe-to-clean temp/cache files.'
                      : 'Reclaimable found: ${formatFileBytes(res.totalReclaimableBytes)}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                if (widget.state.analyzing)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LinearProgressIndicator(),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: widget.onCancelAnalyze,
                        icon: const Icon(Icons.stop_rounded, size: 18),
                        label: const Text('Cancel Scan'),
                      ),
                    ],
                  )
                else
                  FilledButton.icon(
                    onPressed: widget.onRunAnalyze,
                    icon: const Icon(Icons.radar_rounded, size: 18),
                    label: Text(res == null ? 'Analyze Storage' : 'Re-Scan'),
                  ),
              ],
            ),
          ),

          if (res != null) ...[
            if (res.largestFolders.isNotEmpty) ...[
              const SizedBox(height: 16),
              const NexoraSectionHeader(title: 'Largest Folders'),
              const SizedBox(height: 8),
              ...res.largestFolders.take(8).map((dir) {
                final topSize =
                    res.largestFolders.first.sizeBytes.clamp(1, 1 << 60);
                final frac = (dir.sizeBytes / topSize).clamp(0.03, 1.0);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NexoraCard(
                    padding: const EdgeInsets.all(10),
                    onTap: () => widget.onOpenEntry(dir),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                dir.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              formatFileBytes(dir.sizeBytes),
                              style: theme.textTheme.labelMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(value: frac),
                      ],
                    ),
                  ),
                );
              }),
            ],

            if (res.duplicates.isNotEmpty) ...[
              const SizedBox(height: 16),
              const NexoraSectionHeader(title: 'Exact Duplicates (SHA-256)'),
              const SizedBox(height: 8),
              ...res.duplicates.take(15).map((grp) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NexoraCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${grp.files.length} copies • ${formatFileBytes(grp.sizeBytes)} each',
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                // Keep first file, trash copies cleanly
                                final copies =
                                    grp.files.skip(1).map((f) => f.path).toList();
                                widget.onMovePathsToTrash(copies);
                              },
                              child: const Text('Clean Copies'),
                            ),
                          ],
                        ),
                        ...grp.files.map(
                          (f) => Text(
                            f.path,
                            style: theme.textTheme.labelSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],

            const SizedBox(height: 16),
            NexoraSectionHeader(
              title: 'Junk & Cache (${res.junkFiles.length})',
              actionLabel: _selectedCleanupPaths.isNotEmpty
                  ? 'Trash (${_selectedCleanupPaths.length})'
                  : res.junkFiles.isNotEmpty
                      ? 'Select All'
                      : null,
              onAction: _selectedCleanupPaths.isNotEmpty
                  ? () {
                      final paths = _selectedCleanupPaths.toList();
                      _selectedCleanupPaths.clear();
                      widget.onMovePathsToTrash(paths);
                    }
                  : res.junkFiles.isNotEmpty
                      ? () => setState(() {
                            _selectedCleanupPaths.addAll(
                              res.junkFiles.map((e) => e.path),
                            );
                          })
                      : null,
            ),
            const SizedBox(height: 8),
            if (res.junkFiles.isEmpty)
              const NexoraCard(
                child: Text('No leftover temp files, .thumbnails, or empty folders detected.'),
              )
            else
              ...res.junkFiles.take(60).map((f) {
                final checked = _selectedCleanupPaths.contains(f.path);
                return CheckboxListTile(
                  value: checked,
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      _selectedCleanupPaths.add(f.path);
                    } else {
                      _selectedCleanupPaths.remove(f.path);
                    }
                  }),
                  title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    '${formatFileBytes(f.sizeBytes)} • ${f.path}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }),

            if (res.largestFiles.isNotEmpty) ...[
              const SizedBox(height: 16),
              const NexoraSectionHeader(title: 'Largest Files'),
              const SizedBox(height: 8),
              ...res.largestFiles.take(15).map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: NexoraTile(
                        leading: FileEntryVisual(
                          entry: f,
                          thumbnailLoader: widget.thumbnailLoader,
                        ),
                        title: f.name,
                        subtitle: '${formatFileBytes(f.sizeBytes)} • ${f.path}',
                        onTap: () => widget.onOpenEntry(f),
                      ),
                    ),
                  ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Recycle Bin (`.nexora_trash`) with 30-day auto-expiry, Restore & Delete Forever.
class FileTrashView extends StatelessWidget {
  const FileTrashView({
    super.key,
    required this.items,
    required this.onRestoreAll,
    required this.onRestoreOne,
    required this.onDeleteForever,
    required this.onEmptyTrash,
  });

  final List<TrashEntryRecord> items;
  final VoidCallback onRestoreAll;
  final ValueChanged<TrashEntryRecord> onRestoreOne;
  final ValueChanged<TrashEntryRecord> onDeleteForever;
  final VoidCallback onEmptyTrash;

  @override
  Widget build(BuildContext context) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return ResponsivePageContainer(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${items.length} item(s) • auto-purged after 30 days',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (items.isNotEmpty) ...[
                    TextButton(
                      onPressed: onRestoreAll,
                      child: const Text('Restore All'),
                    ),
                    OutlinedButton(
                      onPressed: onEmptyTrash,
                      child: const Text('Empty'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: NexoraEmptyState(
                      icon: Icons.delete_sweep_outlined,
                      title: 'Recycle Bin Empty',
                      message:
                          'Deleted files wait here safely for 30 days so you can undo mistakes anytime.',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 88),
                    itemCount: items.length,
                    itemBuilder: (ctx, i) {
                      final rec = items[i];
                      final daysLeft =
                          ((rec.expiresAtMs - nowMs) / (24 * 3600 * 1000))
                              .ceil()
                              .clamp(0, 30);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: NexoraCard(
                          child: Row(
                            children: [
                              Icon(
                                rec.isDirectory
                                    ? Icons.folder_outlined
                                    : Icons.insert_drive_file_outlined,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      rec.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(ctx).textTheme.titleSmall,
                                    ),
                                    Text(
                                      '${formatFileBytes(rec.sizeBytes)} • $daysLeft d left • ${rec.originalPath}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(ctx).textTheme.labelSmall,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Restore',
                                onPressed: () => onRestoreOne(rec),
                                icon: const Icon(Icons.restore_from_trash_rounded),
                              ),
                              IconButton(
                                tooltip: 'Delete Permanently',
                                onPressed: () => onDeleteForever(rec),
                                icon: Icon(
                                  Icons.delete_forever_outlined,
                                  color: Theme.of(ctx).colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
