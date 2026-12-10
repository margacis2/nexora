import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'file_api.g.dart';

export 'file_api.g.dart'
    show
        ApkInspectInfo,
        ArchiveEntryInfo,
        ChecksumResult,
        DirectoryPageRequest,
        DirectoryPageResult,
        DuplicateGroupInfo,
        FileConflictPolicy,
        FileEntryKind,
        FileJobProgressEvent,
        FileJobSpec,
        FileJobState,
        FileOperationType,
        FilePropertiesInfo,
        FileSearchRequest,
        FileSearchResult,
        FileSortField,
        FileThumbnailResult,
        NativeFileEntry,
        StorageAnalyzeResult,
        StorageHomeSnapshot,
        StorageVolumeInfo,
        TrashEntryRecord;

/// Bridge between NEXORA's Flutter File Manager UI and the background-threaded
/// Android Kotlin `NexoraFileServicePlugin` + `NexoraFileJobService` via Pigeon.
class FileServiceBridge implements FileServiceFlutterApi {
  FileServiceBridge({this.api});

  final FileServiceHostApi? api;
  FileServiceHostApi get _resolvedApi => api ?? FileServiceHostApi();

  final StreamController<FileJobProgressEvent> _jobProgressCtrl =
      StreamController<FileJobProgressEvent>.broadcast();
  final StreamController<
      ({String searchId, int scannedCount, List<NativeFileEntry> matches})>
      _searchProgressCtrl = StreamController.broadcast();

  bool _attached = false;

  bool get isAndroid => !kIsWeb && Platform.isAndroid;
  bool get isAvailable => api != null || isAndroid;

  Stream<FileJobProgressEvent> get jobProgressStream => _jobProgressCtrl.stream;
  Stream<({String searchId, int scannedCount, List<NativeFileEntry> matches})>
      get searchProgressStream => _searchProgressCtrl.stream;

  void ensureAttached() {
    if (_attached || !isAndroid) return;
    _attached = true;
    FileServiceFlutterApi.setUp(this);
  }

  void dispose() {
    _jobProgressCtrl.close();
    _searchProgressCtrl.close();
  }

  @override
  void onJobProgress(FileJobProgressEvent event) {
    if (!_jobProgressCtrl.isClosed) {
      _jobProgressCtrl.add(event);
    }
  }

  @override
  void onSearchProgress(
    String searchId,
    int scannedCount,
    List<NativeFileEntry> partialMatches,
  ) {
    if (!_searchProgressCtrl.isClosed) {
      _searchProgressCtrl.add((
        searchId: searchId,
        scannedCount: scannedCount,
        matches: partialMatches,
      ));
    }
  }

  Future<StorageHomeSnapshot?> getHomeSnapshot({
    bool includeCategoryCounts = true,
  }) async {
    if (!isAvailable) return null;
    ensureAttached();
    return _resolvedApi.getHomeSnapshot(includeCategoryCounts);
  }

  Future<DirectoryPageResult> listDirectoryChunk(
    DirectoryPageRequest request,
  ) async {
    if (!isAvailable) {
      return DirectoryPageResult(
        entries: const [],
        totalCount: 0,
        hasMore: false,
        isRestricted: false,
        nextOffset: 0,
        permissionMissing: false,
      );
    }
    ensureAttached();
    return _resolvedApi.listDirectoryChunk(request);
  }

  Future<List<NativeFileEntry>> listCategoryItems(
    String categoryKey, {
    int limit = 400,
  }) async {
    if (!isAvailable) return const [];
    return _resolvedApi.listCategoryItems(categoryKey, limit);
  }

  Future<FileSearchResult> searchFiles(FileSearchRequest request) async {
    if (!isAvailable) {
      return FileSearchResult(
        searchId: request.searchId,
        matches: const [],
        scannedCount: 0,
        cancelled: false,
        truncated: false,
      );
    }
    ensureAttached();
    return _resolvedApi.searchFiles(request);
  }

  Future<void> cancelSearch(String searchId) async {
    if (!isAvailable) return;
    await _resolvedApi.cancelSearch(searchId);
  }

  Future<int> getRecursiveFolderSize(String path, {String? taskId}) async {
    if (!isAvailable) return 0;
    return _resolvedApi.getRecursiveFolderSize(path, taskId);
  }

