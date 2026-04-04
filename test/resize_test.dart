import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

void main() {
  group('resizePixels', () {
    // Data-driven: output size for shrink and enlarge
    for (final (desc, srcW, srcH, dstW, dstH) in [
      ('shrink produces correct output size', 8, 8, 4, 4),
      ('enlarge produces correct output size', 4, 4, 8, 8),
    ]) {
      test(desc, () {
        final pixels = makeBuffer(srcW, srcH, 100, 100, 100, 255);
        expect(resizePixels(pixels, srcW, srcH, dstW, dstH).length,
            dstW * dstH * 4);
      });
    }

    // Data-driven: uniform image preserves color after resize
    for (final (desc, srcW, srcH, dstW, dstH, sampleX, sampleY) in [
      ('shrink uniform image preserves color', 8, 8, 4, 4, 2, 2),
      ('enlarge uniform image preserves color', 4, 4, 8, 8, 4, 4),
    ]) {
      test(desc, () {
        final pixels = makeBuffer(srcW, srcH, 100, 150, 200, 255);
        final result = resizePixels(pixels, srcW, srcH, dstW, dstH);
        final p = getPixelAt(result, dstW, sampleX, sampleY);
        expect(p[0], closeTo(100, 2));
        expect(p[1], closeTo(150, 2));
        expect(p[2], closeTo(200, 2));
      });
    }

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
          setPixelAt(pixels, 4, x, y, 200, 0, 0, 255);
        }
      }
      final result = resizePixels(pixels, 4, 4, 2, 2);
      expect(getPixelAt(result, 2, 0, 0)[0], closeTo(200, 5));
      expect(getPixelAt(result, 2, 1, 1)[0], closeTo(100, 5));
    });
  });
}
