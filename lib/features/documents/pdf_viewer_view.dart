import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/design/design_system.dart';
import '../../platform/android/pdf_platform_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'pdf_models.dart';

/// WPS / Google-Drive-PDF style high-speed document reader featuring:
/// - Continuous vertical ListView (exact per-page aspect ratios) or Horizontal PageView
/// - Auto-hiding HUD on tap, night/invert filter, fit-width/fit-page toggle, rotate view
/// - InteractiveViewer pinch zoom (1x..5x) & double-tap zoom
/// - Progressive 0.35x -> full DPI render + settled high-zoom tile cropping via Pigeon
/// - Bottom "3 / 42" chip & draggable fast-scroll thumb with thumbnail preview card
class PdfViewerView extends StatefulWidget {
  const PdfViewerView({
    super.key,
    required this.bridge,
    required this.filePath,
    required this.sessionId,
    required this.pageCount,
    required this.pages,
    required this.pageSizes,
    required this.initialPage,
    required this.initialZoom,
    required this.nightMode,
    required this.fitMode,
    required this.scrollLayout,
    required this.encryptedError,
    required this.requiresPassword,
    required this.searchController,
    required this.statusMessage,
    required this.onEnterPassword,
    required this.onOpenWithExternal,
    required this.onGoToLibrary,
    required this.onPageChanged,
    required this.onZoomSettled,
    required this.onSearchSubmit,
    required this.onJumpToPageTap,
    required this.onToggleLayout,
    required this.onToggleFitMode,
    required this.onRotateView,
    required this.onShowThumbnails,
  });

  final PdfPlatformBridge bridge;
  final String? filePath;
  final String sessionId;
  final int pageCount;
  final List<PdfPageSpec> pages;
  final Map<int, PdfPageSize> pageSizes;
  final int initialPage;
  final double initialZoom;
  final bool nightMode;
  final PdfFitMode fitMode;
  final PdfScrollLayout scrollLayout;
  final String? encryptedError;
  final bool requiresPassword;
  final TextEditingController searchController;
  final String? statusMessage;
  final VoidCallback onEnterPassword;
  final VoidCallback onOpenWithExternal;
  final VoidCallback onGoToLibrary;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<double> onZoomSettled;
  final VoidCallback onSearchSubmit;
  final VoidCallback onJumpToPageTap;
  final VoidCallback onToggleLayout;
  final VoidCallback onToggleFitMode;
  final VoidCallback onRotateView;
  final VoidCallback onShowThumbnails;

  @override
  State<PdfViewerView> createState() => PdfViewerViewState();
}

class PdfViewerViewState extends State<PdfViewerView> {
  static const List<double> _invertMatrix = <double>[
    -1, 0, 0, 0, 255,
    0, -1, 0, 0, 255,
    0, 0, -1, 0, 255,
    0, 0, 0, 1, 0,
  ];

  final TransformationController _zoomCtrl = TransformationController();
  final ScrollController _verticalScroll = ScrollController();
  late PageController _horizontalPageCtrl;

  final ValueNotifier<int> _currentPage = ValueNotifier<int>(0);
  final ValueNotifier<bool> _hudVisible = ValueNotifier<bool>(true);
  final ValueNotifier<bool> _isZoomed = ValueNotifier<bool>(false);
  final ValueNotifier<int?> _scrubberPreviewPage = ValueNotifier<int?>(null);

  Timer? _zoomTileDebounce;
  Timer? _prefetchDebounce;
  Offset _lastDoubleTapLocal = Offset.zero;
  Size _lastViewportSize = const Size(360, 640);
  bool _restoredInitialPosition = false;

  @override
  void initState() {
    super.initState();
    _currentPage.value = widget.initialPage;
    _horizontalPageCtrl = PageController(initialPage: widget.initialPage);
    _zoomCtrl.addListener(_handleZoomChange);
    _verticalScroll.addListener(_handleVerticalScroll);
    if (widget.initialZoom > 1.05) {
      _zoomCtrl.value = Matrix4.identity()
        ..scaleByDouble(widget.initialZoom, widget.initialZoom, 1.0, 1.0);
    }
  }

