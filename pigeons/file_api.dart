import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/android/file_api.g.dart',
    kotlinOut: 'android/app/src/main/kotlin/com/nexora/app/FileApi.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.nexora.app',
      errorClassName: 'FileApiFlutterError',
    ),
  ),
)
enum FileEntryKind {
  directory,
  image,
  video,
  audio,
  pdf,
  archive,
  apk,
  code,
  document,
  other,
}

enum FileSortField {
  name,
  size,
  modified,
  type,
}

enum FileOperationType {
  copy,
  move,
  deleteToTrash,
  deletePermanent,
  compressZip,
  extractZip,
  batchRename,
  restoreFromTrash,
}

enum FileConflictPolicy {
  ask,
  replace,
  skip,
  keepBoth,
}

enum FileJobState {
  queued,
  running,
  paused,
  waitingConflict,
  completed,
  cancelled,
  failed,
}

class StorageVolumeInfo {
  StorageVolumeInfo({
    required this.id,
    required this.label,
    required this.rootPath,
    this.safTreeUri,
    required this.totalBytes,
    required this.freeBytes,
    required this.usedBytes,
    required this.isRemovable,
    required this.isWritable,
  });

  String id;
  String label;
  String rootPath;
  String? safTreeUri;
  int totalBytes;
  int freeBytes;
  int usedBytes;
  bool isRemovable;
  bool isWritable;
}

class StorageHomeSnapshot {
  StorageHomeSnapshot({
    required this.volumes,
    required this.internalRoot,
    this.downloadsDir,
    this.dcimDir,
    this.documentsDir,
    this.picturesDir,
    this.whatsappMediaDir,
    this.telegramMediaDir,
    required this.categoryCounts,
    required this.categorySizes,
  });

  List<StorageVolumeInfo> volumes;
  String internalRoot;
  String? downloadsDir;
  String? dcimDir;
  String? documentsDir;
  String? picturesDir;
  String? whatsappMediaDir;
  String? telegramMediaDir;
  Map<String, int> categoryCounts;
  Map<String, int> categorySizes;
}

class NativeFileEntry {
  NativeFileEntry({
    required this.path,
    required this.name,
    required this.extension,
    required this.isDirectory,
    required this.isHidden,
    required this.isSymlink,
    required this.isRestricted,
    required this.sizeBytes,
    required this.modifiedMs,
    required this.mimeType,
    required this.kind,
    this.childCount,
    this.safUri,
    this.safDocId,
  });

  String path;
  String name;
  String extension;
  bool isDirectory;
  bool isHidden;
  bool isSymlink;
  bool isRestricted;
  int sizeBytes;
  int modifiedMs;
  String mimeType;
  FileEntryKind kind;
  int? childCount;
  String? safUri;
  String? safDocId;
}

class DirectoryPageRequest {
  DirectoryPageRequest({
    required this.path,
    this.safTreeUri,
    this.safDocId,
    required this.offset,
    required this.limit,
    required this.showHidden,
    required this.sortBy,
    required this.ascending,
    required this.foldersFirst,
    this.filterKind,
  });

  String path;
  String? safTreeUri;
  String? safDocId;
  int offset;
  int limit;
  bool showHidden;
  FileSortField sortBy;
  bool ascending;
  bool foldersFirst;
  FileEntryKind? filterKind;
}

class DirectoryPageResult {
  DirectoryPageResult({
    required this.entries,
    required this.totalCount,
    required this.hasMore,
    required this.isRestricted,
    this.restrictionReason,
    required this.nextOffset,
    required this.permissionMissing,
  });

  List<NativeFileEntry> entries;
  int totalCount;
  bool hasMore;
  bool isRestricted;
  String? restrictionReason;
  int nextOffset;
  bool permissionMissing;
}

class FileSearchRequest {
  FileSearchRequest({
    required this.searchId,
    required this.rootPath,
    required this.query,
    this.filterKind,
    required this.minSizeBytes,
    required this.maxSizeBytes,
    required this.modifiedAfterMs,
    required this.includeHidden,
  });

  String searchId;
  String rootPath;
  String query;
  FileEntryKind? filterKind;
  int minSizeBytes;
  int maxSizeBytes;
  int modifiedAfterMs;
  bool includeHidden;
}

class FileSearchResult {
  FileSearchResult({
    required this.searchId,
    required this.matches,
    required this.scannedCount,
    required this.cancelled,
    required this.truncated,
  });

  String searchId;
  List<NativeFileEntry> matches;
  int scannedCount;
  bool cancelled;
  bool truncated;
}

class FileJobSpec {
  FileJobSpec({
    required this.jobId,
    required this.type,
    required this.sourcePaths,
    required this.destinationPath,
    required this.conflictPolicy,
    required this.applyConflictToAll,
    this.renamePattern,
    this.trashRootPath,
  });

  String jobId;
  FileOperationType type;
  List<String> sourcePaths;
  String destinationPath;
  FileConflictPolicy conflictPolicy;
  bool applyConflictToAll;
  String? renamePattern;
  String? trashRootPath;
}

class FileJobProgressEvent {
  FileJobProgressEvent({
    required this.jobId,
    required this.type,
    required this.state,
    required this.processedItems,
    required this.totalItems,
    required this.processedBytes,
    required this.totalBytes,
    required this.currentItemName,
    this.conflictSourcePath,
    this.conflictDestPath,
    this.errorMessage,
    this.outputPath,
  });

  String jobId;
  FileOperationType type;
  FileJobState state;
  int processedItems;
  int totalItems;
  int processedBytes;
  int totalBytes;
  String currentItemName;
  String? conflictSourcePath;
  String? conflictDestPath;
  String? errorMessage;
  String? outputPath;
}

