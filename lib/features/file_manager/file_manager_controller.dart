import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/storage/storage_permission_service.dart';
import 'file_manager_models.dart';

final fileServiceBridgeProvider = Provider<FileServiceBridge>((ref) {
  final bridge = FileServiceBridge();
  ref.onDispose(bridge.dispose);
  return bridge;
});

final fileManagerControllerProvider =
    NotifierProvider.autoDispose<FileManagerController, FileManagerState>(
  FileManagerController.new,
);

/// Bounded in-memory LRU cache for file thumbnails (<= 80 decoded WebP bytes).
class FileThumbnailMemoryCache {
  FileThumbnailMemoryCache({this.maxEntries = 80});

  final int maxEntries;
  final LinkedHashMap<String, Uint8List> _entries = LinkedHashMap();

  Uint8List? get(String key) {
    final hit = _entries.remove(key);
    if (hit != null) {
      _entries[key] = hit;
    }
    return hit;
  }

  void put(String key, Uint8List bytes) {
    _entries.remove(key);
    _entries[key] = bytes;
    while (_entries.length > maxEntries && _entries.isNotEmpty) {
      _entries.remove(_entries.keys.first);
    }
  }

  void clear() => _entries.clear();
}

/// Riverpod controller holding immutable File Manager state, paginated directory
/// tabs, selection, clipboard, background foreground jobs, and trash index.
class FileManagerController extends Notifier<FileManagerState> {
  static const _favKey = 'file_manager_favorites_v2';
  static const _recentSearchKey = 'file_manager_recent_searches_v2';
  static const int _pageSize = 200;

  late AppDatabase _db;
  late StoragePermissionService _storage;
  late FileServiceBridge _bridge;

  final FileThumbnailMemoryCache _thumbCache = FileThumbnailMemoryCache();
  final Map<String, Future<Uint8List?>> _pendingThumbs = {};

  StreamSubscription<FileJobProgressEvent>? _jobSub;
  StreamSubscription<
      ({String searchId, int scannedCount, List<NativeFileEntry> matches})>?
      _searchSub;

  String _trashRootPath = '';
  int _tabSeq = 0;

  FileServiceBridge get bridge => _bridge;
  String get trashRootPath => _trashRootPath;

  @override
  FileManagerState build() {
    _db = ref.read(appDatabaseProvider);
    _storage = ref.read(storagePermissionServiceProvider);
    _bridge = ref.read(fileServiceBridgeProvider);
    _jobSub?.cancel();
    _searchSub?.cancel();
    _jobSub = _bridge.jobProgressStream.listen(_handleJobProgress);
    _searchSub = _bridge.searchProgressStream.listen(_handleSearchProgress);
    ref.onDispose(() {
      _jobSub?.cancel();
      _searchSub?.cancel();
      _thumbCache.clear();
    });
    return const FileManagerState();
  }

