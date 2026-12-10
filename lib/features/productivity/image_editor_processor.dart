import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

enum ImageFilterPreset {
  none('Original'),
  grayscale('Grayscale'),
  sepia('Sepia'),
  invert('Invert'),
  warm('Warm'),
  cool('Cool'),
  vivid('Vivid'),
  noir('Noir'),
  faded('Faded');

  const ImageFilterPreset(this.label);
  final String label;
}

enum ImageExportFormat {
  jpeg('JPEG', 'jpg', 'image/jpeg'),
  png('PNG', 'png', 'image/png'),
  webp('WebP', 'webp', 'image/webp');

  const ImageExportFormat(this.label, this.extension, this.mimeType);
  final String label;
  final String extension;
  final String mimeType;
}

enum ImageCropAspect {
  free('Free', null),
  square('1:1', 1.0),
  fourThree('4:3', 4 / 3),
  sixteenNine('16:9', 16 / 9),
  threeTwo('3:2', 3 / 2);

  const ImageCropAspect(this.label, this.ratio);
  final String label;
  final double? ratio;
}

enum ImageShapeKind {
  rect('Rectangle'),
  circle('Circle'),
  arrow('Arrow');

  const ImageShapeKind(this.label);
  final String label;
}

class ImageCropRect {
  const ImageCropRect({
    this.left = 0.0,
    this.top = 0.0,
    this.right = 1.0,
    this.bottom = 1.0,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  bool get isFull =>
      left <= 0.001 && top <= 0.001 && right >= 0.999 && bottom >= 0.999;

  ImageCropRect normalized() {
    final l = left.clamp(0.0, 0.92);
    final t = top.clamp(0.0, 0.92);
    final r = right.clamp(l + 0.08, 1.0);
    final b = bottom.clamp(t + 0.08, 1.0);
    return ImageCropRect(left: l, top: t, right: r, bottom: b);
  }
}

class ImageStrokePoint {
  const ImageStrokePoint(this.x, this.y);
  final double x;
  final double y;
}

class ImageStrokeOverlay {
  const ImageStrokeOverlay({
    required this.points,
    this.widthFraction = 0.025,
    this.argbColor = 0xFFFF3B30,
    this.isBlurErase = false,
    this.blurRadius = 12,
  });

  final List<ImageStrokePoint> points;
  final double widthFraction;
  final int argbColor;
  final bool isBlurErase;
  final int blurRadius;
}

class ImageTextOverlay {
  const ImageTextOverlay({
    required this.text,
    required this.x,
    required this.y,
    this.argbColor = 0xFFFFFFFF,
    this.large = true,
  });

  final String text;
  final double x;
  final double y;
  final int argbColor;
  final bool large;
}

class ImageShapeOverlay {
  const ImageShapeOverlay({
    required this.kind,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    this.argbColor = 0xFF0A84FF,
    this.strokeWidthFraction = 0.012,
  });

  final ImageShapeKind kind;
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final int argbColor;
  final double strokeWidthFraction;
}

class ImageExifSummary {
  const ImageExifSummary({
    required this.width,
    required this.height,
    required this.hasExif,
    required this.hasGps,
    required this.entries,
  });

  final int width;
  final int height;
  final bool hasExif;
  final bool hasGps;
  final Map<String, String> entries;
}

class ImageEditParams {
  const ImageEditParams({
    this.rotateTurns = 0,
    this.flipHorizontal = false,
    this.flipVertical = false,
    this.cropMarginPercent = 0,
    this.cropRect,
    this.cropAspect = ImageCropAspect.free,
    this.brightness = 1.0,
    this.contrast = 1.0,
    this.saturation = 1.0,
    this.exposure = 0.0,
    this.temperature = 0.0,
    this.sharpen = 0.0,
    this.blurRadius = 0,
    this.vignette = 0.0,
    this.grain = 0.0,
    this.filter = ImageFilterPreset.none,
    this.resizeMaxDim,
    this.strokes = const [],
    this.texts = const [],
    this.shapes = const [],
    this.stripExif = false,
  });

  final int rotateTurns;
  final bool flipHorizontal;
  final bool flipVertical;
  final int cropMarginPercent;
  final ImageCropRect? cropRect;
  final ImageCropAspect cropAspect;
  final double brightness;
  final double contrast;
  final double saturation;
  final double exposure;
  final double temperature;
  final double sharpen;
  final int blurRadius;
  final double vignette;
  final double grain;
  final ImageFilterPreset filter;
  final int? resizeMaxDim;
  final List<ImageStrokeOverlay> strokes;
  final List<ImageTextOverlay> texts;
  final List<ImageShapeOverlay> shapes;
  final bool stripExif;

  ImageEditParams copyWith({
    int? rotateTurns,
    bool? flipHorizontal,
    bool? flipVertical,
    int? cropMarginPercent,
    ImageCropRect? cropRect,
    bool clearCropRect = false,
    ImageCropAspect? cropAspect,
    double? brightness,
    double? contrast,
    double? saturation,
    double? exposure,
    double? temperature,
    double? sharpen,
    int? blurRadius,
    double? vignette,
    double? grain,
    ImageFilterPreset? filter,
    int? resizeMaxDim,
    bool clearResizeMaxDim = false,
    List<ImageStrokeOverlay>? strokes,
    List<ImageTextOverlay>? texts,
    List<ImageShapeOverlay>? shapes,
    bool? stripExif,
  }) {
    return ImageEditParams(
      rotateTurns: rotateTurns ?? this.rotateTurns,
      flipHorizontal: flipHorizontal ?? this.flipHorizontal,
      flipVertical: flipVertical ?? this.flipVertical,
      cropMarginPercent: cropMarginPercent ?? this.cropMarginPercent,
      cropRect: clearCropRect ? null : (cropRect ?? this.cropRect),
      cropAspect: cropAspect ?? this.cropAspect,
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      exposure: exposure ?? this.exposure,
      temperature: temperature ?? this.temperature,
      sharpen: sharpen ?? this.sharpen,
      blurRadius: blurRadius ?? this.blurRadius,
      vignette: vignette ?? this.vignette,
      grain: grain ?? this.grain,
      filter: filter ?? this.filter,
      resizeMaxDim:
          clearResizeMaxDim ? null : (resizeMaxDim ?? this.resizeMaxDim),
      strokes: strokes ?? this.strokes,
      texts: texts ?? this.texts,
      shapes: shapes ?? this.shapes,
      stripExif: stripExif ?? this.stripExif,
    );
  }
}

/// Pure-Dart isolate-friendly image processing engine for NEXORA Image Editor.
class ImageEditorProcessor {
  const ImageEditorProcessor._();

  static Uint8List buildDownsampledPreview(
    Uint8List sourceBytes, {
    int maxPreviewDim = 960,
  }) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw const FormatException('Unsupported or corrupted image file.');
    }
    final baked = img.bakeOrientation(decoded);
    final fitted = _fitWithin(baked, maxPreviewDim);
    return Uint8List.fromList(img.encodePng(fitted));
  }

