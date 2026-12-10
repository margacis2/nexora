import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/storage/storage_permission_service.dart';
import '../../platform/android/file_service_bridge.dart';

export '../../platform/android/file_service_bridge.dart';

enum FileBrowserViewMode { list, detailed, grid, thumbnail }

enum FileClipboardMode { copy, move }

class FileBreadcrumbItem {
  const FileBreadcrumbItem({required this.label, required this.path});

  final String label;
  final String path;
}

class FileClipboardState {
  const FileClipboardState({
    this.items = const [],
    this.mode = FileClipboardMode.copy,
  });

  final List<NativeFileEntry> items;
  final FileClipboardMode mode;

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
}

class FileTabSession {
  const FileTabSession({
    required this.id,
    required this.title,
    required this.currentPath,
    this.safTreeUri,
    this.safDocId,
    this.categoryKey,
    this.backStack = const [],
    this.entries = const [],
    this.totalCount = 0,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isRestricted = false,
    this.restrictionReason,
    this.permissionMissing = false,
    this.errorMessage,
  });

  final String id;
  final String title;
  final String currentPath;
  final String? safTreeUri;
  final String? safDocId;
  final String? categoryKey;
  final List<String> backStack;
  final List<NativeFileEntry> entries;
  final int totalCount;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isRestricted;
  final String? restrictionReason;
  final bool permissionMissing;
  final String? errorMessage;

