import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  group('computeRgbHistograms', () {
    test('counts pixel values correctly', () {
      // 2x1 image: pixel 1 = (255, 0, 128, 255), pixel 2 = (255, 128, 0, 255)
      final pixels = Uint8List.fromList([
        255, 0, 128, 255,
        255, 128, 0, 255,
      ]);
      final histograms = computeRgbHistograms(pixels);

      expect(histograms.length, 3);
      expect(histograms[0][255], 2); // Red: both pixels are 255
      expect(histograms[1][0], 1); // Green: one pixel is 0
      expect(histograms[1][128], 1); // Green: one pixel is 128
      expect(histograms[2][128], 1); // Blue: one pixel is 128
      expect(histograms[2][0], 1); // Blue: one pixel is 0
    });

    test('returns 256 bins per channel', () {
      final pixels = Uint8List.fromList([100, 150, 200, 255]);
      final histograms = computeRgbHistograms(pixels);

      for (final hist in histograms) {
        expect(hist.length, 256);
      }
    });

    test('handles empty buffer', () {
      final pixels = Uint8List(0);
      final histograms = computeRgbHistograms(pixels);

      expect(histograms.length, 3);
      for (final hist in histograms) {
        expect(hist.every((c) => c == 0), isTrue);
      }
    });

    test('all same color produces single spike', () {
      // 4 pixels all (42, 42, 42, 255)
      final pixels = Uint8List.fromList([
        42, 42, 42, 255,
        42, 42, 42, 255,
        42, 42, 42, 255,
        42, 42, 42, 255,
      ]);
      final histograms = computeRgbHistograms(pixels);

      for (final hist in histograms) {
        expect(hist[42], 4);
        final total = hist.reduce((a, b) => a + b);
        expect(total, 4);
      }
    });
  });
}
