import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges Flutter to [PdfToolboxPlugin] (`android.graphics.pdf.PdfRenderer` +
/// `PdfDocument`) with pure-Dart fallback search for basic uncompressed streams.
class PdfPlatformBridge {
  const PdfPlatformBridge();

  static const MethodChannel _channel = MethodChannel('com.nexora.app/pdf');

  bool get isAndroid => !kIsWeb && Platform.isAndroid;

  Future<int> getPageCount(String path) async {
    if (!isAndroid) return 0;
    final res = await _channel.invokeMethod<int>('getPageCount', {'path': path});
    return res ?? 0;
  }

  Future<Uint8List?> renderPage({
    required String path,
    required int pageIndex,
    int targetWidth = 1080,
    int rotation = 0,
  }) async {
    if (!isAndroid) return null;
    return _channel.invokeMethod<Uint8List>('renderPage', {
      'path': path,
      'pageIndex': pageIndex,
      'targetWidth': targetWidth,
      'rotation': rotation,
    });
  }

  /// Searches PDF text via Android 15+ `PdfRenderer.Page.getTextContents()` when
  /// supported, falling back to basic literal PDF string scanning on older APIs.
  Future<({bool exactPageMatch, List<int> pages})> searchText({
    required String path,
    required String query,
  }) async {
    if (query.trim().isEmpty) return (exactPageMatch: true, pages: <int>[]);
    if (isAndroid) {
      try {
        final raw = await _channel.invokeMapMethod<String, Object?>(
          'searchText',
          {'path': path, 'query': query},
        );
        if (raw != null && raw['supported'] == true) {
          final matches = (raw['matches'] as List<dynamic>? ?? const [])
              .whereType<int>()
              .toList();
          return (exactPageMatch: true, pages: matches);
        }
      } catch (_) {}
    }

    // Fallback scan for uncompressed PDF literal text strings `(text)`
    try {
      final bytes = await File(path).readAsBytes();
      final rawText = latin1.decode(bytes, allowInvalid: true).toLowerCase();
      final found = rawText.contains(query.trim().toLowerCase());
      return (exactPageMatch: false, pages: found ? [0] : <int>[]);
    } catch (_) {
      return (exactPageMatch: false, pages: <int>[]);
    }
  }

  Future<String> exportTransformedPdf({
    required String sourcePath,
    required List<int> pageIndices,
    required List<int> rotations,
    required String outputPath,
  }) async {
    final res = await _channel.invokeMethod<String>('exportTransformedPdf', {
      'sourcePath': sourcePath,
      'pageIndices': pageIndices,
      'rotations': rotations,
      'outputPath': outputPath,
    });
    return res ?? outputPath;
  }

  Future<String> mergePdfs({
    required List<String> sourcePaths,
    required String outputPath,
  }) async {
    final res = await _channel.invokeMethod<String>('mergePdfs', {
      'sourcePaths': sourcePaths,
      'outputPath': outputPath,
    });
    return res ?? outputPath;
  }

  Future<List<String>> splitPdf({
    required String sourcePath,
    required String outputDir,
    required String baseName,
  }) async {
    final res = await _channel.invokeListMethod<String>('splitPdf', {
      'sourcePath': sourcePath,
      'outputDir': outputDir,
      'baseName': baseName,
    });
    return res ?? const [];
  }

  Future<({int pageCount, String thumbnailPath})?> renderThumbnail({
    required String path,
    required String outputPath,
    int maxWidth = 260,
  }) async {
    if (!isAndroid) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        'renderThumbnail',
        {
          'path': path,
          'outputPath': outputPath,
          'maxWidth': maxWidth,
        },
      );
      if (raw == null) return null;
      return (
        pageCount: (raw['pageCount'] as num?)?.toInt() ?? 0,
        thumbnailPath: (raw['thumbnailPath'] as String?) ?? outputPath,
      );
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
    final res = await _channel.invokeMethod<String>('compressPdf', {
      'sourcePath': sourcePath,
      'outputPath': outputPath,
      'quality': quality,
      'scale': scale,
    });
    return res ?? outputPath;
  }

  Future<String> imagesToPdf({
    required List<String> imagePaths,
    required String outputPath,
  }) async {
    final res = await _channel.invokeMethod<String>('imagesToPdf', {
      'imagePaths': imagePaths,
      'outputPath': outputPath,
    });
    return res ?? outputPath;
  }
}
