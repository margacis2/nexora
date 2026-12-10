import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/features/productivity/image_editor_processor.dart';
import 'package:nexora/features/productivity/image_editor_screen.dart';

import '../helpers/test_db.dart';

Uint8List _makeSamplePng({int width = 120, int height = 80}) {
  final canvas = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final isRightHalf = x >= width ~/ 2;
      canvas.setPixelRgba(
        x,
        y,
        isRightHalf ? 20 : 220,
        isRightHalf ? 180 : 60,
        isRightHalf ? 240 : 40,
        255,
      );
    }
  }
  return Uint8List.fromList(img.encodePng(canvas));
}

void main() {
  test('ImageEditorProcessor supports aspect crop, LUT filters, overlays & WebP export',
      () {
    final src = _makeSamplePng(width: 160, height: 100);
    final out = ImageEditorProcessor.applyEdits(
      sourceBytes: src,
      params: const ImageEditParams(
        cropAspect: ImageCropAspect.square,
        exposure: 0.25,
        temperature: 0.3,
        sharpen: 0.4,
        blurRadius: 1,
        vignette: 0.3,
        grain: 0.15,
        filter: ImageFilterPreset.vivid,
        strokes: [
          ImageStrokeOverlay(
            points: [ImageStrokePoint(0.2, 0.2), ImageStrokePoint(0.8, 0.8)],
          ),
          ImageStrokeOverlay(
            points: [ImageStrokePoint(0.1, 0.8), ImageStrokePoint(0.5, 0.8)],
            isBlurErase: true,
          ),
        ],
        shapes: [
          ImageShapeOverlay(
            kind: ImageShapeKind.arrow,
            x1: 0.1,
            y1: 0.1,
            x2: 0.9,
            y2: 0.9,
          ),
        ],
        texts: [
          ImageTextOverlay(text: 'NX', x: 0.15, y: 0.15, large: false),
        ],
        stripExif: true,
      ),
      format: ImageExportFormat.webp,
      jpegQuality: 80,
    );

    // RIFF....WEBP header
    expect(out.length > 16, isTrue);
    expect(String.fromCharCodes(out.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(out.sublist(8, 12)), 'WEBP');

    final decoded = img.decodeImage(out);
    expect(decoded, isNotNull);
    expect(decoded!.width, decoded.height); // 1:1 square aspect crop
    expect(decoded.exif.isEmpty, isTrue);
  });

  test('ImageEditorProcessor color eyedropper & target-size export work cleanly',
      () {
    final src = _makeSamplePng(width: 320, height: 240);

    final leftColor = ImageEditorProcessor.sampleNormalizedPixel(src, 0.1, 0.5);
    final rightColor = ImageEditorProcessor.sampleNormalizedPixel(src, 0.9, 0.5);
    expect(leftColor, isNotNull);
    expect(rightColor, isNotNull);
    expect(leftColor, isNot(equals(rightColor)));
    expect((leftColor! >> 16) & 0xFF, 220);

    final compressed = ImageEditorProcessor.exportToTargetSizeBytes(
      sourceBytes: src,
      params: const ImageEditParams(),
      format: ImageExportFormat.jpeg,
      targetBytes: 10 * 1024,
    );
    expect(compressed.length, lessThanOrEqualTo(10 * 1024));
    expect(img.decodeJpg(compressed), isNotNull);
  });

  testWidgets(
      'ImageEditorScreen in-app gallery hub renders at 320px dark/light and landscape',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await tester.runAsync(() => db.close());
    });

    Future<void> pumpViewport(Size size, ThemeMode mode) async {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: NexoraTheme.light(),
            darkTheme: NexoraTheme.dark(),
            themeMode: mode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const ImageEditorScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.text('Image Studio'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await pumpViewport(const Size(320, 640), ThemeMode.light);
    await pumpViewport(const Size(320, 640), ThemeMode.dark);
    await pumpViewport(const Size(800, 400), ThemeMode.dark);

    // Unmount widget cleanly before addTearDown closes Drift DB.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 40));
  });

  testWidgets(
      'ImageEditorScreen opens and processes image in top-level isolates without State capture',
      (tester) async {
    final db = createTestDatabase();
    final samplePng = _makeSamplePng(width: 200, height: 140);
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(() => db.close());
    });

    await tester.binding.setSurfaceSize(const Size(360, 720));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.dark(),
          home: ImageEditorScreen(
            initialImageBytes: samplePng,
            initialImageName: 'IsolateTest.png',
          ),
        ),
      ),
    );
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      if (find.text('IsolateTest.png').evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('IsolateTest.png'), findsOneWidget);
    expect(find.textContaining('Failed to open image'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('ImageEditorProcessor isolate helpers execute cleanly without UI capture',
      () async {
    final src = _makeSamplePng(width: 120, height: 80);
    final prep = await ImageEditorProcessor.preparePreviewInIsolate(
      src,
      maxPreviewDim: 64,
    );
    expect(prep.preview.isNotEmpty, isTrue);
    expect(prep.exif.width, 120);

    final out = await ImageEditorProcessor.applyEditsInIsolate(
      sourceBytes: prep.preview,
      params: const ImageEditParams(filter: ImageFilterPreset.grayscale),
      format: ImageExportFormat.png,
    );
    expect(out.isNotEmpty, isTrue);

    final pixel = await ImageEditorProcessor.samplePixelInIsolate(
      prep.preview,
      0.1,
      0.5,
    );
    expect(pixel, isNotNull);
  });
}
