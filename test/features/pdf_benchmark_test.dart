import 'package:flutter_test/flutter_test.dart';

import '../../scripts/pdf_benchmark.dart' as bench;

void main() {
  test('PDF host pixel-transfer benchmark measures Raw RGBA vs PNG overhead',
      () async {
    final stats = await bench.runHostPixelTransferBenchmark(
      width: 1080,
      height: 1528,
    );
    // ignore: avoid_print
    print('PDF_BENCH_STATS=$stats');
    expect(stats['rawRgbaBytes'], 1080 * 1528 * 4);
    expect(stats['pngTotalMs'], greaterThan(0));
    expect(stats['rawRgbaDecodeMs'], greaterThanOrEqualTo(0));
  });
}
