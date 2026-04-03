import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

void main() {
  group('resizePixels', () {
    test('shrink produces correct output size', () {
      final pixels = makeBuffer(8, 8, 100, 100, 100, 255);
      expect(resizePixels(pixels, 8, 8, 4, 4).length, 4 * 4 * 4);
    });

    test('enlarge produces correct output size', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      expect(resizePixels(pixels, 4, 4, 8, 8).length, 8 * 8 * 4);
    });

    test('shrink uniform image preserves color', () {
      final pixels = makeBuffer(8, 8, 100, 150, 200, 255);
      final result = resizePixels(pixels, 8, 8, 4, 4);
      final p = getPixelAt(result, 4, 2, 2);
      expect(p[0], closeTo(100, 2));
      expect(p[1], closeTo(150, 2));
      expect(p[2], closeTo(200, 2));
    });

    test('enlarge uniform image preserves color', () {
      final pixels = makeBuffer(4, 4, 100, 150, 200, 255);
      final result = resizePixels(pixels, 4, 4, 8, 8);
      final p = getPixelAt(result, 8, 4, 4);
      expect(p[0], closeTo(100, 2));
      expect(p[1], closeTo(150, 2));
      expect(p[2], closeTo(200, 2));
    });

    test('same dimensions returns copy', () {
      final pixels = makeBuffer(4, 4, 42, 42, 42, 255);
      final result = resizePixels(pixels, 4, 4, 4, 4);
      expect(getPixelAt(result, 4, 0, 0)[0], closeTo(42, 1));
    });

    test('zero destination returns empty buffer', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      expect(resizePixels(pixels, 4, 4, 0, 0).length, 0);
    });

    test('1x1 source enlarged fills with that color', () {
      final pixels = makeBuffer(1, 1, 200, 100, 50, 255);
      final result = resizePixels(pixels, 1, 1, 5, 5);
      expect(result.length, 5 * 5 * 4);
      expect(getPixelAt(result, 5, 2, 2), [200, 100, 50, 255]);
    });

    test('shrink to 1x1 averages all pixels', () {
      final pixels = makeBuffer(10, 10, 100, 100, 100, 255);
      final result = resizePixels(pixels, 10, 10, 1, 1);
      expect(result.length, 4);
      expect(result[0], closeTo(100, 2));
    });

    test('shrink by half averages correctly', () {
      final pixels = makeBuffer(4, 4, 100, 0, 0, 255);
      // Top-left quadrant → red 200
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          pixels[(y * 4 + x) * 4] = 200;
        }
      }
      final result = resizePixels(pixels, 4, 4, 2, 2);
      expect(getPixelAt(result, 2, 0, 0)[0], closeTo(200, 5));
      expect(getPixelAt(result, 2, 1, 1)[0], closeTo(100, 5));
    });
  });
}
