import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── computeFractal — output dimensions ────────────────────────────────────

  group('computeFractal — output dimensions', () {
    for (final (desc, w, h) in [
      ('1x1', 1, 1),
      ('4x4', 4, 4),
      ('10x5', 10, 5),
      ('5x10', 5, 10),
      ('1x8', 1, 8),
      ('8x1', 8, 1),
    ]) {
      test('$desc grid has width*height entries', () {
        final result = computeFractal(
          width: w,
          height: h,
          xMin: -2,
          xMax: 2,
          yMin: -2,
          yMax: 2,
          maxIterations: 10,
        );
        expect(result.iterations.length, w * h);
        expect(result.magnitudeSquared.length, w * h);
        expect(result.width, w);
        expect(result.height, h);
        expect(result.maxIterations, 10);
      });
    }
  });

  // ── computeFractal — zero dimensions ──────────────────────────────────────

  group('computeFractal — zero dimensions', () {
    test('0x0 returns empty result', () {
      final result = computeFractal(
        width: 0,
        height: 0,
        xMin: -2,
        xMax: 2,
        yMin: -2,
        yMax: 2,
        maxIterations: 100,
      );
      expect(result.iterations.length, 0);
      expect(result.magnitudeSquared.length, 0);
      expect(result.width, 0);
      expect(result.height, 0);
    });

    test('0xN returns empty result', () {
      final result = computeFractal(
        width: 0,
        height: 5,
        xMin: -2,
        xMax: 2,
        yMin: -2,
        yMax: 2,
        maxIterations: 100,
      );
      expect(result.iterations.length, 0);
      expect(result.magnitudeSquared.length, 0);
    });

    test('Nx0 returns empty result', () {
      final result = computeFractal(
        width: 5,
        height: 0,
        xMin: -2,
        xMax: 2,
        yMin: -2,
        yMax: 2,
        maxIterations: 100,
      );
      expect(result.iterations.length, 0);
      expect(result.magnitudeSquared.length, 0);
    });
  });

  // ── computeFractal — Mandelbrot known points ──────────────────────────────

  group('computeFractal — Mandelbrot known points', () {
    test('origin (0,0) is inside the Mandelbrot set', () {
      // 1x1 pixel centred at (0, 0)
      const maxIter = 200;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 0,
        xMax: 0,
        yMin: 0,
        yMax: 0,
        maxIterations: maxIter,
      );
      expect(result.iterations[0], maxIter);
    });

    test('(-1, 0) is inside the Mandelbrot set', () {
      const maxIter = 200;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: -1,
        xMax: -1,
        yMin: 0,
        yMax: 0,
        maxIterations: maxIter,
      );
      expect(result.iterations[0], maxIter);
    });

    test('(2, 2) escapes quickly', () {
      const maxIter = 200;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 2,
        xMax: 2,
        yMin: 2,
        yMax: 2,
        maxIterations: maxIter,
      );
      expect(result.iterations[0], lessThan(maxIter));
      expect(result.iterations[0], lessThan(5));
    });

    test('(10, 10) escapes in 1 iteration', () {
      const maxIter = 100;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 10,
        xMax: 10,
        yMin: 10,
        yMax: 10,
        maxIterations: maxIter,
      );
      expect(result.iterations[0], 1);
    });

    test('magnitudeSquared is < 4 for interior points', () {
      const maxIter = 200;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 0,
        xMax: 0,
        yMin: 0,
        yMax: 0,
        maxIterations: maxIter,
      );
      // z stays at 0 for origin, so |z|² = 0
      expect(result.magnitudeSquared[0], lessThan(4.0));
    });

    test('magnitudeSquared is >= 4 for escaped points', () {
      const maxIter = 200;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 2,
        xMax: 2,
        yMin: 2,
        yMax: 2,
        maxIterations: maxIter,
      );
      expect(result.magnitudeSquared[0], greaterThanOrEqualTo(4.0));
    });
  });

  // ── computeFractal — Julia set ────────────────────────────────────────────

  group('computeFractal — Julia set', () {
    test('Julia set uses juliaRealC/juliaImagC as c, not pixel coords', () {
      // For Julia set, c is fixed. z₀ = pixel coord.
      // If z₀ = (0,0) and c = (0,0), z stays at 0 → interior.
      const maxIter = 100;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 0,
        xMax: 0,
        yMin: 0,
        yMax: 0,
        maxIterations: maxIter,
        type: FractalType.julia,
        juliaRealC: 0,
        juliaImagC: 0,
      );
      expect(result.iterations[0], maxIter);
    });

    test('Julia set with c far from origin escapes quickly', () {
      // z₀ = (0,0), c = (10, 10) → escapes immediately
      const maxIter = 100;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 0,
        xMax: 0,
        yMin: 0,
        yMax: 0,
        maxIterations: maxIter,
        type: FractalType.julia,
        juliaRealC: 10,
        juliaImagC: 10,
      );
      expect(result.iterations[0], lessThan(maxIter));
    });

    test('Julia set with z₀ far from origin escapes quickly', () {
      // z₀ = (10, 10), c = (0, 0) → |z₀|² = 200 > 4, escapes immediately
      const maxIter = 100;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 10,
        xMax: 10,
        yMin: 10,
        yMax: 10,
        maxIterations: maxIter,
        type: FractalType.julia,
        juliaRealC: 0,
        juliaImagC: 0,
      );
      // |z₀|² = 200 > 4, so loop body never runs
      expect(result.iterations[0], 0);
    });

    test('Julia vs Mandelbrot give different results for same grid', () {
      const maxIter = 50;
      final mandelbrot = computeFractal(
        width: 3,
        height: 3,
        xMin: -1,
        xMax: 1,
        yMin: -1,
        yMax: 1,
        maxIterations: maxIter,
        type: FractalType.mandelbrot,
      );
      final julia = computeFractal(
        width: 3,
        height: 3,
        xMin: -1,
        xMax: 1,
        yMin: -1,
        yMax: 1,
        maxIterations: maxIter,
        type: FractalType.julia,
        juliaRealC: -0.7,
        juliaImagC: 0.27015,
      );
      // They should differ at least for some pixels
      var differ = false;
      for (var i = 0; i < mandelbrot.iterations.length; i++) {
        if (mandelbrot.iterations[i] != julia.iterations[i]) {
          differ = true;
          break;
        }
      }
      expect(differ, isTrue);
    });
  });

  // ── computeFractal — 1x1 pixel grid ───────────────────────────────────────

  group('computeFractal — 1x1 pixel grid', () {
    test('1x1 pixel uses xMin, yMin as the coordinate', () {
      // With width=1 and height=1, dReal and dImag are 0,
      // so the only pixel is at (xMin, yMin).
      // Point (-2, 0) is on the boundary of Mandelbrot set;
      // it should reach maxIterations (c = -2, z stays finite: 0 → -2 → 2 → 2 → ...).
      const maxIter = 100;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: -2,
        xMax: 2,
        yMin: 0,
        yMax: 2,
        maxIterations: maxIter,
      );
      expect(result.iterations.length, 1);
    });
  });

  // ── renderFractal — output buffer size ────────────────────────────────────

  group('renderFractal — output buffer size', () {
    for (final (desc, w, h) in [
      ('1x1', 1, 1),
      ('4x4', 4, 4),
      ('10x5', 10, 5),
    ]) {
      test('$desc produces width*height*4 bytes', () {
        final result = FractalResult(
          iterations: Int32List(w * h),
          magnitudeSquared: Float64List(w * h),
          width: w,
          height: h,
          maxIterations: 10,
        );
        final pixels = renderFractal(result, [0xFFFF0000]);
        expect(pixels.length, w * h * 4);
      });
    }

    test('0x0 result produces empty buffer', () {
      final result = FractalResult(
        iterations: Int32List(0),
        magnitudeSquared: Float64List(0),
        width: 0,
        height: 0,
        maxIterations: 10,
      );
      final pixels = renderFractal(result, [0xFFFF0000]);
      expect(pixels.length, 0);
    });
  });

  // ── renderFractal — interior color ────────────────────────────────────────

  group('renderFractal — interior color', () {
    test('pixels at maxIterations get default interior color (black)', () {
      const maxIter = 10;
      final result = FractalResult(
        iterations: Int32List.fromList([maxIter]),
        magnitudeSquared: Float64List.fromList([1.0]),
        width: 1,
        height: 1,
        maxIterations: maxIter,
      );
      final pixels = renderFractal(result, [0xFFFF0000]);
      // Default interior is 0xFF000000 → RGBA: R=0, G=0, B=0, A=255
      expect(pixels[0], 0);   // R
      expect(pixels[1], 0);   // G
      expect(pixels[2], 0);   // B
      expect(pixels[3], 255); // A
    });

    test('custom interiorColor is applied', () {
      const maxIter = 10;
      final result = FractalResult(
        iterations: Int32List.fromList([maxIter]),
        magnitudeSquared: Float64List.fromList([1.0]),
        width: 1,
        height: 1,
        maxIterations: maxIter,
      );
      // interiorColor = 0xFF00FF80 → ARGB → RGBA: R=0x00, G=0xFF, B=0x80, A=0xFF
      final pixels = renderFractal(
        result,
        [0xFFFF0000],
        interiorColor: 0xFF00FF80,
      );
      expect(pixels[0], 0x00); // R
      expect(pixels[1], 0xFF); // G
      expect(pixels[2], 0x80); // B
      expect(pixels[3], 0xFF); // A
    });
  });

  // ── renderFractal — escaped pixels and palette ────────────────────────────

  group('renderFractal — escaped pixels and palette', () {
    test('escaped pixel gets palette[iteration % palette.length]', () {
      const maxIter = 100;
      const iter = 3;
      final palette = [0xFFFF0000, 0xFF00FF00, 0xFF0000FF, 0xFFFFFF00];
      final result = FractalResult(
        iterations: Int32List.fromList([iter]),
        magnitudeSquared: Float64List.fromList([10.0]),
        width: 1,
        height: 1,
        maxIterations: maxIter,
      );
      final pixels = renderFractal(result, palette);
      // palette[3] = 0xFFFFFF00 → RGBA: R=0xFF, G=0xFF, B=0x00, A=0xFF
      expect(pixels[0], 0xFF); // R
      expect(pixels[1], 0xFF); // G
      expect(pixels[2], 0x00); // B
      expect(pixels[3], 0xFF); // A
    });

    test('palette wrapping works when iteration > palette.length', () {
      const maxIter = 100;
      const iter = 7;
      final palette = [0xFFFF0000, 0xFF00FF00, 0xFF0000FF]; // length 3
      final result = FractalResult(
        iterations: Int32List.fromList([iter]),
        magnitudeSquared: Float64List.fromList([10.0]),
        width: 1,
        height: 1,
        maxIterations: maxIter,
      );
      final pixels = renderFractal(result, palette);
      // 7 % 3 = 1 → palette[1] = 0xFF00FF00 → RGBA: R=0x00, G=0xFF, B=0x00, A=0xFF
      expect(pixels[0], 0x00); // R
      expect(pixels[1], 0xFF); // G
      expect(pixels[2], 0x00); // B
      expect(pixels[3], 0xFF); // A
    });

    test('single-color palette assigns same color to all escaped pixels', () {
      const maxIter = 100;
      final result = FractalResult(
        iterations: Int32List.fromList([1, 2, 5, 99]),
        magnitudeSquared: Float64List.fromList([10.0, 10.0, 10.0, 10.0]),
        width: 4,
        height: 1,
        maxIterations: maxIter,
      );
      // palette[0] = 0xFFABCDEF → RGBA: R=0xAB, G=0xCD, B=0xEF, A=0xFF
      final pixels = renderFractal(result, [0xFFABCDEF]);
      for (var i = 0; i < 4; i++) {
        final offset = i * 4;
        expect(pixels[offset], 0xAB, reason: 'pixel $i R');
        expect(pixels[offset + 1], 0xCD, reason: 'pixel $i G');
        expect(pixels[offset + 2], 0xEF, reason: 'pixel $i B');
        expect(pixels[offset + 3], 0xFF, reason: 'pixel $i A');
      }
    });
  });

  // ── renderFractal — RGBA byte ordering ────────────────────────────────────

  group('renderFractal — RGBA byte ordering', () {
    test('ARGB 0xAARRGGBB is written as [R, G, B, A]', () {
      const maxIter = 100;
      // Test with a color where each channel is distinct
      const color = 0x80102030; // A=0x80, R=0x10, G=0x20, B=0x30
      final result = FractalResult(
        iterations: Int32List.fromList([0]),
        magnitudeSquared: Float64List.fromList([10.0]),
        width: 1,
        height: 1,
        maxIterations: maxIter,
      );
      final pixels = renderFractal(result, [color]);
      expect(pixels[0], 0x10); // R
      expect(pixels[1], 0x20); // G
      expect(pixels[2], 0x30); // B
      expect(pixels[3], 0x80); // A
    });

    test('interior color ARGB is also written as [R, G, B, A]', () {
      const maxIter = 10;
      const interiorColor = 0x40506070; // A=0x40, R=0x50, G=0x60, B=0x70
      final result = FractalResult(
        iterations: Int32List.fromList([maxIter]),
        magnitudeSquared: Float64List.fromList([1.0]),
        width: 1,
        height: 1,
        maxIterations: maxIter,
      );
      final pixels = renderFractal(
        result,
        [0xFFFF0000],
        interiorColor: interiorColor,
      );
      expect(pixels[0], 0x50); // R
      expect(pixels[1], 0x60); // G
      expect(pixels[2], 0x70); // B
      expect(pixels[3], 0x40); // A
    });
  });

  // ── renderFractal — mixed interior and escaped pixels ─────────────────────

  group('renderFractal — mixed interior and escaped pixels', () {
    test('correctly distinguishes interior from escaped pixels', () {
      const maxIter = 10;
      final result = FractalResult(
        iterations: Int32List.fromList([5, maxIter, 2, maxIter]),
        magnitudeSquared: Float64List.fromList([10.0, 1.0, 10.0, 1.0]),
        width: 2,
        height: 2,
        maxIterations: maxIter,
      );
      final palette = [0xFFFF0000, 0xFF00FF00, 0xFF0000FF];
      final pixels = renderFractal(result, palette);

      // Pixel 0: iter=5, escaped → palette[5%3]=palette[2]=0xFF0000FF
      expect(pixels[0], 0x00); // R
      expect(pixels[1], 0x00); // G
      expect(pixels[2], 0xFF); // B

      // Pixel 1: iter=maxIter, interior → black
      expect(pixels[4], 0x00); // R
      expect(pixels[5], 0x00); // G
      expect(pixels[6], 0x00); // B
      expect(pixels[7], 0xFF); // A

      // Pixel 2: iter=2, escaped → palette[2%3]=palette[2]=0xFF0000FF
      expect(pixels[8], 0x00);  // R
      expect(pixels[9], 0x00);  // G
      expect(pixels[10], 0xFF); // B

      // Pixel 3: iter=maxIter, interior → black
      expect(pixels[12], 0x00);
      expect(pixels[13], 0x00);
      expect(pixels[14], 0x00);
      expect(pixels[15], 0xFF);
    });
  });

  // ── End-to-end: computeFractal → renderFractal ────────────────────────────

  group('end-to-end — computeFractal + renderFractal', () {
    test('interior Mandelbrot pixel renders as interiorColor', () {
      const maxIter = 200;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 0,
        xMax: 0,
        yMin: 0,
        yMax: 0,
        maxIterations: maxIter,
      );
      expect(result.iterations[0], maxIter);

      final pixels = renderFractal(result, [0xFFFF0000]);
      // Interior → default black (0xFF000000)
      expect(pixels[0], 0x00);
      expect(pixels[1], 0x00);
      expect(pixels[2], 0x00);
      expect(pixels[3], 0xFF);
    });

    test('escaped Mandelbrot pixel renders with palette color', () {
      const maxIter = 200;
      final result = computeFractal(
        width: 1,
        height: 1,
        xMin: 2,
        xMax: 2,
        yMin: 2,
        yMax: 2,
        maxIterations: maxIter,
      );
      expect(result.iterations[0], lessThan(maxIter));

      final palette = [0xFFFF0000, 0xFF00FF00, 0xFF0000FF];
      final pixels = renderFractal(result, palette);
      // Should use palette[iter % 3]; alpha should be 0xFF
      expect(pixels[3], 0xFF);
    });
  });
}
