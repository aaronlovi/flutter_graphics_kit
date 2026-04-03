import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Creates a pixel buffer filled with a single color.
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

/// Gets the RGBA values at a pixel.
List<int> _getPixel(Uint8List pixels, int width, int x, int y) {
  final offset = (y * width + x) * 4;
  return [pixels[offset], pixels[offset + 1], pixels[offset + 2], pixels[offset + 3]];
}

/// Draws a horizontal line in the pixel buffer.
void _drawHLine(Uint8List pixels, int width, int y, int x1, int x2,
    int r, int g, int b, int a) {
  for (var x = x1; x <= x2; x++) {
    final offset = (y * width + x) * 4;
    pixels[offset] = r;
    pixels[offset + 1] = g;
    pixels[offset + 2] = b;
    pixels[offset + 3] = a;
  }
}

/// Draws a vertical line in the pixel buffer.
void _drawVLine(Uint8List pixels, int width, int x, int y1, int y2,
    int r, int g, int b, int a) {
  for (var y = y1; y <= y2; y++) {
    final offset = (y * width + x) * 4;
    pixels[offset] = r;
    pixels[offset + 1] = g;
    pixels[offset + 2] = b;
    pixels[offset + 3] = a;
  }
}

void main() {
  group('floodFill', () {
    test('fills entire uniform buffer', () {
      final pixels = _makeBuffer(10, 10, 255, 255, 255, 255);
      floodFill(pixels,
          width: 10, height: 10, startX: 5, startY: 5,
          fillColor: 0xFFFF0000);
      expect(_getPixel(pixels, 10, 0, 0), [255, 0, 0, 255]);
      expect(_getPixel(pixels, 10, 9, 9), [255, 0, 0, 255]);
    });

    test('stops at boundary color', () {
      final pixels = _makeBuffer(10, 10, 255, 255, 255, 255);
      // Draw a black vertical wall at x=5.
      _drawVLine(pixels, 10, 5, 0, 9, 0, 0, 0, 255);

      floodFill(pixels,
          width: 10, height: 10, startX: 2, startY: 5,
          fillColor: 0xFFFF0000);

      // Left side should be filled.
      expect(_getPixel(pixels, 10, 0, 5), [255, 0, 0, 255]);
      expect(_getPixel(pixels, 10, 4, 5), [255, 0, 0, 255]);
      // Wall should remain.
      expect(_getPixel(pixels, 10, 5, 5), [0, 0, 0, 255]);
      // Right side should remain white.
      expect(_getPixel(pixels, 10, 6, 5), [255, 255, 255, 255]);
    });

    test('fills enclosed region', () {
      final pixels = _makeBuffer(10, 10, 255, 255, 255, 255);
      // Draw a black box from (2,2) to (7,7).
      _drawHLine(pixels, 10, 2, 2, 7, 0, 0, 0, 255);
      _drawHLine(pixels, 10, 7, 2, 7, 0, 0, 0, 255);
      _drawVLine(pixels, 10, 2, 2, 7, 0, 0, 0, 255);
      _drawVLine(pixels, 10, 7, 2, 7, 0, 0, 0, 255);

      // Fill inside the box.
      floodFill(pixels,
          width: 10, height: 10, startX: 4, startY: 4,
          fillColor: 0xFF00FF00);

      // Inside should be green.
      expect(_getPixel(pixels, 10, 4, 4), [0, 255, 0, 255]);
      expect(_getPixel(pixels, 10, 3, 3), [0, 255, 0, 255]);
      // Outside should remain white.
      expect(_getPixel(pixels, 10, 0, 0), [255, 255, 255, 255]);
      expect(_getPixel(pixels, 10, 9, 9), [255, 255, 255, 255]);
      // Border should remain black.
      expect(_getPixel(pixels, 10, 2, 2), [0, 0, 0, 255]);
    });

    test('does nothing when fill color matches target', () {
      final pixels = _makeBuffer(5, 5, 255, 0, 0, 255);
      floodFill(pixels,
          width: 5, height: 5, startX: 2, startY: 2,
          fillColor: 0xFFFF0000);
      // Should remain unchanged.
      expect(_getPixel(pixels, 5, 2, 2), [255, 0, 0, 255]);
    });

    test('does nothing for out-of-bounds start', () {
      final pixels = _makeBuffer(5, 5, 255, 255, 255, 255);
      // Should not throw.
      floodFill(pixels,
          width: 5, height: 5, startX: -1, startY: 0,
          fillColor: 0xFFFF0000);
      floodFill(pixels,
          width: 5, height: 5, startX: 5, startY: 5,
          fillColor: 0xFFFF0000);
      // Buffer should remain white.
      expect(_getPixel(pixels, 5, 0, 0), [255, 255, 255, 255]);
    });

    test('fills with tolerance', () {
      final pixels = _makeBuffer(5, 5, 200, 200, 200, 255);
      // Set one pixel to slightly different grey.
      final offset = (2 * 5 + 2) * 4;
      pixels[offset] = 210;
      pixels[offset + 1] = 195;
      pixels[offset + 2] = 205;

      floodFill(pixels,
          width: 5, height: 5, startX: 0, startY: 0,
          fillColor: 0xFFFF0000, tolerance: 15);

      // All pixels should be filled since they're within tolerance.
      expect(_getPixel(pixels, 5, 0, 0), [255, 0, 0, 255]);
      expect(_getPixel(pixels, 5, 2, 2), [255, 0, 0, 255]);
    });

    test('tolerance stops at sufficiently different pixels', () {
      final pixels = _makeBuffer(5, 5, 200, 200, 200, 255);
      // Set center pixel to very different color.
      final offset = (2 * 5 + 2) * 4;
      pixels[offset] = 50;
      pixels[offset + 1] = 50;
      pixels[offset + 2] = 50;

      floodFill(pixels,
          width: 5, height: 5, startX: 0, startY: 0,
          fillColor: 0xFFFF0000, tolerance: 10);

      // Perimeter should be filled but not the center.
      expect(_getPixel(pixels, 5, 0, 0), [255, 0, 0, 255]);
      expect(_getPixel(pixels, 5, 2, 2), [50, 50, 50, 255]);
    });

    test('does not fill diagonally connected regions', () {
      // 5x5 black buffer with two white pixels connected only diagonally
      final pixels = _makeBuffer(5, 5, 0, 0, 0, 255);
      // Set (1,1) and (2,2) to white
      final i1 = (1 * 5 + 1) * 4;
      pixels[i1] = 255;
      pixels[i1 + 1] = 255;
      pixels[i1 + 2] = 255;
      final i2 = (2 * 5 + 2) * 4;
      pixels[i2] = 255;
      pixels[i2 + 1] = 255;
      pixels[i2 + 2] = 255;

      // Fill starting at (1,1)
      floodFill(pixels,
          width: 5, height: 5, startX: 1, startY: 1,
          fillColor: 0xFFFF0000);

      // (1,1) should be filled red
      expect(_getPixel(pixels, 5, 1, 1), [255, 0, 0, 255]);
      // (2,2) should remain white — not 4-connected to (1,1)
      expect(_getPixel(pixels, 5, 2, 2), [255, 255, 255, 255]);
    });

    test('fills through 1-pixel-wide horizontal corridor', () {
      // 10x5 buffer with walls leaving a 1-pixel corridor at y=2
      final pixels = _makeBuffer(10, 5, 255, 255, 255, 255);
      // Draw walls: black at y=1 and y=3 (except a gap at x=5 for the corridor)
      for (var x = 0; x < 10; x++) {
        _drawHLine(pixels, 10, 1, 0, 9, 0, 0, 0, 255); // wall at y=1
        _drawHLine(pixels, 10, 3, 0, 9, 0, 0, 0, 255); // wall at y=3
      }
      // Open corridors at the walls: clear x=5 at y=1 and y=3
      final gap1 = (1 * 10 + 5) * 4;
      pixels[gap1] = 255; pixels[gap1 + 1] = 255; pixels[gap1 + 2] = 255;
      final gap3 = (3 * 10 + 5) * 4;
      pixels[gap3] = 255; pixels[gap3 + 1] = 255; pixels[gap3 + 2] = 255;

      // Fill from top (0,0) — should reach through gaps to y=2 and y=4
      floodFill(pixels,
          width: 10, height: 5, startX: 0, startY: 0,
          fillColor: 0xFFFF0000);

      // Top row should be filled
      expect(_getPixel(pixels, 10, 0, 0), [255, 0, 0, 255]);
      // Gap at (5,1) should be filled
      expect(_getPixel(pixels, 10, 5, 1), [255, 0, 0, 255]);
      // Middle corridor should be filled
      expect(_getPixel(pixels, 10, 5, 2), [255, 0, 0, 255]);
    });

    test('tolerance applies per-channel including alpha', () {
      final pixels = _makeBuffer(3, 1, 100, 100, 100, 255);
      // Set pixel 1 to same RGB but different alpha
      pixels[4 + 3] = 200; // alpha = 200

      // Low tolerance (5) should stop at the alpha difference (|255-200| = 55)
      final low = Uint8List.fromList(pixels);
      floodFill(low,
          width: 3, height: 1, startX: 0, startY: 0,
          fillColor: 0xFFFF0000, tolerance: 5);
      expect(_getPixel(low, 3, 0, 0), [255, 0, 0, 255]); // filled
      expect(_getPixel(low, 3, 1, 0)[0], 100); // NOT filled

      // High tolerance (60) should fill through
      final high = Uint8List.fromList(pixels);
      floodFill(high,
          width: 3, height: 1, startX: 0, startY: 0,
          fillColor: 0xFFFF0000, tolerance: 60);
      expect(_getPixel(high, 3, 1, 0), [255, 0, 0, 255]); // filled
    });

    test('fills single pixel', () {
      final pixels = _makeBuffer(1, 1, 255, 255, 255, 255);
      floodFill(pixels,
          width: 1, height: 1, startX: 0, startY: 0,
          fillColor: 0xFFFF0000);
      expect(_getPixel(pixels, 1, 0, 0), [255, 0, 0, 255]);
    });
  });
}
