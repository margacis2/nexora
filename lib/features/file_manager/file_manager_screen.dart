import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/recents/app_recents_service.dart';
import '../../core/storage/storage_permission_service.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'file_manager_engine.dart';

enum _HomeSection { home, browser, search }

class _CategoryMeta {
  const _CategoryMeta(this.key, this.label, this.icon);
  final String key;
  final String label;
  final IconData icon;
}

/// ES-File-Explorer-style File Manager with Dual Home (8 storage categories +
/// quick locations/SAF drives), isolate-backed browser, ZIP tools, recycle bin,
/// storage analyzer, duplicates & junk cleaner, and background copy/move.
class FileManagerScreen extends ConsumerStatefulWidget {
  const FileManagerScreen({super.key, this.initialDirectoryPath});

  final String? initialDirectoryPath;

  @override
  ConsumerState<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends ConsumerState<FileManagerScreen> {
  static const _bookmarksSettingKey = 'fm_bookmarked_paths';

  static const _categories = <_CategoryMeta>[
    _CategoryMeta('images', 'Images', Icons.image_outlined),
    _CategoryMeta('videos', 'Videos', Icons.movie_outlined),
    _CategoryMeta('audio', 'Audio', Icons.audiotrack_outlined),
    _CategoryMeta('documents', 'Documents', Icons.description_outlined),
    _CategoryMeta('downloads', 'Downloads', Icons.download_outlined),
    _CategoryMeta('apks', 'APKs', Icons.android_outlined),
    _CategoryMeta('archives', 'Archives', Icons.folder_zip_outlined),
    _CategoryMeta('recent', 'Recent', Icons.schedule_outlined),
  ];

  late final AppDatabase _db;
  late final StoragePermissionService _storage;
  late final NotificationService _notifications;

  _HomeSection _section = _HomeSection.home;
  Directory? _docsRoot;
  Directory? _supportRoot;
  int _miniAppBytes = 0;

  // Device stats & categories
  StorageAccessStatus? _permStatus;
  DeviceStorageStats? _deviceStats;
  MediaStoreCategoryResult _catSummary = const MediaStoreCategoryResult();
  String? _activeCategoryKey;
  List<MediaStoreFileEntry> _activeCategoryItems = const [];

  // Bookmarks & Trash count
  List<String> _bookmarks = const [];
  int _trashCount = 0;

  // Browser state
  String? _currentPath;
  String? _safTreeUri;
  final List<({String id, String name})> _safBreadcrumbs = [];
  List<FileBrowserItem> _entries = const [];
  bool _loadingDir = false;
  FileViewMode _viewMode = FileViewMode.list;
  FileSortField _sortBy = FileSortField.name;
  bool _ascending = true;
  bool _showHidden = false;

  // Thumbnails cache
  final Map<String, Uint8List> _thumbCache = {};
  final Set<String> _thumbLoading = {};

  // Multi-select & Copy/Move clipboard
  final Set<String> _selectedPaths = <String>{};
  List<String> _clipboardPaths = const [];
  bool _clipboardIsMove = false;
  bool _transferRunning = false;
  bool _transferCancelled = false;
  double _transferProgress = 0;
  String _transferLabel = '';

  // Search tab state
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchTypeFilter = 'all';
  int? _searchMinSizeBytes;
  int? _searchDaysFilter;
  List<FileBrowserItem> _searchResults = const [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _db = ref.read(appDatabaseProvider);
    _storage = ref.read(storagePermissionServiceProvider);
    _notifications = ref.read(notificationServiceProvider);
    scheduleMicrotask(_initialize);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final support = await getApplicationSupportDirectory();
      final miniBytes =
          await ref.read(miniAppInstallerProvider).computeTotalStorageBytes();
      final perm = await _storage.getAccessStatus();
      final stats = await _storage.getDeviceStorageStats();
      final cats = await _storage.queryMediaStoreFileCategories();
      final bmRaw = await _db.getSetting(_bookmarksSettingKey);
      var bmList = <String>[];
      if (bmRaw != null && bmRaw.isNotEmpty) {
        try {
          bmList = (jsonDecode(bmRaw) as List<dynamic>)
              .map((e) => e.toString())
              .toList();
        } catch (_) {}
      }
      final trash = await FileManagerEngine.loadTrashManifest(support);
      if (!mounted) return;
      setState(() {
        _docsRoot = docs;
        _supportRoot = support;
        _miniAppBytes = miniBytes;
        _permStatus = perm;
        _deviceStats = stats;
        _catSummary = cats;
        _bookmarks = bmList;
        _trashCount = trash.length;
      });
      if (widget.initialDirectoryPath != null) {
        await _openLocalDirectory(widget.initialDirectoryPath!);
      }
    } catch (_) {}
  }

  Future<void> _refreshHomeMetrics() async {
    final perm = await _storage.getAccessStatus();
    final stats = await _storage.getDeviceStorageStats();
    final cats = await _storage.queryMediaStoreFileCategories();
    final support = _supportRoot;
    final trash = support != null
        ? await FileManagerEngine.loadTrashManifest(support)
        : const <TrashedFileRecord>[];
    if (!mounted) return;
    setState(() {
      _permStatus = perm;
      _deviceStats = stats;
      _catSummary = cats;
      _trashCount = trash.length;
    });
  }

