import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../core/recents/app_recents_service.dart';
import '../../core/storage/storage_permission_service.dart';
import '../../platform/android/pdf_platform_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'pdf_library_service.dart';

/// Page entry tracking selection, reordering, and rotation for PDF Tools exports.
class PdfPageSpec {
  const PdfPageSpec({
    required this.sourceIndex,
    this.rotationDegrees = 0,
    this.selected = true,
  });

  final int sourceIndex;
  final int rotationDegrees;
  final bool selected;

  PdfPageSpec copyWith({int? rotationDegrees, bool? selected}) {
    return PdfPageSpec(
      sourceIndex: sourceIndex,
      rotationDegrees: rotationDegrees ?? this.rotationDegrees,
      selected: selected ?? this.selected,
    );
  }
}

enum _LibraryFilter { all, recent, starred, folders }

enum _LibrarySort { dateDesc, nameAsc, sizeDesc }

/// Viewer-first Google-Drive-PDF-style PDF Suite built over Android's native
/// `PdfRenderer` + `PdfDocument` (0 B external PDFium `.so` overhead).
class PdfToolsScreen extends ConsumerStatefulWidget {
  const PdfToolsScreen({super.key, this.initialFilePath});

  final String? initialFilePath;

  @override
  ConsumerState<PdfToolsScreen> createState() => _PdfToolsScreenState();
}

