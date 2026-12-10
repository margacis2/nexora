import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Page ordering, rotation, and selection entry for PDF export & viewer transform.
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

enum PdfLibraryFilter { all, recent, starred, downloads, folders }

enum PdfLibrarySort { dateDesc, nameAsc, sizeDesc }

enum PdfFitMode { fitWidth, fitPage }

enum PdfScrollLayout { verticalContinuous, horizontalPaged }

/// Coordinates progressive page rendering, aspect ratios, high-zoom visible tile
/// sharpening, and generation-stamped cancellation per viewer slot.
class PdfRenderSlotState {
  PdfRenderSlotState({required this.slotId});

  final int slotId;
  int generation = 0;
  int? textureId;
  int textureWidth = 0;
  int textureHeight = 0;
  ui.Image? rawImage;
  bool isLowResOnly = true;

  // High-zoom cropped tile overlay (`cropLeft..cropBottom` in [0..1])
  int? tileTextureId;
  ui.Image? tileRawImage;
  double tileLeft = 0;
  double tileTop = 0;
  double tileRight = 1;
  double tileBottom = 1;

  void clearImagesOnly() {
    rawImage?.dispose();
    rawImage = null;
    tileRawImage?.dispose();
    tileRawImage = null;
  }
}

/// Helper converting raw uncompressed RGBA bytes from Android `Bitmap` into
/// a GPU-ready `ui.Image` without PNG/JPEG codec overhead.
Future<ui.Image> decodePdfRgbaToUiImage(
  Uint8List rgbaBytes,
  int width,
  int height,
) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    rgbaBytes,
    width,
    height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}
