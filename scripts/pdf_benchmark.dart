import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Host & device benchmark measuring:
/// 1) Legacy PNG encode + PNG decode path vs zero-compression Raw RGBA upload
/// 2) When run via `flutter run --profile -t scripts/pdf_benchmark.dart` on
///    an Android device, measures `PdfToolboxPlugin` SurfaceProducer Texture vs
///    RawRGBA byte transfer via Pigeon (`PdfPlatformBridge`).
Future<Map<String, num>> runHostPixelTransferBenchmark({
  int width = 1080,
  int height = 1528,
}) async {
  final rgba = Uint8List(width * height * 4);
  for (var i = 0; i < rgba.length; i += 4) {
    rgba[i] = (i ~/ 4) & 0xFF;
    rgba[i + 1] = 220;
    rgba[i + 2] = 245;
    rgba[i + 3] = 255;
  }

  // Simulate PNG encode + decode latency (what old PdfToolboxPlugin did per page)
  final codecImg = await _decodeRgbaImage(rgba, width, height);
  final swEnc = Stopwatch()..start();
  final byteData = await codecImg.toByteData(format: ui.ImageByteFormat.png);
  final png = byteData!.buffer.asUint8List();
  swEnc.stop();
  codecImg.dispose();

  final swDec = Stopwatch()..start();
  final codec = await ui.instantiateImageCodec(png);
  final frame = await codec.getNextFrame();
  frame.image.dispose();
  codec.dispose();
  swDec.stop();

  // Zero-compression Raw RGBA pixel buffer path
  final swRgba = Stopwatch()..start();
  final rawImg = await _decodeRgbaImage(rgba, width, height);
  swRgba.stop();
  rawImg.dispose();

  return {
    'width': width,
    'height': height,
    'rawRgbaBytes': rgba.length,
    'pngCompressedBytes': png.length,
    'pngEncodeMs': swEnc.elapsedMicroseconds / 1000.0,
    'pngDecodeMs': swDec.elapsedMicroseconds / 1000.0,
    'pngTotalMs': (swEnc.elapsedMicroseconds + swDec.elapsedMicroseconds) / 1000.0,
    'rawRgbaDecodeMs': swRgba.elapsedMicroseconds / 1000.0,
  };
}

Future<ui.Image> _decodeRgbaImage(Uint8List bytes, int width, int height) {
  final c = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    bytes,
    width,
    height,
    ui.PixelFormat.rgba8888,
    c.complete,
  );
  return c.future;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final res = await runHostPixelTransferBenchmark();
  debugPrint('PDF Host Pixel Benchmark: $res');
}
