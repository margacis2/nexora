import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/recents/app_recents_service.dart';
import '../../core/storage/storage_permission_service.dart';
import '../../platform/android/pdf_platform_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'pdf_library_service.dart';
import 'pdf_library_view.dart';
import 'pdf_models.dart';
import 'pdf_tools_tab.dart';
import 'pdf_viewer_view.dart';

/// WPS / Google-Drive-PDF style PDF workspace built directly over Android's
/// native `PdfRenderer` + `PdfDocument` via Pigeon + `SurfaceProducer` textures.
class PdfToolsScreen extends ConsumerStatefulWidget {
  const PdfToolsScreen({super.key, this.initialFilePath, this.bridge});

  final String? initialFilePath;
  final PdfPlatformBridge? bridge;

  @override
  ConsumerState<PdfToolsScreen> createState() => _PdfToolsScreenState();
}

class _PdfToolsScreenState extends ConsumerState<PdfToolsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final PdfPlatformBridge _pdf =
      widget.bridge ?? const PdfPlatformBridge();
  final TextEditingController _libSearchCtrl = TextEditingController();
  final TextEditingController _docSearchCtrl = TextEditingController();
  final GlobalKey<PdfViewerViewState> _viewerKey =
      GlobalKey<PdfViewerViewState>();

  // Library state
  PdfLibraryFilter _filter = PdfLibraryFilter.all;
  PdfLibrarySort _sort = PdfLibrarySort.dateDesc;
  String? _selectedFolder;
  bool _gridMode = true;
  bool _scanning = false;
  StorageAccessStatus? _storageStatus;
  final Set<String> _multiSelectPaths = {};
  Directory? _thumbCacheDir;
  final Set<String> _queuedThumbs = {};

  // Active reader / document session state
  String? _filePath;
  String _sessionId = '';
  int _pageCount = 0;
  int _visiblePageIndex = 0;
  double _initialZoom = 1.0;
  List<PdfPageSpec> _pages = const [];
  final Map<int, PdfPageSize> _pageSizes = {};
  bool _nightMode = false;
  PdfFitMode _fitMode = PdfFitMode.fitWidth;
  PdfScrollLayout _scrollLayout = PdfScrollLayout.verticalContinuous;
  bool _requiresPassword = false;
  String? _encryptedOrOpenError;

  // Tool operations
  bool _busy = false;
  bool _cancelRequested = false;
  String? _progressText;
  String? _statusMessage;
  int _compressQuality = 65;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialFilePath != null ? 1 : 0,
    );
    _initLibraryAndPermissions();
    if (widget.initialFilePath != null) {
      _openPdfPath(widget.initialFilePath!);
    }
  }

  @override
  void dispose() {
    if (_sessionId.isNotEmpty) {
      _pdf.closeDocument(_sessionId);
    }
    _tabs.dispose();
    _libSearchCtrl.dispose();
    _docSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initLibraryAndPermissions() async {
    final storage = ref.read(storagePermissionServiceProvider);
    final status = await storage.getAccessStatus();
    Directory? thumbDir;
    try {
      final temp = await getTemporaryDirectory();
      thumbDir = Directory(p.join(temp.path, 'pdf_thumbnails'));
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _storageStatus = status;
      _thumbCacheDir = thumbDir;
    });
    await _runIncrementalRescan();
  }

  Future<void> _requestStorageAccessFlow() async {
    final storage = ref.read(storagePermissionServiceProvider);
    final status = _storageStatus ?? await storage.getAccessStatus();
    if (!mounted) return;
    final proceed = await StoragePermissionService.showStorageAccessExplainer(
      context,
      isPlayFlavor: status.isPlayFlavor,
      featureName: 'PDF Library',
    );
    if (!proceed) return;
    await storage.requestAllFilesAccess();
    final updated = await storage.getAccessStatus();
    if (mounted) setState(() => _storageStatus = updated);
    await _runIncrementalRescan();
  }

  Future<void> _runIncrementalRescan() async {
    if (_scanning) return;
    if (mounted) setState(() => _scanning = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final storage = ref.read(storagePermissionServiceProvider);
      final svc = PdfLibraryService(
        database: db,
        storageService: storage,
        pdfBridge: _pdf,
      );
      final localRoots = <String>[];
      try {
        final docs = await getApplicationDocumentsDirectory();
        localRoots.add(docs.path);
      } catch (_) {}
      await svc.incrementalRescan(localScanRoots: localRoots);
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _pickAndOpenPdf() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Open PDF document',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked == null) return;
    final path = await _ensureLocalPath(picked);
    await _openPdfPath(path);
    if (mounted) _tabs.animateTo(1);
  }

  Future<String> _ensureLocalPath(PlatformFile picked) async {
    if (picked.path != null) return picked.path!;
    final dir = await getTemporaryDirectory();
    final target = File(p.join(dir.path, picked.name));
    await target.writeAsBytes(await picked.readAsBytes());
    return target.path;
  }

  Future<void> _openPdfPath(
    String path, {
    int? resumePage,
    String? password,
  }) async {
    final prevSession = _sessionId;
    if (prevSession.isNotEmpty) {
      await _pdf.closeDocument(prevSession);
    }
    final db = ref.read(appDatabaseProvider);
    final storage = ref.read(storagePermissionServiceProvider);
    final svc = PdfLibraryService(
      database: db,
      storageService: storage,
      pdfBridge: _pdf,
    );
    final savedZoom = await svc.loadLastZoom(path);

    if (mounted) {
      setState(() {
        _busy = true;
        _statusMessage = null;
        _encryptedOrOpenError = null;
        _requiresPassword = false;
        _filePath = path;
        _sessionId = '';
        _pageCount = 0;
        _pages = const [];
        _pageSizes.clear();
        _initialZoom = savedZoom;
      });
    }

    try {
      final res = await _pdf.openDocument(path, password: password);
      if (res.requiresPassword) {
        if (!mounted) return;
        setState(() {
          _requiresPassword = true;
          _encryptedOrOpenError = res.errorMessage;
        });
        return;
      }
      if (res.errorMessage != null && res.sessionId.isEmpty) {
        if (!mounted) return;
        setState(() => _encryptedOrOpenError = res.errorMessage);
        return;
      }

      if (res.firstPageSize != null) {
        _pageSizes[0] = res.firstPageSize!;
      }
      final specs = List<PdfPageSpec>.generate(
        res.pageCount,
        (i) => PdfPageSpec(sourceIndex: i),
      );
      final startPage =
          (resumePage ?? 0).clamp(0, res.pageCount > 0 ? res.pageCount - 1 : 0);

      if (mounted) {
        setState(() {
          _sessionId = res.sessionId;
          _pageCount = res.pageCount;
          _pages = specs;
          _visiblePageIndex = startPage;
        });
      }
      await db.updatePdfLastPage(path, startPage);
    } catch (e) {
      if (mounted) {
        setState(() => _encryptedOrOpenError = 'Could not open PDF: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _promptPasswordAndReopen() async {
    final path = _filePath;
    if (path == null) return;
    final pwd = await showDialog<String>(
      context: context,
      builder: (_) => const _PdfTextPromptDialog(
        title: 'Unlock PDF',
        labelText: 'PDF Password',
        confirmLabel: 'Unlock',
        obscureText: true,
        trimResult: false,
      ),
    );
    if (pwd != null && mounted) {
      await _openPdfPath(path, password: pwd);
    }
  }

  void _scheduleLazyThumb(PdfLibraryItem item) {
    final dir = _thumbCacheDir;
    if (dir == null ||
        _queuedThumbs.contains(item.path) ||
        (item.thumbnailPath != null &&
            item.pageCount != null &&
            File(item.thumbnailPath!).existsSync())) {
      return;
    }
    _queuedThumbs.add(item.path);
    final svc = PdfLibraryService(
      database: ref.read(appDatabaseProvider),
      storageService: ref.read(storagePermissionServiceProvider),
      pdfBridge: _pdf,
    );
    svc.ensureThumbnailAndMeta(item: item, thumbnailCacheDir: dir);
  }

  Future<void> _showJumpToPageDialog() async {
    if (_pageCount <= 0) return;
    final rawPage = await showDialog<String>(
      context: context,
      builder: (_) => _PdfTextPromptDialog(
        title: 'Jump to Page (1–$_pageCount)',
        labelText: 'Page number',
        confirmLabel: 'Go',
        initialValue: '${_visiblePageIndex + 1}',
        keyboardType: TextInputType.number,
      ),
    );
    final pickedPage = rawPage == null ? null : int.tryParse(rawPage);
    if (pickedPage != null && mounted) {
      _viewerKey.currentState?.jumpToPage(pickedPage - 1);
    }
  }

  Future<void> _showThumbnailsSidebar() async {
    if (_pageCount <= 0) return;
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: 'Pages ($_pageCount)',
        subtitle: 'Tap any page to jump immediately',
        child: SizedBox(
          height: 360,
          child: GridView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: _pageCount,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 120,
              childAspectRatio: 0.74,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemBuilder: (_, idx) {
              final active = idx == _visiblePageIndex;
              return NexoraCard(
                accentColor:
                    active ? Theme.of(ctx).colorScheme.primary : null,
                padding: const EdgeInsets.all(6),
                onTap: () {
                  Navigator.pop(ctx);
                  _viewerKey.currentState?.jumpToPage(idx);
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.description_outlined,
                      color: active ? Theme.of(ctx).colorScheme.primary : null,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Page ${idx + 1}',
                      style: Theme.of(ctx).textTheme.labelMedium,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showDocumentInfoDialog(String path) async {
    var sizeText = 'Unknown (content URI)';
    var modText = 'Unknown';
    if (!path.startsWith('content://')) {
      final f = File(path);
      if (f.existsSync()) {
        final stat = f.statSync();
        sizeText = '${(stat.size / 1024).toStringAsFixed(1)} KB (${stat.size} B)';
        modText = stat.modified.toLocal().toString().split('.').first;
      }
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Document Info'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _InfoRow('Name', p.basename(path)),
              _InfoRow('Pages', '$_pageCount'),
              _InfoRow('Size', sizeText),
              _InfoRow('Modified', modText),
              _InfoRow('Engine', 'Android native PdfRenderer + SurfaceProducer'),
              _InfoRow('Path', path),
            ],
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

  Future<void> _renamePdf(PdfLibraryItem item) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _PdfTextPromptDialog(
        title: 'Rename PDF',
        labelText: 'New file name',
        confirmLabel: 'Rename',
        initialValue: p.basenameWithoutExtension(item.name),
      ),
    );
    if (newName == null || newName.isEmpty || item.path.startsWith('content://')) {
      return;
    }
    final safeName = newName.toLowerCase().endsWith('.pdf')
        ? newName
        : '$newName.pdf';
    final f = File(item.path);
    if (!await f.exists()) return;
    final dest = p.join(f.parent.path, safeName);
    await f.rename(dest);
    await _runIncrementalRescan();
  }

  Future<void> _searchInPdf() async {
    final path = _filePath;
    final q = _docSearchCtrl.text.trim();
    if (path == null || q.isEmpty) return;
    final res = await _pdf.searchText(path: path, query: q);
    if (!mounted) return;
    if (res.pages.isEmpty) {
      setState(() {
        _statusMessage = res.exactPageMatch
            ? 'No matches for "$q".'
            : 'Full-text PDF search requires Android 15+ (API 35+); no uncompressed match found.';
      });
    } else {
      final slot = _pages.indexWhere((s) => s.sourceIndex == res.pages.first);
      if (slot >= 0) {
        _viewerKey.currentState?.jumpToPage(slot);
        setState(() {
          _statusMessage =
              'Found "$q" on page(s): ${res.pages.map((i) => i + 1).join(', ')}';
        });
      }
    }
  }

  Future<void> _runToolOperation(
    String progressLabel,
    Future<void> Function() action,
  ) async {
    setState(() {
      _busy = true;
      _cancelRequested = false;
      _progressText = progressLabel;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'PDF tool failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progressText = null;
        });
      }
    }
  }

  Future<void> _exportSelection({required bool selectedOnly}) async {
    final path = _filePath;
    if (path == null || _pages.isEmpty) return;
    final chosen =
        selectedOnly ? _pages.where((p) => p.selected).toList() : _pages;
    if (chosen.isEmpty) {
      setState(() => _statusMessage = 'Select at least one page to extract.');
      return;
    }
    final outName = await showDialog<String>(
      context: context,
      builder: (_) => _PdfTextPromptDialog(
        title: selectedOnly ? 'Extract & Export PDF' : 'Save Reordered PDF',
        labelText: 'Output filename',
        confirmLabel: 'Export',
        initialValue: '${p.basenameWithoutExtension(path)}_edited.pdf',
      ),
    );
    if (outName == null || outName.isEmpty) return;

    await _runToolOperation('Exporting ${chosen.length} pages...', () async {
      final docsDir = await getApplicationDocumentsDirectory();
      final pdfDir = Directory(p.join(docsDir.path, 'exports', 'pdf'));
      await pdfDir.create(recursive: true);
      final safeName = outName.endsWith('.pdf') ? outName : '$outName.pdf';
      final outPath = p.join(pdfDir.path, safeName);

      await _pdf.exportTransformedPdf(
        sourcePath: path,
        pageIndices: chosen.map((e) => e.sourceIndex).toList(),
        rotations: chosen.map((e) => e.rotationDegrees).toList(),
        outputPath: outPath,
      );
      if (_cancelRequested) return;
      await _runIncrementalRescan();
      if (mounted) {
        setState(() => _statusMessage = 'Exported to $outPath');
      }
    });
  }

  Future<void> _mergePdfs(List<String> paths) async {
    if (paths.length < 2) {
      final picked = await FilePicker.pickFiles(
        dialogTitle: 'Select PDF(s) to merge',
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (picked.isEmpty) return;
      for (final f in picked) {
        paths.add(await _ensureLocalPath(f));
      }
    }
    if (paths.length < 2) return;

    await _runToolOperation('Merging ${paths.length} PDF files...', () async {
      final docsDir = await getApplicationDocumentsDirectory();
      final outPath = p.join(
        docsDir.path,
        'exports',
        'pdf',
        'merged_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      await _pdf.mergePdfs(sourcePaths: paths, outputPath: outPath);
      if (_cancelRequested) return;
      await _runIncrementalRescan();
      if (mounted) {
        setState(() {
          _multiSelectPaths.clear();
          _statusMessage = 'Merged ${paths.length} PDFs -> $outPath';
        });
      }
    });
  }

  Future<void> _splitCurrentPdf() async {
    final path = _filePath;
    if (path == null) return;
    await _runToolOperation('Splitting $_pageCount pages...', () async {
      final docsDir = await getApplicationDocumentsDirectory();
      final outDir = p.join(docsDir.path, 'exports', 'pdf', 'split');
      final created = await _pdf.splitPdf(
        sourcePath: path,
        outputDir: outDir,
        baseName: p.basenameWithoutExtension(path),
      );
      if (_cancelRequested) return;
      await _runIncrementalRescan();
      if (mounted) {
        setState(
          () => _statusMessage = 'Split into ${created.length} pages in $outDir',
        );
      }
    });
  }

  Future<void> _compressCurrentPdf() async {
    final path = _filePath;
    if (path == null) return;
    await _runToolOperation(
      'Compressing at $_compressQuality% quality...',
      () async {
        final docsDir = await getApplicationDocumentsDirectory();
        final outPath = p.join(
          docsDir.path,
          'exports',
          'pdf',
          '${p.basenameWithoutExtension(path)}_compressed.pdf',
        );
        await _pdf.compressPdf(
          sourcePath: path,
          outputPath: outPath,
          quality: _compressQuality,
        );
        if (_cancelRequested) return;
        await _runIncrementalRescan();
        if (mounted) {
          setState(() => _statusMessage = 'Compressed PDF saved to $outPath');
        }
      },
    );
  }

  Future<void> _imagesToPdf() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Select images to convert to PDF',
      type: FileType.image,
    );
    if (picked.isEmpty) return;

    await _runToolOperation(
      'Converting ${picked.length} images to PDF...',
      () async {
        final paths = <String>[];
        for (final f in picked) {
          paths.add(await _ensureLocalPath(f));
        }
        final docsDir = await getApplicationDocumentsDirectory();
        final outPath = p.join(
          docsDir.path,
          'exports',
          'pdf',
          'images_${DateTime.now().millisecondsSinceEpoch}.pdf',
        );
        await _pdf.imagesToPdf(imagePaths: paths, outputPath: outPath);
        if (_cancelRequested) return;
        await _runIncrementalRescan();
        await _openPdfPath(outPath);
        if (mounted) {
          setState(
            () => _statusMessage = 'Created ${paths.length}-page PDF -> $outPath',
          );
        }
      },
    );
  }

  Future<void> _deletePdfs(List<String> pathsToDelete) async {
    if (pathsToDelete.isEmpty) return;
    final count = pathsToDelete.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete $count PDF${count == 1 ? '' : 's'}?'),
        content: const Text(
          'This removes the selected PDF files from device storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final storage = ref.read(storagePermissionServiceProvider);
    final db = ref.read(appDatabaseProvider);
    for (final path in pathsToDelete) {
      await storage.deleteStorageFile(path);
      await (db.delete(db.pdfLibraryItems)..where((t) => t.path.equals(path)))
          .go();
    }
    if (mounted) {
      setState(() => _multiSelectPaths.removeAll(pathsToDelete));
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final storage = ref.watch(storagePermissionServiceProvider);
    final hasInternalBack =
        _multiSelectPaths.isNotEmpty || _tabs.index != 0 || _selectedFolder != null;

    return PopScope(
      canPop: !hasInternalBack,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_multiSelectPaths.isNotEmpty) {
          setState(() => _multiSelectPaths.clear());
        } else if (_tabs.index != 0) {
          _tabs.animateTo(0);
          setState(() {});
        } else if (_selectedFolder != null) {
          setState(() => _selectedFolder = null);
        }
      },
      child: NexoraScaffold(
        moduleId: 'pdf_tools',
        title: _multiSelectPaths.isNotEmpty
            ? '${_multiSelectPaths.length} selected'
            : (_filePath == null || _tabs.index == 0
                ? 'PDF Library'
                : p.basename(_filePath!)),
        subtitle: _tabs.index == 0
            ? 'Offline Drive-style PDF library'
            : (_filePath != null && _pageCount > 0
                ? '$_pageCount pages • Native PdfRenderer'
                : 'Reader & Tools'),
        actions: [
          if (_tabs.index == 0) ...[
            IconButton(
              tooltip: _gridMode ? 'Switch to List' : 'Switch to Grid',
              onPressed: () => setState(() => _gridMode = !_gridMode),
              icon: Icon(
                _gridMode ? Icons.view_list_rounded : Icons.grid_view_rounded,
              ),
            ),
            IconButton(
              tooltip: 'Rescan PDFs',
              onPressed: _scanning ? null : _runIncrementalRescan,
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: 'Open File',
              onPressed: _pickAndOpenPdf,
              icon: const Icon(Icons.folder_open_outlined),
            ),
          ] else if (_filePath != null) ...[
            IconButton(
              tooltip: _nightMode ? 'Day mode' : 'Night / Invert PDF',
              onPressed: () => setState(() => _nightMode = !_nightMode),
              icon: Icon(
                _nightMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (action) async {
                final path = _filePath!;
                switch (action) {
                  case 'share':
                    await SharePlus.instance.share(
                      ShareParams(files: [XFile(path)]),
                    );
                  case 'print':
                    await storage.printPdf(path, p.basename(path));
                  case 'open_with':
                    await storage.openWithExternalApp(path);
                  case 'info':
                    await _showDocumentInfoDialog(path);
                  case 'jump':
                    await _showJumpToPageDialog();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'jump', child: Text('Jump to page...')),
                PopupMenuItem(value: 'share', child: Text('Share PDF')),
                PopupMenuItem(value: 'print', child: Text('Print')),
                PopupMenuItem(value: 'open_with', child: Text('Open with...')),
                PopupMenuItem(value: 'info', child: Text('Document info')),
              ],
            ),
          ],
        ],
        bottom: TabBar(
          controller: _tabs,
          onTap: (_) => setState(() {}),
          tabs: const [
            Tab(text: 'Library'),
            Tab(text: 'Viewer'),
            Tab(text: 'Tools'),
          ],
        ),
        body: SafeArea(
          child: TabBarView(
            controller: _tabs,
            children: [
              PdfLibraryView(
                db: db,
                storageStatus: _storageStatus,
                scanning: _scanning,
                gridMode: _gridMode,
                filter: _filter,
                sort: _sort,
                selectedFolder: _selectedFolder,
                searchController: _libSearchCtrl,
                multiSelectPaths: _multiSelectPaths,
                onSearchChanged: () => setState(() {}),
                onFilterChanged: (f) => setState(() {
                  _filter = f;
                  if (f != PdfLibraryFilter.folders) _selectedFolder = null;
                }),
                onSelectFolder: (folder) =>
                    setState(() => _selectedFolder = folder),
                onSortChanged: (s) => setState(() => _sort = s),
                onRequestStorageAccess: _requestStorageAccessFlow,
                onPickPdf: _pickAndOpenPdf,
                onOpenItem: (item) {
                  AppRecentsService.maybeOf(context)?.updateTaskContext(
                    'pdf_tools',
                    subtitle: '${item.name} • Page ${item.lastPage + 1}',
                    extraState: {
                      'lastPath': item.path,
                      'lastPage': item.lastPage,
                    },
                  );
                  _openPdfPath(item.path, resumePage: item.lastPage);
                  _tabs.animateTo(1);
                },
                onToggleSelectPath: (path) => setState(() {
                  if (_multiSelectPaths.contains(path)) {
                    _multiSelectPaths.remove(path);
                  } else {
                    _multiSelectPaths.add(path);
                  }
                }),
                onScheduleLazyThumb: _scheduleLazyThumb,
                onShowMoreSheet: (item) => showPdfMoreSheet(
                  context: context,
                  item: item,
                  db: db,
                  storage: storage,
                  onOpen: () {
                    _openPdfPath(item.path, resumePage: item.lastPage);
                    _tabs.animateTo(1);
                  },
                  onRename: () => _renamePdf(item),
                  onInfo: () => _showDocumentInfoDialog(item.path),
                  onDelete: () => _deletePdfs([item.path]),
                ),
              ),
              PdfViewerView(
                key: _viewerKey,
                bridge: _pdf,
                filePath: _filePath,
                sessionId: _sessionId,
                pageCount: _pageCount,
                pages: _pages,
                pageSizes: _pageSizes,
                initialPage: _visiblePageIndex,
                initialZoom: _initialZoom,
                nightMode: _nightMode,
                fitMode: _fitMode,
                scrollLayout: _scrollLayout,
                encryptedError: _encryptedOrOpenError,
                requiresPassword: _requiresPassword,
                searchController: _docSearchCtrl,
                statusMessage: _statusMessage,
                onEnterPassword: _promptPasswordAndReopen,
                onOpenWithExternal: () {
                  if (_filePath != null) {
                    storage.openWithExternalApp(_filePath!);
                  }
                },
                onGoToLibrary: () => _tabs.animateTo(0),
                onPageChanged: (idx) {
                  _visiblePageIndex = idx;
                  final path = _filePath;
                  if (path != null) {
                    db.updatePdfLastPage(path, idx);
                  }
                },
                onZoomSettled: (zoom) {
                  final path = _filePath;
                  if (path != null) {
                    PdfLibraryService(
                      database: db,
                      storageService: storage,
                    ).saveLastZoom(path, zoom);
                  }
                },
                onSearchSubmit: _searchInPdf,
                onJumpToPageTap: _showJumpToPageDialog,
                onToggleLayout: () => setState(() {
                  _scrollLayout =
                      _scrollLayout == PdfScrollLayout.verticalContinuous
                          ? PdfScrollLayout.horizontalPaged
                          : PdfScrollLayout.verticalContinuous;
                }),
                onToggleFitMode: () => setState(() {
                  _fitMode = _fitMode == PdfFitMode.fitWidth
                      ? PdfFitMode.fitPage
                      : PdfFitMode.fitWidth;
                }),
                onRotateView: () {
                  if (_pages.isEmpty) return;
                  setState(() {
                    _pages = _pages
                        .map(
                          (e) => e.copyWith(
                            rotationDegrees: (e.rotationDegrees + 90) % 360,
                          ),
                        )
                        .toList();
                  });
                },
                onShowThumbnails: _showThumbnailsSidebar,
              ),
              PdfToolsTab(
                filePath: _filePath,
                pageCount: _pageCount,
                visiblePageIndex: _visiblePageIndex,
                pages: _pages,
                compressQuality: _compressQuality,
                busy: _busy,
                progressText: _progressText,
                onCancelOperation: () =>
                    setState(() => _cancelRequested = true),
                onImagesToPdf: _imagesToPdf,
                onMergePdfs: () => _mergePdfs(
                  _filePath != null ? [_filePath!] : <String>[],
                ),
                onSplitPdf: _splitCurrentPdf,
                onPickPdf: _pickAndOpenPdf,
                onRotateCurrent: () {
                  final idx = _visiblePageIndex.clamp(0, _pages.length - 1);
                  final cur = _pages[idx];
                  setState(() {
                    final next = [..._pages];
                    next[idx] = cur.copyWith(
                      rotationDegrees: (cur.rotationDegrees + 90) % 360,
                    );
                    _pages = next;
                  });
                },
                onToggleIncludeCurrent: (v) {
                  final idx = _visiblePageIndex.clamp(0, _pages.length - 1);
                  setState(() {
                    final next = [..._pages];
                    next[idx] = next[idx].copyWith(selected: v);
                    _pages = next;
                  });
                },
                onMoveCurrentEarlier: _visiblePageIndex > 0
                    ? () {
                        setState(() {
                          final next = [..._pages];
                          final moved = next.removeAt(_visiblePageIndex);
                          next.insert(_visiblePageIndex - 1, moved);
                          _pages = next;
                          _visiblePageIndex--;
                        });
                      }
                    : null,
                onExtractSelected: () => _exportSelection(selectedOnly: true),
                onSaveReordered: () => _exportSelection(selectedOnly: false),
                onCompressQualityChanged: (q) =>
                    setState(() => _compressQuality = q),
                onCompressPdf: _compressCurrentPdf,
              ),
            ],
          ),
        ),
        bottomNavigationBar: _tabs.index == 0 && _multiSelectPaths.isNotEmpty
            ? BottomAppBar(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.clear_rounded),
                        label: const Text('Clear'),
                        onPressed: () =>
                            setState(() => _multiSelectPaths.clear()),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.star_outline_rounded),
                        label: const Text('Star'),
                        onPressed: () async {
                          for (final path in _multiSelectPaths) {
                            await db.setPdfStarred(path, true);
                          }
                          if (mounted) setState(() => _multiSelectPaths.clear());
                        },
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.share_outlined),
                        label: const Text('Share'),
                        onPressed: () => SharePlus.instance.share(
                          ShareParams(
                            files:
                                _multiSelectPaths.map((p) => XFile(p)).toList(),
                          ),
                        ),
                      ),
                      if (_multiSelectPaths.length >= 2)
                        TextButton.icon(
                          icon: const Icon(Icons.merge_type_rounded),
                          label: const Text('Merge'),
                          onPressed: () =>
                              _mergePdfs(_multiSelectPaths.toList()),
                        ),
                      TextButton.icon(
                        icon: Icon(
                          Icons.delete_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        label: Text(
                          'Delete',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        onPressed: () =>
                            _deletePdfs(_multiSelectPaths.toList()),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

class _PdfTextPromptDialog extends StatefulWidget {
  const _PdfTextPromptDialog({
    required this.title,
    required this.labelText,
    required this.confirmLabel,
    this.initialValue = '',
    this.obscureText = false,
    this.trimResult = true,
    this.keyboardType,
  });

  final String title;
  final String labelText;
  final String confirmLabel;
  final String initialValue;
  final bool obscureText;
  final bool trimResult;
  final TextInputType? keyboardType;

  @override
  State<_PdfTextPromptDialog> createState() => _PdfTextPromptDialogState();
}

class _PdfTextPromptDialogState extends State<_PdfTextPromptDialog> {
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
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        decoration: InputDecoration(labelText: widget.labelText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            widget.trimResult ? _ctrl.text.trim() : _ctrl.text,
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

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
