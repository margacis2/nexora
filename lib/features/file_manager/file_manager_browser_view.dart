import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/design/design_system.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'file_manager_models.dart';
import 'file_manager_previews.dart';

/// Multi-tab, dual-pane-capable File Manager directory browser with clickable
/// breadcrumbs, 4 view modes, paginated chunk scroll, fast-scroll bar,
/// Android/data restriction lock notice, selection bar, and paste bar.
class FileManagerBrowserView extends StatelessWidget {
  const FileManagerBrowserView({
    super.key,
    required this.state,
    required this.onSelectTab,
    required this.onAddTab,
    required this.onCloseTab,
    required this.onToggleDualPane,
    required this.onNavigateBreadcrumb,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onTapEntry,
    required this.onLongPressEntry,
    required this.onChangeViewMode,
    required this.onOpenSortFilter,
    required this.onToggleHidden,
    required this.onNewFolder,
    required this.onNewFile,
    required this.onGrantPermission,
    required this.onPasteHere,
    required this.onPickPasteDestination,
    required this.onCancelClipboard,
    required this.thumbnailLoader,
  });

  final FileManagerState state;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onAddTab;
  final ValueChanged<int> onCloseTab;
  final VoidCallback onToggleDualPane;
  final void Function(int tabIndex, String path) onNavigateBreadcrumb;
  final Future<void> Function() onRefresh;
  final ValueChanged<int> onLoadMore;
  final ValueChanged<NativeFileEntry> onTapEntry;
  final ValueChanged<NativeFileEntry> onLongPressEntry;
  final ValueChanged<FileBrowserViewMode> onChangeViewMode;
  final VoidCallback onOpenSortFilter;
  final VoidCallback onToggleHidden;
  final VoidCallback onNewFolder;
  final VoidCallback onNewFile;
  final VoidCallback onGrantPermission;
  final VoidCallback onPasteHere;
  final VoidCallback onPickPasteDestination;
  final VoidCallback onCancelClipboard;
  final Future<Uint8List?> Function(String path) thumbnailLoader;

