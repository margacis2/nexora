import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/storage/storage_permission_service.dart';
import 'image_editor_processor.dart';

enum _EditorTab {
  crop('Crop & Turn', Icons.crop_rounded),
  adjust('Adjust', Icons.tune_rounded),
  filters('Filters', Icons.auto_awesome_rounded),
  draw('Draw & Blur', Icons.brush_rounded),
  annotate('Text & Shapes', Icons.title_rounded),
  meta('Resize & EXIF', Icons.info_outline_rounded),
  export('Export & Batch', Icons.save_alt_rounded);

  const _EditorTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

enum _CanvasGestureMode {
  none,
  draw,
  blurErase,
  shape,
  eyedropper,
  placeText,
}

/// NEXORA Image Editor with in-app MediaStore gallery, camera capture,
/// background isolate proxy rendering, split before/after compare, and batch tools.
class ImageEditorScreen extends ConsumerStatefulWidget {
  const ImageEditorScreen({
    super.key,
    this.initialImageBytes,
    this.initialImageName = 'Sample Photo',
  });

  final Uint8List? initialImageBytes;
  final String initialImageName;

  @override
  ConsumerState<ImageEditorScreen> createState() => _ImageEditorScreenState();
}

class _ImageEditorScreenState extends ConsumerState<ImageEditorScreen> {
  static const _recentKey = 'image_editor_recent_uris';
  static const _paletteColors = <int>[
    0xFFFF3B30,
    0xFFFF9500,
    0xFFFFCC00,
    0xFF34C759,
    0xFF0A84FF,
    0xFFAF52DE,
    0xFFFFFFFF,
    0xFF111111,
  ];

  late final StoragePermissionService _storage;
  late final AppDatabase _db;

  // In-app MediaStore gallery state
  final TextEditingController _searchCtrl = TextEditingController();
  final Map<String, Uint8List> _thumbCache = <String, Uint8List>{};
  final Set<String> _thumbLoading = <String>{};
  List<GalleryAlbum> _albums = const [];
  List<GalleryImageItem> _galleryImages = const [];
  List<GalleryImageItem> _recentImages = const [];
  String? _selectedAlbumId;
  bool _loadingGallery = false;
  bool _permissionGranted = true;
  bool _batchSelectMode = false;
  final Set<String> _batchSelectedUris = <String>{};

  // Loaded image state
  String _fileName = 'Untitled';
  String? _activeUriOrPath;
  Uint8List? _sourceBytes;
  Uint8List? _previewBaseBytes;
  ui.Image? _originalUiImage;
  ui.Image? _renderedUiImage;
  ImageExifSummary? _exifSummary;

  // Undo / Redo history stack
  final List<ImageEditParams> _history = <ImageEditParams>[
    const ImageEditParams(),
  ];
  int _historyIndex = 0;
  ImageEditParams _params = const ImageEditParams();

  // Render coordination & debouncing
  Timer? _debounceTimer;
  int _renderToken = 0;
  bool _rendering = false;

  // Tool & interaction state (gesture state isolated in ValueNotifiers)
  _EditorTab _tab = _EditorTab.crop;
  _CanvasGestureMode _gestureMode = _CanvasGestureMode.none;
  int _activeColorArgb = 0xFFFF3B30;
  bool _drawBlurMode = false;
  double _brushWidthFraction = 0.032;
  ImageShapeKind _activeShapeKind = ImageShapeKind.arrow;
  String _pendingText = 'NEXORA';
  bool _pendingTextLarge = true;
  int? _pickedColorArgb;

  final ValueNotifier<List<ImageStrokePoint>> _activeStrokePoints =
      ValueNotifier<List<ImageStrokePoint>>(const []);
  final ValueNotifier<({Offset start, Offset end})?> _activeShapeDrag =
      ValueNotifier<({Offset start, Offset end})?>(null);
  final ValueNotifier<bool> _holdCompareOriginal = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _splitCompareEnabled = ValueNotifier<bool>(false);
  final ValueNotifier<double> _splitPosition = ValueNotifier<double>(0.5);

  // Export & Batch options
  ImageExportFormat _exportFormat = ImageExportFormat.jpeg;
  int _exportQuality = 88;
  bool _useTargetSize = false;
  final TextEditingController _targetKbCtrl = TextEditingController(text: '350');
  bool _batchRunning = false;
  double _batchProgress = 0;

  @override
  void initState() {
    super.initState();
    _storage = ref.read(storagePermissionServiceProvider);
    _db = ref.read(appDatabaseProvider);
    scheduleMicrotask(_initializeGallery);
    if (widget.initialImageBytes != null &&
        widget.initialImageBytes!.isNotEmpty) {
      scheduleMicrotask(
        () => _loadImageBytes(
          bytes: widget.initialImageBytes!,
          name: widget.initialImageName,
        ),
      );
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchCtrl.dispose();
    _targetKbCtrl.dispose();
    _activeStrokePoints.dispose();
    _activeShapeDrag.dispose();
    _holdCompareOriginal.dispose();
    _splitCompareEnabled.dispose();
    _splitPosition.dispose();
    _originalUiImage?.dispose();
    _renderedUiImage?.dispose();
    super.dispose();
  }

  Future<void> _initializeGallery() async {
    await _loadRecentItems();
    await _refreshGallery();
  }

  Future<void> _loadRecentItems() async {
    try {
      final raw = await _db.getSetting(_recentKey);
      if (raw == null || raw.isEmpty || !mounted) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final list = <GalleryImageItem>[];
      for (final entry in decoded) {
        if (entry is Map) {
          list.add(GalleryImageItem.fromMap(entry));
        }
      }
      if (mounted) setState(() => _recentImages = list);
    } catch (_) {}
  }

  Future<void> _recordRecentItem(GalleryImageItem item) async {
    try {
      final updated = <GalleryImageItem>[
        item,
        ..._recentImages.where((e) => e.contentUri != item.contentUri),
      ].take(8).toList(growable: false);
      if (mounted) setState(() => _recentImages = updated);
      final encoded = updated
          .map(
            (e) => {
              'contentUri': e.contentUri,
              'path': e.path,
              'name': e.name,
              'albumId': e.albumId,
              'albumName': e.albumName,
              'sizeBytes': e.sizeBytes,
              'modifiedMs': e.modifiedAt.millisecondsSinceEpoch,
              'width': e.width,
              'height': e.height,
            },
          )
          .toList(growable: false);
      await _db.setSetting(_recentKey, jsonEncode(encoded));
    } catch (_) {}
  }

  Future<void> _refreshGallery() async {
    if (!mounted) return;
    setState(() => _loadingGallery = true);
    try {
      if (_storage.isAndroid) {
        final perm = await _storage.requestMediaPermissions(images: true);
        final allowed = perm.values.any((v) => v);
        _permissionGranted = allowed;
      }
      final queryText = _searchCtrl.text.trim();
      final res = await _storage.queryMediaStoreImages(
        bucketId: _selectedAlbumId,
        query: queryText.isEmpty ? null : queryText,
      );
      if (!mounted) return;
      setState(() {
        _albums = res.albums;
        _galleryImages = res.images;
        _loadingGallery = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingGallery = false);
    }
  }

  Future<void> _ensureThumbnail(String uriOrPath) async {
    if (_thumbCache.containsKey(uriOrPath) ||
        _thumbLoading.contains(uriOrPath)) {
      return;
    }
    _thumbLoading.add(uriOrPath);
    try {
      final bytes = await _storage.loadMediaThumbnail(uriOrPath, maxSize: 240);
      if (bytes != null && bytes.isNotEmpty && mounted) {
        if (_thumbCache.length >= 120) {
          _thumbCache.remove(_thumbCache.keys.first);
        }
        setState(() => _thumbCache[uriOrPath] = bytes);
      }
    } finally {
      _thumbLoading.remove(uriOrPath);
    }
  }

  Future<void> _captureFromCamera() async {
    final capturedPath = await _storage.captureCameraImage();
    if (capturedPath == null || !mounted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Camera capture was cancelled or unavailable.'),
          ),
        );
      }
      return;
    }
    final file = File(capturedPath);
    final size = await file.length();
    final item = GalleryImageItem(
      contentUri: capturedPath,
      path: capturedPath,
      name: p.basename(capturedPath),
      albumId: 'camera',
      albumName: 'Camera',
      sizeBytes: size,
      modifiedAt: DateTime.now(),
      width: 0,
      height: 0,
    );
    await _openGalleryItem(item);
  }

