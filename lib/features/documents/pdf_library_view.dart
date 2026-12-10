import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../core/database/app_database.dart';
import '../../core/design/design_system.dart';
import '../../core/storage/storage_permission_service.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'pdf_models.dart';

/// Google-Drive-PDF style Library view featuring Drive-like grid/list cards,
/// 160 px WebP thumbnails, shimmer loading skeletons, chips (`All`, `Recent`,
/// `Starred`, `Downloads`, `Folders`), sort sheet, multi-select, and more menu.
class PdfLibraryView extends StatelessWidget {
  const PdfLibraryView({
    super.key,
    required this.db,
    required this.storageStatus,
    required this.scanning,
    required this.gridMode,
    required this.filter,
    required this.sort,
    required this.selectedFolder,
    required this.searchController,
    required this.multiSelectPaths,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onSelectFolder,
    required this.onSortChanged,
    required this.onRequestStorageAccess,
    required this.onPickPdf,
    required this.onOpenItem,
    required this.onToggleSelectPath,
    required this.onScheduleLazyThumb,
    required this.onShowMoreSheet,
  });

  final AppDatabase db;
  final StorageAccessStatus? storageStatus;
  final bool scanning;
  final bool gridMode;
  final PdfLibraryFilter filter;
  final PdfLibrarySort sort;
  final String? selectedFolder;
  final TextEditingController searchController;
  final Set<String> multiSelectPaths;
  final VoidCallback onSearchChanged;
  final ValueChanged<PdfLibraryFilter> onFilterChanged;
  final ValueChanged<String?> onSelectFolder;
  final ValueChanged<PdfLibrarySort> onSortChanged;
  final VoidCallback onRequestStorageAccess;
  final VoidCallback onPickPdf;
  final ValueChanged<PdfLibraryItem> onOpenItem;
  final ValueChanged<String> onToggleSelectPath;
  final ValueChanged<PdfLibraryItem> onScheduleLazyThumb;
  final ValueChanged<PdfLibraryItem> onShowMoreSheet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ModuleTheme.of(context).paletteFor('pdf_tools');
    final status = storageStatus;

