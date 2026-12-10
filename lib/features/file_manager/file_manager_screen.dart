import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../app/providers/core_providers.dart';
import '../../core/storage/storage_permission_service.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'file_manager_browser_view.dart';
import 'file_manager_controller.dart';
import 'file_manager_home_view.dart';
import 'file_manager_models.dart';
import 'file_manager_previews.dart';
import 'remote_storage_provider.dart';

/// Full ES File Explorer-style File Manager rebuilt from scratch over native
/// Pigeon `FileServiceHostApi` + `NexoraFileJobService` with Riverpod state.
class FileManagerScreen extends ConsumerStatefulWidget {
  const FileManagerScreen({super.key});

  @override
  ConsumerState<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends ConsumerState<FileManagerScreen> {
  String? _shownConflictJobId;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(fileManagerControllerProvider.notifier).initialize(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(fileManagerControllerProvider);
    final ctrl = ref.read(fileManagerControllerProvider.notifier);

    // Surface background job file conflict modal cleanly when service awaits decision
    final conflictJob = state.pendingConflictJob;
    if (conflictJob != null && _shownConflictJobId != conflictJob.jobId) {
      _shownConflictJobId = conflictJob.jobId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showConflictDialog(conflictJob);
      });
    }

    final runningJob = state.activeRunningJob;

