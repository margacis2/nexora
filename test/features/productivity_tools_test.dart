import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nexora/features/productivity/calculator_screen.dart';
import 'package:nexora/features/productivity/converter_engine.dart';
import 'package:nexora/features/productivity/image_editor_processor.dart';

void main() {
  test('converter covers all 13 categories accurately', () {
    expect(ConverterEngine.categories.length, 13);

    expect(
      ConverterEngine.convert(
        categoryId: 'length',
        fromUnitId: 'km',
        toUnitId: 'm',
        value: 2.5,
      ),
      closeTo(2500.0, 1e-6),
    );
    expect(
      ConverterEngine.convert(
        categoryId: 'temperature',
        fromUnitId: 'c',
        toUnitId: 'f',
        value: 100,
      ),
      closeTo(212.0, 1e-6),
    );
    expect(
      ConverterEngine.convert(
        categoryId: 'temperature',
        fromUnitId: 'c',
        toUnitId: 'k',
        value: 0,
      ),
      closeTo(273.15, 1e-6),
    );
    expect(
      ConverterEngine.convert(
        categoryId: 'storage',
        fromUnitId: 'KiB',
        toUnitId: 'B',
        value: 4,
      ),
      closeTo(4096.0, 1e-6),
    );
    expect(
      ConverterEngine.convert(
        categoryId: 'pressure',
        fromUnitId: 'atm',
        toUnitId: 'kpa',
        value: 1,
      ),
      closeTo(101.325, 1e-6),
    );
  });

  test('calculator evaluates precedence, parentheses, and scientific functions',
      () {
    expect(CalculatorEngine.evaluate('2 + 3 * 4'), closeTo(14.0, 1e-9));
    expect(CalculatorEngine.evaluate('(2 + 3) * 4'), closeTo(20.0, 1e-9));
    expect(CalculatorEngine.evaluate('sqrt(144) + 2^3'), closeTo(20.0, 1e-9));
    expect(CalculatorEngine.evaluate('sin(90) + cos(0)'), closeTo(2.0, 1e-9));
    expect(() => CalculatorEngine.evaluate('5 / 0'), throwsFormatException);
  });

  test('image editor downsamples, rotates, crops, filters, and converts formats',
      () {
    final source = img.Image(width: 1200, height: 800);
    img.fill(source, color: img.ColorRgb8(200, 100, 50));
    final sourceBytes = Uint8List.fromList(img.encodePng(source));

    final previewBytes = ImageEditorProcessor.buildDownsampledPreview(
      sourceBytes,
      maxPreviewDim: 400,
    );
    final decodedPreview = img.decodeImage(previewBytes)!;
    expect(decodedPreview.width, 400);

    final editedJpg = ImageEditorProcessor.applyEdits(
      sourceBytes: sourceBytes,
      params: const ImageEditParams(
        rotateTurns: 1,
        cropMarginPercent: 10,
        filter: ImageFilterPreset.grayscale,
        resizeMaxDim: 500,
      ),
      format: ImageExportFormat.jpeg,
      jpegQuality: 80,
    );
    final decodedOut = img.decodeImage(editedJpg)!;
    expect(decodedOut.height, lessThanOrEqualTo(500));
    expect(decodedOut.width, lessThanOrEqualTo(500));
  });
}
