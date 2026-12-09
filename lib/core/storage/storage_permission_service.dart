import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Current Android storage access status across sideload (`MANAGE_EXTERNAL_STORAGE`)
/// and Play-compliant (`SAF` folder grants + `MediaStore`) modes.
class StorageAccessStatus {
  const StorageAccessStatus({
    required this.isPlayFlavor,
    required this.hasManageAllFiles,
    required this.sdkInt,
    required this.grantedSafUris,
  });

  final bool isPlayFlavor;
  final bool hasManageAllFiles;
  final int sdkInt;
  final List<String> grantedSafUris;

  bool get hasBroadOrSafAccess =>
      hasManageAllFiles || grantedSafUris.isNotEmpty;

  factory StorageAccessStatus.fromMap(Map<String, Object?> map) {
    final rawUris = (map['grantedSafUris'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(growable: false);
    return StorageAccessStatus(
      isPlayFlavor: (map['isPlayFlavor'] as bool?) ?? false,
      hasManageAllFiles: (map['hasManageAllFiles'] as bool?) ?? false,
      sdkInt: (map['sdkInt'] as int?) ?? 0,
      grantedSafUris: rawUris,
    );
  }
}

/// Discovered PDF metadata returned from MediaStore / SAF / filesystem scan.
class ScannedPdfRecord {
  const ScannedPdfRecord({
    required this.path,
    required this.name,
    required this.folder,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  final String path;
  final String name;
  final String folder;
  final int sizeBytes;
  final DateTime modifiedAt;

  factory ScannedPdfRecord.fromMap(Map<dynamic, dynamic> map) {
    final modMs = (map['modifiedMs'] as num?)?.toInt() ?? 0;
    return ScannedPdfRecord(
      path: (map['path'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Document.pdf',
      folder: (map['folder'] as String?) ?? 'Device',
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      modifiedAt: DateTime.fromMillisecondsSinceEpoch(modMs, isUtc: true),
    );
  }
}

class GalleryAlbum {
  const GalleryAlbum({
    required this.id,
    required this.name,
    required this.count,
  });

  final String id;
  final String name;
  final int count;

  factory GalleryAlbum.fromMap(Map<dynamic, dynamic> map) => GalleryAlbum(
        id: (map['id'] as String?) ?? 'all',
        name: (map['name'] as String?) ?? 'Album',
        count: (map['count'] as num?)?.toInt() ?? 0,
      );
}

class GalleryImageItem {
  const GalleryImageItem({
    required this.contentUri,
    required this.path,
    required this.name,
    required this.albumId,
    required this.albumName,
    required this.sizeBytes,
    required this.modifiedAt,
    required this.width,
    required this.height,
  });

  final String contentUri;
  final String path;
  final String name;
  final String albumId;
  final String albumName;
  final int sizeBytes;
  final DateTime modifiedAt;
  final int width;
  final int height;

  factory GalleryImageItem.fromMap(Map<dynamic, dynamic> map) {
    final modMs = (map['modifiedMs'] as num?)?.toInt() ?? 0;
    return GalleryImageItem(
      contentUri: (map['contentUri'] as String?) ?? '',
      path: (map['path'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'image.jpg',
      albumId: (map['albumId'] as String?) ?? 'all',
      albumName: (map['albumName'] as String?) ?? 'Pictures',
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      modifiedAt: DateTime.fromMillisecondsSinceEpoch(modMs, isUtc: true),
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
    );
  }
}

class DeviceStorageStats {
  const DeviceStorageStats({
    required this.totalBytes,
    required this.freeBytes,
    required this.usedBytes,
    required this.internalRoot,
    required this.downloadsDir,
    required this.dcimDir,
    required this.documentsDir,
    required this.picturesDir,
    this.whatsappMediaDir,
  });

  final int totalBytes;
  final int freeBytes;
  final int usedBytes;
  final String internalRoot;
  final String downloadsDir;
  final String dcimDir;
  final String documentsDir;
  final String picturesDir;
  final String? whatsappMediaDir;

  factory DeviceStorageStats.fromMap(Map<dynamic, dynamic> m) =>
      DeviceStorageStats(
        totalBytes: (m['totalBytes'] as num?)?.toInt() ?? 0,
        freeBytes: (m['freeBytes'] as num?)?.toInt() ?? 0,
        usedBytes: (m['usedBytes'] as num?)?.toInt() ?? 0,
        internalRoot: (m['internalRoot'] as String?) ?? '',
        downloadsDir: (m['downloadsDir'] as String?) ?? '',
        dcimDir: (m['dcimDir'] as String?) ?? '',
        documentsDir: (m['documentsDir'] as String?) ?? '',
        picturesDir: (m['picturesDir'] as String?) ?? '',
        whatsappMediaDir: m['whatsappMediaDir'] as String?,
      );
}

class MediaStoreFileEntry {
  const MediaStoreFileEntry({
    required this.uri,
    required this.path,
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  final String uri;
  final String path;
  final String name;
  final String mimeType;
  final int sizeBytes;
  final DateTime modifiedAt;

  factory MediaStoreFileEntry.fromMap(Map<dynamic, dynamic> m) {
    final modMs = (m['modifiedMs'] as num?)?.toInt() ?? 0;
    return MediaStoreFileEntry(
      uri: (m['uri'] as String?) ?? '',
      path: (m['path'] as String?) ?? '',
      name: (m['name'] as String?) ?? 'file',
      mimeType: (m['mimeType'] as String?) ?? '',
      sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
      modifiedAt: DateTime.fromMillisecondsSinceEpoch(modMs, isUtc: true),
    );
  }
}

class MediaStoreCategoryResult {
  const MediaStoreCategoryResult({
    this.counts = const {},
    this.sizes = const {},
    this.items = const [],
  });

  final Map<String, int> counts;
  final Map<String, int> sizes;
  final List<MediaStoreFileEntry> items;
}

class SafDirectoryEntry {
  const SafDirectoryEntry({
    required this.documentId,
    required this.uri,
    required this.name,
    required this.mimeType,
    required this.isDirectory,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  final String documentId;
  final String uri;
  final String name;
  final String mimeType;
  final bool isDirectory;
  final int sizeBytes;
  final DateTime modifiedAt;

  factory SafDirectoryEntry.fromMap(Map<dynamic, dynamic> m) {
    final modMs = (m['modifiedMs'] as num?)?.toInt() ?? 0;
    return SafDirectoryEntry(
      documentId: (m['documentId'] as String?) ?? '',
      uri: (m['uri'] as String?) ?? '',
      name: (m['name'] as String?) ?? '',
      mimeType: (m['mimeType'] as String?) ?? '',
      isDirectory: (m['isDirectory'] as bool?) ?? false,
      sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
      modifiedAt: DateTime.fromMillisecondsSinceEpoch(modMs, isUtc: true),
    );
  }
}

/// Shared storage access, MediaStore, SAF grant, printing, and external
/// "Open with" service shared across PDF Tools (Section 4), Image Editor (Section 5),
/// Media Center (Section 8), and File Manager (Section 9).
class StoragePermissionService {
  const StoragePermissionService();

  static const MethodChannel _storageChannel =
      MethodChannel('com.nexora.app/storage');
  static const MethodChannel _platformChannel =
      MethodChannel('com.nexora.app/platform');

  bool get isAndroid => !kIsWeb && Platform.isAndroid;

  Future<StorageAccessStatus> getAccessStatus() async {
    if (!isAndroid) {
      return const StorageAccessStatus(
        isPlayFlavor: false,
        hasManageAllFiles: false,
        sdkInt: 0,
        grantedSafUris: [],
      );
    }
    try {
      final raw = await _storageChannel.invokeMapMethod<String, Object?>(
        'getStoragePermissionState',
      );
      return StorageAccessStatus.fromMap(raw ?? const {});
    } catch (_) {
      return const StorageAccessStatus(
        isPlayFlavor: false,
        hasManageAllFiles: false,
        sdkInt: 0,
        grantedSafUris: [],
      );
    }
  }

  /// Opens the Android Settings screen for `MANAGE_EXTERNAL_STORAGE` (sideload
  /// flavor) or requests legacy `READ_EXTERNAL_STORAGE` below Android 11.
  Future<bool> requestAllFilesAccess() async {
    if (!isAndroid) return false;
    final status = await getAccessStatus();
    if (status.isPlayFlavor) {
      final saf = await openSafFolderGrant();
      return saf != null;
    }
    if (status.sdkInt >= 30) {
      final res = await _storageChannel.invokeMethod<bool>(
        'requestManageExternalStorage',
      );
      return res ?? false;
    }
    final legacy = await _platformChannel.invokeMapMethod<String, bool>(
      'requestPermissions',
      {
        'permissions': const [
          'android.permission.READ_EXTERNAL_STORAGE',
          'android.permission.WRITE_EXTERNAL_STORAGE',
        ],
      },
    );
    return legacy?['android.permission.READ_EXTERNAL_STORAGE'] ?? false;
  }

  /// Launches SAF `ACTION_OPEN_DOCUMENT_TREE` and persists folder grant.
  Future<String?> openSafFolderGrant() async {
    if (!isAndroid) return null;
    try {
      return await _storageChannel.invokeMethod<String>('openSafDirectoryPicker');
    } catch (_) {
      return null;
    }
  }

  /// Requests explicit OS runtime media permissions (`READ_MEDIA_*` / legacy).
  Future<Map<String, bool>> requestMediaPermissions({
    bool images = false,
    bool video = false,
    bool audio = false,
  }) async {
    if (!isAndroid) return const {};
    final status = await getAccessStatus();
    final perms = <String>[];
    if (status.sdkInt >= 33) {
      if (images) perms.add('android.permission.READ_MEDIA_IMAGES');
      if (video) perms.add('android.permission.READ_MEDIA_VIDEO');
      if (audio) perms.add('android.permission.READ_MEDIA_AUDIO');
    } else {
      perms.add('android.permission.READ_EXTERNAL_STORAGE');
    }
    if (perms.isEmpty) return const {};
    try {
      final res = await _platformChannel.invokeMapMethod<String, bool>(
        'requestPermissions',
        {'permissions': perms},
      );
      return res ?? const {};
    } catch (_) {
      return const {};
    }
  }

  Future<List<ScannedPdfRecord>> scanDevicePdfs({
    bool includeFilesystem = true,
  }) async {
    if (!isAndroid) return const [];
    try {
      final raw = await _storageChannel.invokeListMethod<dynamic>(
        'scanDevicePdfs',
        {'includeFilesystem': includeFilesystem},
      );
      if (raw == null) return const [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map(ScannedPdfRecord.fromMap)
          .where((r) => r.path.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<bool> printPdf(String path, String jobName) async {
    if (!isAndroid) return false;
    try {
      final res = await _storageChannel.invokeMethod<bool>('printPdfDocument', {
        'path': path,
        'jobName': jobName,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openWithExternalApp(
    String path, {
    String mimeType = 'application/pdf',
  }) async {
    if (!isAndroid) return false;
    try {
      final res =
          await _storageChannel.invokeMethod<bool>('openWithExternalApp', {
        'path': path,
        'mimeType': mimeType,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteStorageFile(String path) async {
    if (!isAndroid) {
      try {
        final f = File(path);
        if (await f.exists()) {
          await f.delete();
          return true;
        }
      } catch (_) {}
      return false;
    }
    try {
      final res = await _storageChannel.invokeMethod<bool>(
        'deleteStorageFile',
        {'path': path},
      );
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<({List<GalleryAlbum> albums, List<GalleryImageItem> images})>
      queryMediaStoreImages({
    String? bucketId,
    String? query,
    int limit = 400,
  }) async {
    if (!isAndroid) {
      return (albums: const <GalleryAlbum>[], images: const <GalleryImageItem>[]);
    }
    try {
      final raw = await _storageChannel.invokeMapMethod<String, Object?>(
        'queryMediaStoreImages',
        {'bucketId': bucketId, 'query': query, 'limit': limit},
      );
      final albums = (raw?['albums'] as List<dynamic>? ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .map(GalleryAlbum.fromMap)
          .toList(growable: false);
      final images = (raw?['images'] as List<dynamic>? ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .map(GalleryImageItem.fromMap)
          .toList(growable: false);
      return (albums: albums, images: images);
    } catch (_) {
      return (albums: const <GalleryAlbum>[], images: const <GalleryImageItem>[]);
    }
  }

  Future<Uint8List?> loadMediaThumbnail(
    String uriOrPath, {
    int maxSize = 240,
  }) async {
    if (!isAndroid) return null;
    try {
      return await _storageChannel.invokeMethod<Uint8List>(
        'loadMediaThumbnail',
        {'uriOrPath': uriOrPath, 'maxSize': maxSize},
      );
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> readUriBytes(String uriOrPath) async {
    if (!isAndroid) {
      final f = File(uriOrPath);
      return f.existsSync() ? f.readAsBytes() : null;
    }
    try {
      return await _storageChannel.invokeMethod<Uint8List>(
        'readUriBytes',
        {'uriOrPath': uriOrPath},
      );
    } catch (_) {
      return null;
    }
  }

  Future<String?> captureCameraImage() async {
    if (!isAndroid) return null;
    final permMap = await _platformChannel.invokeMapMethod<String, bool>(
      'requestPermissions',
      {'permissions': const ['android.permission.CAMERA']},
    );
    if (permMap?['android.permission.CAMERA'] != true) {
      return null;
    }
    try {
      return await _storageChannel.invokeMethod<String>('captureCameraImage');
    } catch (_) {
      return null;
    }
  }

  Future<String?> saveImageToGalleryMediaStore({
    required String sourcePath,
    required String displayName,
    required String mimeType,
  }) async {
    if (!isAndroid) return null;
    try {
      return await _storageChannel.invokeMethod<String>(
        'saveImageToGalleryMediaStore',
        {
          'sourcePath': sourcePath,
          'displayName': displayName,
          'mimeType': mimeType,
        },
      );
    } catch (_) {
      return null;
    }
  }

  Future<DeviceStorageStats?> getDeviceStorageStats() async {
    if (!isAndroid) return null;
    try {
      final raw = await _storageChannel.invokeMapMethod<String, dynamic>(
        'getDeviceStorageStats',
      );
      if (raw == null) return null;
      return DeviceStorageStats.fromMap(raw);
    } catch (_) {
      return null;
    }
  }

  Future<MediaStoreCategoryResult> queryMediaStoreFileCategories({
    String? category,
  }) async {
    if (!isAndroid) return const MediaStoreCategoryResult();
    try {
      final raw = await _storageChannel.invokeMapMethod<String, dynamic>(
        'queryMediaStoreFileCategories',
        {'category': category},
      );
      if (raw == null) return const MediaStoreCategoryResult();
      final countsRaw = raw['counts'] as Map<dynamic, dynamic>? ?? const {};
      final sizesRaw = raw['sizes'] as Map<dynamic, dynamic>? ?? const {};
      final itemsRaw = raw['items'] as List<dynamic>? ?? const [];
      return MediaStoreCategoryResult(
        counts: {
          for (final e in countsRaw.entries)
            e.key.toString(): (e.value as num?)?.toInt() ?? 0,
        },
        sizes: {
          for (final e in sizesRaw.entries)
            e.key.toString(): (e.value as num?)?.toInt() ?? 0,
        },
        items: itemsRaw
            .whereType<Map<dynamic, dynamic>>()
            .map(MediaStoreFileEntry.fromMap)
            .toList(growable: false),
      );
    } catch (_) {
      return const MediaStoreCategoryResult();
    }
  }

  Future<List<SafDirectoryEntry>> listSafDirectory(
    String treeUri, {
    String? documentId,
  }) async {
    if (!isAndroid) return const [];
    try {
      final raw = await _storageChannel.invokeListMethod<dynamic>(
        'listSafDirectory',
        {'treeUri': treeUri, 'documentId': documentId},
      );
      return (raw ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .map(SafDirectoryEntry.fromMap)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  /// Clear explanation dialog shared before opening Android all-files / SAF grant.
  static Future<bool> showStorageAccessExplainer(
    BuildContext context, {
    required bool isPlayFlavor,
    required String featureName,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isPlayFlavor ? 'Grant Folder Access' : 'Allow Storage Access',
        ),
        content: Text(
          isPlayFlavor
              ? 'To index and manage local files inside $featureName on Play-compliant builds, pick one or more device folders (e.g. Documents or Downloads) via Android Storage Access Framework.'
              : 'To scan your device for local documents inside $featureName (sideload build), NEXORA uses Android All-Files Access locally on device — nothing leaves your phone. You can alternatively grant a single SAF folder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isPlayFlavor ? 'Choose Folder' : 'Continue'),
          ),
        ],
      ),
    );
    return res ?? false;
  }
}