  Future<void> _openGalleryItem(GalleryImageItem item) async {
    setState(() => _rendering = true);
    try {
      Uint8List? bytes;
      if (item.contentUri.startsWith('content://')) {
        bytes = await _storage.readUriBytes(item.contentUri);
      } else if (item.path.isNotEmpty && await File(item.path).exists()) {
        bytes = await File(item.path).readAsBytes();
      } else {
        bytes = await _storage.readUriBytes(item.contentUri);
      }
      if (bytes == null || bytes.isEmpty) {
        if (mounted) {
          setState(() => _rendering = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not read selected image.')),
          );
        }
        return;
      }
      await _loadImageBytes(
        bytes: bytes,
        name: item.name,
        uriOrPath: item.contentUri.isNotEmpty ? item.contentUri : item.path,
      );
      await _recordRecentItem(item);
    } catch (e) {
      if (mounted) {
        setState(() => _rendering = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open image: $e')),
        );
      }
    }
  }

  Future<void> _loadImageBytes({
    required Uint8List bytes,
    required String name,
    String? uriOrPath,
  }) async {
    final res = await ImageEditorProcessor.preparePreviewInIsolate(
      bytes,
      maxPreviewDim: 840,
    );
    final origUi = await _decodeUiImage(res.preview);
    final initRenderUi = await _decodeUiImage(res.preview);
    if (!mounted) {
      origUi.dispose();
      initRenderUi.dispose();
      return;
    }
    final oldOrig = _originalUiImage;
    final oldRend = _renderedUiImage;
    setState(() {
      _fileName = name;
      _activeUriOrPath = uriOrPath;
      _sourceBytes = bytes;
      _previewBaseBytes = res.preview;
      _originalUiImage = origUi;
      _renderedUiImage = initRenderUi;
      _exifSummary = res.exif;
      _params = const ImageEditParams();
      _history
        ..clear()
        ..add(_params);
      _historyIndex = 0;
      _gestureMode = _CanvasGestureMode.none;
      _rendering = false;
    });
    _scheduleDisposeUiImage(oldOrig);
    _scheduleDisposeUiImage(oldRend);
  }