  Future<void> initialize() async {
    state = state.copyWith(loadingHome: true);
    try {
      final supportDir = await getApplicationSupportDirectory();
      _trashRootPath = supportDir.path;
    } catch (_) {
      if (!_bridge.isAndroid) {
        _trashRootPath = p.join(
          '/storage/emulated/0',
          '.nexora_test_trash',
        );
      }
    }
    if (!ref.mounted) return;

    final access = await _storage.getAccessStatus();
    if (!ref.mounted) return;
    final favs = await _loadStringList(_favKey);
    if (!ref.mounted) return;
    final recents = await _loadStringList(_recentSearchKey);
    if (!ref.mounted) return;
    final snap = await _bridge.getHomeSnapshot(includeCategoryCounts: true);
    if (!ref.mounted) return;

    if (_trashRootPath.isNotEmpty && _bridge.isAvailable) {
      await _bridge.purgeExpiredTrash(
        _trashRootPath,
        DateTime.now().millisecondsSinceEpoch,
      );
      if (!ref.mounted) return;
    }
    final trash = _trashRootPath.isNotEmpty
        ? await _bridge.listTrash(_trashRootPath)
        : const <TrashEntryRecord>[];
    if (!ref.mounted) return;

    final defaultRoot = snap?.internalRoot ?? _trashRootPath;
    final initialTabs = state.tabs.isNotEmpty
        ? state.tabs
        : [
            FileTabSession(
              id: 'tab_${++_tabSeq}',
              title: 'Internal',
              currentPath: defaultRoot,
            ),
            if (snap?.downloadsDir != null && snap!.downloadsDir!.isNotEmpty)
              FileTabSession(
                id: 'tab_${++_tabSeq}',
                title: 'Downloads',
                currentPath: snap.downloadsDir!,
              ),
          ];

    if (!ref.mounted) return;
    state = state.copyWith(
      loadingHome: false,
      storageAccess: access,
      homeSnapshot: snap,
      favorites: favs,
      recentSearches: recents,
      trashItems: trash,
      tabs: initialTabs,
    );

    if (defaultRoot.isNotEmpty &&
        state.tabs.isNotEmpty &&
        state.tabs.first.entries.isEmpty &&
        _bridge.isAvailable) {
      await _loadTabDirectory(0, offset: 0, append: false);
    }
  }

  Future<void> refreshAccessAndHome() async {
    final access = await _storage.getAccessStatus();
    final snap = await _bridge.getHomeSnapshot(includeCategoryCounts: true);
    if (!ref.mounted) return;
    state = state.copyWith(storageAccess: access, homeSnapshot: snap);
    if (state.tabs.isNotEmpty && state.tabs[state.activeTabIndex].categoryKey == null) {
      await _loadTabDirectory(state.activeTabIndex, offset: 0, append: false);
    }
  }

  Future<void> requestStoragePermissionFlow(
    Future<bool> Function(bool isPlayFlavor) confirmExplainer,
  ) async {
    final access = state.storageAccess ?? await _storage.getAccessStatus();
    final proceed = await confirmExplainer(access.isPlayFlavor);
    if (!proceed) return;
    await _storage.requestAllFilesAccess();
    await refreshAccessAndHome();
  }

  void setSectionIndex(int index) {
    state = state.copyWith(sectionIndex: index);
  }

  void toggleDualPane() {
    var tabs = state.tabs;
    if (tabs.length < 2) {
      final fallbackPath =
          state.homeSnapshot?.downloadsDir ?? state.homeSnapshot?.internalRoot ?? '';
      tabs = [
        ...tabs,
        FileTabSession(
          id: 'tab_${++_tabSeq}',
          title: 'Pane 2',
          currentPath: fallbackPath,
        ),
      ];
    }
    final nextDual = !state.dualPane;
    final secIdx = state.activeTabIndex == 0 ? 1 : 0;
    state = state.copyWith(
      dualPane: nextDual,
      tabs: tabs,
      secondaryTabIndex: secIdx.clamp(0, tabs.length - 1),
    );
    if (nextDual && tabs[secIdx].entries.isEmpty && tabs[secIdx].currentPath.isNotEmpty) {
      _loadTabDirectory(secIdx, offset: 0, append: false);
    }
  }

  void selectTab(int index) {
    if (index < 0 || index >= state.tabs.length) return;
    state = state.copyWith(
      activeTabIndex: index,
      selectedPaths: const {},
    );
    final tab = state.tabs[index];
    if (tab.entries.isEmpty && !tab.isLoading && tab.currentPath.isNotEmpty) {
      _loadTabDirectory(index, offset: 0, append: false);
    }
  }

  void addTab({String? initialPath, String? safTreeUri, String? title}) {
    final path = initialPath ?? state.homeSnapshot?.internalRoot ?? '';
    final newTab = FileTabSession(
      id: 'tab_${++_tabSeq}',
      title: title ?? (path.isEmpty ? 'Storage' : p.basename(path)),
      currentPath: path,
      safTreeUri: safTreeUri,
    );
    final updated = [...state.tabs, newTab];
    final nextIdx = updated.length - 1;
    state = state.copyWith(
      tabs: updated,
      activeTabIndex: nextIdx,
      sectionIndex: 1,
      selectedPaths: const {},
    );
    if (path.isNotEmpty || safTreeUri != null) {
      _loadTabDirectory(nextIdx, offset: 0, append: false);
    }
  }

