import 'dart:collection';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../core/database/app_database.dart';
import '../../core/storage/storage_permission_service.dart';
import '../../platform/android/pdf_platform_bridge.dart';

/// Bounded in-memory LRU cache for decoded PDF page PNG bitmaps, releasing
/// least-recently-used pages automatically when scrolling off screen.
class PdfBitmapLruCache {
  PdfBitmapLruCache({
    this.maxEntries = 14,
    this.maxBytes = 24 * 1024 * 1024,
  });

  final int maxEntries;
  final int maxBytes;

  final LinkedHashMap<String, Uint8List> _entries = LinkedHashMap();
  int _totalBytes = 0;

  int get length => _entries.length;
  int get totalBytes => _totalBytes;

  static String cacheKey(String path, int pageIndex, int rotation, int width) =>
      '$path#$pageIndex@$rotation@${width}w';

  Uint8List? get(String key) {
    final bytes = _entries.remove(key);
    if (bytes != null) {
      _entries[key] = bytes; // promote to MRU
    }
    return bytes;
  }

  void put(String key, Uint8List bytes) {
    final existing = _entries.remove(key);
    if (existing != null) {
      _totalBytes -= existing.length;
    }
    _entries[key] = bytes;
    _totalBytes += bytes.length;
    _evictIfNeeded();
  }

  void invalidateForPath(String path) {
    final toRemove =
        _entries.keys.where((k) => k.startsWith('$path#')).toList();
    for (final k in toRemove) {
      final removed = _entries.remove(k);
      if (removed != null) _totalBytes -= removed.length;
    }
  }

  void clear() {
    _entries.clear();
    _totalBytes = 0;
  }

  void _evictIfNeeded() {
    while ((_entries.length > maxEntries || _totalBytes > maxBytes) &&
        _entries.isNotEmpty) {
      final oldestKey = _entries.keys.first;
      final removed = _entries.remove(oldestKey);
      if (removed != null) {
        _totalBytes -= removed.length;
      }
    }
  }
}

/// Scans local directories in a background isolate and synchronizes Drift's
/// `PdfLibraryItems` index incrementally while preserving stars & last pages.
class PdfLibraryService {
  PdfLibraryService({
    required AppDatabase database,
    required StoragePermissionService storageService,
    PdfPlatformBridge? pdfBridge,
  })  : _db = database,
        _storage = storageService,
        pdfBridge = pdfBridge ?? const PdfPlatformBridge();

  final AppDatabase _db;
  final StoragePermissionService _storage;
  final PdfPlatformBridge pdfBridge;

  /// Scans `.pdf` files inside [roots] in a background [Isolate]. Pure-Dart
  /// utility also used directly in desktop/unit tests and local app folders.
  static Future<List<ScannedPdfRecord>> scanDirectoriesInIsolate(
    List<String> roots,
  ) {
    return Isolate.run(() {
      final found = <ScannedPdfRecord>[];
      for (final rootPath in roots) {
        final dir = Directory(rootPath);
        if (!dir.existsSync()) continue;
        try {
          for (final entity in dir.listSync(recursive: true, followLinks: false)) {
            if (entity is File && entity.path.toLowerCase().endsWith('.pdf')) {
              try {
                final stat = entity.statSync();
                found.add(
                  ScannedPdfRecord(
                    path: entity.path,
                    name: p.basename(entity.path),
                    folder: p.basename(p.dirname(entity.path)),
                    sizeBytes: stat.size,
                    modifiedAt: stat.modified.toUtc(),
                  ),
                );
              } catch (_) {}
            }
          }
        } catch (_) {}
      }
      return found;
    });
  }