class TrashEntryRecord {
  TrashEntryRecord({
    required this.id,
    required this.originalPath,
    required this.trashedPath,
    required this.name,
    required this.isDirectory,
    required this.sizeBytes,
    required this.deletedAtMs,
    required this.expiresAtMs,
  });

  String id;
  String originalPath;
  String trashedPath;
  String name;
  bool isDirectory;
  int sizeBytes;
  int deletedAtMs;
  int expiresAtMs;
}

class ArchiveEntryInfo {
  ArchiveEntryInfo({
    required this.entryPath,
    required this.name,
    required this.isDirectory,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.modifiedMs,
  });

  String entryPath;
  String name;
  bool isDirectory;
  int compressedSize;
  int uncompressedSize;
  int modifiedMs;
}

class ApkInspectInfo {
  ApkInspectInfo({
    required this.path,
    required this.packageName,
    required this.appLabel,
    required this.versionName,
    required this.versionCode,
    required this.minSdk,
    required this.targetSdk,
    required this.permissions,
    this.iconPngBytes,
    required this.canRequestInstall,
  });

  String path;
  String packageName;
  String appLabel;
  String versionName;
  int versionCode;
  int minSdk;
  int targetSdk;
  List<String> permissions;
  Uint8List? iconPngBytes;
  bool canRequestInstall;
}

class FilePropertiesInfo {
  FilePropertiesInfo({
    required this.path,
    required this.name,
    required this.isDirectory,
    required this.isSymlink,
    required this.isReadable,
    required this.isWritable,
    required this.mimeType,
    required this.permissionsString,
    required this.totalSizeBytes,
    required this.fileCount,
    required this.folderCount,
    required this.modifiedMs,
    this.imageWidth,
    this.imageHeight,
    this.exifSummary,
  });

  String path;
  String name;
  bool isDirectory;
  bool isSymlink;
  bool isReadable;
  bool isWritable;
  String mimeType;
  String permissionsString;
  int totalSizeBytes;
  int fileCount;
  int folderCount;
  int modifiedMs;
  int? imageWidth;
  int? imageHeight;
  String? exifSummary;
}

class ChecksumResult {
  ChecksumResult({
    required this.path,
    required this.md5Hex,
    required this.sha256Hex,
  });

  String path;
  String md5Hex;
  String sha256Hex;
}

class DuplicateGroupInfo {
  DuplicateGroupInfo({
    required this.sha256Hex,
    required this.sizeBytes,
    required this.files,
  });

  String sha256Hex;
  int sizeBytes;
  List<NativeFileEntry> files;
}

class StorageAnalyzeResult {
  StorageAnalyzeResult({
    required this.largestFiles,
    required this.largestFolders,
    required this.duplicates,
    required this.junkFiles,
    required this.totalReclaimableBytes,
    required this.cancelled,
  });

  List<NativeFileEntry> largestFiles;
  List<NativeFileEntry> largestFolders;
  List<DuplicateGroupInfo> duplicates;
  List<NativeFileEntry> junkFiles;
  int totalReclaimableBytes;
  bool cancelled;
}

class FileThumbnailResult {
  FileThumbnailResult({
    this.bytes,
    this.error,
  });

  Uint8List? bytes;
  String? error;
}

@HostApi()
abstract class FileServiceHostApi {
  @async
  StorageHomeSnapshot getHomeSnapshot(bool includeCategoryCounts);

  @async
  DirectoryPageResult listDirectoryChunk(DirectoryPageRequest request);

  @async
  List<NativeFileEntry> listCategoryItems(String categoryKey, int limit);

  @async
  FileSearchResult searchFiles(FileSearchRequest request);

  void cancelSearch(String searchId);

  @async
  int getRecursiveFolderSize(String path, String? taskId);

  @async
  FilePropertiesInfo getProperties(
    String path,
    bool computeExif,
    bool computeRecursiveSize,
  );

  @async
  ChecksumResult computeChecksums(String path);

  @async
  FileThumbnailResult loadFileThumbnail(String path, int maxSizePx);

  @async
  String enqueueJob(FileJobSpec spec);

  void pauseOrResumeJob(String jobId, bool pause);

  void cancelJob(String jobId);

  void resolveConflict(
    String jobId,
    FileConflictPolicy policy,
    bool applyToAll,
  );

  @async
  List<TrashEntryRecord> listTrash(String trashRootPath);

  @async
  int purgeExpiredTrash(String trashRootPath, int nowMs);

  @async
  bool emptyTrash(String trashRootPath);

  @async
  bool createDirectory(String parentPath, String name);

  @async
  bool createEmptyFile(String parentPath, String name);

  @async
  bool renameSingle(String sourcePath, String newName);

  @async
  List<ArchiveEntryInfo> listArchiveEntries(String archivePath);

  @async
  int extractArchiveEntries(
    String archivePath,
    String destDir,
    List<String> selectedEntries,
  );

  @async
  ApkInspectInfo inspectApk(String apkPath);

  @async
  bool installApk(String apkPath);

  @async
  StorageAnalyzeResult analyzeStorage(String rootPath, String? analyzeId);

  void cancelAnalyze(String analyzeId);

  @async
  bool setAsWallpaperOrOpenWith(
    String path,
    String mimeType,
    bool asWallpaper,
  );
}

@FlutterApi()
abstract class FileServiceFlutterApi {
  void onJobProgress(FileJobProgressEvent event);

  void onSearchProgress(
    String searchId,
    int scannedCount,
    List<NativeFileEntry> partialMatches,
  );
}
