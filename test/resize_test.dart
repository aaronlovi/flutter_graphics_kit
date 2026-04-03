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
  group('resizePixels', () {
    test('shrink produces correct output size', () {
      final pixels = _makeBuffer(8, 8, 100, 100, 100, 255);
      final result = resizePixels(pixels, 8, 8, 4, 4);
      expect(result.length, 4 * 4 * 4);
    });

    test('enlarge produces correct output size', () {
      final pixels = _makeBuffer(4, 4, 100, 100, 100, 255);
      final result = resizePixels(pixels, 4, 4, 8, 8);
      expect(result.length, 8 * 8 * 4);
    });

    test('shrink uniform image preserves color', () {
      final pixels = _makeBuffer(8, 8, 100, 150, 200, 255);
      final result = resizePixels(pixels, 8, 8, 4, 4);
      final p = _getPixelAt(result, 4, 2, 2);
      expect(p[0], closeTo(100, 2));
      expect(p[1], closeTo(150, 2));
      expect(p[2], closeTo(200, 2));
    });

    test('enlarge uniform image preserves color', () {
      final pixels = _makeBuffer(4, 4, 100, 150, 200, 255);
      final result = resizePixels(pixels, 4, 4, 8, 8);
      final p = _getPixelAt(result, 8, 4, 4);
      expect(p[0], closeTo(100, 2));
      expect(p[1], closeTo(150, 2));
      expect(p[2], closeTo(200, 2));
    });

    test('same dimensions returns copy', () {
      final pixels = _makeBuffer(4, 4, 42, 42, 42, 255);
      final result = resizePixels(pixels, 4, 4, 4, 4);
      expect(result.length, pixels.length);
      // Should be essentially a copy (bilinear at 1:1)
      final p = _getPixelAt(result, 4, 0, 0);
      expect(p[0], closeTo(42, 1));
    });

    test('zero destination returns empty buffer', () {
      final pixels = _makeBuffer(4, 4, 100, 100, 100, 255);
      final result = resizePixels(pixels, 4, 4, 0, 0);
      expect(result.length, 0);
    });

    test('1x1 source enlarged fills with that color', () {
      final pixels = _makeBuffer(1, 1, 200, 100, 50, 255);
      final result = resizePixels(pixels, 1, 1, 5, 5);
      expect(result.length, 5 * 5 * 4);
      expect(_getPixelAt(result, 5, 2, 2), [200, 100, 50, 255]);
    });

    test('shrink to 1x1 averages all pixels', () {
      final pixels = _makeBuffer(10, 10, 100, 100, 100, 255);
      final result = resizePixels(pixels, 10, 10, 1, 1);
      expect(result.length, 4);
      expect(result[0], closeTo(100, 2));
    });

    test('shrink by half averages correctly', () {
      // 4x4 image: top-left quadrant is red 200, rest is red 100
      final pixels = _makeBuffer(4, 4, 100, 0, 0, 255);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          pixels[(y * 4 + x) * 4] = 200;
        }
      }
      final result = resizePixels(pixels, 4, 4, 2, 2);
      // (0,0) in output covers (0,0)-(1,1) in input → red = avg(200,200,200,200) = 200
      final topLeft = _getPixelAt(result, 2, 0, 0);
      expect(topLeft[0], closeTo(200, 5));
      // (1,1) covers (2,2)-(3,3) → red = 100
      final bottomRight = _getPixelAt(result, 2, 1, 1);
      expect(bottomRight[0], closeTo(100, 5));
    });
  });
}