  Future<void> _requestStorageAccess() async {
    final status = _permStatus ?? await _storage.getAccessStatus();
    if (!mounted) return;
    final ok = await StoragePermissionService.showStorageAccessExplainer(
      context,
      isPlayFlavor: status.isPlayFlavor,
      featureName: 'File Manager',
    );
    if (!ok) return;
    if (status.isPlayFlavor) {
      await _storage.openSafFolderGrant();
    } else {
      await _storage.requestAllFilesAccess();
    }
    await _refreshHomeMetrics();
  }

  Future<void> _openCategory(_CategoryMeta cat) async {
    setState(() {
      _activeCategoryKey = cat.key;
      _section = _HomeSection.browser;
      _loadingDir = true;
      _selectedPaths.clear();
    });
    final res = await _storage.queryMediaStoreFileCategories(category: cat.key);
    if (!mounted) return;
    setState(() {
      _activeCategoryItems = res.items;
      _loadingDir = false;
    });
  }

  Future<void> _openLocalDirectory(String dirPath) async {
    setState(() {
      _section = _HomeSection.browser;
      _activeCategoryKey = null;
      _safTreeUri = null;
      _safBreadcrumbs.clear();
      _currentPath = dirPath;
      _selectedPaths.clear();
      _loadingDir = true;
    });
    final list = await FileManagerEngine.listDirectoryIsolate(
      dirPath: dirPath,
      showHidden: _showHidden,
      sortBy: _sortBy,
      ascending: _ascending,
    );
    if (!mounted) return;
    setState(() {
      _entries = list;
      _loadingDir = false;
    });
    if (mounted) {
      AppRecentsService.maybeOf(context)?.updateTaskContext(
        'file_manager',
        subtitle: dirPath,
        extraState: {'lastDir': dirPath},
      );
    }
  }

  Future<void> _openSafRoot(String treeUri) async {
    setState(() {
      _section = _HomeSection.browser;
      _activeCategoryKey = null;
      _currentPath = null;
      _safTreeUri = treeUri;
      _safBreadcrumbs
        ..clear()
        ..add((id: '', name: 'SAF Drive'));
      _selectedPaths.clear();
      _loadingDir = true;
    });
    await _reloadSafLevel(treeUri, null);
  }