  FileTabSession copyWith({
    String? title,
    String? currentPath,
    Object? safTreeUri = _sentinel,
    Object? safDocId = _sentinel,
    Object? categoryKey = _sentinel,
    List<String>? backStack,
    List<NativeFileEntry>? entries,
    int? totalCount,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isRestricted,
    Object? restrictionReason = _sentinel,
    bool? permissionMissing,
    Object? errorMessage = _sentinel,
  }) {
    return FileTabSession(
      id: id,
      title: title ?? this.title,
      currentPath: currentPath ?? this.currentPath,
      safTreeUri:
          identical(safTreeUri, _sentinel) ? this.safTreeUri : safTreeUri as String?,
      safDocId:
          identical(safDocId, _sentinel) ? this.safDocId : safDocId as String?,
      categoryKey: identical(categoryKey, _sentinel)
          ? this.categoryKey
          : categoryKey as String?,
      backStack: backStack ?? this.backStack,
      entries: entries ?? this.entries,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRestricted: isRestricted ?? this.isRestricted,
      restrictionReason: identical(restrictionReason, _sentinel)
          ? this.restrictionReason
          : restrictionReason as String?,
      permissionMissing: permissionMissing ?? this.permissionMissing,
      errorMessage: identical(errorMessage, _sentinel)
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}

class FileManagerState {
  const FileManagerState({
    this.sectionIndex = 0,
    this.storageAccess,
    this.homeSnapshot,
    this.loadingHome = false,
    this.tabs = const [],
    this.activeTabIndex = 0,
    this.dualPane = false,
    this.secondaryTabIndex = 1,
    this.viewMode = FileBrowserViewMode.list,
    this.sortBy = FileSortField.name,
    this.ascending = true,
    this.foldersFirst = true,
    this.showHidden = false,
    this.filterKind,
    this.selectedPaths = const {},
    this.clipboard = const FileClipboardState(),
    this.favorites = const [],
    this.recentSearches = const [],
    this.jobs = const {},
    this.trashItems = const [],
    this.searchResults = const [],
    this.searchScannedCount = 0,
    this.searching = false,
    this.activeSearchId,
    this.analyzeResult,
    this.analyzing = false,
    this.activeAnalyzeId,
    this.statusBanner,
  });

  final int sectionIndex;
  final StorageAccessStatus? storageAccess;
  final StorageHomeSnapshot? homeSnapshot;
  final bool loadingHome;
  final List<FileTabSession> tabs;
  final int activeTabIndex;
  final bool dualPane;
  final int secondaryTabIndex;
  final FileBrowserViewMode viewMode;
  final FileSortField sortBy;
  final bool ascending;
  final bool foldersFirst;
  final bool showHidden;
  final FileEntryKind? filterKind;
  final Set<String> selectedPaths;
  final FileClipboardState clipboard;
  final List<String> favorites;
  final List<String> recentSearches;
  final Map<String, FileJobProgressEvent> jobs;
  final List<TrashEntryRecord> trashItems;
  final List<NativeFileEntry> searchResults;
  final int searchScannedCount;
  final bool searching;
  final String? activeSearchId;
  final StorageAnalyzeResult? analyzeResult;
  final bool analyzing;
  final String? activeAnalyzeId;
  final String? statusBanner;

  FileTabSession? get activeTab =>
      tabs.isNotEmpty && activeTabIndex >= 0 && activeTabIndex < tabs.length
          ? tabs[activeTabIndex]
          : null;

  bool get isSelectionMode => selectedPaths.isNotEmpty;

  FileJobProgressEvent? get pendingConflictJob {
    for (final j in jobs.values) {
      if (j.state == FileJobState.waitingConflict) return j;
    }
    return null;
  }

  FileJobProgressEvent? get activeRunningJob {
    for (final j in jobs.values) {
      if (j.state == FileJobState.running ||
          j.state == FileJobState.paused ||
          j.state == FileJobState.queued) {
        return j;
      }
    }
    return null;
  }

  FileManagerState copyWith({
    int? sectionIndex,
    StorageAccessStatus? storageAccess,
    Object? homeSnapshot = _sentinel,
    bool? loadingHome,
    List<FileTabSession>? tabs,
    int? activeTabIndex,
    bool? dualPane,
    int? secondaryTabIndex,
    FileBrowserViewMode? viewMode,
    FileSortField? sortBy,
    bool? ascending,
    bool? foldersFirst,
    bool? showHidden,
    Object? filterKind = _sentinel,
    Set<String>? selectedPaths,
    FileClipboardState? clipboard,
    List<String>? favorites,
    List<String>? recentSearches,
    Map<String, FileJobProgressEvent>? jobs,
    List<TrashEntryRecord>? trashItems,
    List<NativeFileEntry>? searchResults,
    int? searchScannedCount,
    bool? searching,
    Object? activeSearchId = _sentinel,
    Object? analyzeResult = _sentinel,
    bool? analyzing,
    Object? activeAnalyzeId = _sentinel,
    Object? statusBanner = _sentinel,
  }) {
    return FileManagerState(
      sectionIndex: sectionIndex ?? this.sectionIndex,
      storageAccess: storageAccess ?? this.storageAccess,
      homeSnapshot: identical(homeSnapshot, _sentinel)
          ? this.homeSnapshot
          : homeSnapshot as StorageHomeSnapshot?,
      loadingHome: loadingHome ?? this.loadingHome,
      tabs: tabs ?? this.tabs,
      activeTabIndex: activeTabIndex ?? this.activeTabIndex,
      dualPane: dualPane ?? this.dualPane,
      secondaryTabIndex: secondaryTabIndex ?? this.secondaryTabIndex,
      viewMode: viewMode ?? this.viewMode,
      sortBy: sortBy ?? this.sortBy,
      ascending: ascending ?? this.ascending,
      foldersFirst: foldersFirst ?? this.foldersFirst,
      showHidden: showHidden ?? this.showHidden,
      filterKind: identical(filterKind, _sentinel)
          ? this.filterKind
          : filterKind as FileEntryKind?,
      selectedPaths: selectedPaths ?? this.selectedPaths,
      clipboard: clipboard ?? this.clipboard,
      favorites: favorites ?? this.favorites,
      recentSearches: recentSearches ?? this.recentSearches,
      jobs: jobs ?? this.jobs,
      trashItems: trashItems ?? this.trashItems,
      searchResults: searchResults ?? this.searchResults,
      searchScannedCount: searchScannedCount ?? this.searchScannedCount,
      searching: searching ?? this.searching,
      activeSearchId: identical(activeSearchId, _sentinel)
          ? this.activeSearchId
          : activeSearchId as String?,
      analyzeResult: identical(analyzeResult, _sentinel)
          ? this.analyzeResult
          : analyzeResult as StorageAnalyzeResult?,
      analyzing: analyzing ?? this.analyzing,
      activeAnalyzeId: identical(activeAnalyzeId, _sentinel)
          ? this.activeAnalyzeId
          : activeAnalyzeId as String?,
      statusBanner: identical(statusBanner, _sentinel)
          ? this.statusBanner
          : statusBanner as String?,
    );
  }
}

const Object _sentinel = Object();

/// Builds clickable path breadcrumbs from [path], anchored at [rootPath] if given.
List<FileBreadcrumbItem> buildPathBreadcrumbs(
  String path, {
  String? rootPath,
}) {
  if (path.isEmpty) return const [];
  final norm = p.normalize(path);
  final normRoot =
      rootPath != null && rootPath.isNotEmpty ? p.normalize(rootPath) : null;

  if (normRoot != null && (norm == normRoot || p.isWithin(normRoot, norm))) {
    final crumbs = <FileBreadcrumbItem>[
      FileBreadcrumbItem(
        label: p.basename(normRoot).isEmpty ? 'Storage' : p.basename(normRoot),
        path: normRoot,
      ),
    ];
    if (norm != normRoot) {
      final rel = p.relative(norm, from: normRoot);
      var accum = normRoot;
      for (final seg in p.split(rel)) {
        if (seg.isEmpty || seg == '.') continue;
        accum = p.join(accum, seg);
        crumbs.add(FileBreadcrumbItem(label: seg, path: accum));
      }
    }
    return crumbs;
  }

  final parts = p.split(norm);
  final crumbs = <FileBreadcrumbItem>[];
  var accum = '';
  for (var i = 0; i < parts.length; i++) {
    final seg = parts[i];
    if (seg.isEmpty) continue;
    accum = i == 0 ? seg : p.join(accum, seg);
    crumbs.add(
      FileBreadcrumbItem(
        label: seg == '/' || seg.endsWith('\\') ? 'Root' : seg,
        path: accum,
      ),
    );
  }
  return crumbs;
}

/// Pure immutable filter + sort helper used in state updates and unit tests.
List<NativeFileEntry> sortAndFilterEntries(
  List<NativeFileEntry> input, {
  required FileSortField sortBy,
  required bool ascending,
  required bool foldersFirst,
  required bool showHidden,
  FileEntryKind? filterKind,
}) {
  final filtered = input.where((e) {
    if (!showHidden && e.isHidden) return false;
    if (filterKind != null && e.kind != filterKind) return false;
    return true;
  }).toList();

  filtered.sort((a, b) {
    if (foldersFirst && a.isDirectory != b.isDirectory) {
      return a.isDirectory ? -1 : 1;
    }
    final cmp = switch (sortBy) {
      FileSortField.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      FileSortField.size => a.sizeBytes.compareTo(b.sizeBytes),
      FileSortField.modified => a.modifiedMs.compareTo(b.modifiedMs),
      FileSortField.type => a.extension.compareTo(b.extension),
    };
    return ascending ? cmp : -cmp;
  });
  return filtered;
}

/// Validates whether copying/moving [sourcePath] to [destDirPath] is invalid
/// (moving into the same folder, or copying/moving a folder into itself/descendant).
bool isInvalidSelfOrSubfolderOperation({
  required String sourcePath,
  required String destDirPath,
  required bool isMove,
}) {
  final src = p.canonicalize(sourcePath);
  final dst = p.canonicalize(destDirPath);
  if (src == dst || p.isWithin(src, dst)) return true;
  if (isMove && p.canonicalize(p.dirname(src)) == dst) return true;
  return false;
}

/// Pure conflict filename resolver supporting `replace`, `skip`, `keepBoth`.
/// Returns `null` when [policy] is `FileConflictPolicy.skip`.
String? resolveConflictTargetPath({
  required String desiredPath,
  required FileConflictPolicy policy,
  required bool Function(String candidate) existsCheck,
}) {
  if (!existsCheck(desiredPath)) return desiredPath;
  switch (policy) {
    case FileConflictPolicy.skip:
      return null;
    case FileConflictPolicy.replace:
      return desiredPath;
    case FileConflictPolicy.keepBoth:
    case FileConflictPolicy.ask:
      final dir = p.dirname(desiredPath);
      final fileName = p.basename(desiredPath);
      final dot = fileName.lastIndexOf('.');
      final hasExt = dot > 0;
      final base = hasExt ? fileName.substring(0, dot) : fileName;
      final ext = hasExt ? fileName.substring(dot) : '';
      var n = 1;
      while (true) {
        final candidate = p.join(dir, '$base ($n)$ext');
        if (!existsCheck(candidate)) return candidate;
        n++;
      }
  }
}

/// Returns `true` when [entryName] escapes [destDir] (Zip-Slip protection).
bool isZipSlipUnsafe(String entryName, String destDir) {
  final cleanDest = p.normalize(p.absolute(destDir));
  final cleanTarget = p.normalize(p.join(cleanDest, entryName));
  return cleanTarget != cleanDest && !p.isWithin(cleanDest, cleanTarget);
}

const int kTrashRetentionMs = 30 * 24 * 3600 * 1000;

bool isTrashEntryExpired(TrashEntryRecord record, int nowMs) =>
    record.expiresAtMs <= nowMs;

/// In-memory pure-Dart representation of a queued operation (used in host tests
/// alongside native `NexoraFileJobService`).
class FileOperationQueueItem {
  const FileOperationQueueItem({
    required this.spec,
    this.state = FileJobState.queued,
    this.processedItems = 0,
  });

  final FileJobSpec spec;
  final FileJobState state;
  final int processedItems;

  FileOperationQueueItem copyWith({FileJobState? state, int? processedItems}) {
    return FileOperationQueueItem(
      spec: spec,
      state: state ?? this.state,
      processedItems: processedItems ?? this.processedItems,
    );
  }
}

class FileOperationQueueCoordinator {
  final List<FileOperationQueueItem> _items = [];

  List<FileOperationQueueItem> get items => List.unmodifiable(_items);

  void enqueue(FileJobSpec spec) {
    _items.add(FileOperationQueueItem(spec: spec));
  }

  void markState(String jobId, FileJobState next) {
    final idx = _items.indexWhere((e) => e.spec.jobId == jobId);
    if (idx >= 0) {
      _items[idx] = _items[idx].copyWith(state: next);
    }
  }

  void cancel(String jobId) => markState(jobId, FileJobState.cancelled);

  void pause(String jobId) => markState(jobId, FileJobState.paused);

  void resume(String jobId) => markState(jobId, FileJobState.running);

  FileOperationQueueItem? nextRunnable() {
    for (final item in _items) {
      if (item.state == FileJobState.queued) return item;
    }
    return null;
  }
}

String formatFileBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String formatFileTimestamp(int modifiedMs) {
  if (modifiedMs <= 0) return 'Unknown';
  final dt = DateTime.fromMillisecondsSinceEpoch(modifiedMs);
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${dt.year}-$m-$d $hh:$mm';
}

String fileExtensionUpper(NativeFileEntry entry) {
  if (entry.isDirectory) return 'DIR';
  if (entry.extension.isEmpty) return 'FILE';
  return entry.extension.toUpperCase();
}

bool isCaseCollisionInFolder(
  String newName,
  Iterable<String> existingNames,
) {
  final target = newName.toLowerCase();
  for (final name in existingNames) {
    if (name.toLowerCase() == target && name != newName) return true;
  }
  return false;
}

/// Checks symlink guard cleanly where dart:io can inspect local paths in tests.
bool isLocalPathSymlink(String path) =>
    FileSystemEntity.isLinkSync(path);