  void closeTab(int index) {
    if (state.tabs.length <= 1 || index < 0 || index >= state.tabs.length) return;
    final updated = [...state.tabs]..removeAt(index);
    final nextActive = state.activeTabIndex.clamp(0, updated.length - 1);
    final nextSecondary = state.secondaryTabIndex.clamp(0, updated.length - 1);
    state = state.copyWith(
      tabs: updated,
      activeTabIndex: nextActive,
      secondaryTabIndex: nextSecondary,
      dualPane: updated.length >= 2 ? state.dualPane : false,
      selectedPaths: const {},
    );
  }

  Future<void> openPathInActiveTab(
    String path, {
    String? safTreeUri,
    String? safDocId,
    String? title,
    bool switchToBrowse = true,
  }) async {
    await openPathInTab(
      state.activeTabIndex,
      path,
      safTreeUri: safTreeUri,
      safDocId: safDocId,
      title: title,
      switchToBrowse: switchToBrowse,
    );
  }

  Future<void> openPathInTab(
    int tabIndex,
    String path, {
    String? safTreeUri,
    String? safDocId,
    String? title,
    bool switchToBrowse = true,
  }) async {
    if (state.tabs.isEmpty) {
      addTab(initialPath: path, safTreeUri: safTreeUri, title: title);
      return;
    }
    final safeIdx = tabIndex.clamp(0, state.tabs.length - 1);
    final current = state.tabs[safeIdx];
    final pushBack =
        current.currentPath.isNotEmpty && current.currentPath != path;
    final updatedStack = pushBack
        ? [...current.backStack, current.currentPath]
        : current.backStack;
    final nextTitle =
        title ?? (p.basename(path).isEmpty ? 'Storage' : p.basename(path));

    _updateTab(
      safeIdx,
      current.copyWith(
        title: nextTitle,
        currentPath: path,
        safTreeUri: safTreeUri,
        safDocId: safDocId,
        categoryKey: null,
        backStack: updatedStack,
        entries: const [],
        totalCount: 0,
        hasMore: false,
      ),
    );
    if (switchToBrowse && state.sectionIndex != 1) {
      state = state.copyWith(sectionIndex: 1, selectedPaths: const {});
    } else if (state.selectedPaths.isNotEmpty) {
      state = state.copyWith(selectedPaths: const {});
    }
    await _loadTabDirectory(safeIdx, offset: 0, append: false);
  }

  Future<void> openCategoryInTab(String categoryKey, String title) async {
    if (state.tabs.isEmpty) {
      addTab(title: title);
    }
    final idx = state.activeTabIndex.clamp(0, state.tabs.length - 1);
    final current = state.tabs[idx];
    _updateTab(
      idx,
      current.copyWith(
        title: title,
        categoryKey: categoryKey,
        isLoading: true,
        entries: const [],
        errorMessage: null,
        isRestricted: false,
        restrictionReason: null,
      ),
    );
    state = state.copyWith(sectionIndex: 1, selectedPaths: const {});
    final items = await _bridge.listCategoryItems(categoryKey, limit: 400);
    if (!ref.mounted) return;
    final sorted = sortAndFilterEntries(
      items,
      sortBy: state.sortBy,
      ascending: state.ascending,
      foldersFirst: state.foldersFirst,
      showHidden: state.showHidden,
      filterKind: state.filterKind,
    );
    _updateTab(
      idx,
      state.tabs[idx].copyWith(
        isLoading: false,
        entries: sorted,
        totalCount: sorted.length,
        hasMore: false,
      ),
    );
  }