class _PdfToolsScreenState extends ConsumerState<PdfToolsScreen>
    with SingleTickerProviderStateMixin {
  static const List<double> _invertMatrix = <double>[
    -1, 0, 0, 0, 255,
    0, -1, 0, 0, 255,
    0, 0, -1, 0, 255,
    0, 0, 0, 1, 0,
  ];

  late final TabController _tabs;
  final PdfPlatformBridge _pdf = const PdfPlatformBridge();
  final PdfBitmapLruCache _pageCache = PdfBitmapLruCache(
    maxEntries: 12,
    maxBytes: 24 * 1024 * 1024,
  );
  final TextEditingController _libSearchCtrl = TextEditingController();
  final TextEditingController _docSearchCtrl = TextEditingController();
  final ScrollController _viewerScrollCtrl = ScrollController();
  final TransformationController _zoomCtrl = TransformationController();

  // Library state
  _LibraryFilter _filter = _LibraryFilter.all;
  _LibrarySort _sort = _LibrarySort.dateDesc;
  String? _selectedFolder;
  bool _gridMode = true;
  bool _scanning = false;
  StorageAccessStatus? _storageStatus;
  final Set<String> _multiSelectPaths = {};
  Directory? _thumbCacheDir;
  final Set<String> _queuedThumbs = {};

  // Active viewer / tools state
  String? _filePath;
  int _pageCount = 0;
  int _visiblePageIndex = 0;
  List<PdfPageSpec> _pages = const [];
  bool _nightMode = false;
  bool _isZoomed = false;
  bool _busy = false;
  String? _statusMessage;
  int _compressQuality = 65;

  // Per-page viewport layout estimation for continuous scrolling
  double _estimatedPageHeight = 520;
  final Map<int, Future<Uint8List?>> _inflightRenders = {};

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialFilePath != null ? 1 : 0,
    );
    _zoomCtrl.addListener(_onZoomChanged);
    _viewerScrollCtrl.addListener(_onViewerScroll);
    _initLibraryAndPermissions();
    if (widget.initialFilePath != null) {
      _openPdfPath(widget.initialFilePath!);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _libSearchCtrl.dispose();
    _docSearchCtrl.dispose();
    _viewerScrollCtrl.dispose();
    _zoomCtrl.dispose();
    _pageCache.clear();
    super.dispose();
  }

  void _onZoomChanged() {
    final scale = _zoomCtrl.value.getMaxScaleOnAxis();
    final zoomed = scale > 1.06;
    if (zoomed != _isZoomed && mounted) {
      setState(() => _isZoomed = zoomed);
    }
  }

  void _onViewerScroll() {
    if (!_viewerScrollCtrl.hasClients || _pageCount <= 0) return;
    final itemExtent = _estimatedPageHeight + 12;
    final nextPage =
        (_viewerScrollCtrl.offset / itemExtent).round().clamp(0, _pageCount - 1);
    if (nextPage != _visiblePageIndex && mounted) {
      setState(() => _visiblePageIndex = nextPage);
      if (_filePath != null) {
        ref.read(appDatabaseProvider).updatePdfLastPage(_filePath!, nextPage);
      }
    }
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

  Future<void> _openPdfPath(String path, {int? resumePage}) async {
    setState(() {
      _busy = true;
      _statusMessage = null;
      _filePath = path;
      _inflightRenders.clear();
      _zoomCtrl.value = Matrix4.identity();
    });
    try {
      final count = await _pdf.getPageCount(path);
      final specs = List<PdfPageSpec>.generate(
        count,
        (i) => PdfPageSpec(sourceIndex: i),
      );
      final startPage = (resumePage ?? 0).clamp(0, count > 0 ? count - 1 : 0);
      if (mounted) {
        setState(() {
          _pageCount = count;
          _pages = specs;
          _visiblePageIndex = startPage;
        });
      }
      await ref.read(appDatabaseProvider).updatePdfLastPage(path, startPage);
      if (startPage > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _jumpToPage(startPage);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Could not open PDF: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _jumpToPage(int pageIndex) {
    if (!_viewerScrollCtrl.hasClients || _pageCount <= 0) return;
    final clamped = pageIndex.clamp(0, _pageCount - 1);
    final offset = clamped * (_estimatedPageHeight + 12);
    _viewerScrollCtrl.jumpTo(
      offset.clamp(0.0, _viewerScrollCtrl.position.maxScrollExtent),
    );
    setState(() => _visiblePageIndex = clamped);
  }

  Future<Uint8List?> _loadPageBitmap(int slotIndex, int targetWidth) {
    final path = _filePath;
    if (path == null || slotIndex < 0 || slotIndex >= _pages.length) {
      return Future.value(null);
    }
    final spec = _pages[slotIndex];
    final bucketWidth = ((targetWidth / 120).ceil() * 120).clamp(360, 1440);
    final key = PdfBitmapLruCache.cacheKey(
      path,
      spec.sourceIndex,
      spec.rotationDegrees,
      bucketWidth,
    );
    final cached = _pageCache.get(key);
    if (cached != null) return Future.value(cached);

    return _inflightRenders.putIfAbsent(slotIndex, () async {
      try {
        final bytes = await _pdf.renderPage(
          path: path,
          pageIndex: spec.sourceIndex,
          targetWidth: bucketWidth,
          rotation: spec.rotationDegrees,
        );
        if (bytes != null) {
          _pageCache.put(key, bytes);
        }
        return bytes;
      } finally {
        _inflightRenders.remove(slotIndex);
      }
    });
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
    final ctrl = TextEditingController(text: '${_visiblePageIndex + 1}');
    final pickedPage = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Jump to Page (1–$_pageCount)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Page number'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(ctrl.text.trim());
              Navigator.pop(ctx, n);
            },
            child: const Text('Go'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (pickedPage != null && mounted) {
      _jumpToPage(pickedPage - 1);
    }
  }

  Future<void> _showDocumentInfoDialog() async {
    final path = _filePath;
    if (path == null) return;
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
            : 'PdfRenderer text search requires Android 15+ (API 35+); no uncompressed match found.';
      });
    } else {
      final slot = _pages.indexWhere((s) => s.sourceIndex == res.pages.first);
      if (slot >= 0) {
        _jumpToPage(slot);
        setState(() {
          _statusMessage =
              'Found "$q" on page(s): ${res.pages.map((i) => i + 1).join(', ')}';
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
    final nameCtrl = TextEditingController(
      text: '${p.basenameWithoutExtension(path)}_edited.pdf',
    );
    final outName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(selectedOnly ? 'Extract & Export PDF' : 'Save Reordered PDF'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Output filename'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: const Text('Export'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    if (outName == null || outName.isEmpty) return;

    setState(() => _busy = true);
    try {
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
      await _runIncrementalRescan();
      if (mounted) {
        setState(() => _statusMessage = 'Exported to $outPath');
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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

    setState(() => _busy = true);
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final outPath = p.join(
        docsDir.path,
        'exports',
        'pdf',
        'merged_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      await _pdf.mergePdfs(sourcePaths: paths, outputPath: outPath);
      await _runIncrementalRescan();
      if (mounted) {
        setState(() {
          _multiSelectPaths.clear();
          _statusMessage = 'Merged ${paths.length} PDFs -> $outPath';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Merge failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _splitCurrentPdf() async {
    final path = _filePath;
    if (path == null) return;
    setState(() => _busy = true);
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final outDir = p.join(docsDir.path, 'exports', 'pdf', 'split');
      final created = await _pdf.splitPdf(
        sourcePath: path,
        outputDir: outDir,
        baseName: p.basenameWithoutExtension(path),
      );
      await _runIncrementalRescan();
      if (mounted) {
        setState(
          () => _statusMessage = 'Split into ${created.length} pages in $outDir',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Split failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _compressCurrentPdf() async {
    final path = _filePath;
    if (path == null) return;
    setState(() => _busy = true);
    try {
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
      await _runIncrementalRescan();
      if (mounted) {
        setState(() => _statusMessage = 'Compressed PDF saved to $outPath');
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Compress failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _imagesToPdf() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Select images to convert to PDF',
      type: FileType.image,
    );
    if (picked.isEmpty) return;

    setState(() => _busy = true);
    try {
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
      await _runIncrementalRescan();
      await _openPdfPath(outPath);
      if (mounted) {
        setState(
          () => _statusMessage = 'Created ${paths.length}-page PDF -> $outPath',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Images->PDF failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteSelectedPdfs() async {
    if (_multiSelectPaths.isEmpty) return;
    final count = _multiSelectPaths.length;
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
    for (final path in _multiSelectPaths.toList()) {
      await storage.deleteStorageFile(path);
      await (db.delete(db.pdfLibraryItems)..where((t) => t.path.equals(path)))
          .go();
      _pageCache.invalidateForPath(path);
    }
    if (mounted) setState(() => _multiSelectPaths.clear());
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
      child: Scaffold(
      appBar: AppBar(
        title: Text(
          _multiSelectPaths.isNotEmpty
              ? '${_multiSelectPaths.length} selected'
              : (_filePath == null || _tabs.index == 0
                  ? 'PDF Library'
                  : p.basename(_filePath!)),
          overflow: TextOverflow.ellipsis,
        ),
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
                    await _showDocumentInfoDialog();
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
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabs,
          children: [
            _buildLibraryTab(context, db),
            _buildViewerTab(context),
            _buildToolsTab(context),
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
                      onPressed: _deleteSelectedPdfs,
                    ),
                  ],
                ),
              ),
            )
          : null,
      ),
    );
  }

  Widget _buildLibraryTab(BuildContext context, AppDatabase db) {
    final theme = Theme.of(context);
    final status = _storageStatus;

    return ResponsivePageContainer(
      child: Column(
        children: [
          if (_scanning) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 8),
          if (status != null && !status.hasBroadOrSafAccess)
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.isPlayFlavor
                          ? 'Pick a Folder for PDF Library'
                          : 'Scan All Device PDFs',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      status.isPlayFlavor
                          ? 'Play-compliant mode indexes MediaStore PDFs plus any SAF folder you grant.'
                          : 'Grant storage permission to discover PDFs across Downloads & Documents offline.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        FilledButton.tonal(
                          onPressed: _requestStorageAccessFlow,
                          child: Text(
                            status.isPlayFlavor
                                ? 'Grant Folder (SAF)'
                                : 'Grant Storage Access',
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _pickAndOpenPdf,
                          child: const Text('Open File'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _libSearchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search PDF library...',
                    isDense: true,
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<_LibrarySort>(
                tooltip: 'Sort PDFs',
                icon: const Icon(Icons.sort_rounded),
                initialValue: _sort,
                onSelected: (s) => setState(() => _sort = s),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: _LibrarySort.dateDesc,
                    child: Text('Newest Modified'),
                  ),
                  PopupMenuItem(
                    value: _LibrarySort.nameAsc,
                    child: Text('Name (A–Z)'),
                  ),
                  PopupMenuItem(
                    value: _LibrarySort.sizeDesc,
                    child: Text('Largest Size'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in _LibraryFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        switch (f) {
                          _LibraryFilter.all => 'All',
                          _LibraryFilter.recent => 'Recent',
                          _LibraryFilter.starred => 'Starred',
                          _LibraryFilter.folders => _selectedFolder ?? 'Folders',
                        },
                      ),
                      selected: _filter == f,
                      onSelected: (_) {
                        setState(() {
                          _filter = f;
                          if (f != _LibraryFilter.folders) {
                            _selectedFolder = null;
                          }
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<PdfLibraryItem>>(
              stream: db.watchPdfLibraryItems(),
              builder: (context, snap) {
                var items = snap.data ?? const <PdfLibraryItem>[];
                final q = _libSearchCtrl.text.trim().toLowerCase();

                if (_filter == _LibraryFilter.folders &&
                    _selectedFolder == null) {
                  final byFolder = <String, int>{};
                  for (final it in items) {
                    byFolder[it.folder] = (byFolder[it.folder] ?? 0) + 1;
                  }
                  if (byFolder.isEmpty) {
                    return NexoraEmptyState(
                      icon: Icons.folder_copy_outlined,
                      title: 'No PDF folders indexed yet',
                      message:
                          'Grant storage access or open a PDF file to populate your offline library.',
                      actionLabel: 'Open PDF File',
                      onAction: _pickAndOpenPdf,
                    );
                  }
                  final folders = byFolder.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value));
                  return ListView.separated(
                    itemCount: folders.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, idx) {
                      final e = folders[idx];
                      return ListTile(
                        leading: const Icon(Icons.folder_outlined),
                        title: Text(e.key),
                        subtitle: Text('${e.value} PDF file(s)'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => setState(() => _selectedFolder = e.key),
                      );
                    },
                  );
                }

                items = items.where((it) {
                  if (_filter == _LibraryFilter.starred && !it.isStarred) {
                    return false;
                  }
                  if (_filter == _LibraryFilter.recent &&
                      it.lastOpenedAt == null) {
                    return false;
                  }
                  if (_filter == _LibraryFilter.folders &&
                      _selectedFolder != null &&
                      it.folder != _selectedFolder) {
                    return false;
                  }
                  if (q.isNotEmpty) {
                    return it.name.toLowerCase().contains(q) ||
                        it.folder.toLowerCase().contains(q);
                  }
                  return true;
                }).toList();

                items.sort((a, b) {
                  if (_filter == _LibraryFilter.recent) {
                    return (b.lastOpenedAt ?? b.modifiedAt)
                        .compareTo(a.lastOpenedAt ?? a.modifiedAt);
                  }
                  return switch (_sort) {
                    _LibrarySort.dateDesc =>
                      b.modifiedAt.compareTo(a.modifiedAt),
                    _LibrarySort.nameAsc =>
                      a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                    _LibrarySort.sizeDesc => b.sizeBytes.compareTo(a.sizeBytes),
                  };
                });

                if (items.isEmpty) {
                  return NexoraEmptyState(
                    icon: Icons.picture_as_pdf_outlined,
                    title: 'No PDFs in this view',
                    message:
                        'Scan device storage, pick a SAF folder, or open a PDF file to get started.',
                    actionLabel: 'Open PDF File',
                    onAction: _pickAndOpenPdf,
                  );
                }

                if (_gridMode) {
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth > 680
                          ? 4
                          : constraints.maxWidth > 420
                              ? 3
                              : 2;
                      return GridView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.72,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, idx) =>
                            _buildPdfGridCard(items[idx], db),
                      );
                    },
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, idx) => _buildPdfListRow(items[idx], db),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPdfGridCard(PdfLibraryItem item, AppDatabase db) {
    _scheduleLazyThumb(item);
    final selected = _multiSelectPaths.contains(item.path);
    final hasThumb =
        item.thumbnailPath != null && File(item.thumbnailPath!).existsSync();
    return Card(
      clipBehavior: Clip.antiAlias,
      color: selected
          ? Theme.of(context).colorScheme.primaryContainer
          : null,
      child: InkWell(
        onLongPress: () {
          setState(() => _multiSelectPaths.add(item.path));
        },
        onTap: () {
          if (_multiSelectPaths.isNotEmpty) {
            setState(() {
              if (selected) {
                _multiSelectPaths.remove(item.path);
              } else {
                _multiSelectPaths.add(item.path);
              }
            });
            return;
          }
          _openPdfPath(item.path, resumePage: item.lastPage);
          _tabs.animateTo(1);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: hasThumb
                    ? Image.file(
                        File(item.thumbnailPath!),
                        fit: BoxFit.cover,
                      )
                    : const Center(
                        child: Icon(Icons.picture_as_pdf_outlined, size: 42),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        Text(
                          '${(item.sizeBytes / 1024).toStringAsFixed(0)} KB'
                          '${item.pageCount != null ? ' • ${item.pageCount}p' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      item.isStarred
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 18,
                      color: item.isStarred
                          ? Theme.of(context).colorScheme.tertiary
                          : null,
                    ),
                    onPressed: () => db.setPdfStarred(item.path, !item.isStarred),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfListRow(PdfLibraryItem item, AppDatabase db) {
    _scheduleLazyThumb(item);
    final selected = _multiSelectPaths.contains(item.path);
    final hasThumb =
        item.thumbnailPath != null && File(item.thumbnailPath!).existsSync();
    return ListTile(
      selected: selected,
      leading: SizedBox(
        width: 40,
        height: 52,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: hasThumb
              ? Image.file(File(item.thumbnailPath!), fit: BoxFit.cover)
              : const ColoredBox(
                  color: Colors.black12,
                  child: Icon(Icons.picture_as_pdf_outlined),
                ),
        ),
      ),
      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${item.folder} • ${(item.sizeBytes / 1024).toStringAsFixed(1)} KB'
        '${item.pageCount != null ? ' • ${item.pageCount} pages' : ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        tooltip: item.isStarred ? 'Unstar' : 'Star',
        icon: Icon(
          item.isStarred ? Icons.star_rounded : Icons.star_border_rounded,
          color: item.isStarred ? Theme.of(context).colorScheme.tertiary : null,
        ),
        onPressed: () => db.setPdfStarred(item.path, !item.isStarred),
      ),
      onLongPress: () => setState(() => _multiSelectPaths.add(item.path)),
      onTap: () {
        if (_multiSelectPaths.isNotEmpty) {
          setState(() {
            if (selected) {
              _multiSelectPaths.remove(item.path);
            } else {
              _multiSelectPaths.add(item.path);
            }
          });
          return;
        }
        AppRecentsService.maybeOf(context)?.updateTaskContext(
          'pdf_tools',
          subtitle: '${item.name} • Page ${item.lastPage + 1}',
          extraState: {'lastPath': item.path, 'lastPage': item.lastPage},
        );
        _openPdfPath(item.path, resumePage: item.lastPage);
        _tabs.animateTo(1);
      },
    );
  }

  Widget _buildViewerTab(BuildContext context) {
    if (_filePath == null) {
      return ResponsivePageContainer(
        child: Center(
          child: NexoraEmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Select a PDF from Library',
            message:
                'Pick any document in Library or open a local file for continuous pinch-zoom reading.',
            actionLabel: 'Go to Library',
            onAction: () => _tabs.animateTo(0),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    return ResponsivePageContainer(
      child: Column(
        children: [
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _docSearchCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Find text (Android 15+ exact)...',
                    isDense: true,
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onSubmitted: (_) => _searchInPdf(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: _searchInPdf,
                child: const Text('Find'),
              ),
            ],
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: 6),
            Text(_statusMessage!, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 6),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final viewportWidth = constraints.maxWidth.round();
                _estimatedPageHeight =
                    (constraints.maxWidth * 1.36).clamp(320.0, 900.0);

                return Stack(
                  children: [
                    GestureDetector(
                      onDoubleTap: () {
                        setState(() {
                          _zoomCtrl.value = _isZoomed
                              ? Matrix4.identity()
                              : (Matrix4.identity()..scaleByDouble(2.0, 2.0, 1.0, 1.0));
                        });
                      },
                      child: InteractiveViewer(
                        transformationController: _zoomCtrl,
                        panEnabled: _isZoomed,
                        minScale: 0.85,
                        maxScale: 4.5,
                        child: _pageCount <= 0
                            ? const Center(
                                child: Text('No pages found in PDF.'),
                              )
                            : !_pdf.isAndroid
                                ? const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text(
                                        'Native continuous Android PdfRenderer activates on Android devices.',
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    controller: _viewerScrollCtrl,
                                    scrollCacheExtent: ScrollCacheExtent.pixels(
                                      _estimatedPageHeight * 1.5,
                                    ),
                                    itemCount: _pageCount,
                                    itemBuilder: (context, index) {
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: SizedBox(
                                          height: _estimatedPageHeight,
                                          child: Card(
                                            clipBehavior: Clip.antiAlias,
                                            child: FutureBuilder<Uint8List?>(
                                              future: _loadPageBitmap(
                                                index,
                                                viewportWidth,
                                              ),
                                              builder: (context, snap) {
                                                if (!snap.hasData) {
                                                  return Center(
                                                    child: Text(
                                                      'Rendering page ${index + 1}...',
                                                      style: theme
                                                          .textTheme.bodySmall,
                                                    ),
                                                  );
                                                }
                                                final imgWidget = Image.memory(
                                                  snap.data!,
                                                  fit: BoxFit.contain,
                                                );
                                                return _nightMode
                                                    ? ColorFiltered(
                                                        colorFilter:
                                                            const ColorFilter
                                                                .matrix(
                                                          _invertMatrix,
                                                        ),
                                                        child: imgWidget,
                                                      )
                                                    : imgWidget;
                                              },
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                      ),
                    ),
                    // Page pill "3 / 42" (tap to jump to page)
                    if (_pageCount > 0)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: ActionChip(
                          label: Text('${_visiblePageIndex + 1} / $_pageCount'),
                          avatar: const Icon(Icons.my_location_rounded, size: 16),
                          onPressed: _showJumpToPageDialog,
                        ),
                      ),
                    // Draggable fast-scroll thumb bar on right edge
                    if (_pageCount > 1)
                      Positioned(
                        top: 12,
                        bottom: 12,
                        right: 4,
                        child: _FastScrollThumb(
                          totalPages: _pageCount,
                          currentPage: _visiblePageIndex,
                          trackHeight:
                              (constraints.maxHeight - 24).clamp(80.0, 900.0),
                          onSeekPage: _jumpToPage,
                        ),
                      ),
                    if (_busy)
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(minHeight: 2),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolsTab(BuildContext context) {
    final current =
        _pages.isNotEmpty ? _pages[_visiblePageIndex.clamp(0, _pages.length - 1)] : null;
    return ResponsivePageContainer(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: NexoraTokens.spaceMd),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                icon: const Icon(Icons.image_outlined),
                label: const Text('Images → PDF'),
                onPressed: _imagesToPdf,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.merge_type_rounded),
                label: const Text('Merge PDFs'),
                onPressed: () => _mergePdfs(
                  _filePath != null ? [_filePath!] : <String>[],
                ),
              ),
              if (_filePath != null)
                OutlinedButton.icon(
                  icon: const Icon(Icons.call_split_rounded),
                  label: const Text('Split Pages'),
                  onPressed: _splitCurrentPdf,
                ),
            ],
          ),
          const SizedBox(height: NexoraTokens.spaceMd),
          if (_filePath == null)
            NexoraEmptyState(
              icon: Icons.build_outlined,
              title: 'No Active PDF Selected',
              message:
                  'Open a PDF from Library or use Images → PDF / Merge PDFs above.',
              actionLabel: 'Pick PDF',
              onAction: _pickAndOpenPdf,
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active Document: ${p.basename(_filePath!)}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (current != null)
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Page ${_visiblePageIndex + 1}/$_pageCount',
                          ),
                          IconButton(
                            tooltip: 'Rotate 90°',
                            icon: const Icon(Icons.rotate_right_rounded),
                            onPressed: () {
                              setState(() {
                                final updated = [..._pages];
                                final idx =
                                    _visiblePageIndex.clamp(0, _pages.length - 1);
                                updated[idx] = current.copyWith(
                                  rotationDegrees:
                                      (current.rotationDegrees + 90) % 360,
                                );
                                _pages = updated;
                                _pageCache.invalidateForPath(_filePath!);
                              });
                            },
                          ),
                          FilterChip(
                            label: const Text('Include'),
                            selected: current.selected,
                            onSelected: (v) {
                              setState(() {
                                final updated = [..._pages];
                                final idx =
                                    _visiblePageIndex.clamp(0, _pages.length - 1);
                                updated[idx] = current.copyWith(selected: v);
                                _pages = updated;
                              });
                            },
                          ),
                          IconButton(
                            tooltip: 'Move page earlier',
                            icon: const Icon(Icons.arrow_upward_rounded),
                            onPressed: _visiblePageIndex > 0
                                ? () {
                                    setState(() {
                                      final updated = [..._pages];
                                      final item =
                                          updated.removeAt(_visiblePageIndex);
                                      updated.insert(
                                          _visiblePageIndex - 1, item);
                                      _pages = updated;
                                      _visiblePageIndex--;
                                      _pageCache.invalidateForPath(_filePath!);
                                    });
                                  }
                                : null,
                          ),
                        ],
                      ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonal(
                          onPressed: () =>
                              _exportSelection(selectedOnly: true),
                          child: const Text('Extract Selected'),
                        ),
                        OutlinedButton(
                          onPressed: () =>
                              _exportSelection(selectedOnly: false),
                          child: const Text('Save Order & Rotations'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: NexoraTokens.spaceMd),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Compress PDF (Quality: $_compressQuality%)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Re-encodes pages using JPEG-backed raster streams via Android PdfDocument.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Slider(
                      value: _compressQuality.toDouble(),
                      min: 35,
                      max: 90,
                      divisions: 11,
                      label: '$_compressQuality%',
                      onChanged: (v) =>
                          setState(() => _compressQuality = v.round()),
                    ),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.compress_rounded),
                      label: const Text('Compress & Save PDF'),
                      onPressed: _compressCurrentPdf,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FastScrollThumb extends StatelessWidget {
  const _FastScrollThumb({
    required this.totalPages,
    required this.currentPage,
    required this.trackHeight,
    required this.onSeekPage,
  });

  final int totalPages;
  final int currentPage;
  final double trackHeight;
  final ValueChanged<int> onSeekPage;

  @override
  Widget build(BuildContext context) {
    final ratio = totalPages > 1 ? currentPage / (totalPages - 1) : 0.0;
    const thumbSize = 36.0;
    final maxOffset = (trackHeight - thumbSize).clamp(1.0, trackHeight);

    return GestureDetector(
      onVerticalDragUpdate: (details) {
        final localY = details.localPosition.dy.clamp(0.0, trackHeight);
        final nextPage =
            ((localY / trackHeight) * (totalPages - 1)).round();
        onSeekPage(nextPage);
      },
      child: SizedBox(
        width: 28,
        height: trackHeight,
        child: Stack(
          children: [
            Positioned(
              top: ratio * maxOffset,
              right: 0,
              child: Container(
                width: 22,
                height: thumbSize,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: const [
                    BoxShadow(blurRadius: 4, color: Colors.black26),
                  ],
                ),
                child: Icon(
                  Icons.unfold_more_rounded,
                  size: 16,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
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
