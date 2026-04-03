import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Creates a pixel buffer filled with a single RGBA color.
Uint8List _makeBuffer(int width, int height, int r, int g, int b, int a) {
  final pixels = Uint8List(width * height * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    pixels[i] = r;
    pixels[i + 1] = g;
    pixels[i + 2] = b;
    pixels[i + 3] = a;
  }
  return pixels;
}

/// Gets the RGBA values at pixel (x, y).
List<int> _getPixelAt(Uint8List pixels, int width, int x, int y) {
  final offset = (y * width + x) * 4;
  return [pixels[offset], pixels[offset + 1], pixels[offset + 2], pixels[offset + 3]];
}

void main() {
  group('gridWarpPixels', () {
    test('identity grid preserves image', () {
      const w = 4, h = 4, cols = 2, rows = 2;
      final pixels = _makeBuffer(w, h, 100, 150, 200, 255);

      // Build identity grid: control points at their natural positions
      final gridW = cols + 1;
      final gridH = rows + 1;
      final controlX = List<double>.filled(gridW * gridH, 0);
      final controlY = List<double>.filled(gridW * gridH, 0);
      for (var r = 0; r < gridH; r++) {
        for (var c = 0; c < gridW; c++) {
          controlX[r * gridW + c] = c * w / cols;
          controlY[r * gridW + c] = r * h / rows;
        }
      }

      final result = gridWarpPixels(pixels, w, h, controlX, controlY, cols, rows);
      expect(result.length, w * h * 4);
      // Interior pixel should be close to original
      final p = _getPixelAt(result, w, 1, 1);
      expect(p[0], closeTo(100, 5));
      expect(p[1], closeTo(150, 5));
      expect(p[2], closeTo(200, 5));
    });

    test('output has same dimensions as input', () {
      const w = 6, h = 6, cols = 3, rows = 3;
      final pixels = _makeBuffer(w, h, 50, 50, 50, 255);

      final gridW = cols + 1;
      final gridH = rows + 1;
      final controlX = List<double>.filled(gridW * gridH, 0);
      final controlY = List<double>.filled(gridW * gridH, 0);
      for (var r = 0; r < gridH; r++) {
        for (var c = 0; c < gridW; c++) {
          controlX[r * gridW + c] = c * w / cols;
          controlY[r * gridW + c] = r * h / rows;
        }
      }

      final result = gridWarpPixels(pixels, w, h, controlX, controlY, cols, rows);
      expect(result.length, w * h * 4);
    });

    test('out-of-bounds mapping fills with white', () {
      const w = 4, h = 4, cols = 1, rows = 1;
      final pixels = _makeBuffer(w, h, 0, 0, 0, 255);

      // Shift all control points far outside the image
      final gridW = cols + 1;
      final gridH = rows + 1;
      final controlX = List<double>.filled(gridW * gridH, -1000.0);
      final controlY = List<double>.filled(gridW * gridH, -1000.0);

      final result = gridWarpPixels(pixels, w, h, controlX, controlY, cols, rows);
      // All pixels should be white (out of bounds)
      final p = _getPixelAt(result, w, 2, 2);
      expect(p[0], 255);
      expect(p[1], 255);
      expect(p[2], 255);
    });

    test('displaced corner shifts content', () {
      const w = 10, h = 10, cols = 1, rows = 1;
      final pixels = _makeBuffer(w, h, 0, 0, 0, 255);
      // Make the right side white
      for (var y = 0; y < h; y++) {
        for (var x = w ~/ 2; x < w; x++) {
          final i = (y * w + x) * 4;
          pixels[i] = 255;
          pixels[i + 1] = 255;
          pixels[i + 2] = 255;
        }
      }

      // Identity control points
      final controlX = [0.0, w.toDouble(), 0.0, w.toDouble()];
      final controlY = [0.0, 0.0, h.toDouble(), h.toDouble()];
      final identity = gridWarpPixels(pixels, w, h, controlX, controlY, cols, rows);

      // Shift top-left inward by (3, 3)
      final shiftedX = [3.0, w.toDouble(), 0.0, w.toDouble()];
      final shiftedY = [3.0, 0.0, h.toDouble(), h.toDouble()];
      final warped = gridWarpPixels(pixels, w, h, shiftedX, shiftedY, cols, rows);

      // The warped result should differ from the identity
      var differences = 0;
      for (var i = 0; i < identity.length; i++) {
        if (identity[i] != warped[i]) differences++;
      }
      expect(differences, greaterThan(0));
    });

    test('1x1 grid works', () {
      const w = 4, h = 4, cols = 1, rows = 1;
      final pixels = _makeBuffer(w, h, 80, 80, 80, 255);

      final controlX = [0.0, w.toDouble(), 0.0, w.toDouble()];
      final controlY = [0.0, 0.0, h.toDouble(), h.toDouble()];

      final result = gridWarpPixels(pixels, w, h, controlX, controlY, cols, rows);
      expect(result.length, w * h * 4);
    });
  });
}