    return NexoraModuleScope(
      moduleId: 'file_manager',
      child: PopScope(
        canPop: !state.isSelectionMode &&
            state.sectionIndex == 0 &&
            (state.activeTab?.backStack.isEmpty ?? true),
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final nav = Navigator.of(context);
          final consumed = await ctrl.handleBackNavigation();
          if (!consumed && mounted) {
            nav.pop();
          }
        },
        child: NexoraScaffold(
          moduleId: 'file_manager',
          title: state.isSelectionMode
              ? '${state.selectedPaths.length} selected'
              : 'File Manager',
          actions: [
            if (state.isSelectionMode) ...[
              IconButton(
                tooltip: 'Select All',
                onPressed: ctrl.selectAllInActiveTab,
                icon: const Icon(Icons.select_all_rounded),
              ),
              IconButton(
                tooltip: 'Invert Selection',
                onPressed: ctrl.invertSelectionInActiveTab,
                icon: const Icon(Icons.flip_to_front_rounded),
              ),
              IconButton(
                tooltip: 'Clear Selection',
                onPressed: ctrl.clearSelection,
                icon: const Icon(Icons.close_rounded),
              ),
            ] else
              IconButton(
                tooltip: 'Refresh',
                onPressed: ctrl.refreshAccessAndHome,
                icon: const Icon(Icons.refresh_rounded),
              ),
          ],
          body: Column(
            children: [
              if (runningJob != null) _buildRunningJobBanner(runningJob, ctrl),
              if (state.statusBanner != null && runningJob == null)
                MaterialBanner(
                  content: Text(state.statusBanner!),
                  actions: [
                    TextButton(
                      onPressed: () {
                        if (state.trashItems.isNotEmpty &&
                            state.statusBanner!.contains('Trash')) {
                          ctrl.setSectionIndex(4);
                        }
                        ctrl.clearClipboard();
                      },
                      child: const Text('OK'),
                    ),
                  ],
                ),
              Expanded(
                child: IndexedStack(
                  index: state.sectionIndex,
                  children: [
                    FileManagerHomeView(
                      state: state,
                      onRefresh: ctrl.refreshAccessAndHome,
                      onRequestStorageAccess: () => _requestStorageAccess(ctrl),
                      onAddSafFolder: () => _pickSafFolder(ctrl),
                      onOpenPath: (path, title) =>
                          ctrl.openPathInActiveTab(path, title: title),
                      onOpenSafVolume: (vol) => ctrl.openPathInActiveTab(
                        vol.safTreeUri ?? vol.rootPath,
                        safTreeUri: vol.safTreeUri,
                        title: vol.label,
                      ),
                      onOpenCategory: ctrl.openCategoryInTab,
                      onOpenCleanAnalyzer: () => ctrl.setSectionIndex(3),
                      onOpenTrash: () => ctrl.setSectionIndex(4),
                      onOpenRemoteStubInfo: _showRemoteStorageSheet,
                      onRemoveFavorite: ctrl.toggleFavorite,
                    ),
                    FileManagerBrowserView(
                      state: state,
                      onSelectTab: ctrl.selectTab,
                      onAddTab: () => ctrl.addTab(),
                      onCloseTab: ctrl.closeTab,
                      onToggleDualPane: ctrl.toggleDualPane,
                      onNavigateBreadcrumb: (tabIdx, path) =>
                          ctrl.openPathInTab(tabIdx, path),
                      onRefresh: ctrl.refreshActiveTab,
                      onLoadMore: ctrl.loadMoreInTab,
                      onTapEntry: (e) {
                        if (state.isSelectionMode) {
                          ctrl.toggleSelect(e.path);
                        } else {
                          _openEntry(e);
                        }
                      },
                      onLongPressEntry: (e) => ctrl.toggleSelect(e.path),
                      onChangeViewMode: ctrl.setViewMode,
                      onOpenSortFilter: _showSortFilterSheet,
                      onToggleHidden: () =>
                          ctrl.updateSort(showHidden: !state.showHidden),
                      onNewFolder: () => _promptCreateItem(isDir: true),
                      onNewFile: () => _promptCreateItem(isDir: false),
                      onGrantPermission: () => _requestStorageAccess(ctrl),
                      onPasteHere: _pasteIntoCurrentTab,
                      onPickPasteDestination: _pickPasteDestination,
                      onCancelClipboard: ctrl.clearClipboard,
                      thumbnailLoader: ctrl.getThumbnailCached,
                    ),
                    FileSearchView(
                      state: state,
                      onRunSearch: ({
                        required String query,
                        FileEntryKind? kind,
                        int minSizeBytes = 0,
                      }) =>
                          ctrl.runSearch(
                        rootPath: state.homeSnapshot?.internalRoot ??
                            state.activeTab?.currentPath ??
                            '',
                        query: query,
                        filterKind: kind,
                        minSizeBytes: minSizeBytes,
                      ),
                      onCancelSearch: ctrl.cancelSearch,
                      onTapResult: _openEntry,
                      thumbnailLoader: ctrl.getThumbnailCached,
                    ),
                    FileAnalyzerView(
                      state: state,
                      onRunAnalyze: () => ctrl.runStorageAnalysis(
                        state.homeSnapshot?.internalRoot ??
                            state.activeTab?.currentPath ??
                            '',
                      ),
                      onCancelAnalyze: ctrl.cancelStorageAnalysis,
                      onMovePathsToTrash: ctrl.moveToTrash,
                      onOpenEntry: _openEntry,
                      thumbnailLoader: ctrl.getThumbnailCached,
                    ),
                    FileTrashView(
                      items: state.trashItems,
                      onRestoreAll: () => ctrl.restoreTrashItems(
                        state.trashItems.map((e) => e.id).toList(),
                      ),
                      onRestoreOne: (rec) => ctrl.restoreTrashItems([rec.id]),
                      onDeleteForever: (rec) =>
                          ctrl.deleteTrashPermanently([rec.trashedPath]),
                      onEmptyTrash: _confirmEmptyTrash,
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: state.isSelectionMode
              ? _buildSelectionBottomBar(state, ctrl)
              : NavigationBar(
                  selectedIndex: state.sectionIndex,
                  onDestinationSelected: ctrl.setSectionIndex,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.folder_outlined),
                      selectedIcon: Icon(Icons.folder_rounded),
                      label: 'Browse',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.search_rounded),
                      label: 'Search',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.cleaning_services_outlined),
                      selectedIcon: Icon(Icons.cleaning_services_rounded),
                      label: 'Clean',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.delete_outline_rounded),
                      selectedIcon: Icon(Icons.delete_rounded),
                      label: 'Trash',
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildRunningJobBanner(
    FileJobProgressEvent job,
    FileManagerController ctrl,
  ) {
    final pct = job.totalBytes > 0
        ? (job.processedBytes / job.totalBytes).clamp(0.0, 1.0)
        : (job.totalItems > 0
            ? (job.processedItems / job.totalItems).clamp(0.0, 1.0)
            : null);
    final paused = job.state == FileJobState.paused;
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${job.type.name}: ${job.currentItemName.isEmpty ? "working..." : job.currentItemName} (${job.processedItems}/${job.totalItems})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
                IconButton(
                  tooltip: paused ? 'Resume' : 'Pause',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      ctrl.bridge.pauseOrResumeJob(job.jobId, pause: !paused),
                  icon: Icon(paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                ),
                IconButton(
                  tooltip: 'Cancel',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => ctrl.bridge.cancelJob(job.jobId),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            LinearProgressIndicator(value: pct),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionBottomBar(
    FileManagerState state,
    FileManagerController ctrl,
  ) {
    final selected = ctrl.selectedEntriesInActiveTab;
    return Material(
      elevation: 8,
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              _SelBarBtn(
                icon: Icons.copy_rounded,
                label: 'Copy',
                onTap: () => ctrl.stageClipboard(FileClipboardMode.copy, selected),
              ),
              _SelBarBtn(
                icon: Icons.drive_file_move_outlined,
                label: 'Move',
                onTap: () => ctrl.stageClipboard(FileClipboardMode.move, selected),
              ),
              _SelBarBtn(
                icon: Icons.delete_outline_rounded,
                label: 'Delete',
                onTap: () => _trashWithUndo(selected),
              ),
              _SelBarBtn(
                icon: Icons.share_outlined,
                label: 'Share',
                onTap: () => _shareEntries(selected),
              ),
              _SelBarBtn(
                icon: Icons.folder_zip_outlined,
                label: 'Zip',
                onTap: () => _compressSelected(selected),
              ),
              _SelBarBtn(
                icon: Icons.more_horiz_rounded,
                label: 'More',
                onTap: () => _showMoreActionsSheet(selected),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _requestStorageAccess(FileManagerController ctrl) async {
    await ctrl.requestStoragePermissionFlow((isPlay) {
      return StoragePermissionService.showStorageAccessExplainer(
        context,
        isPlayFlavor: isPlay,
        featureName: 'File Manager',
      );
    });
  }

  Future<void> _pickSafFolder(FileManagerController ctrl) async {
    final tree =
        await ref.read(storagePermissionServiceProvider).openSafFolderGrant();
    if (tree != null && mounted) {
      ctrl.addTab(
        initialPath: tree,
        safTreeUri: tree,
        title: 'SAF Volume',
      );
      await ctrl.refreshAccessAndHome();
    }
  }

  Future<void> _openEntry(NativeFileEntry entry) async {
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final st = ref.read(fileManagerControllerProvider);
    if (entry.isDirectory) {
      await ctrl.openPathInActiveTab(
        entry.path,
        safTreeUri: entry.safUri != null ? st.activeTab?.safTreeUri : null,
        safDocId: entry.safDocId,
        title: entry.name,
      );
      return;
    }

    switch (entry.kind) {
      case FileEntryKind.image:
        final siblings = (st.activeTab?.entries ?? [entry])
            .where((e) => e.kind == FileEntryKind.image)
            .toList();
        final idx = siblings.indexWhere((e) => e.path == entry.path);
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => FileImageGalleryScreen(
              images: siblings.isEmpty ? [entry] : siblings,
              initialIndex: idx < 0 ? 0 : idx,
              onShare: (img) => _shareEntries([img]),
              onSetWallpaper: (img) async {
                final ok = await ctrl.bridge.setAsWallpaperOrOpenWith(
                  img.path,
                  img.mimeType,
                  asWallpaper: true,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Wallpaper updated.'
                            : 'Could not set wallpaper directly.',
                      ),
                    ),
                  );
                }
              },
              onShowProperties: _showPropertiesSheet,
            ),
          ),
        );
      case FileEntryKind.video:
      case FileEntryKind.audio:
        if (mounted) context.push('/media');
      case FileEntryKind.pdf:
        if (mounted) {
          context.push('/tools/pdf?path=${Uri.encodeComponent(entry.path)}');
        }
      case FileEntryKind.archive:
        await _showArchiveSheet(entry);
      case FileEntryKind.apk:
        await _showApkSheet(entry);
      case FileEntryKind.code:
      case FileEntryKind.document:
        if (entry.extension == 'txt' ||
            entry.extension == 'md' ||
            entry.extension == 'json' ||
            entry.kind == FileEntryKind.code) {
          await _openTextEditor(entry);
        } else {
          await ctrl.bridge.setAsWallpaperOrOpenWith(entry.path, entry.mimeType);
        }
      default:
        await ctrl.bridge.setAsWallpaperOrOpenWith(entry.path, entry.mimeType);
    }
  }

  Future<void> _openTextEditor(NativeFileEntry entry) async {
    try {
      final f = File(entry.path);
      if (await f.length() > 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File larger than 1 MB; opening with external app.'),
          ),
        );
        await ref
            .read(fileManagerControllerProvider.notifier)
            .bridge
            .setAsWallpaperOrOpenWith(entry.path, entry.mimeType);
        return;
      }
      final text = await f.readAsString();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              FileTextEditorScreen(entry: entry, initialContent: text),
        ),
      );
    } catch (_) {
      await ref
          .read(fileManagerControllerProvider.notifier)
          .bridge
          .setAsWallpaperOrOpenWith(entry.path, entry.mimeType);
    }
  }

  Future<void> _pasteIntoCurrentTab() async {
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final st = ref.read(fileManagerControllerProvider);
    final dest = st.activeTab?.currentPath ?? '';
    final err = await ctrl.pasteClipboardInto(dest);
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Future<void> _pickPasteDestination() async {
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final st = ref.read(fileManagerControllerProvider);
    final snap = st.homeSnapshot;
    final candidates = <({String label, String path})>[
      if (st.activeTab != null && st.activeTab!.currentPath.isNotEmpty)
        (label: 'Current Folder', path: st.activeTab!.currentPath),
      if (snap?.internalRoot != null)
        (label: 'Internal Root', path: snap!.internalRoot),
      if (snap?.downloadsDir != null)
        (label: 'Downloads', path: snap!.downloadsDir!),
      if (snap?.documentsDir != null)
        (label: 'Documents', path: snap!.documentsDir!),
    ];
    final picked = await showNexoraSheet<String>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: 'Choose Paste Destination',
        child: ListView(
          shrinkWrap: true,
          children: candidates
              .map(
                (c) => ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(c.label),
                  subtitle: Text(c.path),
                  onTap: () => Navigator.pop(ctx, c.path),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (picked != null) {
      final err = await ctrl.pasteClipboardInto(picked);
      if (err != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  Future<void> _trashWithUndo(List<NativeFileEntry> entries) async {
    if (entries.isEmpty) return;
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    await ctrl.moveToTrash(entries.map((e) => e.path).toList());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Moved ${entries.length} item(s) to Recycle Bin'),
        action: SnackBarAction(
          label: 'View / Undo',
          onPressed: () => ctrl.setSectionIndex(4),
        ),
      ),
    );
  }

  Future<void> _shareEntries(List<NativeFileEntry> entries) async {
    final xfiles = entries.map((e) => XFile(e.path)).toList();
    if (xfiles.isNotEmpty) {
      await SharePlus.instance.share(ShareParams(files: xfiles));
    }
  }

  Future<void> _compressSelected(List<NativeFileEntry> entries) async {
    if (entries.isEmpty) return;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _FmPromptDialog(
        title: 'Compress to ZIP',
        labelText: 'Archive name',
        confirmLabel: 'Compress',
        initialValue: 'archive.zip',
      ),
    );
    if (name == null || name.isEmpty) return;
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final st = ref.read(fileManagerControllerProvider);
    final dir = st.activeTab?.currentPath ?? p.dirname(entries.first.path);
    final safeName = name.toLowerCase().endsWith('.zip') ? name : '$name.zip';
    await ctrl.compressPathsToZip(
      paths: entries.map((e) => e.path).toList(),
      destZipPath: p.join(dir, safeName),
    );
  }

  Future<void> _showMoreActionsSheet(List<NativeFileEntry> selected) async {
    if (selected.isEmpty) return;
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final single = selected.length == 1 ? selected.first : null;
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: single != null ? single.name : '${selected.length} Items',
        child: ListView(
          shrinkWrap: true,
          children: [
            if (single != null) ...[
              ListTile(
                leading: const Icon(Icons.drive_file_rename_outline),
                title: const Text('Rename'),
                onTap: () {
                  Navigator.pop(ctx);
                  _renameSingle(single);
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('Properties & Checksums'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showPropertiesSheet(single);
                },
              ),
              ListTile(
                leading: const Icon(Icons.open_in_new_rounded),
                title: const Text('Open With...'),
                onTap: () {
                  Navigator.pop(ctx);
                  ctrl.bridge.setAsWallpaperOrOpenWith(single.path, single.mimeType);
                },
              ),
              ListTile(
                leading: const Icon(Icons.star_outline_rounded),
                title: Text(
                  ref.read(fileManagerControllerProvider).favorites.contains(single.path)
                      ? 'Remove from Favorites'
                      : 'Add to Favorites',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  ctrl.toggleFavorite(single.path);
                },
              ),
              ListTile(
                leading: const Icon(Icons.visibility_off_outlined),
                title: Text(single.isHidden ? 'Unhide' : 'Hide (prefix with .)'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final toggled = single.isHidden
                      ? single.name.replaceFirst(RegExp(r'^\.+'), '')
                      : '.${single.name}';
                  await ctrl.bridge.renameSingle(single.path, toggled);
                  ctrl.clearSelection();
                  await ctrl.refreshActiveTab();
                },
              ),
              if (single.kind == FileEntryKind.image)
                ListTile(
                  leading: const Icon(Icons.wallpaper_rounded),
                  title: const Text('Set as Wallpaper'),
                  onTap: () {
                    Navigator.pop(ctx);
                    ctrl.bridge.setAsWallpaperOrOpenWith(
                      single.path,
                      single.mimeType,
                      asWallpaper: true,
                    );
                  },
                ),
            ],
            ListTile(
              leading: const Icon(Icons.abc_rounded),
              title: Text('Batch Rename (${selected.length})'),
              onTap: () {
                Navigator.pop(ctx);
                _batchRename(selected);
              },
            ),
            ListTile(
              leading: Icon(
                Icons.delete_forever_outlined,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                'Delete Permanently',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              onTap: () {
                Navigator.pop(ctx);
                ctrl.deleteTrashPermanently(
                  selected.map((e) => e.path).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _promptCreateItem({required bool isDir}) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _FmPromptDialog(
        title: isDir ? 'Create Folder' : 'Create File',
        labelText: 'Name',
        confirmLabel: 'Create',
        initialValue: isDir ? 'New Folder' : 'notes.txt',
      ),
    );
    if (name == null || name.isEmpty) return;
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final st = ref.read(fileManagerControllerProvider);
    final dir = st.activeTab?.currentPath ?? '';
    if (dir.isEmpty) return;
    if (isDir) {
      await ctrl.bridge.createDirectory(dir, name);
    } else {
      await ctrl.bridge.createEmptyFile(dir, name);
    }
    await ctrl.refreshActiveTab();
  }

  Future<void> _renameSingle(NativeFileEntry entry) async {
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final st = ref.read(fileManagerControllerProvider);
    final existing = (st.activeTab?.entries ?? const []).map((e) => e.name);
    final nextName = await showDialog<String>(
      context: context,
      builder: (_) => _FmPromptDialog(
        title: 'Rename Item',
        labelText: 'New name',
        confirmLabel: 'Rename',
        initialValue: entry.name,
      ),
    );
    if (nextName == null || nextName.isEmpty || nextName == entry.name) return;
    if (isCaseCollisionInFolder(nextName, existing) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Warning: Android storage treats filenames case-insensitively.'),
        ),
      );
    }
    await ctrl.bridge.renameSingle(entry.path, nextName);
    ctrl.clearSelection();
    await ctrl.refreshActiveTab();
  }

  Future<void> _batchRename(List<NativeFileEntry> selected) async {
    final pattern = await showDialog<String>(
      context: context,
      builder: (_) => const _FmPromptDialog(
        title: 'Batch Rename ({n} & {name})',
        labelText: 'Pattern',
        confirmLabel: 'Apply',
        initialValue: '{name}_{n}',
      ),
    );
    if (pattern == null || pattern.isEmpty) return;
    await ref.read(fileManagerControllerProvider.notifier).batchRenamePaths(
          paths: selected.map((e) => e.path).toList(),
          pattern: pattern,
        );
  }

  Future<void> _showSortFilterSheet() async {
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final st = ref.read(fileManagerControllerProvider);
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: 'Sort & Filter',
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Sort Field'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: FileSortField.values
                    .map(
                      (f) => NexoraChip(
                        label: f.name.toUpperCase(),
                        selected: st.sortBy == f,
                        onSelected: () {
                          Navigator.pop(ctx);
                          ctrl.updateSort(sortBy: f);
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ctrl.updateSort(ascending: !st.ascending);
                      },
                      icon: Icon(
                        st.ascending ? Icons.arrow_upward : Icons.arrow_downward,
                      ),
                      label: Text(st.ascending ? 'Ascending' : 'Descending'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ctrl.updateSort(foldersFirst: !st.foldersFirst);
                      },
                      child: Text(
                        st.foldersFirst ? 'Folders First: ON' : 'Folders First: OFF',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Filter by Type'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  NexoraChip(
                    label: 'ALL',
                    selected: st.filterKind == null,
                    onSelected: () {
                      Navigator.pop(ctx);
                      ctrl.updateSort(filterKind: null);
                    },
                  ),
                  ...FileEntryKind.values.map(
                    (k) => NexoraChip(
                      label: k.name.toUpperCase(),
                      selected: st.filterKind == k,
                      onSelected: () {
                        Navigator.pop(ctx);
                        ctrl.updateSort(filterKind: k);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPropertiesSheet(NativeFileEntry entry) async {
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final info = await ctrl.bridge.getProperties(
      entry.path,
      computeExif: true,
      computeRecursiveSize: entry.isDirectory,
    );
    if (!mounted) return;
    ChecksumResult? sums;
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => NexoraSheet(
          title: 'Properties',
          subtitle: entry.name,
          child: ListView(
            padding: const EdgeInsets.all(14),
            shrinkWrap: true,
            children: [
              _PropRow('Path', info?.path ?? entry.path),
              _PropRow(
                'Size',
                formatFileBytes(info?.totalSizeBytes ?? entry.sizeBytes),
              ),
              if (entry.isDirectory && info != null)
                _PropRow(
                  'Contents',
                  '${info.fileCount} files, ${info.folderCount} folders',
                ),
              _PropRow('Modified', formatFileTimestamp(info?.modifiedMs ?? entry.modifiedMs)),
              _PropRow('Permissions', info?.permissionsString ?? (entry.isDirectory ? 'drw-' : '-rw-')),
              _PropRow('MIME', info?.mimeType ?? entry.mimeType),
              if (info?.imageWidth != null && info?.imageHeight != null)
                _PropRow('Dimensions', '${info!.imageWidth} x ${info.imageHeight} px'),
              if (info?.exifSummary != null) _PropRow('EXIF', info!.exifSummary!),
              if (!entry.isDirectory) ...[
                const SizedBox(height: 8),
                if (sums == null)
                  OutlinedButton.icon(
                    onPressed: () async {
                      final res = await ctrl.bridge.computeChecksums(entry.path);
                      if (res != null) setSheetState(() => sums = res);
                    },
                    icon: const Icon(Icons.fingerprint_rounded),
                    label: const Text('Compute MD5 & SHA-256'),
                  )
                else ...[
                  _PropRow('MD5', sums!.md5Hex),
                  _PropRow('SHA-256', sums!.sha256Hex),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showArchiveSheet(NativeFileEntry archive) async {
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final entries = await ctrl.bridge.listArchiveEntries(archive.path);
    if (!mounted) return;
    final selected = <String>{};
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => NexoraSheet(
          title: archive.name,
          subtitle: '${entries.length} archive entries',
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  children: [
                    FilledButton(
                      onPressed: () async {
                        final dest = p.join(
                          p.dirname(archive.path),
                          p.basenameWithoutExtension(archive.path),
                        );
                        Navigator.pop(ctx);
                        if (selected.isEmpty) {
                          await ctrl.extractZipJob(
                            zipPath: archive.path,
                            destDir: dest,
                          );
                        } else {
                          await ctrl.bridge.extractArchiveEntries(
                            archive.path,
                            dest,
                            selectedEntries: selected.toList(),
                          );
                          await ctrl.refreshActiveTab();
                        }
                      },
                      child: Text(
                        selected.isEmpty
                            ? 'Extract All Safely'
                            : 'Extract Selected (${selected.length})',
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (_, i) {
                    final e = entries[i];
                    return CheckboxListTile(
                      value: selected.contains(e.entryPath),
                      onChanged: (v) => setSheetState(() {
                        if (v == true) {
                          selected.add(e.entryPath);
                        } else {
                          selected.remove(e.entryPath);
                        }
                      }),
                      title: Text(e.entryPath),
                      subtitle: Text(
                        e.isDirectory
                            ? 'Directory'
                            : '${formatFileBytes(e.uncompressedSize)} (zip ${formatFileBytes(e.compressedSize)})',
                      ),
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

  Future<void> _showApkSheet(NativeFileEntry apk) async {
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    final info = await ctrl.bridge.inspectApk(apk.path);
    if (!mounted) return;
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: info?.appLabel ?? apk.name,
        subtitle: info?.packageName ?? 'Android Package',
        child: ListView(
          padding: const EdgeInsets.all(14),
          shrinkWrap: true,
          children: [
            if (info?.iconPngBytes != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Image.memory(info!.iconPngBytes!, width: 56, height: 56),
              ),
            const SizedBox(height: 8),
            _PropRow('Version', '${info?.versionName ?? "?"} (${info?.versionCode ?? 0})'),
            _PropRow('SDK Range', 'min ${info?.minSdk ?? 26} / target ${info?.targetSdk ?? 34}'),
            _PropRow('Install Unknown Apps', (info?.canRequestInstall ?? false) ? 'Allowed' : 'Permission required'),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await ctrl.bridge.installApk(apk.path);
              },
              icon: const Icon(Icons.install_mobile_rounded),
              label: Text(
                (info?.canRequestInstall ?? true)
                    ? 'Install Package'
                    : 'Allow Install & Continue',
              ),
            ),
            if (info != null && info.permissions.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Declared Permissions (${info.permissions.length})',
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              ...info.permissions.map(
                (perm) => Text(
                  perm,
                  style: Theme.of(ctx).textTheme.labelSmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showConflictDialog(FileJobProgressEvent evt) async {
    final ctrl = ref.read(fileManagerControllerProvider.notifier);
    var applyAll = false;
    final policy = await showDialog<FileConflictPolicy>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('File Conflict'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Destination already contains "${evt.currentItemName}".'),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: applyAll,
                onChanged: (v) => setState(() => applyAll = v ?? false),
                title: const Text('Apply to all remaining conflicts'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, FileConflictPolicy.skip),
              child: const Text('Skip'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, FileConflictPolicy.keepBoth),
              child: const Text('Keep Both'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, FileConflictPolicy.replace),
              child: const Text('Replace'),
            ),
          ],
        ),
      ),
    );
    _shownConflictJobId = null;
    if (policy != null) {
      await ctrl.bridge.resolveConflict(
        evt.jobId,
        policy,
        applyToAll: applyAll,
      );
    }
  }

  Future<void> _confirmEmptyTrash() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Empty Recycle Bin?'),
        content: const Text('All trashed items will be deleted permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Empty Trash'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(fileManagerControllerProvider.notifier).emptyAllTrash();
    }
  }

  Future<void> _showRemoteStorageSheet() async {
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: 'Remote Storage Extension',
        subtitle: 'Out of core APK scope',
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            'Supported protocols (${RemoteProtocol.values.map((e) => e.name.toUpperCase()).join(", ")}) use the documented RemoteStorageProvider & RemoteStorageRegistry contract in file_manager/remote_storage_provider.dart without bundling heavy client binaries inside the main APK.',
          ),
        ),
      ),
    );
  }
}

class _SelBarBtn extends StatelessWidget {
  const _SelBarBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _PropRow extends StatelessWidget {
  const _PropRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          SelectableText(value),
        ],
      ),
    );
  }
}

class _FmPromptDialog extends StatefulWidget {
  const _FmPromptDialog({
    required this.title,
    required this.labelText,
    required this.confirmLabel,
    this.initialValue = '',
  });

  final String title;
  final String labelText;
  final String confirmLabel;
  final String initialValue;

  @override
  State<_FmPromptDialog> createState() => _FmPromptDialogState();
}

class _FmPromptDialogState extends State<_FmPromptDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        decoration: InputDecoration(labelText: widget.labelText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