  @override
  Widget build(BuildContext context) {
    final mod = ModuleTheme.of(context).paletteFor('file_manager');
    final isWide = MediaQuery.sizeOf(context).width >= 680;
    final showDual = state.dualPane && isWide && state.tabs.length >= 2;
    final activeIdx = state.activeTabIndex;
    final secondaryIdx = state.secondaryTabIndex == activeIdx
        ? (activeIdx == 0 ? 1 : 0)
        : state.secondaryTabIndex;

    return Column(
      children: [
        // Tab bar + Dual-pane / New-Tab controls
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < state.tabs.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InputChip(
                            selected: i == activeIdx,
                            label: Text(
                              state.tabs[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onPressed: () => onSelectTab(i),
                            onDeleted: state.tabs.length > 1
                                ? () => onCloseTab(i)
                                : null,
                          ),
                        ),
                      IconButton(
                        tooltip: 'New Tab',
                        visualDensity: VisualDensity.compact,
                        onPressed: onAddTab,
                        icon: const Icon(Icons.add_rounded, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
              if (isWide)
                IconButton(
                  tooltip: showDual ? 'Single Pane' : 'Dual Pane',
                  onPressed: onToggleDualPane,
                  icon: Icon(
                    showDual
                        ? Icons.view_stream_outlined
                        : Icons.vertical_split_outlined,
                    color: showDual ? mod.accent : null,
                  ),
                ),
            ],
          ),
        ),

        // Browser toolbar (view mode, sort, hidden, new folder/file)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Switch view (${state.viewMode.name})',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    final next = FileBrowserViewMode.values[
                        (state.viewMode.index + 1) %
                            FileBrowserViewMode.values.length];
                    onChangeViewMode(next);
                  },
                  icon: Icon(switch (state.viewMode) {
                    FileBrowserViewMode.list => Icons.view_list_rounded,
                    FileBrowserViewMode.detailed => Icons.table_rows_outlined,
                    FileBrowserViewMode.grid => Icons.grid_view_rounded,
                    FileBrowserViewMode.thumbnail => Icons.photo_size_select_large_rounded,
                  }),
                ),
                IconButton(
                  tooltip: 'Sort & Filter',
                  visualDensity: VisualDensity.compact,
                  onPressed: onOpenSortFilter,
                  icon: const Icon(Icons.sort_rounded),
                ),
                IconButton(
                  tooltip: state.showHidden ? 'Hide dotfiles' : 'Show hidden',
                  visualDensity: VisualDensity.compact,
                  onPressed: onToggleHidden,
                  icon: Icon(
                    state.showHidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: state.showHidden ? mod.accent : null,
                  ),
                ),
                IconButton(
                  tooltip: 'New Folder',
                  visualDensity: VisualDensity.compact,
                  onPressed: onNewFolder,
                  icon: const Icon(Icons.create_new_folder_outlined),
                ),
                IconButton(
                  tooltip: 'New File',
                  visualDensity: VisualDensity.compact,
                  onPressed: onNewFile,
                  icon: const Icon(Icons.note_add_outlined),
                ),
                if (state.filterKind != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: NexoraChip(
                      label: state.filterKind!.name.toUpperCase(),
                      selected: true,
                      onSelected: onOpenSortFilter,
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Main directory pane (single or dual-pane split)
        Expanded(
          child: showDual
              ? Row(
                  children: [
                    Expanded(
                      child: _BrowserPane(
                        tabIndex: activeIdx,
                        tab: state.tabs[activeIdx],
                        isFocusedPane: true,
                        rootPath: state.homeSnapshot?.internalRoot,
                        state: state,
                        onFocusPane: () => onSelectTab(activeIdx),
                        onBreadcrumb: onNavigateBreadcrumb,
                        onRefresh: onRefresh,
                        onLoadMore: () => onLoadMore(activeIdx),
                        onTapEntry: onTapEntry,
                        onLongPressEntry: onLongPressEntry,
                        onGrantPermission: onGrantPermission,
                        thumbnailLoader: thumbnailLoader,
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: _BrowserPane(
                        tabIndex: secondaryIdx,
                        tab: state.tabs[secondaryIdx],
                        isFocusedPane: false,
                        rootPath: state.homeSnapshot?.internalRoot,
                        state: state,
                        onFocusPane: () => onSelectTab(secondaryIdx),
                        onBreadcrumb: onNavigateBreadcrumb,
                        onRefresh: onRefresh,
                        onLoadMore: () => onLoadMore(secondaryIdx),
                        onTapEntry: onTapEntry,
                        onLongPressEntry: onLongPressEntry,
                        onGrantPermission: onGrantPermission,
                        thumbnailLoader: thumbnailLoader,
                      ),
                    ),
                  ],
                )
              : state.activeTab == null
                  ? const Center(child: Text('No open folder tab'))
                  : _BrowserPane(
                      tabIndex: activeIdx,
                      tab: state.activeTab!,
                      isFocusedPane: true,
                      rootPath: state.homeSnapshot?.internalRoot,
                      state: state,
                      onFocusPane: () {},
                      onBreadcrumb: onNavigateBreadcrumb,
                      onRefresh: onRefresh,
                      onLoadMore: () => onLoadMore(activeIdx),
                      onTapEntry: onTapEntry,
                      onLongPressEntry: onLongPressEntry,
                      onGrantPermission: onGrantPermission,
                      thumbnailLoader: thumbnailLoader,
                    ),
        ),

        // Paste Bar when clipboard holds copied/moved items
        if (state.clipboard.isNotEmpty)
          Material(
            elevation: 6,
            color: Theme.of(context).colorScheme.primaryContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      '${state.clipboard.items.length} item(s) (${state.clipboard.mode.name})',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: onPickPasteDestination,
                          child: const Text('Pick Dest'),
                        ),
                        FilledButton.icon(
                          onPressed: onPasteHere,
                          icon: const Icon(Icons.content_paste_rounded, size: 16),
                          label: const Text('Paste Here'),
                        ),
                        IconButton(
                          tooltip: 'Clear clipboard',
                          onPressed: onCancelClipboard,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BrowserPane extends StatefulWidget {
  const _BrowserPane({
    required this.tabIndex,
    required this.tab,
    required this.isFocusedPane,
    required this.rootPath,
    required this.state,
    required this.onFocusPane,
    required this.onBreadcrumb,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onTapEntry,
    required this.onLongPressEntry,
    required this.onGrantPermission,
    required this.thumbnailLoader,
  });

  final int tabIndex;
  final FileTabSession tab;
  final bool isFocusedPane;
  final String? rootPath;
  final FileManagerState state;
  final VoidCallback onFocusPane;
  final void Function(int tabIndex, String path) onBreadcrumb;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<NativeFileEntry> onTapEntry;
  final ValueChanged<NativeFileEntry> onLongPressEntry;
  final VoidCallback onGrantPermission;
  final Future<Uint8List?> Function(String path) thumbnailLoader;

  @override
  State<_BrowserPane> createState() => _BrowserPaneState();
}

class _BrowserPaneState extends State<_BrowserPane> {
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.hasClients && _scrollCtrl.position.extentAfter < 300) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tab = widget.tab;
    final crumbs = tab.categoryKey != null
        ? [FileBreadcrumbItem(label: tab.title, path: '')]
        : buildPathBreadcrumbs(tab.currentPath, rootPath: widget.rootPath);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: widget.onFocusPane,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Clickable Breadcrumb bar + Entry count
          Container(
            color: widget.isFocusedPane
                ? theme.colorScheme.surfaceContainerLow
                : theme.colorScheme.surface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < crumbs.length; i++) ...[
                          InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: crumbs[i].path.isEmpty
                                ? null
                                : () => widget.onBreadcrumb(
                                      widget.tabIndex,
                                      crumbs[i].path,
                                    ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 3,
                              ),
                              child: Text(
                                crumbs[i].label,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: i == crumbs.length - 1
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          if (i < crumbs.length - 1)
                            const Icon(Icons.chevron_right_rounded, size: 16),
                        ],
                      ],
                    ),
                  ),
                ),
                Text(
                  '${tab.totalCount}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),

          if (tab.isRestricted || tab.permissionMissing)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
              child: NexoraCard(
                accentColor: theme.colorScheme.error,
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Icon(
                      tab.permissionMissing
                          ? Icons.folder_off_outlined
                          : Icons.lock_outline_rounded,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tab.restrictionReason ??
                            'Android storage permission is needed for this folder.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    TextButton(
                      onPressed: widget.onGrantPermission,
                      child: const Text('Grant'),
                    ),
                  ],
                ),
              ),
            ),

          Expanded(
            child: tab.isLoading && tab.entries.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : tab.entries.isEmpty
                    ? RefreshIndicator(
                        onRefresh: widget.onRefresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 60),
                            Center(
                              child: NexoraEmptyState(
                                icon: tab.isRestricted
                                    ? Icons.lock_outline_rounded
                                    : Icons.folder_open_outlined,
                                title: tab.isRestricted
                                    ? 'Restricted Folder'
                                    : 'Empty Folder',
                                message: tab.restrictionReason ??
                                    'No visible files or subfolders here.',
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: widget.onRefresh,
                        child: Scrollbar(
                          controller: _scrollCtrl,
                          interactive: true,
                          child: _buildEntriesBody(tab),
                        ),
                      ),
          ),

          if (tab.isLoadingMore)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEntriesBody(FileTabSession tab) {
    final mode = widget.state.viewMode;
    if (mode == FileBrowserViewMode.grid ||
        mode == FileBrowserViewMode.thumbnail) {
      final isThumbMode = mode == FileBrowserViewMode.thumbnail;
      return GridView.builder(
        controller: _scrollCtrl,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 92),
        itemCount: tab.entries.length,
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: isThumbMode ? 156 : 128,
          childAspectRatio: isThumbMode ? 0.88 : 0.94,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemBuilder: (ctx, i) {
          final entry = tab.entries[i];
          final selected = widget.state.selectedPaths.contains(entry.path);
          return NexoraCard(
            padding: const EdgeInsets.all(8),
            accentColor: selected ? Theme.of(ctx).colorScheme.primary : null,
            onTap: () => widget.onTapEntry(entry),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: () => widget.onLongPressEntry(entry),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Center(
                      child: FileEntryVisual(
                        entry: entry,
                        thumbnailLoader: widget.thumbnailLoader,
                        size: isThumbMode ? 68 : 48,
                        preferThumbnail: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    entry.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    final detailed = mode == FileBrowserViewMode.detailed;
    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 92),
      itemCount: tab.entries.length,
      itemBuilder: (ctx, i) {
        final entry = tab.entries[i];
        final selected = widget.state.selectedPaths.contains(entry.path);
        final meta = entry.isDirectory
            ? (entry.childCount != null ? '${entry.childCount} item(s)' : 'Folder')
            : formatFileBytes(entry.sizeBytes);
        final sub = detailed
            ? '$meta • ${fileExtensionUpper(entry)} • ${formatFileTimestamp(entry.modifiedMs)}'
            : '$meta • ${formatFileTimestamp(entry.modifiedMs)}';

        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Card(
            margin: EdgeInsets.zero,
            color: selected
                ? Theme.of(ctx).colorScheme.primaryContainer.withValues(alpha: 0.45)
                : null,
            child: ListTile(
              dense: !detailed,
              leading: FileEntryVisual(
                entry: entry,
                thumbnailLoader: widget.thumbnailLoader,
              ),
              title: Text(
                entry.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: selected
                  ? Icon(
                      Icons.check_circle_rounded,
                      color: Theme.of(ctx).colorScheme.primary,
                    )
                  : entry.isDirectory
                      ? const Icon(Icons.chevron_right_rounded, size: 18)
                      : null,
              onTap: () => widget.onTapEntry(entry),
              onLongPress: () => widget.onLongPressEntry(entry),
            ),
          ),
        );
      },
    );
  }
}