  Future<FilePropertiesInfo?> getProperties(
    String path, {
    bool computeExif = true,
    bool computeRecursiveSize = false,
  }) async {
    if (!isAvailable) return null;
    return _resolvedApi.getProperties(path, computeExif, computeRecursiveSize);
  }

  Future<ChecksumResult?> computeChecksums(String path) async {
    if (!isAvailable) return null;
    return _resolvedApi.computeChecksums(path);
  }

  Future<Uint8List?> loadFileThumbnail(
    String path, {
    int maxSizePx = 160,
  }) async {
    if (!isAvailable) return null;
    try {
      final res = await _resolvedApi.loadFileThumbnail(path, maxSizePx);
      return res.bytes;
    } catch (_) {
      return null;
    }
  }

  Future<String> enqueueJob(FileJobSpec spec) async {
    ensureAttached();
    return _resolvedApi.enqueueJob(spec);
  }

  Future<void> pauseOrResumeJob(String jobId, {required bool pause}) async {
    if (!isAvailable) return;
    await _resolvedApi.pauseOrResumeJob(jobId, pause);
  }

  Future<void> cancelJob(String jobId) async {
    if (!isAvailable) return;
    await _resolvedApi.cancelJob(jobId);
  }

  Future<void> resolveConflict(
    String jobId,
    FileConflictPolicy policy, {
    bool applyToAll = false,
  }) async {
    if (!isAvailable) return;
    await _resolvedApi.resolveConflict(jobId, policy, applyToAll);
  }

  Future<List<TrashEntryRecord>> listTrash(String trashRootPath) async {
    if (!isAvailable) return const [];
    return _resolvedApi.listTrash(trashRootPath);
  }

  Future<int> purgeExpiredTrash(String trashRootPath, int nowMs) async {
    if (!isAvailable) return 0;
    return _resolvedApi.purgeExpiredTrash(trashRootPath, nowMs);
  }

  Future<bool> emptyTrash(String trashRootPath) async {
    if (!isAvailable) return false;
    return _resolvedApi.emptyTrash(trashRootPath);
  }

  Future<bool> createDirectory(String parentPath, String name) async {
    if (!isAvailable) return false;
    return _resolvedApi.createDirectory(parentPath, name);
  }

  Future<bool> createEmptyFile(String parentPath, String name) async {
    if (!isAvailable) return false;
    return _resolvedApi.createEmptyFile(parentPath, name);
  }

  Future<bool> renameSingle(String sourcePath, String newName) async {
    if (!isAvailable) return false;
    return _resolvedApi.renameSingle(sourcePath, newName);
  }

  Future<List<ArchiveEntryInfo>> listArchiveEntries(String archivePath) async {
    if (!isAvailable) return const [];
    return _resolvedApi.listArchiveEntries(archivePath);
  }

  Future<int> extractArchiveEntries(
    String archivePath,
    String destDir, {
    List<String> selectedEntries = const [],
  }) async {
    if (!isAvailable) return 0;
    return _resolvedApi.extractArchiveEntries(
      archivePath,
      destDir,
      selectedEntries,
    );
  }

  Future<ApkInspectInfo?> inspectApk(String apkPath) async {
    if (!isAvailable) return null;
    return _resolvedApi.inspectApk(apkPath);
  }

  Future<bool> installApk(String apkPath) async {
    if (!isAvailable) return false;
    return _resolvedApi.installApk(apkPath);
  }

  Future<StorageAnalyzeResult?> analyzeStorage(
    String rootPath, {
    String? analyzeId,
  }) async {
    if (!isAvailable) return null;
    return _resolvedApi.analyzeStorage(rootPath, analyzeId);
  }

  Future<void> cancelAnalyze(String analyzeId) async {
    if (!isAvailable) return;
    await _resolvedApi.cancelAnalyze(analyzeId);
  }

  Future<bool> setAsWallpaperOrOpenWith(
    String path,
    String mimeType, {
    bool asWallpaper = false,
  }) async {
    if (!isAvailable) return false;
    return _resolvedApi.setAsWallpaperOrOpenWith(path, mimeType, asWallpaper);
  }
}