  Future<void> refreshActiveTab() async {
    final tab = state.activeTab;
    if (tab == null) return;
    if (tab.categoryKey != null) {
      await openCategoryInTab(tab.categoryKey!, tab.title);
    } else {
      await _loadTabDirectory(state.activeTabIndex, offset: 0, append: false);
    }
  }

  Future<void> loadMoreInTab(int tabIndex) async {
    if (tabIndex < 0 || tabIndex >= state.tabs.length) return;
    final tab = state.tabs[tabIndex];
    if (tab.isLoading || tab.isLoadingMore || !tab.hasMore || tab.categoryKey != null) {
      return;
    }
    await _loadTabDirectory(tabIndex, offset: tab.entries.length, append: true);
  }

  Future<void> _loadTabDirectory(
    int tabIndex, {
    required int offset,
    required bool append,
  }) async {
    if (tabIndex < 0 || tabIndex >= state.tabs.length) return;
    final target = state.tabs[tabIndex];
    _updateTab(
      tabIndex,
      target.copyWith(
        isLoading: !append,
        isLoadingMore: append,
        errorMessage: null,
      ),
    );

    final res = await _bridge.listDirectoryChunk(
      DirectoryPageRequest(
        path: target.currentPath,
        safTreeUri: target.safTreeUri,
        safDocId: target.safDocId,
        offset: offset,
        limit: _pageSize,
        showHidden: state.showHidden,
        sortBy: state.sortBy,
        ascending: state.ascending,
        foldersFirst: state.foldersFirst,
        filterKind: state.filterKind,
      ),
    );
    if (!ref.mounted) return;
    final refreshed = state.tabs[tabIndex];
    final merged = append ? [...refreshed.entries, ...res.entries] : res.entries;
    _updateTab(
      tabIndex,
      refreshed.copyWith(
        isLoading: false,
        isLoadingMore: false,
        entries: merged,
        totalCount: res.totalCount,
        hasMore: res.hasMore,
        isRestricted: res.isRestricted,
        restrictionReason: res.restrictionReason,
        permissionMissing: res.permissionMissing,
      ),
    );
  }

  /// Handles Android Back inside File Manager before popping the route:
  /// (1) exit selection mode, (2) step up directory history in Browse tab,
  /// (3) return to Home section (`0`) from any secondary section.
  Future<bool> handleBackNavigation() async {
    if (state.selectedPaths.isNotEmpty) {
      clearSelection();
      return true;
    }
    if (state.sectionIndex == 1) {
      final tab = state.activeTab;
      if (tab != null && tab.categoryKey != null) {
        await openPathInActiveTab(
          state.homeSnapshot?.internalRoot ?? tab.currentPath,
          title: 'Internal',
          switchToBrowse: false,
        );
        return true;
      }
      if (tab != null && tab.backStack.isNotEmpty) {
        final prev = tab.backStack.last;
        final trimmed = tab.backStack.sublist(0, tab.backStack.length - 1);
        _updateTab(
          state.activeTabIndex,
          tab.copyWith(
            currentPath: prev,
            title: p.basename(prev).isEmpty ? 'Storage' : p.basename(prev),
            backStack: trimmed,
          ),
        );
        await _loadTabDirectory(state.activeTabIndex, offset: 0, append: false);
        return true;
      }
    }
    if (state.sectionIndex != 0) {
      state = state.copyWith(sectionIndex: 0);
      return true;
    }
    return false;
  }

  void setViewMode(FileBrowserViewMode mode) =>
      state = state.copyWith(viewMode: mode);

  Future<void> updateSort({
    FileSortField? sortBy,
    bool? ascending,
    bool? foldersFirst,
    bool? showHidden,
    Object? filterKind = _unsetSentinel,
  }) async {
    state = state.copyWith(
      sortBy: sortBy ?? state.sortBy,
      ascending: ascending ?? state.ascending,
      foldersFirst: foldersFirst ?? state.foldersFirst,
      showHidden: showHidden ?? state.showHidden,
      filterKind: identical(filterKind, _unsetSentinel)
          ? state.filterKind
          : filterKind as FileEntryKind?,
    );
    await refreshActiveTab();
  }

