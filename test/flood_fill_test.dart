import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

void main() {
  group('floodFill', () {
    test('fills entire uniform buffer', () {
      final pixels = makeBuffer(10, 10, 255, 255, 255, 255);
      floodFill(pixels,
          width: 10, height: 10, startX: 5, startY: 5,
          fillColor: 0xFFFF0000);
      expect(getPixelAt(pixels, 10, 0, 0), [255, 0, 0, 255]);
      expect(getPixelAt(pixels, 10, 9, 9), [255, 0, 0, 255]);
    });

    test('stops at boundary color', () {
      final pixels = makeBuffer(10, 10, 255, 255, 255, 255);
      drawVLine(pixels, 10, 5, 0, 9, 0, 0, 0, 255);

      floodFill(pixels,
          width: 10, height: 10, startX: 2, startY: 5,
          fillColor: 0xFFFF0000);

      expect(getPixelAt(pixels, 10, 0, 5), [255, 0, 0, 255]);
      expect(getPixelAt(pixels, 10, 4, 5), [255, 0, 0, 255]);
      expect(getPixelAt(pixels, 10, 5, 5), [0, 0, 0, 255]); // wall
      expect(getPixelAt(pixels, 10, 6, 5), [255, 255, 255, 255]); // right side
    });

    test('fills enclosed region', () {
      final pixels = makeBuffer(10, 10, 255, 255, 255, 255);
      drawHLine(pixels, 10, 2, 2, 7, 0, 0, 0, 255);
      drawHLine(pixels, 10, 7, 2, 7, 0, 0, 0, 255);
      drawVLine(pixels, 10, 2, 2, 7, 0, 0, 0, 255);
      drawVLine(pixels, 10, 7, 2, 7, 0, 0, 0, 255);

      floodFill(pixels,
          width: 10, height: 10, startX: 4, startY: 4,
          fillColor: 0xFF00FF00);

      expect(getPixelAt(pixels, 10, 4, 4), [0, 255, 0, 255]); // inside
      expect(getPixelAt(pixels, 10, 0, 0), [255, 255, 255, 255]); // outside
      expect(getPixelAt(pixels, 10, 2, 2), [0, 0, 0, 255]); // border
    });

    test('does nothing when fill color matches target', () {
      final pixels = makeBuffer(5, 5, 255, 0, 0, 255);
      floodFill(pixels,
          width: 5, height: 5, startX: 2, startY: 2,
          fillColor: 0xFFFF0000);
      expect(getPixelAt(pixels, 5, 2, 2), [255, 0, 0, 255]);
    });

    test('does nothing for out-of-bounds start', () {
      final pixels = makeBuffer(5, 5, 255, 255, 255, 255);
      floodFill(pixels,
          width: 5, height: 5, startX: -1, startY: 0,
          fillColor: 0xFFFF0000);
      floodFill(pixels,
          width: 5, height: 5, startX: 5, startY: 5,
          fillColor: 0xFFFF0000);
      expect(getPixelAt(pixels, 5, 0, 0), [255, 255, 255, 255]);
    });

    test('fills with tolerance', () {
      final pixels = makeBuffer(5, 5, 200, 200, 200, 255);
      final offset = (2 * 5 + 2) * 4;
      pixels[offset] = 210;
      pixels[offset + 1] = 195;
      pixels[offset + 2] = 205;

      floodFill(pixels,
          width: 5, height: 5, startX: 0, startY: 0,
          fillColor: 0xFFFF0000, tolerance: 15);

      expect(getPixelAt(pixels, 5, 0, 0), [255, 0, 0, 255]);
      expect(getPixelAt(pixels, 5, 2, 2), [255, 0, 0, 255]);
    });

    test('tolerance stops at sufficiently different pixels', () {
      final pixels = makeBuffer(5, 5, 200, 200, 200, 255);
      final offset = (2 * 5 + 2) * 4;
      pixels[offset] = 50;
      pixels[offset + 1] = 50;
      pixels[offset + 2] = 50;

      floodFill(pixels,
          width: 5, height: 5, startX: 0, startY: 0,
          fillColor: 0xFFFF0000, tolerance: 10);

      expect(getPixelAt(pixels, 5, 0, 0), [255, 0, 0, 255]);
      expect(getPixelAt(pixels, 5, 2, 2), [50, 50, 50, 255]);
    });

    test('does not fill diagonally connected regions', () {
      final pixels = makeBuffer(5, 5, 0, 0, 0, 255);
      // Two white pixels connected only diagonally
      for (final (x, y) in [(1, 1), (2, 2)]) {
        final i = (y * 5 + x) * 4;
        pixels[i] = 255;
        pixels[i + 1] = 255;
        pixels[i + 2] = 255;
      }

      floodFill(pixels,
          width: 5, height: 5, startX: 1, startY: 1,
          fillColor: 0xFFFF0000);

      expect(getPixelAt(pixels, 5, 1, 1), [255, 0, 0, 255]); // filled
      expect(getPixelAt(pixels, 5, 2, 2), [255, 255, 255, 255]); // not reached
    });

    test('fills through 1-pixel-wide corridor', () {
      final pixels = makeBuffer(10, 5, 255, 255, 255, 255);
      drawHLine(pixels, 10, 1, 0, 9, 0, 0, 0, 255);
      drawHLine(pixels, 10, 3, 0, 9, 0, 0, 0, 255);
      // Open gaps at x=5
      final gap1 = (1 * 10 + 5) * 4;
      pixels[gap1] = 255; pixels[gap1 + 1] = 255; pixels[gap1 + 2] = 255;
      final gap3 = (3 * 10 + 5) * 4;
      pixels[gap3] = 255; pixels[gap3 + 1] = 255; pixels[gap3 + 2] = 255;

      floodFill(pixels,
          width: 10, height: 5, startX: 0, startY: 0,
          fillColor: 0xFFFF0000);

      expect(getPixelAt(pixels, 10, 0, 0), [255, 0, 0, 255]);
      expect(getPixelAt(pixels, 10, 5, 1), [255, 0, 0, 255]);
      expect(getPixelAt(pixels, 10, 5, 2), [255, 0, 0, 255]);
    });

    test('tolerance applies per-channel including alpha', () {
      final pixels = makeBuffer(3, 1, 100, 100, 100, 255);
      pixels[4 + 3] = 200; // pixel 1: alpha = 200

      // Low tolerance: alpha diff |255-200| = 55 > 5 → stops
      final low = Uint8List.fromList(pixels);
      floodFill(low,
          width: 3, height: 1, startX: 0, startY: 0,
          fillColor: 0xFFFF0000, tolerance: 5);
      expect(getPixelAt(low, 3, 0, 0), [255, 0, 0, 255]);
      expect(low[4], 100); // pixel 1 NOT filled

      // High tolerance: 55 < 60 → fills through
      final high = Uint8List.fromList(pixels);
      floodFill(high,
          width: 3, height: 1, startX: 0, startY: 0,
          fillColor: 0xFFFF0000, tolerance: 60);
      expect(getPixelAt(high, 3, 1, 0), [255, 0, 0, 255]);
    });

    test('fills single pixel', () {
      final pixels = makeBuffer(1, 1, 255, 255, 255, 255);
      floodFill(pixels,
          width: 1, height: 1, startX: 0, startY: 0,
          fillColor: 0xFFFF0000);
      expect(getPixelAt(pixels, 1, 0, 0), [255, 0, 0, 255]);
    });
  });
}