  static ImageExifSummary inspectImageInfo(Uint8List sourceBytes) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw const FormatException('Unsupported or corrupted image file.');
    }
    final entries = <String, String>{};
    var hasGps = false;
    decoded.exif.directories.forEach((dirName, dir) {
      if (dirName.toLowerCase().contains('gps') && dir.data.isNotEmpty) {
        hasGps = true;
      }
      final tagTable =
          dirName.toLowerCase() == 'gps' ? img.exifGpsTags : img.exifImageTags;
      for (final e in dir.data.entries) {
        final name = tagTable[e.key]?.name ?? 'Tag 0x${e.key.toRadixString(16)}';
        final raw = e.value.toString();
        entries['$dirName.$name'] =
            raw.length > 96 ? '${raw.substring(0, 96)}…' : raw;
      }
    });
    return ImageExifSummary(
      width: decoded.width,
      height: decoded.height,
      hasExif: !decoded.exif.isEmpty,
      hasGps: hasGps,
      entries: entries,
    );
  }

  static int? sampleNormalizedPixel(
    Uint8List sourceBytes,
    double nx,
    double ny,
  ) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) return null;
    final x = (nx.clamp(0.0, 1.0) * (decoded.width - 1)).round();
    final y = (ny.clamp(0.0, 1.0) * (decoded.height - 1)).round();
    final p = decoded.getPixel(x, y);
    return _rgbaToArgb(p.r.toInt(), p.g.toInt(), p.b.toInt(), p.a.toInt());
  }

  static Uint8List applyEdits({
    required Uint8List sourceBytes,
    required ImageEditParams params,
    ImageExportFormat format = ImageExportFormat.png,
    int jpegQuality = 88,
  }) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw const FormatException('Unsupported or corrupted image file.');
    }

    var image = img.bakeOrientation(decoded);

    final turns = params.rotateTurns % 4;
    if (turns != 0) {
      image = img.copyRotate(image, angle: turns * 90);
    }

    if (params.flipHorizontal) {
      image = img.flipHorizontal(image);
    }
    if (params.flipVertical) {
      image = img.flipVertical(image);
    }

    if (params.cropRect != null && !params.cropRect!.isFull) {
      final rect = params.cropRect!.normalized();
      final cx = (rect.left * image.width).round().clamp(0, image.width - 1);
      final cy = (rect.top * image.height).round().clamp(0, image.height - 1);
      final cw = math.max(
        1,
        ((rect.right - rect.left) * image.width)
            .round()
            .clamp(1, image.width - cx),
      );
      final ch = math.max(
        1,
        ((rect.bottom - rect.top) * image.height)
            .round()
            .clamp(1, image.height - cy),
      );
      image = img.copyCrop(image, x: cx, y: cy, width: cw, height: ch);
    } else if (params.cropMarginPercent > 0) {
      final margin = params.cropMarginPercent.clamp(0, 40) / 100.0;
      final dx = (image.width * margin / 2).round();
      final dy = (image.height * margin / 2).round();
      final w = (image.width - dx * 2).clamp(1, image.width);
      final h = (image.height - dy * 2).clamp(1, image.height);
      image = img.copyCrop(image, x: dx, y: dy, width: w, height: h);
    } else if (params.cropAspect.ratio != null) {
      image = _centerCropAspect(image, params.cropAspect.ratio!);
    }

    if (params.resizeMaxDim != null && params.resizeMaxDim! > 0) {
      image = _fitWithin(image, params.resizeMaxDim!);
    }

    final brightness = params.brightness.clamp(0.3, 1.8);
    final contrast = params.contrast.clamp(0.4, 1.8);
    final saturation = params.saturation.clamp(0.0, 2.0);
    final exposureMul = math.pow(2.0, params.exposure.clamp(-1.0, 1.0)).toDouble();
    final temp = params.temperature.clamp(-1.0, 1.0);

    final needsColorPass = (brightness - 1.0).abs() > 0.01 ||
        (contrast - 1.0).abs() > 0.01 ||
        (saturation - 1.0).abs() > 0.01 ||
        (exposureMul - 1.0).abs() > 0.01 ||
        temp.abs() > 0.01 ||
        params.filter != ImageFilterPreset.none;

    if (needsColorPass) {
      image = img.adjustColor(
        image,
        brightness: (brightness * exposureMul).clamp(0.25, 2.2),
        contrast: contrast,
        saturation: saturation,
      );
      if (temp.abs() > 0.01) {
        image = _applyTemperature(image, temp);
      }
      image = _applyPresetFilter(image, params.filter);
    }

    if (params.sharpen > 0.02) {
      final s = params.sharpen.clamp(0.0, 1.0);
      image = img.convolution(
        image,
        filter: [0, -1, 0, -1, 5, -1, 0, -1, 0],
        amount: s,
      );
    }

    if (params.blurRadius > 0) {
      image = img.gaussianBlur(image, radius: params.blurRadius.clamp(1, 20));
    }

    if (params.vignette > 0.02) {
      image = img.vignette(
        image,
        start: 0.35,
        end: 0.9,
        amount: params.vignette.clamp(0.0, 1.0),
      );
    }

    if (params.grain > 0.02) {
      image = img.noise(
        image,
        (params.grain * 24).clamp(1, 24),
        type: img.NoiseType.gaussian,
      );
    }

    if (params.strokes.isNotEmpty) {
      image = _applyStrokes(image, params.strokes);
    }

    if (params.shapes.isNotEmpty) {
      image = _applyShapes(image, params.shapes);
    }

    if (params.texts.isNotEmpty) {
      image = _applyTexts(image, params.texts);
    }

    if (params.stripExif) {
      image.exif.directories.clear();
      image.exif.thumbnailData = null;
    }

    return _encode(image, format: format, quality: jpegQuality);
  }

  /// Compresses image trying to reach <= [targetBytes] by adjusting quality and scale.
  static Uint8List exportToTargetSizeBytes({
    required Uint8List sourceBytes,
    required ImageEditParams params,
    ImageExportFormat format = ImageExportFormat.jpeg,
    required int targetBytes,
  }) {
    final safeTarget = math.max(8 * 1024, targetBytes);
    if (format != ImageExportFormat.png) {
      var low = 12;
      var high = 96;
      Uint8List best = applyEdits(
        sourceBytes: sourceBytes,
        params: params,
        format: format,
        jpegQuality: low,
      );
      if (best.length <= safeTarget) {
        while (low <= high) {
          final mid = (low + high) ~/ 2;
          final candidate = applyEdits(
            sourceBytes: sourceBytes,
            params: params,
            format: format,
            jpegQuality: mid,
          );
          if (candidate.length <= safeTarget) {
            best = candidate;
            low = mid + 1;
          } else {
            high = mid - 1;
          }
        }
        return best;
      }
    }

    // PNG or quality floor still exceeded targetBytes -> scale down dimensions.
    var maxDim = params.resizeMaxDim ?? 2048;
    var candidate = applyEdits(
      sourceBytes: sourceBytes,
      params: params,
      format: format,
      jpegQuality: 30,
    );
    while (candidate.length > safeTarget && maxDim > 256) {
      maxDim = (maxDim * 0.72).round();
      candidate = applyEdits(
        sourceBytes: sourceBytes,
        params: params.copyWith(resizeMaxDim: maxDim),
        format: format,
        jpegQuality: 28,
      );
    }
    return candidate;
  }

  static img.Image _centerCropAspect(img.Image image, double targetRatio) {
    final currentRatio = image.width / image.height;
    if ((currentRatio - targetRatio).abs() < 0.01) return image;
    int cw;
    int ch;
    if (currentRatio > targetRatio) {
      ch = image.height;
      cw = math.max(1, (ch * targetRatio).round());
    } else {
      cw = image.width;
      ch = math.max(1, (cw / targetRatio).round());
    }
    final cx = ((image.width - cw) / 2).round();
    final cy = ((image.height - ch) / 2).round();
    return img.copyCrop(image, x: cx, y: cy, width: cw, height: ch);
  }

  static img.Image _applyTemperature(img.Image image, double temp) {
    final shift = (temp * 34).round();
    for (final pixel in image) {
      pixel
        ..r = (pixel.r + shift).clamp(0, 255)
        ..b = (pixel.b - shift).clamp(0, 255);
    }
    return image;
  }

  static img.Image _applyPresetFilter(
    img.Image image,
    ImageFilterPreset preset,
  ) {
    switch (preset) {
      case ImageFilterPreset.none:
        return image;
      case ImageFilterPreset.grayscale:
        return img.grayscale(image);
      case ImageFilterPreset.sepia:
        return img.sepia(image);
      case ImageFilterPreset.invert:
        return img.invert(image);
      case ImageFilterPreset.warm:
        for (final pixel in image) {
          pixel
            ..r = (pixel.r + 18).clamp(0, 255)
            ..g = (pixel.g + 6).clamp(0, 255)
            ..b = (pixel.b - 14).clamp(0, 255);
        }
        return image;
      case ImageFilterPreset.cool:
        for (final pixel in image) {
          pixel
            ..r = (pixel.r - 14).clamp(0, 255)
            ..g = (pixel.g + 4).clamp(0, 255)
            ..b = (pixel.b + 20).clamp(0, 255);
        }
        return image;
      case ImageFilterPreset.vivid:
        return img.adjustColor(image, saturation: 1.45, contrast: 1.15);
      case ImageFilterPreset.noir:
        return img.adjustColor(img.grayscale(image), contrast: 1.35);
      case ImageFilterPreset.faded:
        final res = img.adjustColor(image, saturation: 0.72, contrast: 0.84);
        for (final pixel in res) {
          pixel
            ..r = (pixel.r * 0.92 + 18).clamp(0, 255)
            ..g = (pixel.g * 0.92 + 16).clamp(0, 255)
            ..b = (pixel.b * 0.92 + 22).clamp(0, 255);
        }
        return res;
    }
  }

  static img.Image _applyStrokes(
    img.Image image,
    List<ImageStrokeOverlay> strokes,
  ) {
    final baseDim = math.min(image.width, image.height);
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final radiusPx = math.max(2, (stroke.widthFraction * baseDim / 2).round());
      if (stroke.isBlurErase) {
        final blurred = img.gaussianBlur(
          img.Image.from(image),
          radius: stroke.blurRadius.clamp(4, 24),
        );
        _copyBrushRegion(image, blurred, stroke.points, radiusPx);
      } else {
        final c = _argbToImgColor(stroke.argbColor);
        if (stroke.points.length == 1) {
          final p = stroke.points.first;
          img.fillCircle(
            image,
            x: (p.x * (image.width - 1)).round(),
            y: (p.y * (image.height - 1)).round(),
            radius: radiusPx,
            color: c,
          );
        } else {
          for (var i = 0; i < stroke.points.length - 1; i++) {
            final a = stroke.points[i];
            final b = stroke.points[i + 1];
            img.drawLine(
              image,
              x1: (a.x * (image.width - 1)).round(),
              y1: (a.y * (image.height - 1)).round(),
              x2: (b.x * (image.width - 1)).round(),
              y2: (b.y * (image.height - 1)).round(),
              color: c,
              thickness: radiusPx * 2,
              antialias: true,
            );
          }
        }
      }
    }
    return image;
  }

  static void _copyBrushRegion(
    img.Image target,
    img.Image blurred,
    List<ImageStrokePoint> points,
    int radiusPx,
  ) {
    final r2 = radiusPx * radiusPx;
    void stamp(int cx, int cy) {
      final minX = math.max(0, cx - radiusPx);
      final maxX = math.min(target.width - 1, cx + radiusPx);
      final minY = math.max(0, cy - radiusPx);
      final maxY = math.min(target.height - 1, cy + radiusPx);
      for (var y = minY; y <= maxY; y++) {
        final dy = y - cy;
        for (var x = minX; x <= maxX; x++) {
          final dx = x - cx;
          if (dx * dx + dy * dy <= r2) {
            target.setPixel(x, y, blurred.getPixel(x, y));
          }
        }
      }
    }

    for (var i = 0; i < points.length; i++) {
      final x1 = (points[i].x * (target.width - 1)).round();
      final y1 = (points[i].y * (target.height - 1)).round();
      stamp(x1, y1);
      if (i + 1 < points.length) {
        final x2 = (points[i + 1].x * (target.width - 1)).round();
        final y2 = (points[i + 1].y * (target.height - 1)).round();
        final dx = x2 - x1;
        final dy = y2 - y1;
        final dist = math.max(1, math.sqrt(dx * dx + dy * dy).round());
        final step = math.max(1, radiusPx ~/ 2);
        for (var d = step; d < dist; d += step) {
          final t = d / dist;
          stamp((x1 + (x2 - x1) * t).round(), (y1 + (y2 - y1) * t).round());
        }
      }
    }
  }

  static img.Image _applyShapes(
    img.Image image,
    List<ImageShapeOverlay> shapes,
  ) {
    final baseDim = math.min(image.width, image.height);
    for (final s in shapes) {
      final x1 = (s.x1 * (image.width - 1)).round();
      final y1 = (s.y1 * (image.height - 1)).round();
      final x2 = (s.x2 * (image.width - 1)).round();
      final y2 = (s.y2 * (image.height - 1)).round();
      final t = math.max(2, (s.strokeWidthFraction * baseDim).round());
      final c = _argbToImgColor(s.argbColor);

      switch (s.kind) {
        case ImageShapeKind.rect:
          img.drawRect(
            image,
            x1: math.min(x1, x2),
            y1: math.min(y1, y2),
            x2: math.max(x1, x2),
            y2: math.max(y1, y2),
            color: c,
            thickness: t,
          );
        case ImageShapeKind.circle:
          final cx = ((x1 + x2) / 2).round();
          final cy = ((y1 + y2) / 2).round();
          final dx = x2 - x1;
          final dy = y2 - y1;
          final rad = math.max(6, (math.sqrt(dx * dx + dy * dy) / 2).round());
          img.drawCircle(image, x: cx, y: cy, radius: rad, color: c, antialias: true);
        case ImageShapeKind.arrow:
          img.drawLine(
            image,
            x1: x1,
            y1: y1,
            x2: x2,
            y2: y2,
            color: c,
            thickness: t,
            antialias: true,
          );
          final angle = math.atan2(y2 - y1, x2 - x1);
          final headLen = math.max(12, t * 4);
          for (final delta in const [-0.55, 0.55]) {
            final hx = (x2 - headLen * math.cos(angle + delta)).round();
            final hy = (y2 - headLen * math.sin(angle + delta)).round();
            img.drawLine(
              image,
              x1: x2,
              y1: y2,
              x2: hx,
              y2: hy,
              color: c,
              thickness: t,
              antialias: true,
            );
          }
      }
    }
    return image;
  }

  static img.Image _applyTexts(img.Image image, List<ImageTextOverlay> texts) {
    for (final t in texts) {
      if (t.text.trim().isEmpty) continue;
      final x = (t.x * (image.width - 1)).round().clamp(0, image.width - 1);
      final y = (t.y * (image.height - 1)).round().clamp(0, image.height - 1);
      img.drawString(
        image,
        t.text,
        font: t.large ? img.arial48 : img.arial24,
        x: x,
        y: y,
        color: _argbToImgColor(t.argbColor),
      );
    }
    return image;
  }

  static Uint8List _encode(
    img.Image image, {
    required ImageExportFormat format,
    required int quality,
  }) {
    final q = quality.clamp(10, 100);
    return switch (format) {
      ImageExportFormat.jpeg => Uint8List.fromList(img.encodeJpg(image, quality: q)),
      ImageExportFormat.png => Uint8List.fromList(img.encodePng(image)),
      ImageExportFormat.webp => Uint8List.fromList(
        img.WebPEncoder(lossless: false, quality: q).encode(image),
      ),
    };
  }

  static img.Image _fitWithin(img.Image image, int maxDim) {
    if (image.width <= maxDim && image.height <= maxDim) return image;
    if (image.width >= image.height) {
      return img.copyResize(image, width: maxDim);
    }
    return img.copyResize(image, height: maxDim);
  }

  static img.Color _argbToImgColor(int argb) {
    final a = (argb >> 24) & 0xFF;
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    return img.ColorRgba8(r, g, b, a);
  }

  static int _rgbaToArgb(int r, int g, int b, int a) =>
      ((a & 0xFF) << 24) | ((r & 0xFF) << 16) | ((g & 0xFF) << 8) | (b & 0xFF);

  static Future<({Uint8List preview, ImageExifSummary exif})>
      preparePreviewInIsolate(
    Uint8List sourceBytes, {
    int maxPreviewDim = 840,
  }) {
    final safeBytes = Uint8List.fromList(sourceBytes);
    return Isolate.run(() => _workerPreparePreview(safeBytes, maxPreviewDim));
  }

  static Future<Uint8List> applyEditsInIsolate({
    required Uint8List sourceBytes,
    required ImageEditParams params,
    required ImageExportFormat format,
    int jpegQuality = 90,
  }) {
    final safeBytes = Uint8List.fromList(sourceBytes);
    return Isolate.run(
      () => _workerApplyEdits(safeBytes, params, format, jpegQuality),
    );
  }

  static Future<Uint8List> exportToTargetSizeInIsolate({
    required Uint8List sourceBytes,
    required ImageEditParams params,
    required ImageExportFormat format,
    required int targetBytes,
  }) {
    final safeBytes = Uint8List.fromList(sourceBytes);
    return Isolate.run(
      () => _workerExportTargetSize(safeBytes, params, format, targetBytes),
    );
  }

  static Future<int?> samplePixelInIsolate(
    Uint8List sourceBytes,
    double normX,
    double normY,
  ) {
    final safeBytes = Uint8List.fromList(sourceBytes);
    return Isolate.run(() => _workerSamplePixel(safeBytes, normX, normY));
  }
}