  static const _unsetSentinel = Object();

  void toggleSelect(String path) {
    final next = {...state.selectedPaths};
    if (!next.add(path)) {
      next.remove(path);
    }
    state = state.copyWith(selectedPaths: next);
  }

  void selectAllInActiveTab() {
    final tab = state.activeTab;
    if (tab == null) return;
    state = state.copyWith(
      selectedPaths: tab.entries.map((e) => e.path).toSet(),
    );
  }

  void invertSelectionInActiveTab() {
    final tab = state.activeTab;
    if (tab == null) return;
    final all = tab.entries.map((e) => e.path).toSet();
    final next = all.difference(state.selectedPaths);
    state = state.copyWith(selectedPaths: next);
  }

  void clearSelection() => state = state.copyWith(selectedPaths: const {});

  List<NativeFileEntry> get selectedEntriesInActiveTab {
    final tab = state.activeTab;
    if (tab == null) return const [];
    return tab.entries
        .where((e) => state.selectedPaths.contains(e.path))
        .toList(growable: false);
  }

  void stageClipboard(FileClipboardMode mode, [List<NativeFileEntry>? items]) {
    final targets = items ?? selectedEntriesInActiveTab;
    if (targets.isEmpty) return;
    state = state.copyWith(
      clipboard: FileClipboardState(items: targets, mode: mode),
      selectedPaths: const {},
      statusBanner:
          '${targets.length} item(s) ready to ${mode == FileClipboardMode.copy ? "copy" : "move"}. Navigate & tap Paste.',
    );
  }

  void clearClipboard() => state = state.copyWith(
        clipboard: const FileClipboardState(),
        statusBanner: null,
      );

  Future<String?> pasteClipboardInto(String destinationDir) async {
    final clip = state.clipboard;
    if (clip.isEmpty || destinationDir.isEmpty) return 'Clipboard empty.';
    final isMove = clip.mode == FileClipboardMode.move;
    for (final item in clip.items) {
      if (isInvalidSelfOrSubfolderOperation(
        sourcePath: item.path,
        destDirPath: destinationDir,
        isMove: isMove,
      )) {
        return 'Cannot ${isMove ? "move" : "copy"} "${item.name}" into itself or the same location.';
      }
    }
    final jobId = 'job_${DateTime.now().microsecondsSinceEpoch}';
    await _bridge.enqueueJob(
      FileJobSpec(
        jobId: jobId,
        type: isMove ? FileOperationType.move : FileOperationType.copy,
        sourcePaths: clip.items.map((e) => e.path).toList(),
        destinationPath: destinationDir,
        conflictPolicy: FileConflictPolicy.ask,
        applyConflictToAll: false,
        trashRootPath: _trashRootPath,
      ),
    );
    state = state.copyWith(
      clipboard: const FileClipboardState(),
      statusBanner: 'Background ${isMove ? "move" : "copy"} started.',
    );
    return null;
  }

  Future<void> moveToTrash(List<String> paths) async {
    if (paths.isEmpty) return;
    final jobId = 'trash_${DateTime.now().microsecondsSinceEpoch}';
    await _bridge.enqueueJob(
      FileJobSpec(
        jobId: jobId,
        type: FileOperationType.deleteToTrash,
        sourcePaths: paths,
        destinationPath: '',
        conflictPolicy: FileConflictPolicy.replace,
        applyConflictToAll: true,
        trashRootPath: _trashRootPath,
      ),
    );
    state = state.copyWith(selectedPaths: const {});
  }

  Future<void> restoreTrashItems(List<String> idsOrPaths) async {
    if (idsOrPaths.isEmpty) return;
    final jobId = 'restore_${DateTime.now().microsecondsSinceEpoch}';
    await _bridge.enqueueJob(
      FileJobSpec(
        jobId: jobId,
        type: FileOperationType.restoreFromTrash,
        sourcePaths: idsOrPaths,
        destinationPath: '',
        conflictPolicy: FileConflictPolicy.keepBoth,
        applyConflictToAll: true,
        trashRootPath: _trashRootPath,
      ),
    );
  }