    return ResponsivePageContainer(
      child: Column(
        children: [
          if (scanning) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 8),
          if (status != null && !status.hasBroadOrSafAccess) ...[
            NexoraCard(
              accentColor: palette.accent,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.isPlayFlavor
                        ? 'Grant Folder Access (Play Flavor)'
                        : 'Grant All-Files Access for PDF Library',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    status.isPlayFlavor
                        ? 'Indexes MediaStore PDFs plus any SAF folder you choose.'
                        : 'Discovers every offline PDF across Downloads, Documents & SD folders cleanly.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilledButton(
                        onPressed: onRequestStorageAccess,
                        child: Text(
                          status.isPlayFlavor
                              ? 'Choose SAF Folder'
                              : 'Grant Storage Access',
                        ),
                      ),
                      OutlinedButton(
                        onPressed: onPickPdf,
                        child: const Text('Pick Single File'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  onChanged: (_) => onSearchChanged(),
                  decoration: InputDecoration(
                    hintText: 'Search Drive-style PDF library...',
                    isDense: true,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              searchController.clear();
                              onSearchChanged();
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Sort options',
                onPressed: () => _showSortSheet(context),
                icon: const Icon(Icons.sort_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in PdfLibraryFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: NexoraChip(
                      label: switch (f) {
                        PdfLibraryFilter.all => 'All',
                        PdfLibraryFilter.recent => 'Recent',
                        PdfLibraryFilter.starred => 'Starred',
                        PdfLibraryFilter.downloads => 'Downloads',
                        PdfLibraryFilter.folders => selectedFolder ?? 'Folders',
                      },
                      selected: filter == f,
                      accentColor: palette.accent,
                      onSelected: () => onFilterChanged(f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<PdfLibraryItem>>(
              stream: db.watchPdfLibraryItems(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting &&
                    !snap.hasData) {
                  return _buildShimmerSkeletons(gridMode);
                }
                var items = snap.data ?? const <PdfLibraryItem>[];
                final q = searchController.text.trim().toLowerCase();

                if (filter == PdfLibraryFilter.folders &&
                    selectedFolder == null) {
                  return _buildFoldersList(context, items);
                }

                items = items.where((it) {
                  if (filter == PdfLibraryFilter.starred && !it.isStarred) {
                    return false;
                  }
                  if (filter == PdfLibraryFilter.recent &&
                      it.lastOpenedAt == null) {
                    return false;
                  }
                  if (filter == PdfLibraryFilter.downloads &&
                      !it.folder.toLowerCase().contains('download') &&
                      !it.path.toLowerCase().contains('/download')) {
                    return false;
                  }
                  if (filter == PdfLibraryFilter.folders &&
                      selectedFolder != null &&
                      it.folder != selectedFolder) {
                    return false;
                  }
                  if (q.isNotEmpty) {
                    return it.name.toLowerCase().contains(q) ||
                        it.folder.toLowerCase().contains(q);
                  }
                  return true;
                }).toList();

                switch (sort) {
                  case PdfLibrarySort.dateDesc:
                    items.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
                  case PdfLibrarySort.nameAsc:
                    items.sort(
                      (a, b) =>
                          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                    );
                  case PdfLibrarySort.sizeDesc:
                    items.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
                }

                if (items.isEmpty) {
                  return scanning
                      ? _buildShimmerSkeletons(gridMode)
                      : Center(
                          child: NexoraEmptyState(
                            icon: Icons.picture_as_pdf_outlined,
                            accentColor: palette.accent,
                            title: q.isEmpty
                                ? 'No PDFs in this view'
                                : 'No PDFs match "$q"',
                            message:
                                'Grant storage access, pull to refresh, or open a local PDF directly.',
                            actionLabel: 'Open PDF',
                            onAction: onPickPdf,
                          ),
                        );
                }

                if (gridMode) {
                  return RefreshIndicator(
                    onRefresh: () async => onSearchChanged(),
                    child: GridView.builder(
                      padding: const EdgeInsets.only(bottom: 84),
                      itemCount: items.length,
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 210,
                        childAspectRatio: 0.70,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                      ),
                      itemBuilder: (context, idx) {
                        final item = items[idx];
                        onScheduleLazyThumb(item);
                        return _PdfGridCard(
                          item: item,
                          selected: multiSelectPaths.contains(item.path),
                          inSelectionMode: multiSelectPaths.isNotEmpty,
                          onTap: () => multiSelectPaths.isNotEmpty
                              ? onToggleSelectPath(item.path)
                              : onOpenItem(item),
                          onLongPress: () => onToggleSelectPath(item.path),
                          onStarToggle: () =>
                              db.setPdfStarred(item.path, !item.isStarred),
                          onMore: () => onShowMoreSheet(item),
                        );
                      },
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 84),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final item = items[idx];
                    onScheduleLazyThumb(item);
                    return _PdfListRow(
                      item: item,
                      selected: multiSelectPaths.contains(item.path),
                      onTap: () => multiSelectPaths.isNotEmpty
                          ? onToggleSelectPath(item.path)
                          : onOpenItem(item),
                      onLongPress: () => onToggleSelectPath(item.path),
                      onStarToggle: () =>
                          db.setPdfStarred(item.path, !item.isStarred),
                      onMore: () => onShowMoreSheet(item),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerSkeletons(bool isGrid) {
    if (isGrid) {
      return GridView.builder(
        itemCount: 6,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 210,
          childAspectRatio: 0.72,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
        ),
        itemBuilder: (_, _) => const NexoraShimmerBox(height: 180, radius: 20),
      );
    }
    return ListView.separated(
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, _) => const NexoraShimmerBox(height: 76, radius: 18),
    );
  }

  Widget _buildFoldersList(BuildContext context, List<PdfLibraryItem> items) {
    final byFolder = <String, int>{};
    for (final it in items) {
      byFolder[it.folder] = (byFolder[it.folder] ?? 0) + 1;
    }
    if (byFolder.isEmpty) {
      return NexoraEmptyState(
        icon: Icons.folder_copy_outlined,
        title: 'No PDF folders indexed yet',
        message:
            'Grant storage access or open a PDF file to populate your offline library.',
        actionLabel: 'Open PDF File',
        onAction: onPickPdf,
      );
    }
    final folders = byFolder.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 84),
      itemCount: folders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, idx) {
        final e = folders[idx];
        return NexoraTile(
          title: e.key,
          subtitle: '${e.value} PDF document(s)',
          leading: const ModuleIcon(moduleId: 'pdf_tools', size: 40),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => onSelectFolder(e.key),
        );
      },
    );
  }

  void _showSortSheet(BuildContext context) {
    showNexoraSheet<void>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: 'Sort PDFs',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in PdfLibrarySort.values)
              ListTile(
                leading: Icon(
                  sort == s ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: sort == s ? Theme.of(ctx).colorScheme.primary : null,
                ),
                title: Text(
                  switch (s) {
                    PdfLibrarySort.dateDesc => 'Newest Modified',
                    PdfLibrarySort.nameAsc => 'Name (A–Z)',
                    PdfLibrarySort.sizeDesc => 'Largest Size',
                  },
                ),
                onTap: () {
                  onSortChanged(s);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _PdfGridCard extends StatelessWidget {
  const _PdfGridCard({
    required this.item,
    required this.selected,
    required this.inSelectionMode,
    required this.onTap,
    required this.onLongPress,
    required this.onStarToggle,
    required this.onMore,
  });

  final PdfLibraryItem item;
  final bool selected;
  final bool inSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onStarToggle;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasThumb =
        item.thumbnailPath != null && File(item.thumbnailPath!).existsSync();

    return NexoraPressableScale(
      borderRadius: NexoraShapes.tileRadius,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: NexoraShapes.tileRadius,
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
          boxShadow: theme.brightness == Brightness.dark
              ? null
              : NexoraShapes.softShadow(theme.brightness),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: theme.colorScheme.surfaceContainer,
                    child: hasThumb
                        ? Image.file(
                            File(item.thumbnailPath!),
                            fit: BoxFit.cover,
                            cacheWidth: 220,
                            errorBuilder: (_, _, _) =>
                                _PdfBadgeFallback(item: item),
                          )
                        : _PdfBadgeFallback(item: item),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'PDF',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: inSelectionMode
                        ? Checkbox(
                            value: selected,
                            onChanged: (_) => onLongPress(),
                          )
                        : IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              item.isStarred
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: item.isStarred
                                  ? Colors.amber
                                  : Colors.white70,
                              size: 20,
                            ),
                            onPressed: onStarToggle,
                          ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          '${(item.sizeBytes / 1024).toStringAsFixed(0)} KB'
                          '${item.pageCount != null ? ' • ${item.pageCount}p' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.more_vert_rounded, size: 18),
                    onPressed: onMore,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PdfListRow extends StatelessWidget {
  const _PdfListRow({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.onStarToggle,
    required this.onMore,
  });

  final PdfLibraryItem item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onStarToggle;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final hasThumb =
        item.thumbnailPath != null && File(item.thumbnailPath!).existsSync();
    return NexoraCard(
      padding: EdgeInsets.zero,
      accentColor: selected ? Theme.of(context).colorScheme.primary : null,
      child: ListTile(
        selected: selected,
        leading: Container(
          width: 44,
          height: 56,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: Theme.of(context).colorScheme.surfaceContainer,
          ),
          child: hasThumb
              ? Image.file(
                  File(item.thumbnailPath!),
                  fit: BoxFit.cover,
                  cacheWidth: 160,
                  errorBuilder: (_, _, _) => _PdfBadgeFallback(item: item),
                )
              : _PdfBadgeFallback(item: item),
        ),
        title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${item.folder} • ${(item.sizeBytes / 1024).toStringAsFixed(1)} KB'
          '${item.pageCount != null ? ' • ${item.pageCount} pages' : ''}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                item.isStarred ? Icons.star_rounded : Icons.star_border_rounded,
                color: item.isStarred ? Colors.amber : null,
              ),
              onPressed: onStarToggle,
            ),
            IconButton(
              icon: const Icon(Icons.more_vert_rounded),
              onPressed: onMore,
            ),
          ],
        ),
        onTap: onTap,
        onLongPress: onLongPress,
      ),
    );
  }
}

class _PdfBadgeFallback extends StatelessWidget {
  const _PdfBadgeFallback({required this.item});

  final PdfLibraryItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.picture_as_pdf_rounded,
              color: Color(0xFFDC2626),
              size: 28,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            p.basenameWithoutExtension(item.name),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

/// Shows per-file Google Drive style "More" actions bottom sheet.
Future<void> showPdfMoreSheet({
  required BuildContext context,
  required PdfLibraryItem item,
  required AppDatabase db,
  required StoragePermissionService storage,
  required VoidCallback onOpen,
  required VoidCallback onRename,
  required VoidCallback onInfo,
  required VoidCallback onDelete,
}) {
  return showNexoraSheet<void>(
    context: context,
    builder: (ctx) => NexoraSheet(
      title: item.name,
      subtitle:
          '${item.folder} • ${(item.sizeBytes / 1024).toStringAsFixed(1)} KB',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('Open PDF'),
            onTap: () {
              Navigator.pop(ctx);
              onOpen();
            },
          ),
          ListTile(
            leading: Icon(
              item.isStarred ? Icons.star_rounded : Icons.star_border_rounded,
            ),
            title: Text(
              item.isStarred ? 'Remove from Starred' : 'Add to Starred',
            ),
            onTap: () async {
              Navigator.pop(ctx);
              await db.setPdfStarred(item.path, !item.isStarred);
            },
          ),
          ListTile(
            leading: const Icon(Icons.drive_file_rename_outline),
            title: const Text('Rename'),
            onTap: () {
              Navigator.pop(ctx);
              onRename();
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('Document Info'),
            onTap: () {
              Navigator.pop(ctx);
              onInfo();
            },
          ),
          ListTile(
            leading: const Icon(Icons.share_outlined),
            title: const Text('Share'),
            onTap: () {
              Navigator.pop(ctx);
              SharePlus.instance.share(ShareParams(files: [XFile(item.path)]));
            },
          ),
          ListTile(
            leading: const Icon(Icons.open_in_new_rounded),
            title: const Text('Open with external app'),
            onTap: () {
              Navigator.pop(ctx);
              storage.openWithExternalApp(item.path);
            },
          ),
          ListTile(
            leading: Icon(
              Icons.delete_outline,
              color: Theme.of(ctx).colorScheme.error,
            ),
            title: Text(
              'Delete',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
            onTap: () {
              Navigator.pop(ctx);
              onDelete();
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}