  Future<void> _reloadSafLevel(String treeUri, String? docId) async {
    final rows = await _storage.listSafDirectory(
      treeUri,
      documentId: (docId == null || docId.isEmpty) ? null : docId,
    );
    if (!mounted) return;
    final items = rows
        .map(
          (r) => FileBrowserItem(
            path: r.uri,
            name: r.name,
            isDirectory: r.isDirectory,
            sizeBytes: r.sizeBytes,
            modifiedAt: r.modifiedAt,
            modeSummary: 'saf',
            contentUri: r.uri,
            documentId: r.documentId,
          ),
        )
        .toList();
    items.sort((a, b) {
      if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    setState(() {
      _entries = items;
      _loadingDir = false;
    });
  }

  Future<void> _reloadCurrentBrowser() async {
    if (_activeCategoryKey != null) {
      final meta = _categories.firstWhere((c) => c.key == _activeCategoryKey);
      await _openCategory(meta);
    } else if (_safTreeUri != null) {
      final docId =
          _safBreadcrumbs.isNotEmpty ? _safBreadcrumbs.last.id : null;
      setState(() => _loadingDir = true);
      await _reloadSafLevel(_safTreeUri!, docId);
    } else if (_currentPath != null) {
      await _openLocalDirectory(_currentPath!);
    }
  }

  Future<void> _ensureThumbnail(FileBrowserItem item) async {
    if (item.isDirectory) return;
    final ext = item.extension;
    if (!const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(ext)) return;
    final key = item.contentUri ?? item.path;
    if (_thumbCache.containsKey(key) || _thumbLoading.contains(key)) return;
    _thumbLoading.add(key);
    try {
      Uint8List? bytes;
      if (_storage.isAndroid) {
        bytes = await _storage.loadMediaThumbnail(key, maxSize: 160);
      }
      if (bytes != null && bytes.isNotEmpty && mounted) {
        if (_thumbCache.length >= 120) {
          _thumbCache.remove(_thumbCache.keys.first);
        }
        setState(() => _thumbCache[key] = bytes!);
      }
    } finally {
      _thumbLoading.remove(key);
    }
  }

  Future<void> _toggleBookmark(String path) async {
    final next = List<String>.of(_bookmarks);
    if (next.contains(path)) {
      next.remove(path);
    } else {
      next.add(path);
    }
    setState(() => _bookmarks = next);
    await _db.setSetting(_bookmarksSettingKey, jsonEncode(next));
  }

  Future<void> _pasteClipboardHere() async {
    final destDir = _currentPath;
    if (destDir == null || _clipboardPaths.isEmpty) return;
    final sources = List<String>.of(_clipboardPaths);
    final isMove = _clipboardIsMove;
    final movedPairs = <({String from, String to})>[];

    setState(() {
      _transferRunning = true;
      _transferCancelled = false;
      _transferProgress = 0;
      _transferLabel = '${isMove ? "Moving" : "Copying"} ${sources.length} item(s)…';
    });

    await _notifications.notify(
      moduleId: 'file_manager',
      title: isMove ? 'Moving files…' : 'Copying files…',
      body: '${sources.length} item(s) -> ${p.basename(destDir)}',
      route: '/files',
    );

    var done = 0;
    for (final src in sources) {
      if (_transferCancelled) break;
      try {
        final target = p.join(destDir, p.basename(src));
        await FileManagerEngine.copyEntityRecursive(src, destDir, move: isMove);
        if (isMove) movedPairs.add((from: src, to: target));
      } catch (_) {}
      done++;
      if (mounted) {
        setState(() => _transferProgress = done / sources.length);
      }
    }

    await _notifications.notify(
      moduleId: 'file_manager',
      title: _transferCancelled
          ? 'File operation cancelled'
          : (isMove ? 'Move complete' : 'Copy complete'),
      body: '$done / ${sources.length} processed in ${p.basename(destDir)}',
      route: '/files',
    );

    if (mounted) {
      setState(() {
        _transferRunning = false;
        _clipboardPaths = const [];
      });
      await _reloadCurrentBrowser();
      if (mounted && isMove && movedPairs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Moved ${movedPairs.length} item(s).'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                for (final pair in movedPairs) {
                  await FileManagerEngine.copyEntityRecursive(
                    pair.to,
                    p.dirname(pair.from),
                    move: true,
                  );
                }
                await _reloadCurrentBrowser();
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _moveSelectedToTrash() async {
    final support = _supportRoot ?? await getApplicationSupportDirectory();
    final paths = List<String>.of(_selectedPaths);
    for (final path in paths) {
      await FileManagerEngine.moveToTrash(supportDir: support, sourcePath: path);
    }
    if (!mounted) return;
    setState(() => _selectedPaths.clear());
    await _reloadCurrentBrowser();
    await _refreshHomeMetrics();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Moved ${paths.length} item(s) to Recycle Bin')),
      );
    }
  }

  Future<void> _batchRenameDialog() async {
    final paths = List<String>.of(_selectedPaths);
    if (paths.isEmpty) return;
    final prefixCtrl = TextEditingController();
    final findCtrl = TextEditingController();
    final replCtrl = TextEditingController();
    var addIndex = paths.length > 1;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(paths.length == 1 ? 'Rename' : 'Batch Rename (${paths.length})'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: prefixCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Add Prefix',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: findCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Find text in name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: replCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Replace with',
                    border: OutlineInputBorder(),
                  ),
                ),
                CheckboxListTile(
                  value: addIndex,
                  title: const Text('Append _1, _2 sequence'),
                  contentPadding: EdgeInsets.zero,
                  onChanged: (v) => setDlg(() => addIndex = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Rename'),
            ),
          ],
        ),
      ),
    );
    final pre = prefixCtrl.text;
    final fnd = findCtrl.text;
    final rep = replCtrl.text;
    prefixCtrl.dispose();
    findCtrl.dispose();
    replCtrl.dispose();
    if (ok == true) {
      await FileManagerEngine.batchRenameFiles(
        paths: paths,
        prefix: pre,
        findText: fnd,
        replaceText: rep,
        appendSequence: addIndex,
      );
      if (mounted) {
        setState(() => _selectedPaths.clear());
        await _reloadCurrentBrowser();
      }
    }
  }

  Future<void> _compressSelected() async {
    final destDir = _currentPath;
    if (destDir == null || _selectedPaths.isEmpty) return;
    final outName = _selectedPaths.length == 1
        ? '${p.basenameWithoutExtension(_selectedPaths.first)}.zip'
        : 'archive_${DateTime.now().millisecondsSinceEpoch}.zip';
    final outZip = p.join(destDir, outName);
    await FileManagerEngine.compressToZipIsolate(
      sourcePaths: _selectedPaths.toList(growable: false),
      destZipPath: outZip,
    );
    if (!mounted) return;
    setState(() => _selectedPaths.clear());
    await _reloadCurrentBrowser();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Compressed -> $outName')),
      );
    }
  }

  Future<void> _extractZipItem(FileBrowserItem item) async {
    final baseDir = _currentPath ?? p.dirname(item.path);
    final targetDir =
        p.join(baseDir, p.basenameWithoutExtension(item.name));
    try {
      final count = await FileManagerEngine.extractZipSafelyIsolate(
        zipPath: item.path,
        destDirPath: targetDir,
      );
      await _reloadCurrentBrowser();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Extracted $count file(s) -> ${p.basename(targetDir)}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Extraction rejected/failed: $e')),
        );
      }
    }
  }

  Future<void> _showPropertiesDialog(FileBrowserItem item) async {
    int computedSize = item.sizeBytes;
    String? sha;
    if (item.isDirectory && !item.path.startsWith('content://')) {
      computedSize = await FileManagerEngine.computeFolderSizeIsolate(item.path);
    } else if (!item.isDirectory &&
        !item.path.startsWith('content://') &&
        item.sizeBytes <= 64 * 1024 * 1024) {
      sha = await FileManagerEngine.computeSha256Isolate(item.path);
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        content: SingleChildScrollView(
          child: SelectableText(
            'Path: ${item.path}\n'
            'Type: ${item.isDirectory ? "Folder" : item.extension.toUpperCase()}\n'
            'Size: ${_fmtBytes(computedSize)}\n'
            'Modified: ${item.modifiedAt.toLocal()}\n'
            'Permissions: ${item.modeSummary}\n'
            '${sha != null ? "SHA-256:\n$sha" : ""}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _createNewEntry({required bool folder}) async {
    final dir = _currentPath;
    if (dir == null) return;
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(folder ? 'New Folder' : 'New Text File'),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: folder ? 'Folder name' : 'File name (e.g. notes.txt)',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null ||
        name.isEmpty ||
        name.contains('/') ||
        name.contains('\\')) {
      return;
    }
    final target = p.join(dir, name);
    if (folder) {
      await Directory(target).create(recursive: true);
    } else {
      await File(target).writeAsString('');
    }
    await _reloadCurrentBrowser();
  }

  Future<void> _openTrashSheet() async {
    final support = _supportRoot ?? await getApplicationSupportDirectory();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => FutureBuilder<List<TrashedFileRecord>>(
          future: FileManagerEngine.loadTrashManifest(support),
          builder: (_, snap) {
            final items = snap.data ?? const <TrashedFileRecord>[];
            return Column(
              children: [
                ListTile(
                  title: Text(
                    'Recycle Bin (${items.length})',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  trailing: items.isNotEmpty
                      ? TextButton(
                          onPressed: () async {
                            await FileManagerEngine.emptyTrash(support);
                            setModal(() {});
                            await _refreshHomeMetrics();
                          },
                          child: const Text('Empty Trash'),
                        )
                      : null,
                ),
                const Divider(height: 1),
                Expanded(
                  child: items.isEmpty
                      ? const Center(child: Text('Recycle Bin is empty.'))
                      : ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (_, idx) {
                            final r = items[idx];
                            return ListTile(
                              leading: Icon(
                                r.isDirectory
                                    ? Icons.folder_outlined
                                    : Icons.insert_drive_file_outlined,
                              ),
                              title: Text(r.name),
                              subtitle: Text(
                                '${_fmtBytes(r.sizeBytes)} • ${r.originalPath}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: TextButton(
                                onPressed: () async {
                                  await FileManagerEngine.restoreFromTrash(
                                    supportDir: support,
                                    record: r,
                                  );
                                  setModal(() {});
                                  await _refreshHomeMetrics();
                                },
                                child: const Text('Restore'),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openStorageAnalyzerSheet() async {
    final root = _currentPath ??
        _deviceStats?.internalRoot ??
        _docsRoot?.path;
    if (root == null) return;
    final support = _supportRoot ?? await getApplicationSupportDirectory();
    final report = await FileManagerEngine.analyzeStorageIsolate(root);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Text('Storage Analyzer & Junk Cleaner',
                style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Scanned ${report.scannedFiles} files, ${report.scannedFolders} folders (${_fmtBytes(report.totalBytes)})',
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: Text(
                  '${report.junkPaths.length} Junk/Empty Items (${_fmtBytes(report.reclaimableJunkBytes)})',
                ),
                subtitle: const Text('Temporary .tmp/.log/.bak files & empty folders'),
                trailing: report.junkPaths.isNotEmpty
                    ? FilledButton.tonal(
                        onPressed: () async {
                          for (final j in report.junkPaths) {
                            await FileManagerEngine.moveToTrash(
                              supportDir: support,
                              sourcePath: j.path,
                            );
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          await _refreshHomeMetrics();
                          if (_section == _HomeSection.browser) {
                            await _reloadCurrentBrowser();
                          }
                        },
                        child: const Text('Clean'),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Duplicate Groups (${report.duplicateGroups.length})',
              style: Theme.of(ctx).textTheme.titleMedium,
            ),
            for (final dup in report.duplicateGroups.take(15))
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${dup.paths.length} copies • ${_fmtBytes(dup.sizeBytes)} each',
                        style: Theme.of(ctx).textTheme.labelLarge,
                      ),
                      for (var i = 0; i < dup.paths.length; i++)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            p.basename(dup.paths[i]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            dup.paths[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: i > 0
                              ? IconButton(
                                  tooltip: 'Move duplicate to Trash',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    await FileManagerEngine.moveToTrash(
                                      supportDir: support,
                                      sourcePath: dup.paths[i],
                                    );
                                    if (ctx.mounted) Navigator.pop(ctx);
                                  },
                                )
                              : const Text('Keep'),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text('Largest Files', style: Theme.of(ctx).textTheme.titleMedium),
            for (final big in report.largestFiles.take(15))
              ListTile(
                dense: true,
                title: Text(big.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(big.path, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Text(_fmtBytes(big.sizeBytes)),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _runSearch() async {
    final root = _currentPath ?? _deviceStats?.internalRoot ?? _docsRoot?.path;
    if (root == null) return;
    setState(() => _searching = true);
    final res = await FileManagerEngine.searchIsolate(
      rootPath: root,
      query: _searchCtrl.text,
      typeFilter: _searchTypeFilter,
      minSizeBytes: _searchMinSizeBytes,
      modifiedWithinDays: _searchDaysFilter,
      showHidden: _showHidden,
    );
    if (!mounted) return;
    setState(() {
      _searchResults = res;
      _searching = false;
    });
  }

  String _fmtBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasInternalBack =
        _selectedPaths.isNotEmpty || _section != _HomeSection.home;
    return PopScope(
      canPop: !hasInternalBack,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_selectedPaths.isNotEmpty) {
          setState(() => _selectedPaths.clear());
          return;
        }
        if (_section == _HomeSection.browser) {
          if (_activeCategoryKey != null) {
            setState(() {
              _activeCategoryKey = null;
              _section = _HomeSection.home;
            });
            return;
          }
          if (_safTreeUri != null && _safBreadcrumbs.length > 1) {
            setState(() {
              _safBreadcrumbs.removeLast();
              _loadingDir = true;
            });
            final parent = _safBreadcrumbs.last.id;
            _reloadSafLevel(_safTreeUri!, parent.isEmpty ? null : parent);
            return;
          }
          final cur = _currentPath;
          final rootPath = _docsRoot?.path;
          if (cur != null &&
              cur != rootPath &&
              cur != '/storage/emulated/0' &&
              p.dirname(cur) != cur) {
            _openLocalDirectory(p.dirname(cur));
            return;
          }
          setState(() => _section = _HomeSection.home);
          return;
        }
        if (_section == _HomeSection.search) {
          setState(() => _section = _HomeSection.home);
        }
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text(
          'File Manager',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Recycle Bin ($_trashCount)',
            onPressed: _openTrashSheet,
            icon: Badge(
              isLabelVisible: _trashCount > 0,
              label: Text('$_trashCount'),
              child: const Icon(Icons.delete_outline_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Storage Analyzer & Junk Cleaner',
            onPressed: _openStorageAnalyzerSheet,
            icon: const Icon(Icons.analytics_outlined),
          ),
          if (_section == _HomeSection.browser && _currentPath != null)
            PopupMenuButton<String>(
              tooltip: 'Create or options',
              onSelected: (v) async {
                if (v == 'new_folder') await _createNewEntry(folder: true);
                if (v == 'new_file') await _createNewEntry(folder: false);
                if (v == 'hidden') {
                  setState(() => _showHidden = !_showHidden);
                  await _reloadCurrentBrowser();
                }
                if (v == 'bookmark' && _currentPath != null) {
                  await _toggleBookmark(_currentPath!);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'new_folder',
                  child: Text('New Folder'),
                ),
                const PopupMenuItem(value: 'new_file', child: Text('New File')),
                PopupMenuItem(
                  value: 'hidden',
                  child: Text(
                    _showHidden ? 'Hide Dotfiles' : 'Show Hidden Files',
                  ),
                ),
                if (_currentPath != null)
                  PopupMenuItem(
                    value: 'bookmark',
                    child: Text(
                      _bookmarks.contains(_currentPath)
                          ? 'Remove Bookmark'
                          : 'Bookmark Folder',
                    ),
                  ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: SegmentedButton<_HomeSection>(
                segments: const [
                  ButtonSegment(
                    value: _HomeSection.home,
                    icon: Icon(Icons.home_outlined, size: 18),
                    label: Text('Home'),
                  ),
                  ButtonSegment(
                    value: _HomeSection.browser,
                    icon: Icon(Icons.folder_outlined, size: 18),
                    label: Text('Browse'),
                  ),
                  ButtonSegment(
                    value: _HomeSection.search,
                    icon: Icon(Icons.search_rounded, size: 18),
                    label: Text('Search'),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (sel) {
                  final next = sel.first;
                  setState(() => _section = next);
                  if (next == _HomeSection.browser &&
                      _currentPath == null &&
                      _activeCategoryKey == null &&
                      _safTreeUri == null &&
                      _docsRoot != null) {
                    _openLocalDirectory(_docsRoot!.path);
                  }
                },
              ),
            ),
            if (_transferRunning) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _transferLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _transferCancelled = true),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
              LinearProgressIndicator(value: _transferProgress),
            ],
            Expanded(
              child: switch (_section) {
                _HomeSection.home => _buildDualHome(cs),
                _HomeSection.browser => _buildBrowserView(cs),
                _HomeSection.search => _buildSearchView(),
              },
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildDualHome(ColorScheme cs) {
    final stats = _deviceStats;
    final usedFrac = (stats != null && stats.totalBytes > 0)
        ? (stats.usedBytes / stats.totalBytes).clamp(0.0, 1.0)
        : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.sd_storage_outlined, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        stats != null
                            ? 'Internal Storage: ${_fmtBytes(stats.usedBytes)} / ${_fmtBytes(stats.totalBytes)}'
                            : 'NEXORA Storage Hub',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: usedFrac),
                const SizedBox(height: 6),
                Text(
                  stats != null
                      ? '${_fmtBytes(stats.freeBytes)} free • Mini-Apps: ${_fmtBytes(_miniAppBytes)}'
                      : 'Mini-Apps Storage: ${_fmtBytes(_miniAppBytes)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_permStatus != null &&
                    !_permStatus!.hasBroadOrSafAccess &&
                    _storage.isAndroid) ...[
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: _requestStorageAccess,
                    icon: const Icon(Icons.lock_open_rounded, size: 18),
                    label: Text(
                      _permStatus!.isPlayFlavor
                          ? 'Grant SAF Folder Access'
                          : 'Enable All-Files Access',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const NexoraSectionHeader(title: 'Categories'),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (_, constraints) {
            final cols = constraints.maxWidth >= 700
                ? 4
                : constraints.maxWidth >= 420
                    ? 4
                    : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _categories.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                childAspectRatio: 1.55,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (_, idx) {
                final c = _categories[idx];
                final count = _catSummary.counts[c.key] ?? 0;
                final sz = _catSummary.sizes[c.key] ?? 0;
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _openCategory(c),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(c.icon, size: 20, color: cs.primary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  c.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$count • ${_fmtBytes(sz)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 14),
        const NexoraSectionHeader(title: 'Quick Locations'),
        const SizedBox(height: 6),
        Card(
          child: Column(
            children: [
              if (_docsRoot != null)
                ListTile(
                  leading: const Icon(Icons.folder_special_outlined),
                  title: const Text('NEXORA App Files'),
                  subtitle: Text(
                    _docsRoot!.path,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => _openLocalDirectory(_docsRoot!.path),
                ),
              if (stats != null) ...[
                ListTile(
                  leading: const Icon(Icons.phone_android_outlined),
                  title: const Text('Internal Storage'),
                  onTap: () => _openLocalDirectory(stats.internalRoot),
                ),
                ListTile(
                  leading: const Icon(Icons.download_done_outlined),
                  title: const Text('Downloads'),
                  onTap: () => _openLocalDirectory(stats.downloadsDir),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('DCIM / Camera'),
                  onTap: () => _openLocalDirectory(stats.dcimDir),
                ),
                if (stats.whatsappMediaDir != null)
                  ListTile(
                    leading: const Icon(Icons.chat_outlined),
                    title: const Text('Messaging Media (WhatsApp)'),
                    onTap: () => _openLocalDirectory(stats.whatsappMediaDir!),
                  ),
              ],
              for (final safUri in _permStatus?.grantedSafUris ?? const <String>[])
                ListTile(
                  leading: const Icon(Icons.usb_rounded),
                  title: const Text('Mounted SAF / SD / USB Folder'),
                  subtitle: Text(
                    Uri.decodeComponent(safUri),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => _openSafRoot(safUri),
                ),
              ListTile(
                leading: const Icon(Icons.add_circle_outline),
                title: const Text('Mount SD Card / USB / Folder via SAF'),
                onTap: () async {
                  final picked = await _storage.openSafFolderGrant();
                  await _refreshHomeMetrics();
                  if (picked != null && mounted) await _openSafRoot(picked);
                },
              ),
              for (final bm in _bookmarks)
                ListTile(
                  leading: const Icon(Icons.bookmark_rounded),
                  title: Text(p.basename(bm)),
                  subtitle: Text(bm, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => _toggleBookmark(bm),
                  ),
                  onTap: () => _openLocalDirectory(bm),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBrowserView(ColorScheme cs) {
    if (_activeCategoryKey != null) {
      return _buildCategoryListView();
    }

    final breadcrumbs = _buildBreadcrumbList();

    return Column(
      children: [
        // Breadcrumb bar
        if (breadcrumbs.isNotEmpty)
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: breadcrumbs.length,
              separatorBuilder: (_, _) => const Icon(
                Icons.chevron_right_rounded,
                size: 18,
              ),
              itemBuilder: (_, idx) {
                final bc = breadcrumbs[idx];
                return TextButton(
                  onPressed: bc.onTap,
                  child: Text(bc.label),
                );
              },
            ),
          ),
        // View, Sort, Paste strip
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Row(
            children: [
              for (final vm in FileViewMode.values) ...[
                ChoiceChip(
                  label: Text(vm.label),
                  selected: _viewMode == vm,
                  onSelected: (_) => setState(() => _viewMode = vm),
                ),
                const SizedBox(width: 6),
              ],
              PopupMenuButton<FileSortField>(
                child: Chip(
                  avatar: Icon(
                    _ascending
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 16,
                  ),
                  label: Text(_sortBy.label),
                ),
                onSelected: (f) {
                  setState(() {
                    if (_sortBy == f) {
                      _ascending = !_ascending;
                    } else {
                      _sortBy = f;
                      _ascending = true;
                    }
                  });
                  _reloadCurrentBrowser();
                },
                itemBuilder: (_) => [
                  for (final f in FileSortField.values)
                    PopupMenuItem(value: f, child: Text(f.label)),
                ],
              ),
              if (_clipboardPaths.isNotEmpty && _currentPath != null) ...[
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _pasteClipboardHere,
                  icon: const Icon(Icons.paste_rounded, size: 16),
                  label: Text('Paste (${_clipboardPaths.length})'),
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _loadingDir
              ? const Center(child: CircularProgressIndicator())
              : _entries.isEmpty
                  ? const Center(
                      child: NexoraEmptyState(
                        icon: Icons.folder_open_outlined,
                        title: 'Empty Folder',
                        message: 'No files or subdirectories here.',
                      ),
                    )
                  : _buildFileEntriesList(cs),
        ),
        if (_selectedPaths.isNotEmpty) _buildMultiSelectActionBar(cs),
      ],
    );
  }

  Widget _buildCategoryListView() {
    final label = _categories
        .firstWhere((c) => c.key == _activeCategoryKey)
        .label;
    return Column(
      children: [
        ListTile(
          leading: BackButton(
            onPressed: () => setState(() {
              _activeCategoryKey = null;
              _section = _HomeSection.home;
            }),
          ),
          title: Text('$label (${_activeCategoryItems.length})'),
        ),
        const Divider(height: 1),
        Expanded(
          child: _loadingDir
              ? const Center(child: CircularProgressIndicator())
              : _activeCategoryItems.isEmpty
                  ? const Center(
                      child: NexoraEmptyState(
                        icon: Icons.category_outlined,
                        title: 'No Matching Files',
                        message: 'Nothing found in this MediaStore category.',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(10),
                      itemCount: _activeCategoryItems.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (_, idx) {
                        final item = _activeCategoryItems[idx];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.insert_drive_file_outlined),
                            title: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(_fmtBytes(item.sizeBytes)),
                            trailing: IconButton(
                              tooltip: 'Open With',
                              icon: const Icon(Icons.open_in_new_rounded),
                              onPressed: () => _storage.openWithExternalApp(
                                item.path.isNotEmpty ? item.path : item.uri,
                              ),
                            ),
                            onTap: () => _storage.openWithExternalApp(
                              item.path.isNotEmpty ? item.path : item.uri,
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  List<({String label, VoidCallback onTap})> _buildBreadcrumbList() {
    if (_safTreeUri != null) {
      return [
        for (var i = 0; i < _safBreadcrumbs.length; i++)
          (
            label: _safBreadcrumbs[i].name,
            onTap: () {
              final target = _safBreadcrumbs[i];
              _safBreadcrumbs.removeRange(i + 1, _safBreadcrumbs.length);
              setState(() => _loadingDir = true);
              _reloadSafLevel(_safTreeUri!, target.id);
            },
          ),
      ];
    }
    final cur = _currentPath;
    if (cur == null || cur.isEmpty) return const [];
    final parts = p.split(cur);
    final res = <({String label, VoidCallback onTap})>[];
    var accum = '';
    for (var i = 0; i < parts.length; i++) {
      final part = parts[i];
      accum = i == 0 ? part : p.join(accum, part);
      final target = accum;
      res.add((
        label: part == '/' || part.isEmpty ? 'Root' : part,
        onTap: () => _openLocalDirectory(target),
      ));
    }
    return res;
  }

  Widget _buildFileEntriesList(ColorScheme cs) {
    if (_viewMode == FileViewMode.grid) {
      return LayoutBuilder(
        builder: (_, constraints) {
          final cols = constraints.maxWidth >= 720
              ? 5
              : constraints.maxWidth >= 460
                  ? 4
                  : 3;
          return GridView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: _entries.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemBuilder: (_, idx) {
              final item = _entries[idx];
              _ensureThumbnail(item);
              final thumb = _thumbCache[item.contentUri ?? item.path];
              final sel = _selectedPaths.contains(item.path);
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _onItemTap(item),
                onLongPress: () => _toggleSelect(item.path),
                child: Ink(
                  decoration: BoxDecoration(
                    color: sel
                        ? cs.primaryContainer
                        : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: thumb != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(thumb, fit: BoxFit.cover),
                                )
                              : Icon(
                                  item.isDirectory
                                      ? Icons.folder_rounded
                                      : _iconForExt(item.extension),
                                  size: 36,
                                  color: item.isDirectory
                                      ? cs.primary
                                      : cs.onSurfaceVariant,
                                ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: _entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (_, idx) {
        final item = _entries[idx];
        _ensureThumbnail(item);
        final thumb = _thumbCache[item.contentUri ?? item.path];
        final sel = _selectedPaths.contains(item.path);
        return Card(
          color: sel ? cs.primaryContainer : null,
          child: ListTile(
            leading: thumb != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      thumb,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                  )
                : Icon(
                    item.isDirectory
                        ? Icons.folder_rounded
                        : _iconForExt(item.extension),
                    color: item.isDirectory ? cs.primary : null,
                  ),
            title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              _viewMode == FileViewMode.detailed
                  ? '${item.isDirectory ? "${item.childCount} items" : _fmtBytes(item.sizeBytes)} • ${item.modeSummary} • ${item.modifiedAt.toLocal().toString().split('.').first}'
                  : (item.isDirectory
                      ? '${item.childCount} items'
                      : _fmtBytes(item.sizeBytes)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: item.extension == 'zip'
                ? IconButton(
                    tooltip: 'Extract ZIP safely',
                    icon: const Icon(Icons.unarchive_outlined),
                    onPressed: () => _extractZipItem(item),
                  )
                : IconButton(
                    tooltip: 'Properties',
                    icon: const Icon(Icons.info_outline_rounded, size: 18),
                    onPressed: () => _showPropertiesDialog(item),
                  ),
            onTap: () => _onItemTap(item),
            onLongPress: () => _toggleSelect(item.path),
          ),
        );
      },
    );
  }

  void _toggleSelect(String path) {
    setState(() {
      if (_selectedPaths.contains(path)) {
        _selectedPaths.remove(path);
      } else {
        _selectedPaths.add(path);
      }
    });
  }

  void _onItemTap(FileBrowserItem item) {
    if (_selectedPaths.isNotEmpty) {
      _toggleSelect(item.path);
      return;
    }
    if (item.isDirectory) {
      if (_safTreeUri != null && item.documentId != null) {
        _safBreadcrumbs.add((id: item.documentId!, name: item.name));
        setState(() => _loadingDir = true);
        _reloadSafLevel(_safTreeUri!, item.documentId);
      } else {
        _openLocalDirectory(item.path);
      }
      return;
    }
    _storage.openWithExternalApp(item.contentUri ?? item.path);
  }

  Widget _buildMultiSelectActionBar(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      color: cs.surfaceContainerHigh,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Chip(
              label: Text('${_selectedPaths.length}'),
              onDeleted: () => setState(() => _selectedPaths.clear()),
            ),
            const SizedBox(width: 6),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _clipboardPaths = _selectedPaths.toList();
                  _clipboardIsMove = false;
                  _selectedPaths.clear();
                });
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy'),
            ),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _clipboardPaths = _selectedPaths.toList();
                  _clipboardIsMove = true;
                  _selectedPaths.clear();
                });
              },
              icon: const Icon(Icons.drive_file_move_outlined, size: 16),
              label: const Text('Move'),
            ),
            TextButton.icon(
              onPressed: _batchRenameDialog,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Rename'),
            ),
            TextButton.icon(
              onPressed: _compressSelected,
              icon: const Icon(Icons.archive_outlined, size: 16),
              label: const Text('ZIP'),
            ),
            TextButton.icon(
              onPressed: () {
                final files = _selectedPaths
                    .where((p) => File(p).existsSync())
                    .map(XFile.new)
                    .toList(growable: false);
                if (files.isNotEmpty) {
                  SharePlus.instance.share(ShareParams(files: files));
                }
              },
              icon: const Icon(Icons.share_rounded, size: 16),
              label: const Text('Share'),
            ),
            TextButton.icon(
              onPressed: _moveSelectedToTrash,
              icon: Icon(Icons.delete_outline, size: 16, color: cs.error),
              label: Text('Trash', style: TextStyle(color: cs.error)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchView() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _runSearch(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search files by name…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _searching ? null : _runSearch,
                child: const Text('Go'),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final t in const [
                ('all', 'All'),
                ('images', 'Images'),
                ('videos', 'Videos'),
                ('audio', 'Audio'),
                ('documents', 'Docs'),
                ('archives', 'ZIPs'),
                ('apks', 'APKs'),
              ]) ...[
                ChoiceChip(
                  label: Text(t.$2),
                  selected: _searchTypeFilter == t.$1,
                  onSelected: (_) {
                    setState(() => _searchTypeFilter = t.$1);
                    _runSearch();
                  },
                ),
                const SizedBox(width: 6),
              ],
              ChoiceChip(
                label: const Text('> 1 MB'),
                selected: _searchMinSizeBytes == 1024 * 1024,
                onSelected: (v) {
                  setState(() => _searchMinSizeBytes = v ? 1024 * 1024 : null);
                  _runSearch();
                },
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: const Text('7 days'),
                selected: _searchDaysFilter == 7,
                onSelected: (v) {
                  setState(() => _searchDaysFilter = v ? 7 : null);
                  _runSearch();
                },
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: _searching
              ? const Center(child: CircularProgressIndicator())
              : _searchResults.isEmpty
                  ? const Center(
                      child: NexoraEmptyState(
                        icon: Icons.manage_search_rounded,
                        title: 'Isolate File Search',
                        message:
                            'Enter a filename or choose a type/size/date filter and tap Go.',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(10),
                      itemCount: _searchResults.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (_, idx) {
                        final item = _searchResults[idx];
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              item.isDirectory
                                  ? Icons.folder_outlined
                                  : _iconForExt(item.extension),
                            ),
                            title: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${_fmtBytes(item.sizeBytes)} • ${item.path}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () {
                              if (item.isDirectory) {
                                _openLocalDirectory(item.path);
                              } else {
                                _openLocalDirectory(p.dirname(item.path));
                              }
                            },
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  IconData _iconForExt(String ext) => switch (ext) {
        'jpg' || 'jpeg' || 'png' || 'webp' || 'gif' => Icons.image_outlined,
        'mp4' || 'mkv' || 'webm' || 'avi' => Icons.movie_outlined,
        'mp3' || 'flac' || 'ogg' || 'wav' || 'm4a' => Icons.audiotrack_outlined,
        'pdf' => Icons.picture_as_pdf_outlined,
        'zip' || 'tar' || 'gz' || '7z' || 'rar' => Icons.folder_zip_outlined,
        'apk' => Icons.android_outlined,
        _ => Icons.insert_drive_file_outlined,
      };
}