  Future<void> deleteTrashPermanently(List<String> trashedPaths) async {
    if (trashedPaths.isEmpty) return;
    await _bridge.enqueueJob(
      FileJobSpec(
        jobId: 'perm_${DateTime.now().microsecondsSinceEpoch}',
        type: FileOperationType.deletePermanent,
        sourcePaths: trashedPaths,
        destinationPath: '',
        conflictPolicy: FileConflictPolicy.replace,
        applyConflictToAll: true,
        trashRootPath: _trashRootPath,
      ),
    );
  }

  Future<void> emptyAllTrash() async {
    if (_trashRootPath.isEmpty) return;
    await _bridge.emptyTrash(_trashRootPath);
    state = state.copyWith(trashItems: const []);
  }

  Future<void> compressPathsToZip({
    required List<String> paths,
    required String destZipPath,
  }) async {
    if (paths.isEmpty) return;
    await _bridge.enqueueJob(
      FileJobSpec(
        jobId: 'zip_${DateTime.now().microsecondsSinceEpoch}',
        type: FileOperationType.compressZip,
        sourcePaths: paths,
        destinationPath: destZipPath,
        conflictPolicy: FileConflictPolicy.replace,
        applyConflictToAll: true,
        trashRootPath: _trashRootPath,
      ),
    );
    state = state.copyWith(selectedPaths: const {});
  }

  Future<void> extractZipJob({
    required String zipPath,
    required String destDir,
  }) async {
    await _bridge.enqueueJob(
      FileJobSpec(
        jobId: 'unzip_${DateTime.now().microsecondsSinceEpoch}',
        type: FileOperationType.extractZip,
        sourcePaths: [zipPath],
        destinationPath: destDir,
        conflictPolicy: FileConflictPolicy.ask,
        applyConflictToAll: false,
        trashRootPath: _trashRootPath,
      ),
    );
  }

  Future<void> batchRenamePaths({
    required List<String> paths,
    required String pattern,
  }) async {
    if (paths.isEmpty) return;
    await _bridge.enqueueJob(
      FileJobSpec(
        jobId: 'rename_${DateTime.now().microsecondsSinceEpoch}',
        type: FileOperationType.batchRename,
        sourcePaths: paths,
        destinationPath: '',
        conflictPolicy: FileConflictPolicy.keepBoth,
        applyConflictToAll: true,
        renamePattern: pattern,
        trashRootPath: _trashRootPath,
      ),
    );
    state = state.copyWith(selectedPaths: const {});
  }

  Future<void> toggleFavorite(String path) async {
    final next = [...state.favorites];
    if (next.contains(path)) {
      next.remove(path);
    } else {
      next.insert(0, path);
    }
    state = state.copyWith(favorites: next);
    await _db.setSetting(_favKey, jsonEncode(next));
  }

  Future<Uint8List?> getThumbnailCached(String path) {
    final hit = _thumbCache.get(path);
    if (hit != null) return Future.value(hit);
    return _pendingThumbs.putIfAbsent(path, () async {
      try {
        final bytes = await _bridge.loadFileThumbnail(path, maxSizePx: 144);
        if (bytes != null && bytes.isNotEmpty) {
          _thumbCache.put(path, bytes);
        }
        return bytes;
      } finally {
        _pendingThumbs.remove(path);
      }
    });
  }

