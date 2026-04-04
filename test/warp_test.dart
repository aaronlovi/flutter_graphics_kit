import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

/// Builds an identity control grid for the given image and grid dimensions.
({List<double> x, List<double> y}) _identityGrid(
    int w, int h, int cols, int rows) {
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
  return (x: controlX, y: controlY);
}

void main() {
  group('gridWarpPixels', () {
    test('identity grid preserves image', () {
      const w = 4, h = 4, cols = 2, rows = 2;
      final pixels = makeBuffer(w, h, 100, 150, 200, 255);
      final grid = _identityGrid(w, h, cols, rows);

      final result = gridWarpPixels(pixels, w, h, grid.x, grid.y, cols, rows);
      expect(result.length, w * h * 4);
      final p = getPixelAt(result, w, 1, 1);
      expect(p[0], closeTo(100, 5));
      expect(p[1], closeTo(150, 5));
      expect(p[2], closeTo(200, 5));
    });

    test('output has same dimensions as input', () {
      const w = 6, h = 6, cols = 3, rows = 3;
      final pixels = makeBuffer(w, h, 50, 50, 50, 255);
      final grid = _identityGrid(w, h, cols, rows);

      final result = gridWarpPixels(pixels, w, h, grid.x, grid.y, cols, rows);
      expect(result.length, w * h * 4);
    });

    test('out-of-bounds mapping fills with white', () {
      const w = 4, h = 4, cols = 1, rows = 1;
      final pixels = makeBuffer(w, h, 0, 0, 0, 255);
      final controlX = List<double>.filled(4, -1000.0);
      final controlY = List<double>.filled(4, -1000.0);

      final result = gridWarpPixels(pixels, w, h, controlX, controlY, cols, rows);
      final p = getPixelAt(result, w, 2, 2);
      expect(p[0], 255);
      expect(p[1], 255);
      expect(p[2], 255);
    });

    test('displaced corner shifts content', () {
      const w = 10, h = 10, cols = 1, rows = 1;
      final pixels = makeBuffer(w, h, 0, 0, 0, 255);
      for (var y = 0; y < h; y++) {
        for (var x = w ~/ 2; x < w; x++) {
          setPixelAt(pixels, w, x, y, 255, 255, 255, 255);
        }
      }

      final identity = _identityGrid(w, h, cols, rows);
      final identityResult = gridWarpPixels(
          pixels, w, h, identity.x, identity.y, cols, rows);

      final shiftedX = [3.0, w.toDouble(), 0.0, w.toDouble()];
      final shiftedY = [3.0, 0.0, h.toDouble(), h.toDouble()];
      final warpedResult = gridWarpPixels(
          pixels, w, h, shiftedX, shiftedY, cols, rows);

      var differences = 0;
      for (var i = 0; i < identityResult.length; i++) {
        if (identityResult[i] != warpedResult[i]) differences++;
      }
      expect(differences, greaterThan(0));
    });

    test('1x1 grid works', () {
      const w = 4, h = 4, cols = 1, rows = 1;
      final pixels = makeBuffer(w, h, 80, 80, 80, 255);
      final controlX = [0.0, w.toDouble(), 0.0, w.toDouble()];
      final controlY = [0.0, 0.0, h.toDouble(), h.toDouble()];

      final result = gridWarpPixels(pixels, w, h, controlX, controlY, cols, rows);
      expect(result.length, w * h * 4);
    });
  });

  group('morphImages', () {
    // Data-driven: fraction endpoints return the corresponding source image
    for (final (desc, fraction, srcR, srcG, srcB, otherR, otherG, otherB) in [
      ('fraction=0 returns pixels0', 0.0, 200, 100, 50, 0, 0, 0),
      ('fraction=1 returns pixels1', 1.0, 0, 0, 0, 50, 150, 250),
    ]) {
      test('identity grids with $desc', () {
        const w = 4, h = 4, cols = 2, rows = 2;
        final pixels0 = fraction == 0.0
            ? makeBuffer(w, h, srcR, srcG, srcB, 255)
            : makeBuffer(w, h, otherR, otherG, otherB, 255);
        final pixels1 = fraction == 0.0
            ? makeBuffer(w, h, otherR, otherG, otherB, 255)
            : makeBuffer(w, h, srcR, srcG, srcB, 255);
        final expectedR = fraction == 0.0 ? srcR : srcR;
        final expectedG = fraction == 0.0 ? srcG : srcG;
        final expectedB = fraction == 0.0 ? srcB : srcB;
        final grid = _identityGrid(w, h, cols, rows);

        final result = morphImages(
          pixels0, pixels1, w, h,
          grid.x, grid.y, grid.x, grid.y,
          cols, rows, fraction,
        );

        expect(result.length, w * h * 4);
        final p = getPixelAt(result, w, 1, 1);
        expect(p[0], closeTo(expectedR, 5));
        expect(p[1], closeTo(expectedG, 5));
        expect(p[2], closeTo(expectedB, 5));
      });
    }

    test('identity grids with fraction=0.5 blends the two images', () {
      const w = 4, h = 4, cols = 2, rows = 2;
      final pixels0 = makeBuffer(w, h, 200, 100, 0, 255);
      final pixels1 = makeBuffer(w, h, 0, 100, 200, 255);
      final grid = _identityGrid(w, h, cols, rows);

      final result = morphImages(
        pixels0, pixels1, w, h,
        grid.x, grid.y, grid.x, grid.y,
        cols, rows, 0.5,
      );

      expect(result.length, w * h * 4);
      final p = getPixelAt(result, w, 1, 1);
      expect(p[0], closeTo(100, 5));
      expect(p[1], closeTo(100, 5));
      expect(p[2], closeTo(100, 5));
    });

    test('output buffer has correct dimensions', () {
      const w = 8, h = 6, cols = 3, rows = 2;
      final pixels0 = makeBuffer(w, h, 10, 20, 30, 255);
      final pixels1 = makeBuffer(w, h, 30, 20, 10, 255);
      final grid = _identityGrid(w, h, cols, rows);

      final result = morphImages(
        pixels0, pixels1, w, h,
        grid.x, grid.y, grid.x, grid.y,
        cols, rows, 0.5,
      );

      expect(result.length, w * h * 4);
    });

    test('1x1 grid (minimal grid) with small image', () {
      const w = 4, h = 4, cols = 1, rows = 1;
      final pixels0 = makeBuffer(w, h, 80, 80, 80, 255);
      final pixels1 = makeBuffer(w, h, 160, 160, 160, 255);
      final grid = _identityGrid(w, h, cols, rows);

      final result = morphImages(
        pixels0, pixels1, w, h,
        grid.x, grid.y, grid.x, grid.y,
        cols, rows, 0.5,
      );

      expect(result.length, w * h * 4);
      final p = getPixelAt(result, w, 1, 1);
      expect(p[0], closeTo(120, 5));
      expect(p[1], closeTo(120, 5));
      expect(p[2], closeTo(120, 5));
    });

    test('uniform color images produce expected blend at multiple fractions', () {
      const w = 6, h = 6, cols = 2, rows = 2;
      final pixels0 = makeBuffer(w, h, 0, 0, 0, 255);
      final pixels1 = makeBuffer(w, h, 255, 255, 255, 255);
      final grid = _identityGrid(w, h, cols, rows);

      for (final (desc, fraction, expected) in [
        ('0%', 0.0, 0),
        ('25%', 0.25, 64),
        ('50%', 0.5, 128),
        ('75%', 0.75, 191),
        ('100%', 1.0, 255),
      ]) {
        final result = morphImages(
          pixels0, pixels1, w, h,
          grid.x, grid.y, grid.x, grid.y,
          cols, rows, fraction,
        );
        final p = getPixelAt(result, w, 2, 2);
        expect(p[0], closeTo(expected, 5), reason: 'red at $desc');
        expect(p[1], closeTo(expected, 5), reason: 'green at $desc');
        expect(p[2], closeTo(expected, 5), reason: 'blue at $desc');
        expect(p[3], 255, reason: 'alpha at $desc');
      }
    });

    test('alpha channel is always opaque in output', () {
      const w = 4, h = 4, cols = 1, rows = 1;
      final pixels0 = makeBuffer(w, h, 100, 100, 100, 128);
      final pixels1 = makeBuffer(w, h, 200, 200, 200, 64);
      final grid = _identityGrid(w, h, cols, rows);

      final result = morphImages(
        pixels0, pixels1, w, h,
        grid.x, grid.y, grid.x, grid.y,
        cols, rows, 0.5,
      );

      for (var i = 3; i < result.length; i += 4) {
        expect(result[i], 255, reason: 'alpha at byte $i');
      }
    });
  });
}
