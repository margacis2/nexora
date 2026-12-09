import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

enum FileViewMode {
  list('List'),
  grid('Grid'),
  detailed('Detailed');

  const FileViewMode(this.label);
  final String label;
}

enum FileSortField {
  name('Name'),
  size('Size'),
  date('Date'),
  type('Type');

  const FileSortField(this.label);
  final String label;
}

class FileBrowserItem {
  const FileBrowserItem({
    required this.path,
    required this.name,
    required this.isDirectory,
    required this.sizeBytes,
    required this.modifiedAt,
    required this.modeSummary,
    this.childCount = 0,
    this.contentUri,
    this.documentId,
  });

  final String path;
  final String name;
  final bool isDirectory;
  final int sizeBytes;
  final DateTime modifiedAt;
  final String modeSummary;
  final int childCount;
  final String? contentUri;
  final String? documentId;

  String get extension =>
      isDirectory ? '' : p.extension(name).replaceFirst('.', '').toLowerCase();
}

class DuplicateFileGroup {
  const DuplicateFileGroup({
    required this.sha256,
    required this.sizeBytes,
    required this.paths,
  });

  final String sha256;
  final int sizeBytes;
  final List<String> paths;
}

class StorageAnalysisReport {
  const StorageAnalysisReport({
    required this.scannedFiles,
    required this.scannedFolders,
    required this.totalBytes,
    required this.largestFiles,
    required this.duplicateGroups,
    required this.junkPaths,
    required this.reclaimableJunkBytes,
  });

  final int scannedFiles;
  final int scannedFolders;
  final int totalBytes;
  final List<FileBrowserItem> largestFiles;
  final List<DuplicateFileGroup> duplicateGroups;
  final List<({String path, String reason, int sizeBytes})> junkPaths;
  final int reclaimableJunkBytes;
}

class TrashedFileRecord {
  const TrashedFileRecord({
    required this.id,
    required this.trashPath,
    required this.originalPath,
    required this.name,
    required this.isDirectory,
    required this.sizeBytes,
    required this.trashedAt,
  });

  final String id;
  final String trashPath;
  final String originalPath;
  final String name;
  final bool isDirectory;
  final int sizeBytes;
  final DateTime trashedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'trashPath': trashPath,
        'originalPath': originalPath,
        'name': name,
        'isDirectory': isDirectory,
        'sizeBytes': sizeBytes,
        'trashedAt': trashedAt.toUtc().toIso8601String(),
      };

  factory TrashedFileRecord.fromJson(Map<String, dynamic> m) =>
      TrashedFileRecord(
        id: (m['id'] as String?) ?? '',
        trashPath: (m['trashPath'] as String?) ?? '',
        originalPath: (m['originalPath'] as String?) ?? '',
        name: (m['name'] as String?) ?? '',
        isDirectory: (m['isDirectory'] as bool?) ?? false,
        sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
        trashedAt: DateTime.tryParse((m['trashedAt'] as String?) ?? '') ??
            DateTime.now().toUtc(),
      );
}

/// Pure-Dart & isolate-backed File Manager operations (non-blocking listing,
/// recursive size, search, ZIP compress/safe-extract, duplicate SHA-256 analysis,
/// junk scan, batch rename, and recycle bin).
class FileManagerEngine {
  const FileManagerEngine._();

  static const _imgExts = {'jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp', 'heic'};
  static const _vidExts = {'mp4', 'mkv', 'webm', 'avi', 'mov', '3gp'};
  static const _audExts = {'mp3', 'aac', 'wav', 'flac', 'ogg', 'm4a', 'opus'};
  static const _docExts = {
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'txt',
    'csv',
    'md',
    'json',
    'xml',
  };
  static const _arcExts = {'zip', 'tar', 'gz', '7z', 'rar', 'nexora'};

  static Future<List<FileBrowserItem>> listDirectoryIsolate({
    required String dirPath,
    bool showHidden = false,
    FileSortField sortBy = FileSortField.name,
    bool ascending = true,
  }) {
    return Isolate.run(
      () => listDirectorySync(
        dirPath: dirPath,
        showHidden: showHidden,
        sortBy: sortBy,
        ascending: ascending,
      ),
    );
  }