({Uint8List preview, ImageExifSummary exif}) _workerPreparePreview(
  Uint8List sourceBytes,
  int maxPreviewDim,
) {
  final preview = ImageEditorProcessor.buildDownsampledPreview(
    sourceBytes,
    maxPreviewDim: maxPreviewDim,
  );
  final exif = ImageEditorProcessor.inspectImageInfo(sourceBytes);
  return (preview: preview, exif: exif);
}

Uint8List _workerApplyEdits(
  Uint8List sourceBytes,
  ImageEditParams params,
  ImageExportFormat format,
  int jpegQuality,
) {
  return ImageEditorProcessor.applyEdits(
    sourceBytes: sourceBytes,
    params: params,
    format: format,
    jpegQuality: jpegQuality,
  );
}

Uint8List _workerExportTargetSize(
  Uint8List sourceBytes,
  ImageEditParams params,
  ImageExportFormat format,
  int targetBytes,
) {
  return ImageEditorProcessor.exportToTargetSizeBytes(
    sourceBytes: sourceBytes,
    params: params,
    format: format,
    targetBytes: targetBytes,
  );
}

int? _workerSamplePixel(Uint8List sourceBytes, double normX, double normY) {
  return ImageEditorProcessor.sampleNormalizedPixel(sourceBytes, normX, normY);
}
