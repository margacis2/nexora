import 'dart:typed_data';

import 'package:image/image.dart' as img;

enum ImageFilterPreset {
  none('Original'),
  grayscale('Grayscale'),
  sepia('Sepia'),
  invert('Invert'),
  warm('Warm'),
  cool('Cool');

  const ImageFilterPreset(this.label);
  final String label;
}

enum ImageExportFormat {
  jpeg('JPEG', 'jpg'),
  png('PNG', 'png');

  const ImageExportFormat(this.label, this.ext);
  final String label;
  final String ext;
}

/// Immutable sequence state for non-destructive image edits & Undo/Redo.
class ImageEditParams {
  const ImageEditParams({
    this.rotateTurns = 0,
    this.flipHorizontal = false,
    this.flipVertical = false,
    this.cropMarginPercent = 0,
    this.brightness = 1.0,
    this.contrast = 1.0,
    this.saturation = 1.0,
    this.filter = ImageFilterPreset.none,
    this.resizeMaxDim,
  });

  final int rotateTurns;
  final bool flipHorizontal;
  final bool flipVertical;
  final int cropMarginPercent;
  final double brightness;
  final double contrast;
  final double saturation;
  final ImageFilterPreset filter;
  final int? resizeMaxDim;

  ImageEditParams copyWith({
    int? rotateTurns,
    bool? flipHorizontal,
    bool? flipVertical,
    int? cropMarginPercent,
    double? brightness,
    double? contrast,
    double? saturation,
    ImageFilterPreset? filter,
    int? resizeMaxDim,
    bool clearResize = false,
  }) {
    return ImageEditParams(
      rotateTurns: rotateTurns ?? this.rotateTurns,
      flipHorizontal: flipHorizontal ?? this.flipHorizontal,
      flipVertical: flipVertical ?? this.flipVertical,
      cropMarginPercent: cropMarginPercent ?? this.cropMarginPercent,
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      filter: filter ?? this.filter,
      resizeMaxDim: clearResize ? null : (resizeMaxDim ?? this.resizeMaxDim),
    );
  }
}

/// Isolate-safe image decoding, downsampling, and transformation pipeline.
class ImageEditorProcessor {
  const ImageEditorProcessor._();

  /// Decodes raw image bytes and downsamples to [maxPreviewDim] for smooth,
  /// low-memory interactive editing.
  static Uint8List buildDownsampledPreview(
    Uint8List sourceBytes, {
    int maxPreviewDim = 960,
  }) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw const FormatException('Unsupported or corrupted image file.');
    }
    final resized = _fitWithin(decoded, maxPreviewDim);
    return Uint8List.fromList(img.encodePng(resized));
  }

  /// Applies [params] on top of [sourceBytes] and encodes to [format].
  static Uint8List applyEdits({
    required Uint8List sourceBytes,
    required ImageEditParams params,
    ImageExportFormat format = ImageExportFormat.png,
    int jpegQuality = 88,
  }) {
    var work = img.decodeImage(sourceBytes);
    if (work == null) {
      throw const FormatException('Unsupported or corrupted image file.');
    }

    if (params.cropMarginPercent > 0 && params.cropMarginPercent < 40) {
      final frac = params.cropMarginPercent / 100.0;
      final dx = (work.width * frac).round();
      final dy = (work.height * frac).round();
      final w = (work.width - dx * 2).clamp(1, work.width);
      final h = (work.height - dy * 2).clamp(1, work.height);
      work = img.copyCrop(work, x: dx, y: dy, width: w, height: h);
    }

    final turns = params.rotateTurns % 4;
    if (turns != 0) {
      work = img.copyRotate(work, angle: turns * 90);
    }

    if (params.flipHorizontal) {
      work = img.flipHorizontal(work);
    }
    if (params.flipVertical) {
      work = img.flipVertical(work);
    }

    if (params.resizeMaxDim != null && params.resizeMaxDim! > 0) {
      work = _fitWithin(work, params.resizeMaxDim!);
    }

    if (params.brightness != 1.0 ||
        params.contrast != 1.0 ||
        params.saturation != 1.0) {
      work = img.adjustColor(
        work,
        brightness: params.brightness,
        contrast: params.contrast,
        saturation: params.saturation,
      );
    }

    switch (params.filter) {
      case ImageFilterPreset.none:
        break;
      case ImageFilterPreset.grayscale:
        work = img.grayscale(work);
      case ImageFilterPreset.sepia:
        work = img.sepia(work);
      case ImageFilterPreset.invert:
        work = img.invert(work);
      case ImageFilterPreset.warm:
        work = img.colorOffset(work, red: 18, green: 6, blue: -12);
      case ImageFilterPreset.cool:
        work = img.colorOffset(work, red: -12, green: 4, blue: 20);
    }

    return switch (format) {
      ImageExportFormat.jpeg =>
        Uint8List.fromList(img.encodeJpg(work, quality: jpegQuality)),
      ImageExportFormat.png => Uint8List.fromList(img.encodePng(work)),
    };
  }

  static img.Image _fitWithin(img.Image image, int maxDim) {
    if (image.width <= maxDim && image.height <= maxDim) return image;
    if (image.width >= image.height) {
      return img.copyResize(image, width: maxDim);
    }
    return img.copyResize(image, height: maxDim);
  }
}