  Future<ui.Image> _decodeUiImage(Uint8List pngBytes) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromList(pngBytes, completer.complete);
    return completer.future;
  }

  void _scheduleDisposeUiImage(ui.Image? image) {
    if (image == null) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      image.dispose();
    });
  }

  void _commitParams(ImageEditParams next, {bool debounce = false}) {
    setState(() {
      _params = next;
      if (_historyIndex < _history.length - 1) {
        _history.removeRange(_historyIndex + 1, _history.length);
      }
      _history.add(next);
      if (_history.length > 40) {
        _history.removeAt(0);
      }
      _historyIndex = _history.length - 1;
    });
    _triggerPreviewRender(debounce: debounce);
  }

  void _updateSliderLive(ImageEditParams next) {
    setState(() => _params = next);
    _triggerPreviewRender(debounce: true);
  }

  void _commitSliderFinal() {
    if (_historyIndex < _history.length - 1) {
      _history.removeRange(_historyIndex + 1, _history.length);
    }
    _history.add(_params);
    if (_history.length > 40) _history.removeAt(0);
    setState(() => _historyIndex = _history.length - 1);
  }

  void _undo() {
    if (_historyIndex <= 0) return;
    setState(() {
      _historyIndex--;
      _params = _history[_historyIndex];
    });
    _triggerPreviewRender();
  }

  void _redo() {
    if (_historyIndex >= _history.length - 1) return;
    setState(() {
      _historyIndex++;
      _params = _history[_historyIndex];
    });
    _triggerPreviewRender();
  }

  void _triggerPreviewRender({bool debounce = false}) {
    final previewBase = _previewBaseBytes;
    if (previewBase == null) return;
    _debounceTimer?.cancel();
    final token = ++_renderToken;
    if (debounce) {
      _debounceTimer = Timer(
        const Duration(milliseconds: 110),
        () => _runPreviewIsolate(previewBase, _params, token),
      );
    } else {
      _runPreviewIsolate(previewBase, _params, token);
    }
  }

  Future<void> _runPreviewIsolate(
    Uint8List previewBase,
    ImageEditParams snapshot,
    int token,
  ) async {
    if (mounted) setState(() => _rendering = true);
    try {
      final png = await ImageEditorProcessor.applyEditsInIsolate(
        sourceBytes: previewBase,
        params: snapshot,
        format: ImageExportFormat.png,
      );
      if (token != _renderToken || !mounted) return;
      final decoded = await _decodeUiImage(png);
      if (token != _renderToken || !mounted) {
        decoded.dispose();
        return;
      }
      final old = _renderedUiImage;
      setState(() {
        _renderedUiImage = decoded;
        _rendering = false;
      });
      _scheduleDisposeUiImage(old);
    } catch (_) {
      if (token == _renderToken && mounted) {
        setState(() => _rendering = false);
      }
    }
  }

  Future<Uint8List?> _renderFullResolution() async {
    final src = _sourceBytes;
    if (src == null) return null;
    final params = _params;
    final format = _exportFormat;
    final quality = _exportQuality;
    final useTarget = _useTargetSize;
    final targetKb = int.tryParse(_targetKbCtrl.text.trim()) ?? 350;

    if (useTarget) {
      return ImageEditorProcessor.exportToTargetSizeInIsolate(
        sourceBytes: src,
        params: params,
        format: format,
        targetBytes: targetKb * 1024,
      );
    }
    return ImageEditorProcessor.applyEditsInIsolate(
      sourceBytes: src,
      params: params,
      format: format,
      jpegQuality: quality,
    );
  }

  Future<void> _saveToGallery() async {
    setState(() => _rendering = true);
    try {
      final bytes = await _renderFullResolution();
      if (bytes == null || !mounted) return;

      final dir = await getTemporaryDirectory();
      final base = p.basenameWithoutExtension(_fileName);
      final outName =
          '${base}_nexora_${DateTime.now().millisecondsSinceEpoch}.${_exportFormat.extension}';
      final tempFile = File(p.join(dir.path, outName));
      await tempFile.writeAsBytes(bytes, flush: true);

      String? savedLocation;
      if (_storage.isAndroid) {
        savedLocation = await _storage.saveImageToGalleryMediaStore(
          sourcePath: tempFile.path,
          displayName: outName,
          mimeType: _exportFormat.mimeType,
        );
      }
      if (savedLocation == null) {
        final docs = await getApplicationDocumentsDirectory();
        final outDir = Directory(p.join(docs.path, 'edited_images'));
        if (!await outDir.exists()) await outDir.create(recursive: true);
        final localCopy = File(p.join(outDir.path, outName));
        await localCopy.writeAsBytes(bytes, flush: true);
        savedLocation = localCopy.path;
      }

      if (mounted) {
        setState(() => _rendering = false);
        final kb = (bytes.length / 1024).toStringAsFixed(1);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved $outName ($kb KB) to Gallery')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _rendering = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    }
  }

  Future<void> _shareEditedImage() async {
    setState(() => _rendering = true);
    try {
      final bytes = await _renderFullResolution();
      if (bytes == null || !mounted) return;
      final dir = await getTemporaryDirectory();
      final outName =
          'nexora_share_${DateTime.now().millisecondsSinceEpoch}.${_exportFormat.extension}';
      final file = File(p.join(dir.path, outName));
      await file.writeAsBytes(bytes, flush: true);
      if (mounted) setState(() => _rendering = false);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: _exportFormat.mimeType)],
          text: 'Edited with NEXORA',
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _rendering = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Share failed: $e')),
        );
      }
    }
  }

  Future<void> _runBatchExport(List<GalleryImageItem> targets) async {
    if (targets.isEmpty) return;
    setState(() {
      _batchRunning = true;
      _batchProgress = 0;
    });
    var done = 0;
    var succeeded = 0;
    final params = _params;
    final format = _exportFormat;
    final quality = _exportQuality;
    final tempDir = await getTemporaryDirectory();

    for (final item in targets) {
      try {
        Uint8List? raw;
        if (item.contentUri.startsWith('content://')) {
          raw = await _storage.readUriBytes(item.contentUri);
        } else if (item.path.isNotEmpty && await File(item.path).exists()) {
          raw = await File(item.path).readAsBytes();
        }
        if (raw != null && raw.isNotEmpty) {
          final processed = await ImageEditorProcessor.applyEditsInIsolate(
            sourceBytes: raw,
            params: params,
            format: format,
            jpegQuality: quality,
          );
          final outName =
              '${p.basenameWithoutExtension(item.name)}_batch_${DateTime.now().millisecondsSinceEpoch}.${format.extension}';
          final outFile = File(p.join(tempDir.path, outName));
          await outFile.writeAsBytes(processed, flush: true);
          if (_storage.isAndroid) {
            await _storage.saveImageToGalleryMediaStore(
              sourcePath: outFile.path,
              displayName: outName,
              mimeType: format.mimeType,
            );
          }
          succeeded++;
        }
      } catch (_) {}
      done++;
      if (mounted) {
        setState(() => _batchProgress = done / targets.length);
      }
    }

    if (mounted) {
      setState(() {
        _batchRunning = false;
        _batchSelectedUris.clear();
        _batchSelectMode = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Batch complete: $succeeded / ${targets.length} saved.'),
        ),
      );
    }
  }

  Future<void> _showTextPromptAndArmPlacement() async {
    final ctrl = TextEditingController(text: _pendingText);
    var large = _pendingTextLarge;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add Text Overlay'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Text',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                value: large,
                title: const Text('Large font'),
                contentPadding: EdgeInsets.zero,
                onChanged: (v) => setDlg(() => large = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Place on Image'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && ctrl.text.trim().isNotEmpty && mounted) {
      setState(() {
        _pendingText = ctrl.text.trim();
        _pendingTextLarge = large;
        _gestureMode = _CanvasGestureMode.placeText;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tap anywhere on the image to place text.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
    ctrl.dispose();
  }

  Future<void> _handleCanvasTap(Offset localPos, Size renderSize) async {
    if (renderSize.width <= 0 || renderSize.height <= 0) return;
    final nx = (localPos.dx / renderSize.width).clamp(0.0, 1.0);
    final ny = (localPos.dy / renderSize.height).clamp(0.0, 1.0);

    if (_gestureMode == _CanvasGestureMode.eyedropper &&
        _previewBaseBytes != null) {
      final sampled = await ImageEditorProcessor.samplePixelInIsolate(
        _previewBaseBytes!,
        nx,
        ny,
      );
      if (sampled != null && mounted) {
        setState(() {
          _pickedColorArgb = sampled;
          _activeColorArgb = sampled;
          _gestureMode = _CanvasGestureMode.none;
        });
      }
      return;
    }

    if (_gestureMode == _CanvasGestureMode.placeText) {
      final overlay = ImageTextOverlay(
        text: _pendingText,
        x: nx,
        y: ny,
        argbColor: _activeColorArgb,
        large: _pendingTextLarge,
      );
      _commitParams(_params.copyWith(texts: [..._params.texts, overlay]));
      setState(() => _gestureMode = _CanvasGestureMode.none);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasInternalBack = _batchSelectMode || _sourceBytes != null;
    final view = _sourceBytes == null
        ? _buildGalleryHub(context, cs)
        : _buildStudioEditor(context, cs);
    return PopScope(
      canPop: !hasInternalBack,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_batchSelectMode) {
          setState(() {
            _batchSelectMode = false;
            _batchSelectedUris.clear();
          });
          return;
        }
        if (_sourceBytes != null) {
          final oldO = _originalUiImage;
          final oldR = _renderedUiImage;
          setState(() {
            _sourceBytes = null;
            _previewBaseBytes = null;
            _originalUiImage = null;
            _renderedUiImage = null;
            _gestureMode = _CanvasGestureMode.none;
          });
          _scheduleDisposeUiImage(oldO);
          _scheduleDisposeUiImage(oldR);
        }
      },
      child: view,
    );
  }

  Widget _buildGalleryHub(BuildContext context, ColorScheme cs) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image Studio'),
        actions: [
          IconButton(
            tooltip: _batchSelectMode ? 'Cancel batch select' : 'Batch select',
            onPressed: () {
              setState(() {
                _batchSelectMode = !_batchSelectMode;
                if (!_batchSelectMode) _batchSelectedUris.clear();
              });
            },
            icon: Icon(
              _batchSelectMode
                  ? Icons.checklist_rtl_rounded
                  : Icons.library_add_check_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Camera',
            onPressed: _captureFromCamera,
            icon: const Icon(Icons.camera_alt_outlined),
          ),
          IconButton(
            tooltip: 'Refresh gallery',
            onPressed: _refreshGallery,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search photos or album…',
                      prefixIcon: const Icon(Icons.search_rounded),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                _refreshGallery();
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                    ),
                    onSubmitted: (_) => _refreshGallery(),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: _captureFromCamera,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Camera'),
                ),
              ],
            ),
          ),
          if (!_permissionGranted && _storage.isAndroid)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: MaterialBanner(
                backgroundColor: cs.secondaryContainer,
                content: const Text(
                  'Allow Photos access to browse device albums right inside NEXORA.',
                ),
                actions: [
                  FilledButton(
                    onPressed: _refreshGallery,
                    child: const Text('Allow Photos'),
                  ),
                ],
              ),
            ),
          if (_albums.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: _albums.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ChoiceChip(
                      label: const Text('All'),
                      selected: _selectedAlbumId == null,
                      onSelected: (_) {
                        setState(() => _selectedAlbumId = null);
                        _refreshGallery();
                      },
                    );
                  }
                  final album = _albums[index - 1];
                  return ChoiceChip(
                    label: Text('${album.name} (${album.count})'),
                    selected: _selectedAlbumId == album.id,
                    onSelected: (_) {
                      setState(() => _selectedAlbumId = album.id);
                      _refreshGallery();
                    },
                  );
                },
              ),
            ),
          if (_recentImages.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  Text(
                    'Recent',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: _recentImages.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final r = _recentImages[index];
                  return ActionChip(
                    avatar: const Icon(Icons.history_rounded, size: 16),
                    label: Text(
                      r.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () => _openGalleryItem(r),
                  );
                },
              ),
            ),
          ],
          Expanded(
            child: _loadingGallery
                ? const Center(child: CircularProgressIndicator())
                : _galleryImages.isEmpty
                    ? _buildEmptyGalleryState(context, cs)
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final cols = constraints.maxWidth >= 720
                              ? 5
                              : constraints.maxWidth >= 460
                                  ? 4
                                  : 3;
                          return GridView.builder(
                            padding: const EdgeInsets.all(12),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                            itemCount: _galleryImages.length,
                            itemBuilder: (context, index) {
                              final item = _galleryImages[index];
                              final key = item.contentUri.isNotEmpty
                                  ? item.contentUri
                                  : item.path;
                              _ensureThumbnail(key);
                              final thumb = _thumbCache[key];
                              final selected = _batchSelectedUris.contains(key);
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  if (_batchSelectMode) {
                                    setState(() {
                                      if (selected) {
                                        _batchSelectedUris.remove(key);
                                      } else {
                                        _batchSelectedUris.add(key);
                                      }
                                    });
                                  } else {
                                    _openGalleryItem(item);
                                  }
                                },
                                onLongPress: () {
                                  setState(() {
                                    _batchSelectMode = true;
                                    _batchSelectedUris.add(key);
                                  });
                                },
                                child: Ink(
                                  decoration: BoxDecoration(
                                    color: cs.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(12),
                                    border: selected
                                        ? Border.all(
                                            color: cs.primary,
                                            width: 3,
                                          )
                                        : null,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        if (thumb != null)
                                          Image.memory(thumb, fit: BoxFit.cover)
                                        else
                                          Center(
                                            child: Icon(
                                              Icons.image_outlined,
                                              color: cs.onSurfaceVariant,
                                            ),
                                          ),
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 0,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            color: cs.scrim.withValues(alpha: 0.45),
                                            child: Text(
                                              item.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: cs.surface,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (_batchSelectMode)
                                          Positioned(
                                            top: 4,
                                            right: 4,
                                            child: Icon(
                                              selected
                                                  ? Icons.check_circle_rounded
                                                  : Icons.radio_button_unchecked,
                                              color: selected
                                                  ? cs.primary
                                                  : cs.surface,
                                            ),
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
          ),
          if (_batchSelectMode && _batchSelectedUris.isNotEmpty)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(12),
                color: cs.surfaceContainerHigh,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_batchSelectedUris.length} selected for batch edit',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    FilledButton(
                      onPressed: () {
                        final first = _galleryImages.firstWhere(
                          (e) => _batchSelectedUris.contains(
                            e.contentUri.isNotEmpty ? e.contentUri : e.path,
                          ),
                        );
                        _openGalleryItem(first);
                      },
                      child: const Text('Configure & Run'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyGalleryState(BuildContext context, ColorScheme cs) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.photo_library_outlined, size: 48, color: cs.primary),
                  const SizedBox(height: 12),
                  Text(
                    'In-App MediaStore Gallery',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _storage.isAndroid
                        ? 'No photos matched this album or filter. Pull in fresh photos via Camera or allow Photos access.'
                        : 'Android MediaStore gallery populates automatically on Android devices. Use Camera or load a sample canvas in desktop tests.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _captureFromCamera,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Take Photo'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _refreshGallery,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Rescan'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStudioEditor(BuildContext context, ColorScheme cs) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to gallery',
          onPressed: () {
            final oldO = _originalUiImage;
            final oldR = _renderedUiImage;
            setState(() {
              _sourceBytes = null;
              _previewBaseBytes = null;
              _originalUiImage = null;
              _renderedUiImage = null;
            });
            _scheduleDisposeUiImage(oldO);
            _scheduleDisposeUiImage(oldR);
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          _fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Undo',
            onPressed: _historyIndex > 0 ? _undo : null,
            icon: const Icon(Icons.undo_rounded),
          ),
          IconButton(
            tooltip: 'Redo',
            onPressed: _historyIndex < _history.length - 1 ? _redo : null,
            icon: const Icon(Icons.redo_rounded),
          ),
          GestureDetector(
            onTapDown: (_) => _holdCompareOriginal.value = true,
            onTapUp: (_) => _holdCompareOriginal.value = false,
            onTapCancel: () => _holdCompareOriginal.value = false,
            child: IconButton(
              tooltip: 'Hold for original / Tap to split',
              onPressed: () {
                _splitCompareEnabled.value = !_splitCompareEnabled.value;
              },
              icon: ValueListenableBuilder<bool>(
                valueListenable: _splitCompareEnabled,
                builder: (_, splitOn, _) => Icon(
                  splitOn ? Icons.compare_rounded : Icons.compare_outlined,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Save to Gallery',
            onPressed: _rendering ? null : _saveToGallery,
            icon: const Icon(Icons.save_alt_rounded),
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                Expanded(flex: 6, child: _buildCanvasStage(cs)),
                const VerticalDivider(width: 1),
                Expanded(flex: 5, child: _buildToolPanel(cs)),
              ],
            )
          : Column(
              children: [
                Expanded(flex: 5, child: _buildCanvasStage(cs)),
                const Divider(height: 1),
                Expanded(flex: 4, child: _buildToolPanel(cs)),
              ],
            ),
    );
  }

  Widget _buildCanvasStage(ColorScheme cs) {
    return Container(
      color: cs.surfaceContainerLowest,
      padding: const EdgeInsets.all(8),
      child: Stack(
        alignment: Alignment.center,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final imgWidget = ValueListenableBuilder<bool>(
                valueListenable: _holdCompareOriginal,
                builder: (context, holdOrig, _) {
                  final activeImg =
                      holdOrig ? _originalUiImage : _renderedUiImage;
                  if (activeImg == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) =>
                        _handleCanvasTap(details.localPosition, constraints.biggest),
                    onPanStart: (details) => _onCanvasPanStart(
                      details.localPosition,
                      constraints.biggest,
                    ),
                    onPanUpdate: (details) => _onCanvasPanUpdate(
                      details.localPosition,
                      constraints.biggest,
                    ),
                    onPanEnd: (_) => _onCanvasPanEnd(),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RepaintBoundary(
                          child: ValueListenableBuilder<bool>(
                            valueListenable: _splitCompareEnabled,
                            builder: (context, splitOn, _) {
                              if (!splitOn || _originalUiImage == null) {
                                return RawImage(
                                  image: activeImg,
                                  fit: BoxFit.contain,
                                );
                              }
                              return ValueListenableBuilder<double>(
                                valueListenable: _splitPosition,
                                builder: (context, frac, _) {
                                  return Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      RawImage(
                                        image: _originalUiImage,
                                        fit: BoxFit.contain,
                                      ),
                                      ClipRect(
                                        clipper: _RightHalfClipper(frac),
                                        child: RawImage(
                                          image: _renderedUiImage,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                      Positioned(
                                        left: (constraints.maxWidth * frac)
                                            .clamp(0.0, constraints.maxWidth - 2),
                                        top: 0,
                                        bottom: 0,
                                        child: Container(width: 2, color: cs.primary),
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                          ),
                        ),
                        // Live GPU-only vector overlay during draw / blur-erase / shape drag
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _LiveGesturePainter(
                              strokePoints: _activeStrokePoints,
                              shapeDrag: _activeShapeDrag,
                              color: Color(_activeColorArgb),
                              isBlur: _gestureMode == _CanvasGestureMode.blurErase,
                              shapeKind: _activeShapeKind,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
              return imgWidget;
            },
          ),
          if (_rendering)
            Positioned(
              top: 8,
              right: 8,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Processing',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_gestureMode != _CanvasGestureMode.none)
            Positioned(
              top: 8,
              left: 8,
              child: Chip(
                label: Text(_gestureModeLabel()),
                onDeleted: () => setState(() => _gestureMode = _CanvasGestureMode.none),
              ),
            ),
        ],
      ),
    );
  }

  String _gestureModeLabel() => switch (_gestureMode) {
        _CanvasGestureMode.draw => 'Draw mode: drag on photo',
        _CanvasGestureMode.blurErase => 'Blur/Erase: drag over area',
        _CanvasGestureMode.shape => 'Shape (${_activeShapeKind.label}): drag',
        _CanvasGestureMode.eyedropper => 'Eyedropper: tap pixel',
        _CanvasGestureMode.placeText => 'Tap photo to place text',
        _CanvasGestureMode.none => '',
      };

  void _onCanvasPanStart(Offset pos, Size box) {
    if (box.width <= 0 || box.height <= 0) return;
    if (_splitCompareEnabled.value && _gestureMode == _CanvasGestureMode.none) {
      _splitPosition.value = (pos.dx / box.width).clamp(0.05, 0.95);
      return;
    }
    final nx = (pos.dx / box.width).clamp(0.0, 1.0);
    final ny = (pos.dy / box.height).clamp(0.0, 1.0);
    if (_gestureMode == _CanvasGestureMode.draw ||
        _gestureMode == _CanvasGestureMode.blurErase) {
      _activeStrokePoints.value = [ImageStrokePoint(nx, ny)];
    } else if (_gestureMode == _CanvasGestureMode.shape) {
      _activeShapeDrag.value = (start: Offset(nx, ny), end: Offset(nx, ny));
    }
  }

  void _onCanvasPanUpdate(Offset pos, Size box) {
    if (box.width <= 0 || box.height <= 0) return;
    if (_splitCompareEnabled.value && _gestureMode == _CanvasGestureMode.none) {
      _splitPosition.value = (pos.dx / box.width).clamp(0.05, 0.95);
      return;
    }
    final nx = (pos.dx / box.width).clamp(0.0, 1.0);
    final ny = (pos.dy / box.height).clamp(0.0, 1.0);
    if (_gestureMode == _CanvasGestureMode.draw ||
        _gestureMode == _CanvasGestureMode.blurErase) {
      _activeStrokePoints.value = [
        ..._activeStrokePoints.value,
        ImageStrokePoint(nx, ny),
      ];
    } else if (_gestureMode == _CanvasGestureMode.shape &&
        _activeShapeDrag.value != null) {
      _activeShapeDrag.value = (
        start: _activeShapeDrag.value!.start,
        end: Offset(nx, ny),
      );
    }
  }

  void _onCanvasPanEnd() {
    if ((_gestureMode == _CanvasGestureMode.draw ||
            _gestureMode == _CanvasGestureMode.blurErase) &&
        _activeStrokePoints.value.isNotEmpty) {
      final stroke = ImageStrokeOverlay(
        points: List<ImageStrokePoint>.of(_activeStrokePoints.value),
        widthFraction: _brushWidthFraction,
        argbColor: _activeColorArgb,
        isBlurErase: _gestureMode == _CanvasGestureMode.blurErase,
      );
      _activeStrokePoints.value = const [];
      _commitParams(_params.copyWith(strokes: [..._params.strokes, stroke]));
    } else if (_gestureMode == _CanvasGestureMode.shape &&
        _activeShapeDrag.value != null) {
      final d = _activeShapeDrag.value!;
      _activeShapeDrag.value = null;
      final shape = ImageShapeOverlay(
        kind: _activeShapeKind,
        x1: d.start.dx,
        y1: d.start.dy,
        x2: d.end.dx,
        y2: d.end.dy,
        argbColor: _activeColorArgb,
      );
      _commitParams(_params.copyWith(shapes: [..._params.shapes, shape]));
    }
  }

  Widget _buildToolPanel(ColorScheme cs) {
    return Column(
      children: [
        SizedBox(
          height: 46,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            scrollDirection: Axis.horizontal,
            itemCount: _EditorTab.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final tab = _EditorTab.values[index];
              final selected = _tab == tab;
              return ChoiceChip(
                avatar: Icon(tab.icon, size: 16),
                label: Text(tab.label),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _tab = tab;
                    if (tab == _EditorTab.draw) {
                      _gestureMode = _drawBlurMode
                          ? _CanvasGestureMode.blurErase
                          : _CanvasGestureMode.draw;
                    } else if (tab != _EditorTab.annotate &&
                        tab != _EditorTab.meta) {
                      _gestureMode = _CanvasGestureMode.none;
                    }
                  });
                },
              );
            },
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: switch (_tab) {
              _EditorTab.crop => _buildCropControls(),
              _EditorTab.adjust => _buildAdjustControls(),
              _EditorTab.filters => _buildFilterControls(),
              _EditorTab.draw => _buildDrawControls(),
              _EditorTab.annotate => _buildAnnotateControls(),
              _EditorTab.meta => _buildMetaControls(),
              _EditorTab.export => _buildExportControls(),
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCropControls() {
    final rect = _params.cropRect ?? const ImageCropRect();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => _commitParams(
                _params.copyWith(rotateTurns: (_params.rotateTurns + 1) % 4),
              ),
              icon: const Icon(Icons.rotate_right_rounded, size: 18),
              label: const Text('Rotate 90°'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _commitParams(
                _params.copyWith(flipHorizontal: !_params.flipHorizontal),
              ),
              icon: const Icon(Icons.flip_rounded, size: 18),
              label: const Text('Flip H'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _commitParams(
                _params.copyWith(flipVertical: !_params.flipVertical),
              ),
              icon: const Icon(Icons.swap_vert_rounded, size: 18),
              label: const Text('Flip V'),
            ),
            TextButton.icon(
              onPressed: () => _commitParams(
                _params.copyWith(
                  rotateTurns: 0,
                  flipHorizontal: false,
                  flipVertical: false,
                  cropMarginPercent: 0,
                  cropAspect: ImageCropAspect.free,
                  clearCropRect: true,
                ),
              ),
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('Reset'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text('Aspect Ratio', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final aspect in ImageCropAspect.values)
              ChoiceChip(
                label: Text(aspect.label),
                selected: _params.cropAspect == aspect,
                onSelected: (_) => _commitParams(
                  _params.copyWith(
                    cropAspect: aspect,
                    clearCropRect: true,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _buildSliderRow(
          label: 'Left crop',
          value: rect.left,
          min: 0,
          max: 0.45,
          display: '${(rect.left * 100).round()}%',
          onChanged: (v) => _updateSliderLive(
            _params.copyWith(
              cropRect: ImageCropRect(
                left: v,
                top: rect.top,
                right: rect.right,
                bottom: rect.bottom,
              ).normalized(),
            ),
          ),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Right crop',
          value: 1.0 - rect.right,
          min: 0,
          max: 0.45,
          display: '${((1 - rect.right) * 100).round()}%',
          onChanged: (v) => _updateSliderLive(
            _params.copyWith(
              cropRect: ImageCropRect(
                left: rect.left,
                top: rect.top,
                right: 1.0 - v,
                bottom: rect.bottom,
              ).normalized(),
            ),
          ),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Top crop',
          value: rect.top,
          min: 0,
          max: 0.45,
          display: '${(rect.top * 100).round()}%',
          onChanged: (v) => _updateSliderLive(
            _params.copyWith(
              cropRect: ImageCropRect(
                left: rect.left,
                top: v,
                right: rect.right,
                bottom: rect.bottom,
              ).normalized(),
            ),
          ),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Bottom crop',
          value: 1.0 - rect.bottom,
          min: 0,
          max: 0.45,
          display: '${((1 - rect.bottom) * 100).round()}%',
          onChanged: (v) => _updateSliderLive(
            _params.copyWith(
              cropRect: ImageCropRect(
                left: rect.left,
                top: rect.top,
                right: rect.right,
                bottom: 1.0 - v,
              ).normalized(),
            ),
          ),
          onChangeEnd: _commitSliderFinal,
        ),
      ],
    );
  }

  Widget _buildAdjustControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSliderRow(
          label: 'Brightness',
          value: _params.brightness,
          min: 0.4,
          max: 1.6,
          display: _params.brightness.toStringAsFixed(2),
          onChanged: (v) => _updateSliderLive(_params.copyWith(brightness: v)),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Contrast',
          value: _params.contrast,
          min: 0.5,
          max: 1.6,
          display: _params.contrast.toStringAsFixed(2),
          onChanged: (v) => _updateSliderLive(_params.copyWith(contrast: v)),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Saturation',
          value: _params.saturation,
          min: 0.0,
          max: 2.0,
          display: _params.saturation.toStringAsFixed(2),
          onChanged: (v) => _updateSliderLive(_params.copyWith(saturation: v)),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Exposure',
          value: _params.exposure,
          min: -1.0,
          max: 1.0,
          display: _params.exposure.toStringAsFixed(2),
          onChanged: (v) => _updateSliderLive(_params.copyWith(exposure: v)),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Temperature',
          value: _params.temperature,
          min: -1.0,
          max: 1.0,
          display: _params.temperature.toStringAsFixed(2),
          onChanged: (v) => _updateSliderLive(_params.copyWith(temperature: v)),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Sharpen',
          value: _params.sharpen,
          min: 0.0,
          max: 1.0,
          display: '${(_params.sharpen * 100).round()}%',
          onChanged: (v) => _updateSliderLive(_params.copyWith(sharpen: v)),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Blur',
          value: _params.blurRadius.toDouble(),
          min: 0.0,
          max: 15.0,
          display: '${_params.blurRadius}',
          onChanged: (v) =>
              _updateSliderLive(_params.copyWith(blurRadius: v.round())),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Vignette',
          value: _params.vignette,
          min: 0.0,
          max: 1.0,
          display: '${(_params.vignette * 100).round()}%',
          onChanged: (v) => _updateSliderLive(_params.copyWith(vignette: v)),
          onChangeEnd: _commitSliderFinal,
        ),
        _buildSliderRow(
          label: 'Film Grain',
          value: _params.grain,
          min: 0.0,
          max: 1.0,
          display: '${(_params.grain * 100).round()}%',
          onChanged: (v) => _updateSliderLive(_params.copyWith(grain: v)),
          onChangeEnd: _commitSliderFinal,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => _commitParams(
              _params.copyWith(
                brightness: 1.0,
                contrast: 1.0,
                saturation: 1.0,
                exposure: 0.0,
                temperature: 0.0,
                sharpen: 0.0,
                blurRadius: 0,
                vignette: 0.0,
                grain: 0.0,
              ),
            ),
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Reset Adjustments'),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterControls() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final preset in ImageFilterPreset.values)
          ChoiceChip(
            label: Text(preset.label),
            selected: _params.filter == preset,
            onSelected: (_) =>
                _commitParams(_params.copyWith(filter: preset)),
          ),
      ],
    );
  }

  Widget _buildDrawControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment<bool>(
              value: false,
              icon: Icon(Icons.brush_rounded, size: 18),
              label: Text('Draw'),
            ),
            ButtonSegment<bool>(
              value: true,
              icon: Icon(Icons.blur_on_rounded, size: 18),
              label: Text('Blur / Erase'),
            ),
          ],
          selected: {_drawBlurMode},
          onSelectionChanged: (sel) {
            final isBlur = sel.first;
            setState(() {
              _drawBlurMode = isBlur;
              _gestureMode = isBlur
                  ? _CanvasGestureMode.blurErase
                  : _CanvasGestureMode.draw;
            });
          },
        ),
        const SizedBox(height: 12),
        _buildSliderRow(
          label: 'Brush size',
          value: _brushWidthFraction,
          min: 0.01,
          max: 0.08,
          display: '${(_brushWidthFraction * 100).toStringAsFixed(1)}%',
          onChanged: (v) => setState(() => _brushWidthFraction = v),
          onChangeEnd: () {},
        ),
        if (!_drawBlurMode) ...[
          const SizedBox(height: 8),
          _buildColorSwatches(),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _params.strokes.isEmpty
                  ? null
                  : () => _commitParams(
                        _params.copyWith(
                          strokes: _params.strokes
                              .sublist(0, _params.strokes.length - 1),
                        ),
                      ),
              icon: const Icon(Icons.undo_rounded, size: 18),
              label: const Text('Remove Last Stroke'),
            ),
            if (_params.strokes.isNotEmpty)
              TextButton(
                onPressed: () =>
                    _commitParams(_params.copyWith(strokes: const [])),
                child: const Text('Clear All Strokes'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildAnnotateControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: _showTextPromptAndArmPlacement,
              icon: const Icon(Icons.text_fields_rounded, size: 18),
              label: const Text('Add Text'),
            ),
            for (final kind in ImageShapeKind.values)
              ChoiceChip(
                label: Text(kind.label),
                selected: _gestureMode == _CanvasGestureMode.shape &&
                    _activeShapeKind == kind,
                onSelected: (_) => setState(() {
                  _activeShapeKind = kind;
                  _gestureMode = _CanvasGestureMode.shape;
                }),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _buildColorSwatches(),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            if (_params.texts.isNotEmpty)
              OutlinedButton(
                onPressed: () => _commitParams(
                  _params.copyWith(
                    texts: _params.texts.sublist(0, _params.texts.length - 1),
                  ),
                ),
                child: const Text('Undo Text'),
              ),
            if (_params.shapes.isNotEmpty)
              OutlinedButton(
                onPressed: () => _commitParams(
                  _params.copyWith(
                    shapes:
                        _params.shapes.sublist(0, _params.shapes.length - 1),
                  ),
                ),
                child: const Text('Undo Shape'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetaControls() {
    final exif = _exifSummary;
    final sizes = <(String, int?)>[
      ('Original', null),
      ('2048 px', 2048),
      ('1280 px', 1280),
      ('800 px', 800),
      ('512 px', 512),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Resize Max Edge', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final item in sizes)
              ChoiceChip(
                label: Text(item.$1),
                selected: _params.resizeMaxDim == item.$2,
                onSelected: (_) => _commitParams(
                  item.$2 == null
                      ? _params.copyWith(clearResizeMaxDim: true)
                      : _params.copyWith(resizeMaxDim: item.$2),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => setState(
                () => _gestureMode =
                    _gestureMode == _CanvasGestureMode.eyedropper
                        ? _CanvasGestureMode.none
                        : _CanvasGestureMode.eyedropper,
              ),
              icon: const Icon(Icons.colorize_rounded, size: 18),
              label: Text(
                _gestureMode == _CanvasGestureMode.eyedropper
                    ? 'Tap Photo…'
                    : 'Eyedropper',
              ),
            ),
            if (_pickedColorArgb != null)
              Chip(
                avatar: CircleAvatar(
                  backgroundColor: Color(_pickedColorArgb!),
                ),
                label: Text(
                  '#${(_pickedColorArgb! & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
                ),
              ),
          ],
        ),
        const Divider(height: 20),
        SwitchListTile.adaptive(
          value: _params.stripExif,
          title: const Text('Strip EXIF metadata on export'),
          subtitle: Text(
            exif?.hasGps == true
                ? 'GPS location tags detected — stripping recommended before sharing.'
                : 'Removes camera model, timestamps & embedded metadata.',
          ),
          contentPadding: EdgeInsets.zero,
          onChanged: (v) => _commitParams(_params.copyWith(stripExif: v)),
        ),
        if (exif != null) ...[
          if (_activeUriOrPath != null)
            Text(
              'Location: $_activeUriOrPath',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          Text(
            'Source: ${exif.width} × ${exif.height} px • ${exif.entries.length} EXIF tag(s)',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          if (exif.entries.isNotEmpty)
            ...exif.entries.entries.take(8).map(
                  (e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      '${e.key}: ${e.value}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
        ],
        const SizedBox(height: 8),
        Text(
          'Feature workflow inspired by Image Toolbox (Apache-2.0, T8RIN) implemented cleanly in Dart isolates.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildExportControls() {
    final canBatch = _batchSelectedUris.isNotEmpty;
    final batchTargets = _galleryImages
        .where(
          (g) => _batchSelectedUris.contains(
            g.contentUri.isNotEmpty ? g.contentUri : g.path,
          ),
        )
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Format', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final fmt in ImageExportFormat.values)
              ChoiceChip(
                label: Text(fmt.label),
                selected: _exportFormat == fmt,
                onSelected: (_) => setState(() => _exportFormat = fmt),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'JPEG, PNG & WebP supported offline. AVIF encode requires native libaom (>10 MB) so it is omitted to keep NEXORA lean.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (_exportFormat != ImageExportFormat.png && !_useTargetSize)
          _buildSliderRow(
            label: 'Quality',
            value: _exportQuality.toDouble(),
            min: 20,
            max: 100,
            display: '$_exportQuality%',
            onChanged: (v) => setState(() => _exportQuality = v.round()),
            onChangeEnd: () {},
          ),
        SwitchListTile.adaptive(
          value: _useTargetSize,
          title: const Text('Target output size (KB)'),
          contentPadding: EdgeInsets.zero,
          onChanged: (v) => setState(() => _useTargetSize = v),
        ),
        if (_useTargetSize)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: _targetKbCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Max size in KB',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _rendering ? null : _saveToGallery,
              icon: const Icon(Icons.save_alt_rounded, size: 18),
              label: const Text('Save to Gallery'),
            ),
            FilledButton.tonalIcon(
              onPressed: _rendering ? null : _shareEditedImage,
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('Share'),
            ),
            if (canBatch)
              OutlinedButton.icon(
                onPressed: _batchRunning
                    ? null
                    : () => _runBatchExport(batchTargets),
                icon: const Icon(Icons.dynamic_feed_rounded, size: 18),
                label: Text('Batch Apply (${batchTargets.length})'),
              ),
          ],
        ),
        if (_batchRunning) ...[
          const SizedBox(height: 10),
          LinearProgressIndicator(value: _batchProgress),
        ],
      ],
    );
  }

  Widget _buildColorSwatches() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final argb in _paletteColors)
          InkWell(
            onTap: () => setState(() => _activeColorArgb = argb),
            customBorder: const CircleBorder(),
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Color(argb),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _activeColorArgb == argb
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outlineVariant,
                  width: _activeColorArgb == argb ? 3 : 1,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    required String display,
    required ValueChanged<double> onChanged,
    required VoidCallback onChangeEnd,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(label, style: Theme.of(context).textTheme.bodySmall),
            ),
            Text(display, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        Slider(
          value: value.clamp(math.min(min, max), math.max(min, max)),
          min: min,
          max: max,
          onChanged: onChanged,
          onChangeEnd: (_) => onChangeEnd(),
        ),
      ],
    );
  }
}

class _RightHalfClipper extends CustomClipper<Rect> {
  const _RightHalfClipper(this.fraction);
  final double fraction;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
        size.width * fraction.clamp(0.0, 1.0),
        0,
        size.width,
        size.height,
      );

  @override
  bool shouldReclip(_RightHalfClipper oldClipper) =>
      oldClipper.fraction != fraction;
}

class _LiveGesturePainter extends CustomPainter {
  _LiveGesturePainter({
    required this.strokePoints,
    required this.shapeDrag,
    required this.color,
    required this.isBlur,
    required this.shapeKind,
  }) : super(repaint: Listenable.merge([strokePoints, shapeDrag]));

  final ValueNotifier<List<ImageStrokePoint>> strokePoints;
  final ValueNotifier<({Offset start, Offset end})?> shapeDrag;
  final Color color;
  final bool isBlur;
  final ImageShapeKind shapeKind;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = strokePoints.value;
    if (pts.isNotEmpty) {
      final paint = Paint()
        ..color = isBlur ? const Color(0x88FFFFFF) : color
        ..strokeWidth = size.shortestSide * 0.032
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path()
        ..moveTo(pts.first.x * size.width, pts.first.y * size.height);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].x * size.width, pts[i].y * size.height);
      }
      canvas.drawPath(path, paint);
    }

    final drag = shapeDrag.value;
    if (drag != null) {
      final p1 = Offset(drag.start.dx * size.width, drag.start.dy * size.height);
      final p2 = Offset(drag.end.dx * size.width, drag.end.dy * size.height);
      final paint = Paint()
        ..color = color
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke;
      switch (shapeKind) {
        case ImageShapeKind.rect:
          canvas.drawRect(Rect.fromPoints(p1, p2), paint);
        case ImageShapeKind.circle:
          final center = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
          canvas.drawCircle(center, (p2 - p1).distance / 2, paint);
        case ImageShapeKind.arrow:
          canvas.drawLine(p1, p2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_LiveGesturePainter old) =>
      old.color != color ||
      old.isBlur != isBlur ||
      old.shapeKind != shapeKind;
}