  static List<FileBrowserItem> listDirectorySync({
    required String dirPath,
    bool showHidden = false,
    FileSortField sortBy = FileSortField.name,
    bool ascending = true,
  }) {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) return const [];
    final items = <FileBrowserItem>[];
    for (final entity in dir.listSync(followLinks: false)) {
      final name = p.basename(entity.path);
      if (!showHidden && name.startsWith('.')) continue;
      final isDir = entity is Directory;
      FileStat? stat;
      try {
        stat = entity.statSync();
      } catch (_) {}
      var childCount = 0;
      if (isDir) {
        try {
          childCount = entity.listSync(followLinks: false).length;
        } catch (_) {}
      }
      items.add(
        FileBrowserItem(
          path: entity.path,
          name: name,
          isDirectory: isDir,
          sizeBytes: isDir ? 0 : (stat?.size ?? 0),
          modifiedAt: stat?.modified ?? DateTime.fromMillisecondsSinceEpoch(0),
          modeSummary: stat != null ? _formatMode(stat.mode) : 'rw',
          childCount: childCount,
        ),
      );
    }

    items.sort((a, b) {
      if (a.isDirectory != b.isDirectory) {
        return a.isDirectory ? -1 : 1;
      }
      final cmp = switch (sortBy) {
        FileSortField.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        FileSortField.size => a.sizeBytes.compareTo(b.sizeBytes),
        FileSortField.date => a.modifiedAt.compareTo(b.modifiedAt),
        FileSortField.type =>
          a.extension.compareTo(b.extension) != 0
              ? a.extension.compareTo(b.extension)
              : a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      };
      return ascending ? cmp : -cmp;
    });
    return items;
  }

  static Future<int> computeFolderSizeIsolate(String dirPath) {
    return Isolate.run(() {
      var total = 0;
      final root = Directory(dirPath);
      if (!root.existsSync()) return 0;
      try {
        for (final entity in root.listSync(recursive: true, followLinks: false)) {
          if (entity is File) {
            try {
              total += entity.lengthSync();
            } catch (_) {}
          }
        }
      } catch (_) {}
      return total;
    });
  }

  static Future<String> computeSha256Isolate(String filePath) {
    return Isolate.run(() {
      final file = File(filePath);
      final bytes = file.readAsBytesSync();
      return sha256.convert(bytes).toString();
    });
  }

  static Future<List<FileBrowserItem>> searchIsolate({
    required String rootPath,
    String query = '',
    String typeFilter = 'all', // all|images|videos|audio|documents|archives|apks
    int? minSizeBytes,
    int? modifiedWithinDays,
    bool showHidden = false,
  }) {
    return Isolate.run(
      () => searchSync(
        rootPath: rootPath,
        query: query,
        typeFilter: typeFilter,
        minSizeBytes: minSizeBytes,
        modifiedWithinDays: modifiedWithinDays,
        showHidden: showHidden,
      ),
    );
  }

  static List<FileBrowserItem> searchSync({
    required String rootPath,
    String query = '',
    String typeFilter = 'all',
    int? minSizeBytes,
    int? modifiedWithinDays,
    bool showHidden = false,
  }) {
    final root = Directory(rootPath);
    if (!root.existsSync()) return const [];
    final q = query.trim().toLowerCase();
    final cutoff = modifiedWithinDays != null
        ? DateTime.now().subtract(Duration(days: modifiedWithinDays))
        : null;
    final out = <FileBrowserItem>[];

    void walk(Directory dir) {
      if (out.length >= 400) return;
      List<FileSystemEntity> children;
      try {
        children = dir.listSync(followLinks: false);
      } catch (_) {
        return;
      }
      for (final entity in children) {
        if (out.length >= 400) break;
        final name = p.basename(entity.path);
        if (!showHidden && name.startsWith('.')) continue;
        final isDir = entity is Directory;
        FileStat? stat;
        try {
          stat = entity.statSync();
        } catch (_) {}
        final mod = stat?.modified ?? DateTime.fromMillisecondsSinceEpoch(0);
        final size = isDir ? 0 : (stat?.size ?? 0);
        final ext =
            isDir ? '' : p.extension(name).replaceFirst('.', '').toLowerCase();

        var matches = q.isEmpty || name.toLowerCase().contains(q);
        if (matches && typeFilter != 'all') {
          matches = !isDir && _matchesTypeFilter(ext, typeFilter);
        }
        if (matches && minSizeBytes != null && !isDir) {
          matches = size >= minSizeBytes;
        }
        if (matches && cutoff != null) {
          matches = !mod.isBefore(cutoff);
        }
        if (matches) {
          out.add(
            FileBrowserItem(
              path: entity.path,
              name: name,
              isDirectory: isDir,
              sizeBytes: size,
              modifiedAt: mod,
              modeSummary: stat != null ? _formatMode(stat.mode) : 'rw',
            ),
          );
        }
        if (isDir) walk(entity);
      }
    }

    walk(root);
    return out;
  }

  static Future<void> compressToZipIsolate({
    required List<String> sourcePaths,
    required String destZipPath,
  }) {
    return Isolate.run(() {
      final archive = Archive();
      for (final srcPath in sourcePaths) {
        final f = File(srcPath);
        if (f.existsSync()) {
          final bytes = f.readAsBytesSync();
          archive.addFile(ArchiveFile(p.basename(srcPath), bytes.length, bytes));
          continue;
        }
        final d = Directory(srcPath);
        if (d.existsSync()) {
          final rootName = p.basename(srcPath);
          for (final ent in d.listSync(recursive: true, followLinks: false)) {
            if (ent is File) {
              final rel = p.join(rootName, p.relative(ent.path, from: srcPath));
              final normRel = rel.replaceAll('\\', '/');
              final bytes = ent.readAsBytesSync();
              archive.addFile(ArchiveFile(normRel, bytes.length, bytes));
            }
          }
        }
      }
      final encoded = ZipEncoder().encode(archive);
      final out = File(destZipPath);
      out.parent.createSync(recursive: true);
      out.writeAsBytesSync(encoded, flush: true);
    });
  }

  /// Extracts a ZIP archive into [destDirPath] with strict path traversal protection.
  static Future<int> extractZipSafelyIsolate({
    required String zipPath,
    required String destDirPath,
  }) {
    return Isolate.run(
      () => extractZipSafelySync(zipPath: zipPath, destDirPath: destDirPath),
    );
  }

  static int extractZipSafelySync({
    required String zipPath,
    required String destDirPath,
  }) {
    final destRoot = p.normalize(p.absolute(destDirPath));
    final rootPrefix = '$destRoot${Platform.pathSeparator}';
    Directory(destRoot).createSync(recursive: true);

    final bytes = File(zipPath).readAsBytesSync();
    final archive = ZipDecoder().decodeBytes(bytes);
    var extractedCount = 0;

    for (final entry in archive) {
      final rawName = entry.name.replaceAll('\\', '/');
      if (rawName.isEmpty ||
          rawName.startsWith('/') ||
          rawName.contains('../') ||
          rawName.contains('..\\') ||
          RegExp(r'^[a-zA-Z]:').hasMatch(rawName)) {
        throw FormatException('Unsafe ZIP entry path rejected: $rawName');
      }
      final targetPath = p.normalize(p.join(destRoot, rawName));
      if (targetPath != destRoot && !targetPath.startsWith(rootPrefix)) {
        throw FormatException(
          'ZIP path traversal attempt rejected: $rawName',
        );
      }
      if (entry.isFile) {
        final outFile = File(targetPath);
        outFile.parent.createSync(recursive: true);
        outFile.writeAsBytesSync(entry.content as List<int>, flush: true);
        extractedCount++;
      } else {
        Directory(targetPath).createSync(recursive: true);
      }
    }
    return extractedCount;
  }

  static Future<StorageAnalysisReport> analyzeStorageIsolate(String rootPath) {
    return Isolate.run(() => analyzeStorageSync(rootPath));
  }

  static StorageAnalysisReport analyzeStorageSync(String rootPath) {
    final root = Directory(rootPath);
    if (!root.existsSync()) {
      return const StorageAnalysisReport(
        scannedFiles: 0,
        scannedFolders: 0,
        totalBytes: 0,
        largestFiles: [],
        duplicateGroups: [],
        junkPaths: [],
        reclaimableJunkBytes: 0,
      );
    }

    var filesCount = 0;
    var foldersCount = 0;
    var totalBytes = 0;
    final allFiles = <FileBrowserItem>[];
    final bySize = <int, List<String>>{};
    final junk = <({String path, String reason, int sizeBytes})>[];
    var junkBytes = 0;

    void walk(Directory dir) {
      List<FileSystemEntity> children;
      try {
        children = dir.listSync(followLinks: false);
      } catch (_) {
        return;
      }
      if (children.isEmpty && dir.path != root.path) {
        junk.add((path: dir.path, reason: 'Empty folder', sizeBytes: 0));
      }
      for (final ent in children) {
        final name = p.basename(ent.path);
        if (ent is Directory) {
          foldersCount++;
          walk(ent);
        } else if (ent is File) {
          filesCount++;
          FileStat? st;
          try {
            st = ent.statSync();
          } catch (_) {}
          final sz = st?.size ?? 0;
          totalBytes += sz;
          allFiles.add(
            FileBrowserItem(
              path: ent.path,
              name: name,
              isDirectory: false,
              sizeBytes: sz,
              modifiedAt: st?.modified ?? DateTime.fromMillisecondsSinceEpoch(0),
              modeSummary: st != null ? _formatMode(st.mode) : 'rw',
            ),
          );
          if (sz > 0 && sz <= 64 * 1024 * 1024) {
            bySize.putIfAbsent(sz, () => []).add(ent.path);
          }
          final lower = name.toLowerCase();
          if (lower.endsWith('.tmp') ||
              lower.endsWith('.log') ||
              lower.endsWith('.bak') ||
              lower == 'thumbs.db' ||
              lower == '.ds_store') {
            junk.add((path: ent.path, reason: 'Temporary / cache file', sizeBytes: sz));
            junkBytes += sz;
          }
        }
      }
    }

    walk(root);
    allFiles.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));

    final duplicates = <DuplicateFileGroup>[];
    for (final entry in bySize.entries) {
      if (entry.value.length < 2) continue;
      final byHash = <String, List<String>>{};
      for (final fp in entry.value) {
        try {
          final h = sha256.convert(File(fp).readAsBytesSync()).toString();
          byHash.putIfAbsent(h, () => []).add(fp);
        } catch (_) {}
      }
      byHash.forEach((h, paths) {
        if (paths.length >= 2) {
          duplicates.add(
            DuplicateFileGroup(sha256: h, sizeBytes: entry.key, paths: paths),
          );
        }
      });
    }

    return StorageAnalysisReport(
      scannedFiles: filesCount,
      scannedFolders: foldersCount,
      totalBytes: totalBytes,
      largestFiles: allFiles.take(30).toList(growable: false),
      duplicateGroups: duplicates,
      junkPaths: junk,
      reclaimableJunkBytes: junkBytes,
    );
  }

  /// Moves [entity] recursively when copying or moving across volumes.
  static Future<void> copyEntityRecursive(
    String sourcePath,
    String destDirPath, {
    bool move = false,
  }) async {
    final name = p.basename(sourcePath);
    final destPath = p.join(destDirPath, name);
    if (sourcePath == destPath) return;

    final file = File(sourcePath);
    if (await file.exists()) {
      await Directory(destDirPath).create(recursive: true);
      if (move) {
        try {
          await file.rename(destPath);
          return;
        } catch (_) {}
      }
      await file.copy(destPath);
      if (move) await file.delete();
      return;
    }

    final dir = Directory(sourcePath);
    if (await dir.exists()) {
      if (move) {
        try {
          await dir.rename(destPath);
          return;
        } catch (_) {}
      }
      final targetDir = Directory(destPath);
      await targetDir.create(recursive: true);
      await for (final child in dir.list(followLinks: false)) {
        await copyEntityRecursive(child.path, destPath, move: move);
      }
      if (move) await dir.delete(recursive: true);
    }
  }

  static Future<int> batchRenameFiles({
    required List<String> paths,
    String prefix = '',
    String findText = '',
    String replaceText = '',
    bool appendSequence = false,
  }) async {
    var count = 0;
    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      final parent = p.dirname(path);
      final oldName = p.basename(path);
      final ext = p.extension(oldName);
      var stem = p.basenameWithoutExtension(oldName);
      if (findText.isNotEmpty) {
        stem = stem.replaceAll(findText, replaceText);
      }
      if (prefix.isNotEmpty) {
        stem = '$prefix$stem';
      }
      if (appendSequence) {
        stem = '${stem}_${i + 1}';
      }
      final targetName = '$stem$ext';
      if (targetName == oldName ||
          targetName.contains('/') ||
          targetName.contains('\\')) {
        continue;
      }
      final targetPath = p.join(parent, targetName);
      if (await File(path).exists()) {
        await File(path).rename(targetPath);
        count++;
      } else if (await Directory(path).exists()) {
        await Directory(path).rename(targetPath);
        count++;
      }
    }
    return count;
  }

  static Future<List<TrashedFileRecord>> loadTrashManifest(
    Directory supportDir,
  ) async {
    final mf = File(p.join(supportDir.path, 'nexora_trash', 'manifest.json'));
    if (!await mf.exists()) return const [];
    try {
      final decoded = jsonDecode(await mf.readAsString());
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(TrashedFileRecord.fromJson)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _saveTrashManifest(
    Directory supportDir,
    List<TrashedFileRecord> items,
  ) async {
    final trashDir = Directory(p.join(supportDir.path, 'nexora_trash'));
    await trashDir.create(recursive: true);
    final mf = File(p.join(trashDir.path, 'manifest.json'));
    await mf.writeAsString(
      jsonEncode(items.map((e) => e.toJson()).toList(growable: false)),
    );
  }

  static Future<TrashedFileRecord?> moveToTrash({
    required Directory supportDir,
    required String sourcePath,
  }) async {
    final trashDir = Directory(p.join(supportDir.path, 'nexora_trash'));
    final id = '${DateTime.now().microsecondsSinceEpoch}';
    final slotDir = Directory(p.join(trashDir.path, id));
    await slotDir.create(recursive: true);
    final name = p.basename(sourcePath);
    final trashDest = p.join(slotDir.path, name);

    final isDir = await Directory(sourcePath).exists();
    final size = isDir
        ? await computeFolderSizeIsolate(sourcePath)
        : (await File(sourcePath).exists()
            ? await File(sourcePath).length()
            : 0);

    await copyEntityRecursive(sourcePath, slotDir.path, move: true);

    final record = TrashedFileRecord(
      id: id,
      trashPath: trashDest,
      originalPath: sourcePath,
      name: name,
      isDirectory: isDir,
      sizeBytes: size,
      trashedAt: DateTime.now().toUtc(),
    );
    final existing = List<TrashedFileRecord>.of(
      await loadTrashManifest(supportDir),
    )..insert(0, record);
    await _saveTrashManifest(supportDir, existing);
    return record;
  }

  static Future<bool> restoreFromTrash({
    required Directory supportDir,
    required TrashedFileRecord record,
  }) async {
    final origParent = p.dirname(record.originalPath);
    await Directory(origParent).create(recursive: true);
    await copyEntityRecursive(record.trashPath, origParent, move: true);
    final slotDir = Directory(p.dirname(record.trashPath));
    if (await slotDir.exists() && slotDir.path.contains('nexora_trash')) {
      try {
        await slotDir.delete(recursive: true);
      } catch (_) {}
    }
    final remaining = (await loadTrashManifest(supportDir))
        .where((e) => e.id != record.id)
        .toList(growable: false);
    await _saveTrashManifest(supportDir, remaining);
    return true;
  }

  static Future<void> emptyTrash(Directory supportDir) async {
    final trashDir = Directory(p.join(supportDir.path, 'nexora_trash'));
    if (await trashDir.exists()) {
      await trashDir.delete(recursive: true);
    }
  }

  static bool _matchesTypeFilter(String ext, String filter) => switch (filter) {
        'images' => _imgExts.contains(ext),
        'videos' => _vidExts.contains(ext),
        'audio' => _audExts.contains(ext),
        'documents' => _docExts.contains(ext),
        'archives' => _arcExts.contains(ext),
        'apks' => ext == 'apk',
        _ => true,
      };

  static String _formatMode(int mode) {
    final owner = ((mode >> 6) & 7);
    final r = (owner & 4) != 0 ? 'r' : '-';
    final w = (owner & 2) != 0 ? 'w' : '-';
    final x = (owner & 1) != 0 ? 'x' : '-';
    return '$r$w$x';
  }
}