  Future<void> runSearch({
    required String rootPath,
    required String query,
    FileEntryKind? filterKind,
    int minSizeBytes = 0,
    int maxSizeBytes = 0,
    int modifiedAfterMs = 0,
  }) async {
    final q = query.trim();
    if (q.isEmpty && filterKind == null && minSizeBytes == 0) return;

    if (state.activeSearchId != null) {
      await _bridge.cancelSearch(state.activeSearchId!);
    }
    final searchId = 'srch_${DateTime.now().microsecondsSinceEpoch}';
    if (q.isNotEmpty) {
      final updatedRecents = [
        q,
        ...state.recentSearches.where((e) => e != q),
      ].take(12).toList();
      state = state.copyWith(recentSearches: updatedRecents);
      await _db.setSetting(_recentSearchKey, jsonEncode(updatedRecents));
    }

    state = state.copyWith(
      searching: true,
      activeSearchId: searchId,
      searchResults: const [],
      searchScannedCount: 0,
    );

    final res = await _bridge.searchFiles(
      FileSearchRequest(
        searchId: searchId,
        rootPath: rootPath,
        query: q,
        filterKind: filterKind,
        minSizeBytes: minSizeBytes,
        maxSizeBytes: maxSizeBytes,
        modifiedAfterMs: modifiedAfterMs,
        includeHidden: state.showHidden,
      ),
    );
    if (!ref.mounted || state.activeSearchId != searchId) return;
    state = state.copyWith(
      searching: false,
      searchResults: res.matches,
      searchScannedCount: res.scannedCount,
    );
  }

  Future<void> cancelSearch() async {
    final id = state.activeSearchId;
    if (id != null) {
      await _bridge.cancelSearch(id);
    }
    state = state.copyWith(searching: false);
  }

  Future<void> runStorageAnalysis(String rootPath) async {
    if (state.activeAnalyzeId != null) {
      await _bridge.cancelAnalyze(state.activeAnalyzeId!);
    }
    final analyzeId = 'ana_${DateTime.now().microsecondsSinceEpoch}';
    state = state.copyWith(
      analyzing: true,
      activeAnalyzeId: analyzeId,
      analyzeResult: null,
    );
    final res = await _bridge.analyzeStorage(rootPath, analyzeId: analyzeId);
    if (!ref.mounted || state.activeAnalyzeId != analyzeId) return;
    state = state.copyWith(
      analyzing: false,
      analyzeResult: res,
    );
  }

  Future<void> cancelStorageAnalysis() async {
    final id = state.activeAnalyzeId;
    if (id != null) {
      await _bridge.cancelAnalyze(id);
    }
    state = state.copyWith(analyzing: false);
  }

  void _handleSearchProgress(
    ({String searchId, int scannedCount, List<NativeFileEntry> matches}) evt,
  ) {
    if (!ref.mounted || evt.searchId != state.activeSearchId) return;
    state = state.copyWith(
      searchResults: evt.matches,
      searchScannedCount: evt.scannedCount,
    );
  }

  Future<void> _handleJobProgress(FileJobProgressEvent evt) async {
    if (!ref.mounted) return;
    final nextJobs = {...state.jobs, evt.jobId: evt};
    state = state.copyWith(jobs: nextJobs);

    if (evt.state == FileJobState.completed ||
        evt.state == FileJobState.cancelled ||
        evt.state == FileJobState.failed) {
      if (evt.state == FileJobState.failed && evt.errorMessage != null) {
        state = state.copyWith(statusBanner: evt.errorMessage);
      }
      if (_trashRootPath.isNotEmpty) {
        final trash = await _bridge.listTrash(_trashRootPath);
        if (ref.mounted) state = state.copyWith(trashItems: trash);
      }
      await refreshActiveTab();
      final snap = await _bridge.getHomeSnapshot(includeCategoryCounts: true);
      if (ref.mounted && snap != null) {
        state = state.copyWith(homeSnapshot: snap);
      }
    }
  }

  void _updateTab(int index, FileTabSession nextTab) {
    final next = [...state.tabs];
    next[index] = nextTab;
    state = state.copyWith(tabs: next);
  }

  Future<List<String>> _loadStringList(String key) async {
    try {
      final raw = await _db.getSetting(key);
      if (raw == null || raw.isEmpty) return const [];
      return (jsonDecode(raw) as List<dynamic>).cast<String>();
    } catch (_) {
      return const [];
    }
  }
}