  @override
  void didUpdateWidget(PdfViewerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionId != widget.sessionId ||
        oldWidget.filePath != widget.filePath) {
      _restoredInitialPosition = false;
      _currentPage.value = widget.initialPage;
      _zoomCtrl.value = widget.initialZoom > 1.05
          ? (Matrix4.identity()
            ..scaleByDouble(widget.initialZoom, widget.initialZoom, 1.0, 1.0))
          : Matrix4.identity();
      _horizontalPageCtrl.dispose();
      _horizontalPageCtrl = PageController(initialPage: widget.initialPage);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.initialPage > 0) {
          jumpToPage(widget.initialPage);
        }
      });
    }
  }

  @override
  void dispose() {
    _zoomTileDebounce?.cancel();
    _prefetchDebounce?.cancel();
    _zoomCtrl.removeListener(_handleZoomChange);
    _verticalScroll.removeListener(_handleVerticalScroll);
    _zoomCtrl.dispose();
    _verticalScroll.dispose();
    _horizontalPageCtrl.dispose();
    _currentPage.dispose();
    _hudVisible.dispose();
    _isZoomed.dispose();
    _scrubberPreviewPage.dispose();
    super.dispose();
  }

  void _handleZoomChange() {
    final scale = _zoomCtrl.value.getMaxScaleOnAxis();
    final zoomed = scale > 1.06;
    if (_isZoomed.value != zoomed) {
      _isZoomed.value = zoomed;
    }
    _zoomTileDebounce?.cancel();
    _zoomTileDebounce = Timer(const Duration(milliseconds: 120), () {
      if (mounted) {
        widget.onZoomSettled(scale.clamp(1.0, 5.0));
      }
    });
  }

  double _pageDisplayHeight(int index, double maxWidth, double maxHeight) {
    final spec = widget.pages[index];
    final size = widget.pageSizes[spec.sourceIndex];
    final rawW = size?.widthPt ?? 595.0;
    final rawH = size?.heightPt ?? 842.0;
    final swap = spec.rotationDegrees % 180 != 0;
    final w = swap ? rawH : rawW;
    final h = swap ? rawW : rawH;
    final aspect = (w / math.max(1.0, h)).clamp(0.35, 3.0);

    if (widget.fitMode == PdfFitMode.fitPage) {
      final targetH = (maxHeight - 16).clamp(240.0, 1200.0);
      final widthLimitedH = maxWidth / aspect;
      return math.min(targetH, widthLimitedH);
    }
    return (maxWidth / aspect).clamp(180.0, 1400.0);
  }

  double _offsetForPage(int index, double maxWidth, double maxHeight) {
    var y = 0.0;
    final clamped = index.clamp(0, widget.pageCount);
    for (var i = 0; i < clamped; i++) {
      y += _pageDisplayHeight(i, maxWidth, maxHeight) + 12.0;
    }
    return y;
  }

  void _handleVerticalScroll() {
    if (!_verticalScroll.hasClients || widget.pageCount <= 0) return;
    final off = _verticalScroll.offset;
    var accum = 0.0;
    var found = 0;
    for (var i = 0; i < widget.pageCount; i++) {
      final h = _pageDisplayHeight(
            i,
            _lastViewportSize.width,
            _lastViewportSize.height,
          ) +
          12.0;
      if (off < accum + h * 0.65) {
        found = i;
        break;
      }
      accum += h;
      found = i;
    }
    if (found != _currentPage.value) {
      _currentPage.value = found;
      widget.onPageChanged(found);
      _schedulePrefetchAround(found);
    }
  }

  void _schedulePrefetchAround(int centerPage) {
    if (!widget.bridge.isBridgeAvailable || widget.sessionId.isEmpty) return;
    _prefetchDebounce?.cancel();
    _prefetchDebounce = Timer(const Duration(milliseconds: 90), () {
      for (final delta in const [-1, 1, -2, 2]) {
        final target = centerPage + delta;
        if (target < 0 || target >= widget.pageCount) continue;
        final spec = widget.pages[target];
        // Pre-populate Kotlin page sizes & low-res bitmap cache silently
        widget.bridge.getPageSize(widget.sessionId, spec.sourceIndex);
        widget.bridge.renderPageTile(
          sessionId: widget.sessionId,
          slotId: 9000 + target,
          pageIndex: spec.sourceIndex,
          targetWidthPx: 420,
          targetHeightPx: 580,
          rotationDeg: spec.rotationDegrees,
          generation: 1,
          useTexture: false,
        );
      }
    });
  }

  void jumpToPage(int index) {
    if (widget.pageCount <= 0) return;
    final target = index.clamp(0, widget.pageCount - 1);
    _currentPage.value = target;
    widget.onPageChanged(target);
    if (widget.scrollLayout == PdfScrollLayout.horizontalPaged) {
      if (_horizontalPageCtrl.hasClients) {
        _horizontalPageCtrl.jumpToPage(target);
      }
    } else if (_verticalScroll.hasClients) {
      final off = _offsetForPage(
        target,
        _lastViewportSize.width,
        _lastViewportSize.height,
      );
      _verticalScroll.jumpTo(
        off.clamp(0.0, _verticalScroll.position.maxScrollExtent),
      );
    }
    _schedulePrefetchAround(target);
  }

  void _handleDoubleTap() {
    final currentScale = _zoomCtrl.value.getMaxScaleOnAxis();
    if (currentScale > 1.15) {
      _zoomCtrl.value = Matrix4.identity();
      widget.onZoomSettled(1.0);
    } else {
      const targetScale = 2.25;
      final focal = _lastDoubleTapLocal;
      final tx = -focal.dx * (targetScale - 1.0);
      final ty = -focal.dy * (targetScale - 1.0);
      _zoomCtrl.value = Matrix4.identity()
        ..translateByDouble(tx, ty, 0.0, 1.0)
        ..scaleByDouble(targetScale, targetScale, 1.0, 1.0);
      widget.onZoomSettled(targetScale);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.filePath == null) {
      return ResponsivePageContainer(
        child: Center(
          child: NexoraEmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Select a PDF from Library',
            message:
                'Open any PDF in Library for fast hardware-backed pinch-zoom reading, scrubber preview & night mode.',
            actionLabel: 'Go to Library',
            onAction: widget.onGoToLibrary,
          ),
        ),
      );
    }

    if (widget.requiresPassword || widget.encryptedError != null) {
      return ResponsivePageContainer(
        child: Center(
          child: NexoraEmptyState(
            icon: Icons.lock_outline_rounded,
            title: widget.requiresPassword
                ? 'Password-Protected PDF'
                : 'Unable to Open PDF',
            message: widget.encryptedError ??
                'Enter the PDF password (supported natively on Android 15+) or open with an external PDF reader.',
            actionLabel:
                widget.requiresPassword ? 'Enter Password' : 'Open with External App',
            onAction: widget.requiresPassword
                ? widget.onEnterPassword
                : widget.onOpenWithExternal,
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final reduceMotion = NexoraMotion.reduceMotionOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 4.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        _lastViewportSize = Size(
          math.max(200.0, constraints.maxWidth - 16),
          math.max(240.0, constraints.maxHeight),
        );
        if (!_restoredInitialPosition && widget.pageCount > 0) {
          _restoredInitialPosition = true;
          if (widget.initialPage > 0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) jumpToPage(widget.initialPage);
            });
          } else {
            _schedulePrefetchAround(0);
          }
        }

        return Stack(
          children: [
            // Main interactive page canvas
            GestureDetector(
              onTap: () => _hudVisible.value = !_hudVisible.value,
              onDoubleTapDown: (d) => _lastDoubleTapLocal = d.localPosition,
              onDoubleTap: _handleDoubleTap,
              child: ValueListenableBuilder<bool>(
                valueListenable: _isZoomed,
                builder: (context, zoomed, child) => InteractiveViewer(
                  transformationController: _zoomCtrl,
                  panEnabled: zoomed,
                  minScale: 1.0,
                  maxScale: 5.0,
                  child: child!,
                ),
                child: widget.pageCount <= 0
                    ? const Center(child: Text('No pages found in PDF.'))
                    : !widget.bridge.isBridgeAvailable
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Native continuous Android PdfRenderer activates on Android devices.\nText selection and freehand annotation are out of scope.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : widget.scrollLayout == PdfScrollLayout.horizontalPaged
                            ? PageView.builder(
                                controller: _horizontalPageCtrl,
                                itemCount: widget.pageCount,
                                onPageChanged: (idx) {
                                  _currentPage.value = idx;
                                  widget.onPageChanged(idx);
                                  _schedulePrefetchAround(idx);
                                },
                                itemBuilder: (context, index) => Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: _PdfPageViewportTile(
                                      key: ValueKey(
                                        'h_${widget.sessionId}_$index',
                                      ),
                                      bridge: widget.bridge,
                                      sessionId: widget.sessionId,
                                      spec: widget.pages[index],
                                      slotId: index + 1,
                                      displayWidth: _lastViewportSize.width,
                                      displayHeight: _pageDisplayHeight(
                                        index,
                                        _lastViewportSize.width,
                                        _lastViewportSize.height,
                                      ),
                                      devicePixelRatio: dpr,
                                      zoomListenable: _zoomCtrl,
                                      nightMode: widget.nightMode,
                                      invertMatrix: _invertMatrix,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.builder(
                                controller: _verticalScroll,
                                padding: const EdgeInsets.fromLTRB(
                                  8,
                                  68,
                                  8,
                                  88,
                                ),
                                itemCount: widget.pageCount,
                                itemBuilder: (context, index) {
                                  final h = _pageDisplayHeight(
                                    index,
                                    _lastViewportSize.width,
                                    _lastViewportSize.height,
                                  );
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _PdfPageViewportTile(
                                      key: ValueKey(
                                        'v_${widget.sessionId}_$index',
                                      ),
                                      bridge: widget.bridge,
                                      sessionId: widget.sessionId,
                                      spec: widget.pages[index],
                                      slotId: index + 1,
                                      displayWidth: _lastViewportSize.width,
                                      displayHeight: h,
                                      devicePixelRatio: dpr,
                                      zoomListenable: _zoomCtrl,
                                      nightMode: widget.nightMode,
                                      invertMatrix: _invertMatrix,
                                    ),
                                  );
                                },
                              ),
              ),
            ),

            // Auto-hiding top search & quick viewer controls bar
            ValueListenableBuilder<bool>(
              valueListenable: _hudVisible,
              builder: (context, visible, child) => AnimatedSlide(
                offset: visible ? Offset.zero : const Offset(0, -1.2),
                duration: reduceMotion ? Duration.zero : NexoraMotion.quick,
                child: AnimatedOpacity(
                  opacity: visible ? 1.0 : 0.0,
                  duration: reduceMotion ? Duration.zero : NexoraMotion.quick,
                  child: IgnorePointer(ignoring: !visible, child: child),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NexoraCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: widget.searchController,
                                    decoration: const InputDecoration(
                                      hintText:
                                          'Search text (API 35+ native; else external)',
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      prefixIcon: Icon(
                                        Icons.search_rounded,
                                        size: 18,
                                      ),
                                    ),
                                    onSubmitted: (_) => widget.onSearchSubmit(),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 34,
                                    height: 34,
                                  ),
                                  tooltip: widget.scrollLayout ==
                                          PdfScrollLayout.verticalContinuous
                                      ? 'Switch to horizontal pages'
                                      : 'Switch to vertical scroll',
                                  onPressed: widget.onToggleLayout,
                                  icon: Icon(
                                    widget.scrollLayout ==
                                            PdfScrollLayout.verticalContinuous
                                        ? Icons.view_carousel_outlined
                                        : Icons.view_day_outlined,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 34,
                                    height: 34,
                                  ),
                                  tooltip: widget.fitMode == PdfFitMode.fitWidth
                                      ? 'Fit Page'
                                      : 'Fit Width',
                                  onPressed: widget.onToggleFitMode,
                                  icon: Icon(
                                    widget.fitMode == PdfFitMode.fitWidth
                                        ? Icons.fit_screen_outlined
                                        : Icons.width_full_outlined,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 34,
                                    height: 34,
                                  ),
                                  tooltip: 'Rotate view 90°',
                                  onPressed: widget.onRotateView,
                                  icon: const Icon(
                                    Icons.rotate_right_rounded,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 34,
                                    height: 34,
                                  ),
                                  tooltip: 'Thumbnails & Outline',
                                  onPressed: widget.onShowThumbnails,
                                  icon: const Icon(
                                    Icons.grid_view_rounded,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                            if (widget.statusMessage != null) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.statusMessage!,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  if (widget.statusMessage!.contains('API 35+'))
                                    TextButton(
                                      onPressed: widget.onOpenWithExternal,
                                      child: const Text('External search'),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Draggable right-edge fast-scroll thumb + floating thumbnail preview card
            if (widget.pageCount > 1 &&
                widget.scrollLayout == PdfScrollLayout.verticalContinuous)
              Positioned(
                top: 84,
                bottom: 84,
                right: 4,
                child: ValueListenableBuilder<int>(
                  valueListenable: _currentPage,
                  builder: (context, curPage, _) => _FastScrubberThumb(
                    totalPages: widget.pageCount,
                    currentPage: curPage,
                    trackHeight:
                        (constraints.maxHeight - 168).clamp(80.0, 900.0),
                    onPreviewPageChanged: (p) => _scrubberPreviewPage.value = p,
                    onSeekPage: jumpToPage,
                  ),
                ),
              ),

            // Floating thumbnail preview card during scrubber drag
            ValueListenableBuilder<int?>(
              valueListenable: _scrubberPreviewPage,
              builder: (context, draggingPage, _) {
                if (draggingPage == null || widget.pageCount <= 0) {
                  return const SizedBox.shrink();
                }
                final spec =
                    widget.pages[draggingPage.clamp(0, widget.pages.length - 1)];
                return Positioned(
                  right: 44,
                  top: constraints.maxHeight * 0.34,
                  child: _ScrubberPreviewCard(
                    bridge: widget.bridge,
                    sessionId: widget.sessionId,
                    pageIndex: spec.sourceIndex,
                    rotation: spec.rotationDegrees,
                    displayNumber: draggingPage + 1,
                    totalPages: widget.pageCount,
                  ),
                );
              },
            ),

            // Auto-hiding bottom page chip "3 / 42" (tap to jump to page)
            if (widget.pageCount > 0)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _hudVisible,
                    builder: (context, visible, child) => AnimatedOpacity(
                      opacity: visible ? 1.0 : 0.0,
                      duration:
                          reduceMotion ? Duration.zero : NexoraMotion.quick,
                      child: IgnorePointer(ignoring: !visible, child: child),
                    ),
                    child: ValueListenableBuilder<int>(
                      valueListenable: _currentPage,
                      builder: (context, curPage, _) => ActionChip(
                        elevation: 4,
                        avatar: const Icon(Icons.my_location_rounded, size: 16),
                        label: Text(
                          '${curPage + 1} / ${widget.pageCount}',
                          style: theme.textTheme.labelLarge,
                        ),
                        onPressed: widget.onJumpToPageTap,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PdfPageViewportTile extends StatefulWidget {
  const _PdfPageViewportTile({
    super.key,
    required this.bridge,
    required this.sessionId,
    required this.spec,
    required this.slotId,
    required this.displayWidth,
    required this.displayHeight,
    required this.devicePixelRatio,
    required this.zoomListenable,
    required this.nightMode,
    required this.invertMatrix,
  });

  final PdfPlatformBridge bridge;
  final String sessionId;
  final PdfPageSpec spec;
  final int slotId;
  final double displayWidth;
  final double displayHeight;
  final double devicePixelRatio;
  final TransformationController zoomListenable;
  final bool nightMode;
  final List<double> invertMatrix;

  @override
  State<_PdfPageViewportTile> createState() => _PdfPageViewportTileState();
}

class _PdfPageViewportTileState extends State<_PdfPageViewportTile> {
  int _generation = 0;
  int? _textureId;
  ui.Image? _rawImage;
  double _activeZoom = 1.0;
  int? _zoomTileTextureId;
  ui.Image? _zoomTileRawImage;
  double _tileLeft = 0;
  double _tileTop = 0;
  double _tileRight = 1;
  double _tileBottom = 1;
  Timer? _tileTimer;

  @override
  void initState() {
    super.initState();
    widget.zoomListenable.addListener(_onZoomTick);
    _startProgressiveRender();
  }

  @override
  void didUpdateWidget(_PdfPageViewportTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec.rotationDegrees != widget.spec.rotationDegrees ||
        oldWidget.spec.sourceIndex != widget.spec.sourceIndex ||
        (oldWidget.displayWidth - widget.displayWidth).abs() > 24) {
      _startProgressiveRender();
    }
  }

  @override
  void dispose() {
    _tileTimer?.cancel();
    _rawImage?.dispose();
    _rawImage = null;
    _zoomTileRawImage?.dispose();
    _zoomTileRawImage = null;
    widget.zoomListenable.removeListener(_onZoomTick);
    widget.bridge.cancelSlotRenders(
      sessionId: widget.sessionId,
      slotId: widget.slotId,
      minGeneration: ++_generation,
    );
    widget.bridge.releaseTextureSlot(widget.slotId);
    widget.bridge.releaseTextureSlot(widget.slotId + 10000);
    super.dispose();
  }

  void _onZoomTick() {
    final s = widget.zoomListenable.value.getMaxScaleOnAxis();
    if ((s - _activeZoom).abs() < 0.08 && s < 1.8) return;
    _activeZoom = s;
    if (s < 1.75) {
      if (_zoomTileTextureId != null && mounted) {
        setState(() => _zoomTileTextureId = null);
      }
      return;
    }
    _tileTimer?.cancel();
    _tileTimer = Timer(const Duration(milliseconds: 120), _renderHighZoomTile);
  }

  Future<void> _startProgressiveRender() async {
    final gen = ++_generation;
    final dpr = widget.devicePixelRatio;
    final aspect = widget.displayWidth / math.max(1.0, widget.displayHeight);

    // Stage 1: Fast 0.35x preview for zero-blank instant paint
    final previewW = (widget.displayWidth * dpr * 0.35).round().clamp(160, 720);
    final previewH = (previewW / aspect).round().clamp(160, 1024);
    final preview = await widget.bridge.renderPageTile(
      sessionId: widget.sessionId,
      slotId: widget.slotId,
      pageIndex: widget.spec.sourceIndex,
      targetWidthPx: previewW,
      targetHeightPx: previewH,
      rotationDeg: widget.spec.rotationDegrees,
      generation: gen,
      useTexture: true,
    );
    if (!mounted || gen != _generation || preview == null || preview.cancelled) {
      return;
    }
    if (preview.textureId != null) {
      setState(() => _textureId = preview.textureId);
    } else if (preview.rgbaBytes != null &&
        preview.width > 0 &&
        preview.height > 0) {
      final img = await decodePdfRgbaToUiImage(
        preview.rgbaBytes!,
        preview.width,
        preview.height,
      );
      if (!mounted || gen != _generation) {
        img.dispose();
        return;
      }
      _rawImage?.dispose();
      setState(() => _rawImage = img);
    }

    // Stage 2: Full DPR sharp render (up to 4096 px longest side)
    final fullW = (widget.displayWidth * dpr * 1.25).round().clamp(360, 4096);
    final fullH = (fullW / aspect).round().clamp(360, 4096);
    final full = await widget.bridge.renderPageTile(
      sessionId: widget.sessionId,
      slotId: widget.slotId,
      pageIndex: widget.spec.sourceIndex,
      targetWidthPx: fullW,
      targetHeightPx: fullH,
      rotationDeg: widget.spec.rotationDegrees,
      generation: gen,
      useTexture: true,
    );
    if (!mounted || gen != _generation || full == null || full.cancelled) {
      return;
    }
    if (full.textureId != null) {
      setState(() => _textureId = full.textureId);
    } else if (full.rgbaBytes != null &&
        full.width > 0 &&
        full.height > 0) {
      final img = await decodePdfRgbaToUiImage(
        full.rgbaBytes!,
        full.width,
        full.height,
      );
      if (!mounted || gen != _generation) {
        img.dispose();
        return;
      }
      _rawImage?.dispose();
      setState(() => _rawImage = img);
    }
  }

  Future<void> _renderHighZoomTile() async {
    if (!mounted || _activeZoom < 1.75) return;
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.attached) return;

    // Project visible screen viewport onto this page's normalized [0..1] crop rect
    final topLeft = renderBox.globalToLocal(Offset.zero);
    final screenSize = MediaQuery.sizeOf(context);
    final bottomRight =
        renderBox.globalToLocal(Offset(screenSize.width, screenSize.height));

    final cl = (topLeft.dx / widget.displayWidth).clamp(0.0, 0.9);
    final ct = (topLeft.dy / widget.displayHeight).clamp(0.0, 0.9);
    final cr = (bottomRight.dx / widget.displayWidth).clamp(cl + 0.08, 1.0);
    final cb = (bottomRight.dy / widget.displayHeight).clamp(ct + 0.08, 1.0);
    final gen = ++_generation;

    final tileW =
        (widget.displayWidth * widget.devicePixelRatio).round().clamp(480, 4096);
    final tileH = ((tileW * ((cb - ct) / math.max(0.05, cr - cl))) *
            (widget.displayHeight / math.max(1.0, widget.displayWidth)))
        .round()
        .clamp(480, 4096);

    final res = await widget.bridge.renderPageTile(
      sessionId: widget.sessionId,
      slotId: widget.slotId + 10000,
      pageIndex: widget.spec.sourceIndex,
      targetWidthPx: tileW,
      targetHeightPx: tileH,
      rotationDeg: widget.spec.rotationDegrees,
      cropLeft: cl,
      cropTop: ct,
      cropRight: cr,
      cropBottom: cb,
      generation: gen,
      useTexture: true,
    );
    if (!mounted || gen != _generation || res == null || res.cancelled) return;
    if (res.textureId != null) {
      setState(() {
        _zoomTileTextureId = res.textureId;
        _tileLeft = cl;
        _tileTop = ct;
        _tileRight = cr;
        _tileBottom = cb;
      });
    } else if (res.rgbaBytes != null && res.width > 0 && res.height > 0) {
      final img = await decodePdfRgbaToUiImage(
        res.rgbaBytes!,
        res.width,
        res.height,
      );
      if (!mounted || gen != _generation) {
        img.dispose();
        return;
      }
      _zoomTileRawImage?.dispose();
      setState(() {
        _zoomTileRawImage = img;
        _tileLeft = cl;
        _tileTop = ct;
        _tileRight = cr;
        _tileBottom = cb;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget surface;
    if (_textureId != null || _rawImage != null) {
      surface = Stack(
        fit: StackFit.expand,
        children: [
          if (_textureId != null)
            Texture(textureId: _textureId!)
          else if (_rawImage != null)
            RawImage(image: _rawImage, fit: BoxFit.fill),
          if (_zoomTileTextureId != null)
            Positioned(
              left: _tileLeft * widget.displayWidth,
              top: _tileTop * widget.displayHeight,
              width: (_tileRight - _tileLeft) * widget.displayWidth,
              height: (_tileBottom - _tileTop) * widget.displayHeight,
              child: Texture(textureId: _zoomTileTextureId!),
            )
          else if (_zoomTileRawImage != null)
            Positioned(
              left: _tileLeft * widget.displayWidth,
              top: _tileTop * widget.displayHeight,
              width: (_tileRight - _tileLeft) * widget.displayWidth,
              height: (_tileBottom - _tileTop) * widget.displayHeight,
              child: RawImage(image: _zoomTileRawImage, fit: BoxFit.fill),
            ),
        ],
      );
    } else {
      surface = Container(
        color: Colors.white,
        alignment: Alignment.center,
        child: Text(
          'Page ${widget.spec.sourceIndex + 1}',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
        ),
      );
    }

    if (widget.nightMode) {
      surface = ColorFiltered(
        colorFilter: ColorFilter.matrix(widget.invertMatrix),
        child: surface,
      );
    }

    return RepaintBoundary(
      child: Container(
        width: widget.displayWidth,
        height: widget.displayHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
          boxShadow: NexoraShapes.softShadow(theme.brightness),
        ),
        clipBehavior: Clip.antiAlias,
        child: surface,
      ),
    );
  }
}

class _FastScrubberThumb extends StatelessWidget {
  const _FastScrubberThumb({
    required this.totalPages,
    required this.currentPage,
    required this.trackHeight,
    required this.onPreviewPageChanged,
    required this.onSeekPage,
  });

  final int totalPages;
  final int currentPage;
  final double trackHeight;
  final ValueChanged<int?> onPreviewPageChanged;
  final ValueChanged<int> onSeekPage;

  @override
  Widget build(BuildContext context) {
    final ratio = totalPages > 1 ? currentPage / (totalPages - 1) : 0.0;
    const thumbSize = 40.0;
    final maxOffset = (trackHeight - thumbSize).clamp(1.0, trackHeight);

    void handleDrag(double localY) {
      final y = localY.clamp(0.0, trackHeight);
      final nextPage = ((y / trackHeight) * (totalPages - 1)).round();
      onPreviewPageChanged(nextPage);
      onSeekPage(nextPage);
    }

    return GestureDetector(
      onVerticalDragStart: (d) => handleDrag(d.localPosition.dy),
      onVerticalDragUpdate: (d) => handleDrag(d.localPosition.dy),
      onVerticalDragEnd: (_) => onPreviewPageChanged(null),
      onVerticalDragCancel: () => onPreviewPageChanged(null),
      child: SizedBox(
        width: 30,
        height: trackHeight,
        child: Stack(
          children: [
            Positioned(
              top: ratio * maxOffset,
              right: 0,
              child: Container(
                width: 24,
                height: thumbSize,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(blurRadius: 6, color: Colors.black26),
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

class _ScrubberPreviewCard extends StatefulWidget {
  const _ScrubberPreviewCard({
    required this.bridge,
    required this.sessionId,
    required this.pageIndex,
    required this.rotation,
    required this.displayNumber,
    required this.totalPages,
  });

  final PdfPlatformBridge bridge;
  final String sessionId;
  final int pageIndex;
  final int rotation;
  final int displayNumber;
  final int totalPages;

  @override
  State<_ScrubberPreviewCard> createState() => _ScrubberPreviewCardState();
}

class _ScrubberPreviewCardState extends State<_ScrubberPreviewCard> {
  int? _textureId;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _loadMiniPreview();
  }

  @override
  void didUpdateWidget(_ScrubberPreviewCard old) {
    super.didUpdateWidget(old);
    if (old.pageIndex != widget.pageIndex || old.sessionId != widget.sessionId) {
      _loadMiniPreview();
    }
  }

  @override
  void dispose() {
    widget.bridge.releaseTextureSlot(8888);
    super.dispose();
  }

  Future<void> _loadMiniPreview() async {
    if (!widget.bridge.isBridgeAvailable) return;
    final gen = ++_gen;
    final res = await widget.bridge.renderPageTile(
      sessionId: widget.sessionId,
      slotId: 8888,
      pageIndex: widget.pageIndex,
      targetWidthPx: 140,
      targetHeightPx: 196,
      rotationDeg: widget.rotation,
      generation: gen,
      useTexture: true,
    );
    if (mounted && gen == _gen && res?.textureId != null) {
      setState(() => _textureId = res!.textureId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(14),
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: _textureId != null
                  ? Texture(textureId: _textureId!)
                  : Center(
                      child: Text(
                        '${widget.displayNumber}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.black54,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.displayNumber} / ${widget.totalPages}',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
