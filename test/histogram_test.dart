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
      final histograms = computeRgbHistograms(Uint8List(0));

      expect(histograms.length, 3);
      for (final hist in histograms) {
        expect(hist.every((c) => c == 0), isTrue);
      }
    });

    test('skips alpha channel', () {
      final pixels = Uint8List.fromList([
        100, 100, 100, 255,
        100, 100, 100, 0,
      ]);
      final histograms = computeRgbHistograms(pixels);
      expect(histograms[0][100], 2);
      expect(histograms[1][100], 2);
      expect(histograms[2][100], 2);
    });

    test('all same color produces single spike', () {
      final pixels = Uint8List.fromList([
        42, 42, 42, 255,
        42, 42, 42, 255,
        42, 42, 42, 255,
        42, 42, 42, 255,
      ]);
      final histograms = computeRgbHistograms(pixels);

      for (final hist in histograms) {
        expect(hist[42], 4);
        expect(hist.reduce((a, b) => a + b), 4);
      }
    });

    test('extreme channel values 0 and 255', () {
      final pixels = Uint8List.fromList([0, 255, 0, 255]);
      final histograms = computeRgbHistograms(pixels);
      expect(histograms[0][0], 1);
      expect(histograms[1][255], 1);
      expect(histograms[2][0], 1);
    });
  });

  group('transformHistograms', () {
    test('identity transform preserves histograms', () {
      final pixels = Uint8List.fromList([100, 150, 200, 255]);
      final histograms = computeRgbHistograms(pixels);
      final result = transformHistograms(
        histograms,
        [1.0, 1.0, 1.0],
        [0.0, 0.0, 0.0],
      );
      expect(result[0][100], 1);
      expect(result[1][150], 1);
      expect(result[2][200], 1);
    });

    // Data-driven: (description, inputBin, count, scale, offset, expectedBin)
    for (final (desc, inputBin, count, scale, offset, expectedBin) in [
      ('offset shifts bins', 100, 5, 1.0, 10.0, 110),
      ('scale stretches bins', 50, 3, 2.0, 0.0, 100),
      ('clamps to 0-255 range', 200, 2, 2.0, 0.0, 255),
      ('negative scale mirrors bins', 200, 10, -1.0, 255.0, 55),
    ]) {
      test(desc, () {
        final histograms = List.generate(3, (_) => List.filled(256, 0));
        histograms[0][inputBin] = count;
        final result = transformHistograms(
          histograms,
          [scale, 1.0, 1.0],
          [offset, 0.0, 0.0],
        );
        expect(result[0][expectedBin], count);
        if (expectedBin != inputBin) {
          expect(result[0][inputBin], 0);
        }
      });
    }

    test('accumulates counts at same output bin', () {
      final histograms = List.generate(3, (_) => List.filled(256, 0));
      histograms[0][10] = 3;
      histograms[0][11] = 4;
      final result = transformHistograms(
        histograms,
        [0.5, 1.0, 1.0],
        [0.0, 0.0, 0.0],
      );
      // 0.5*10 = 5, 0.5*11 = 5.5 → 6
      expect(result[0][5], 3);
      expect(result[0][6], 4);
    });
  });

  group('computeBrightnessHistogram', () {
    test('returns 256 bins', () {
      final pixels = Uint8List.fromList([100, 100, 100, 255]);
      expect(computeBrightnessHistogram(pixels).length, 256);
    });

    // Data-driven: (description, r, g, b, expectedBin)
    for (final (desc, r, g, b, expectedBin) in [
      ('single pixel maps to correct brightness', 90, 120, 150, 120),
      ('white pixel maps to 255', 255, 255, 255, 255),
      ('black pixel maps to 0', 0, 0, 0, 0),
    ]) {
      test(desc, () {
        final pixels = Uint8List.fromList([r, g, b, 255]);
        final histogram = computeBrightnessHistogram(pixels);
        expect(histogram[expectedBin], 1);
      });
    }

    test('handles empty buffer', () {
      final histogram = computeBrightnessHistogram(Uint8List(0));
      expect(histogram.every((c) => c == 0), isTrue);
    });

    test('integer division rounding', () {
      // (1+1+1)~/3 = 1, (2+2+1)~/3 = 1, (254+254+254)~/3 = 254
      final pixels = Uint8List.fromList([
        1, 1, 1, 255,
        2, 2, 1, 255,
        254, 254, 254, 255,
      ]);
      final histogram = computeBrightnessHistogram(pixels);
      expect(histogram[1], 2); // both map to bin 1
      expect(histogram[254], 1);
    });

    test('multiple pixels accumulate correctly', () {
      final pixels = Uint8List.fromList([
        60, 60, 60, 255,
        60, 60, 60, 255,
        90, 90, 90, 255,
      ]);
      final histogram = computeBrightnessHistogram(pixels);
      expect(histogram[60], 2);
      expect(histogram[90], 1);
    });
  });
}
