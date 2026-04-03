import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

void main() {
  group('stretchCentreCrop', () {
    test('output has same dimensions as source', () async {
      const w = 20, h = 20;
      final source = await createUniformImage(w, h, 100, 150, 200);
      final result = await stretchCentreCrop(source, 2.0);

      expect(result.width, w);
      expect(result.height, h);
      result.dispose();
      source.dispose();
    });

    test('scaleFactor 1.0 preserves image content', () async {
      const w = 10, h = 10;
      final source = await createUniformImage(w, h, 100, 150, 200);
      final result = await stretchCentreCrop(source, 1.0);

      final resultPixels = await readPixels(result);
      final center = getPixelAt(resultPixels, w, w ~/ 2, h ~/ 2);
      expect(center[0], closeTo(100, 5));
      expect(center[1], closeTo(150, 5));
      expect(center[2], closeTo(200, 5));

      result.dispose();
      source.dispose();
    });

    test('scaleFactor 2.0 magnifies centre region', () async {
      const w = 20, h = 20;
      // Blue border, red centre
      final pixels = makeBuffer(w, h, 0, 0, 255, 255);
      for (var y = 5; y < 15; y++) {
        for (var x = 5; x < 15; x++) {
          final i = (y * w + x) * 4;
          pixels[i] = 255; pixels[i + 1] = 0; pixels[i + 2] = 0;
        }
      }
      final source = await createImage(w, h, pixels);
      final result = await stretchCentreCrop(source, 2.0);

      // Centre crop (5..14) is all red, stretched to fill → output should be red
      final resultPixels = await readPixels(result);
      final corner = getPixelAt(resultPixels, w, 0, 0);
      expect(corner[0], closeTo(255, 10));
      expect(corner[2], closeTo(0, 10));

      result.dispose();
      source.dispose();
    });

    test('scaleFactor 4.0 produces 4x magnification', () async {
      const w = 40, h = 40;
      final source = await createUniformImage(w, h, 80, 160, 240);
      final result = await stretchCentreCrop(source, 4.0);

      expect(result.width, w);
      expect(result.height, h);

      final resultPixels = await readPixels(result);
      final center = getPixelAt(resultPixels, w, w ~/ 2, h ~/ 2);
      expect(center[0], closeTo(80, 5));
      expect(center[1], closeTo(160, 5));

      result.dispose();
      source.dispose();
    });

    test('uses nearest-neighbour sampling (no interpolation)', () async {
      const w = 4, h = 4;
      final pixels = makeBuffer(w, h, 0, 0, 0, 255);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          if ((x + y) % 2 != 0) {
            final i = (y * w + x) * 4;
            pixels[i] = 255; pixels[i + 1] = 255; pixels[i + 2] = 255;
          }
        }
      }
      final source = await createImage(w, h, pixels);
      final result = await stretchCentreCrop(source, 2.0);

      final resultPixels = await readPixels(result);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final p = getPixelAt(resultPixels, w, x, y);
          final isSharp = p[0] < 30 || p[0] > 225;
          expect(isSharp, isTrue,
              reason: 'Pixel ($x,$y) has value ${p[0]} — expected sharp boundary');
        }
      }

      result.dispose();
      source.dispose();
    });
  });
}
