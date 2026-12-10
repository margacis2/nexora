import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'pdf_api.g.dart';

export 'pdf_api.g.dart'
    show
        PdfOpenResult,
        PdfPageSize,
        PdfRenderResult,
        PdfSearchResult,
        PdfThumbnailResult,
        PdfTileRequest;

/// Typed Flutter-to-Android PDF bridge powered by Pigeon (`PdfHostApi`),
/// supporting persistent open `PdfRenderer` sessions, progressive + tile renders
/// over `TextureRegistry.SurfaceProducer` or raw RGBA pixels, and document ops.
class PdfPlatformBridge {
  const PdfPlatformBridge({this.api});

  final PdfHostApi? api;
  PdfHostApi get _resolvedApi => api ?? PdfHostApi();

  bool get isAndroid => !kIsWeb && Platform.isAndroid;
  bool get isBridgeAvailable => api != null || isAndroid;

  Future<PdfOpenResult> openDocument(
    String path, {
    String? password,
  }) async {
    if (!isBridgeAvailable) {
      return PdfOpenResult(
        sessionId: '',
        pageCount: 0,
        isEncrypted: false,
        requiresPassword: false,
        errorMessage: 'Native PdfRenderer is only active on Android.',
      );
    }
    return _resolvedApi.openDocument(path, password);
  }

  Future<void> closeDocument(String sessionId) async {
    if (!isBridgeAvailable || sessionId.isEmpty) return;
    try {
      await _resolvedApi.closeDocument(sessionId);
    } catch (_) {}
  }

  Future<PdfPageSize?> getPageSize(String sessionId, int pageIndex) async {
    if (!isBridgeAvailable || sessionId.isEmpty) return null;
    try {
      return await _resolvedApi.getPageSize(sessionId, pageIndex);
    } catch (_) {
      return null;
    }
  }

  Future<PdfRenderResult?> renderPageTile({
    required String sessionId,
    required int slotId,
    required int pageIndex,
    required int targetWidthPx,
    required int targetHeightPx,
    int rotationDeg = 0,
    double cropLeft = 0.0,
    double cropTop = 0.0,
    double cropRight = 1.0,
    double cropBottom = 1.0,
    int generation = 0,
    bool useTexture = true,
  }) async {
    if (!isBridgeAvailable || sessionId.isEmpty) return null;
    return _resolvedApi.renderPage(
      PdfTileRequest(
        sessionId: sessionId,
        slotId: slotId,
        pageIndex: pageIndex,
        targetWidthPx: targetWidthPx,
        targetHeightPx: targetHeightPx,
        rotationDeg: rotationDeg,
        cropLeft: cropLeft,
        cropTop: cropTop,
        cropRight: cropRight,
        cropBottom: cropBottom,
        generation: generation,
        useTexture: useTexture,
      ),
    );
  }

  Future<void> cancelSlotRenders({
    required String sessionId,
    required int slotId,
    required int minGeneration,
  }) async {
    if (!isBridgeAvailable || sessionId.isEmpty) return;
    try {
      await _resolvedApi.cancelSlotRenders(sessionId, slotId, minGeneration);
    } catch (_) {}
  }

  Future<void> releaseTextureSlot(int slotId) async {
    if (!isBridgeAvailable) return;
    try {
      await _resolvedApi.releaseTextureSlot(slotId);
    } catch (_) {}
  }

  Future<void> clearMemoryCache() async {
    if (!isBridgeAvailable) return;
    try {
      await _resolvedApi.clearMemoryCache();
    } catch (_) {}
  }

  /// Legacy helper opening briefly if only count is needed cleanly.
  Future<int> getPageCount(String path) async {
    if (!isBridgeAvailable) return 0;
    final opened = await openDocument(path);
    if (opened.sessionId.isNotEmpty) {
      await closeDocument(opened.sessionId);
    }
    return opened.pageCount;
  }

  /// Searches PDF text via Android 15+ `PdfRenderer.Page.getTextContents()` when
  /// supported, falling back to basic literal PDF string scanning on older APIs.
  Future<({bool exactPageMatch, List<int> pages})> searchText({
    required String path,
    required String query,
    String? password,
  }) async {
    if (query.trim().isEmpty) return (exactPageMatch: true, pages: <int>[]);
    if (isBridgeAvailable) {
      try {
        final res = await _resolvedApi.searchText(path, query, password);
        if (res.supported) {
          return (exactPageMatch: true, pages: res.matchingPages);
        }
      } catch (_) {}
    }

    // Fallback scan for uncompressed PDF literal text strings
    if (!path.startsWith('content://')) {
      try {
        final f = File(path);
        if (await f.exists() && await f.length() <= 32 * 1024 * 1024) {
          final bytes = await f.readAsBytes();
          final rawText =
              latin1.decode(bytes, allowInvalid: true).toLowerCase();
          final found = rawText.contains(query.trim().toLowerCase());
          return (exactPageMatch: false, pages: found ? [0] : <int>[]);
        }
      } catch (_) {}
    }
    return (exactPageMatch: false, pages: <int>[]);
  }

  Future<String> exportTransformedPdf({
    required String sourcePath,
    required List<int> pageIndices,
    required List<int> rotations,
    required String outputPath,
  }) async {
    return _resolvedApi.exportTransformedPdf(
      sourcePath,
      pageIndices,
      rotations,
      outputPath,
    );
  }

  Future<String> mergePdfs({
    required List<String> sourcePaths,
    required String outputPath,
  }) async {
    return _resolvedApi.mergePdfs(sourcePaths, outputPath);
  }

  Future<List<String>> splitPdf({
    required String sourcePath,
    required String outputDir,
    required String baseName,
  }) async {
    return _resolvedApi.splitPdf(sourcePath, outputDir, baseName);
  }

  Future<({int pageCount, String thumbnailPath})?> renderThumbnail({
    required String path,
    required String outputPath,
    int maxWidth = 160,
  }) async {
    if (!isBridgeAvailable) return null;
    try {
      final res = await _resolvedApi.renderThumbnail(path, outputPath, maxWidth);
      return (pageCount: res.pageCount, thumbnailPath: res.thumbnailPath);
    } catch (_) {
      return null;
    }
  }

  Future<String> compressPdf({
    required String sourcePath,
    required String outputPath,
    int quality = 65,
    double scale = 1.2,
  }) async {
    return _resolvedApi.compressPdf(sourcePath, outputPath, quality, scale);
  }

  Future<String> imagesToPdf({
    required List<String> imagePaths,
    required String outputPath,
  }) async {
    return _resolvedApi.imagesToPdf(imagePaths, outputPath);
  }
}