  /// Performs an incremental rescan across MediaStore/SAF/filesystem (Android)
  /// plus optional [localScanRoots], inserting new PDFs, updating modified ones,
  /// removing missing local files, and preserving user `isStarred` & `lastPage`.
  Future<({int added, int updated, int removed})> incrementalRescan({
    List<String> localScanRoots = const [],
  }) async {
    final discovered = <String, ScannedPdfRecord>{};

    if (localScanRoots.isNotEmpty) {
      final local = await scanDirectoriesInIsolate(localScanRoots);
      for (final r in local) {
        discovered[r.path] = r;
      }
    }

    if (_storage.isAndroid) {
      final status = await _storage.getAccessStatus();
      final androidPdfs = await _storage.scanDevicePdfs(
        includeFilesystem: !status.isPlayFlavor && status.hasManageAllFiles,
      );
      for (final r in androidPdfs) {
        discovered[r.path] = r;
      }
    }

    final existingList = await _db.getPdfLibraryItems();
    final existingByPath = {for (final e in existingList) e.path: e};
    final now = DateTime.now().toUtc();

    var added = 0;
    var updated = 0;
    var removed = 0;

    await _db.transaction(() async {
      // Remove files no longer found on scan (only verify filesystem non-content paths cleanly)
      for (final old in existingList) {
        if (!discovered.containsKey(old.path)) {
          await (_db.delete(_db.pdfLibraryItems)
                ..where((t) => t.path.equals(old.path)))
              .go();
          removed++;
        }
      }

      for (final rec in discovered.values) {
        final prev = existingByPath[rec.path];
        if (prev == null) {
          await _db.into(_db.pdfLibraryItems).insert(
                PdfLibraryItemsCompanion.insert(
                  path: rec.path,
                  name: rec.name,
                  folder: rec.folder,
                  sizeBytes: rec.sizeBytes,
                  modifiedAt: rec.modifiedAt,
                  indexedAt: now,
                ),
              );
          added++;
        } else if (prev.sizeBytes != rec.sizeBytes ||
            prev.modifiedAt.millisecondsSinceEpoch !=
                rec.modifiedAt.millisecondsSinceEpoch) {
          await (_db.update(_db.pdfLibraryItems)
                ..where((t) => t.path.equals(rec.path)))
              .write(
            PdfLibraryItemsCompanion(
              name: Value(rec.name),
              folder: Value(rec.folder),
              sizeBytes: Value(rec.sizeBytes),
              modifiedAt: Value(rec.modifiedAt),
              pageCount: const Value(null),
              thumbnailPath: const Value(null),
              indexedAt: Value(now),
            ),
          );
          updated++;
        }
      }
    });

    return (added: added, updated: updated, removed: removed);
  }

  /// Lazily renders page 0 thumbnail onto disk if missing, caching `pageCount`
  /// and `thumbnailPath` back into Drift.
  Future<({int pageCount, String? thumbnailPath})> ensureThumbnailAndMeta({
    required PdfLibraryItem item,
    required Directory thumbnailCacheDir,
  }) async {
    if (item.thumbnailPath != null &&
        item.pageCount != null &&
        File(item.thumbnailPath!).existsSync()) {
      return (pageCount: item.pageCount!, thumbnailPath: item.thumbnailPath);
    }
    if (!pdfBridge.isAndroid) {
      return (pageCount: item.pageCount ?? 0, thumbnailPath: item.thumbnailPath);
    }

    await thumbnailCacheDir.create(recursive: true);
    final keyHash = item.path.hashCode.toUnsigned(32).toRadixString(16);
    final targetPath = p.join(thumbnailCacheDir.path, 'pdf_$keyHash.webp');
    final res = await pdfBridge.renderThumbnail(
      path: item.path,
      outputPath: targetPath,
      maxWidth: 160,
    );
    if (res == null) {
      return (pageCount: item.pageCount ?? 0, thumbnailPath: null);
    }
    await _db.updatePdfMetadata(
      item.path,
      pageCount: res.pageCount,
      thumbnailPath: res.thumbnailPath,
    );
    return (pageCount: res.pageCount, thumbnailPath: res.thumbnailPath);
  }

  static String _zoomSettingKey(String path) =>
      'pdf_last_zoom_${path.hashCode.toUnsigned(32).toRadixString(16)}';

  Future<double> loadLastZoom(String path) async {
    final raw = await _db.getSetting(_zoomSettingKey(path));
    return (double.tryParse(raw ?? '') ?? 1.0).clamp(1.0, 5.0);
  }

  Future<void> saveLastZoom(String path, double zoom) {
    return _db.setSetting(_zoomSettingKey(path), zoom.toStringAsFixed(2));
  }
}

/// GPU-backed `ui.Image` LRU cache used for raw RGBA page rendering paths
/// and thumbnail previews, disposing evicted GPU handles cleanly.
class PdfUiImageLruCache {
  PdfUiImageLruCache({
    this.maxEntries = 10,
    this.maxBytes = 48 * 1024 * 1024,
  });

  final int maxEntries;
  final int maxBytes;

  final LinkedHashMap<String, ({ui.Image image, int byteSize})> _entries =
      LinkedHashMap();
  int _totalBytes = 0;

  int get length => _entries.length;
  int get totalBytes => _totalBytes;

  ui.Image? get(String key) {
    final hit = _entries.remove(key);
    if (hit != null) {
      _entries[key] = hit;
      return hit.image;
    }
    return null;
  }

  void put(String key, ui.Image image) {
    final byteSize = image.width * image.height * 4;
    final prev = _entries.remove(key);
    if (prev != null) {
      _totalBytes -= prev.byteSize;
      prev.image.dispose();
    }
    _entries[key] = (image: image, byteSize: byteSize);
    _totalBytes += byteSize;
    while ((_entries.length > maxEntries || _totalBytes > maxBytes) &&
        _entries.isNotEmpty) {
      final oldestKey = _entries.keys.first;
      final removed = _entries.remove(oldestKey);
      if (removed != null) {
        _totalBytes -= removed.byteSize;
        removed.image.dispose();
      }
    }
  }

  void clear() {
    for (final v in _entries.values) {
      v.image.dispose();
    }
    _entries.clear();
    _totalBytes = 0;
  }
}
