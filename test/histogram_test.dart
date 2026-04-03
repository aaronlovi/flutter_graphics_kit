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

    test('skips alpha channel', () {
      // Two pixels with different alpha
      final pixels = Uint8List.fromList([
        100, 100, 100, 255,
        100, 100, 100, 0,
      ]);
      final histograms = computeRgbHistograms(pixels);
      // Both pixels have same RGB → count should be 2 for each channel
      expect(histograms[0][100], 2);
      expect(histograms[1][100], 2);
      expect(histograms[2][100], 2);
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

  group('computeRgbHistograms — edge cases', () {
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

    test('offset shifts bins', () {
      final histograms = List.generate(3, (_) => List.filled(256, 0));
      histograms[0][100] = 5;
      final result = transformHistograms(
        histograms,
        [1.0, 1.0, 1.0],
        [10.0, 0.0, 0.0],
      );
      // bin 100 → (1.0 * 100 + 10).round() = 110
      expect(result[0][110], 5);
      expect(result[0][100], 0);
    });

    test('scale stretches bins', () {
      final histograms = List.generate(3, (_) => List.filled(256, 0));
      histograms[0][50] = 3;
      final result = transformHistograms(
        histograms,
        [2.0, 1.0, 1.0],
        [0.0, 0.0, 0.0],
      );
      // bin 50 → (2.0 * 50 + 0).round() = 100
      expect(result[0][100], 3);
    });

    test('clamps to 0-255 range', () {
      final histograms = List.generate(3, (_) => List.filled(256, 0));
      histograms[0][200] = 2;
      final result = transformHistograms(
        histograms,
        [2.0, 1.0, 1.0],
        [0.0, 0.0, 0.0],
      );
      // bin 200 → (2.0 * 200).round() = 400 → clamped to 255
      expect(result[0][255], 2);
    });

    test('accumulates counts at same output bin', () {
      final histograms = List.generate(3, (_) => List.filled(256, 0));
      histograms[0][10] = 3;
      histograms[0][11] = 4;
      final result = transformHistograms(
        histograms,
        [0.5, 1.0, 1.0],
        [0.0, 0.0, 0.0],
      );
      // bin 10 → 5, bin 11 → 6 — both round to 5 and 6
      // Actually: 0.5*10 = 5, 0.5*11 = 5.5 → 6
      expect(result[0][5], 3);
      expect(result[0][6], 4);
    });
  });

  group('transformHistograms — edge cases', () {
    test('negative scale mirrors bins', () {
      final histograms = List.generate(3, (_) => List.filled(256, 0));
      histograms[0][200] = 10;
      final result = transformHistograms(
        histograms,
        [-1.0, 1.0, 1.0],
        [255.0, 0.0, 0.0],
      );
      // bin 200 → (-1 * 200 + 255).round() = 55
      expect(result[0][55], 10);
    });
  });

  group('computeBrightnessHistogram', () {
    test('single pixel maps to correct brightness', () {
      final pixels = Uint8List.fromList([90, 120, 150, 255]);
      final histogram = computeBrightnessHistogram(pixels);
      // brightness = (90 + 120 + 150) ~/ 3 = 120
      expect(histogram[120], 1);
    });

    test('returns 256 bins', () {
      final pixels = Uint8List.fromList([100, 100, 100, 255]);
      final histogram = computeBrightnessHistogram(pixels);
      expect(histogram.length, 256);
    });

    test('white pixel maps to 255', () {
      final pixels = Uint8List.fromList([255, 255, 255, 255]);
      final histogram = computeBrightnessHistogram(pixels);
      expect(histogram[255], 1);
    });

    test('black pixel maps to 0', () {
      final pixels = Uint8List.fromList([0, 0, 0, 255]);
      final histogram = computeBrightnessHistogram(pixels);
      expect(histogram[0], 1);
    });

    test('handles empty buffer', () {
      final pixels = Uint8List(0);
      final histogram = computeBrightnessHistogram(pixels);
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
        60, 60, 60, 255, // brightness = 60
        60, 60, 60, 255, // brightness = 60
        90, 90, 90, 255, // brightness = 90
      ]);
      final histogram = computeBrightnessHistogram(pixels);
      expect(histogram[60], 2);
      expect(histogram[90], 1);
    });
  });
}
