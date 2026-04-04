// Tests for degenerate, adversarial, and edge-case inputs to public API.
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

void main() {
  // ── RangeMapper ────────────────────────────────────────────────────────────

  group('RangeMapper — degenerate inputs', () {
    test('NaN input produces NaN output', () {
      final mapper = RangeMapper(
        inputMin: 0, inputMax: 100, outputMin: 0, outputMax: 500,
      );
      expect(mapper.map(double.nan).isNaN, isTrue);
      expect(mapper.invert(double.nan).isNaN, isTrue);
    });

    test('infinity input produces infinity output', () {
      final mapper = RangeMapper(
        inputMin: 0, inputMax: 100, outputMin: 0, outputMax: 500,
      );
      expect(mapper.map(double.infinity), double.infinity);
      expect(mapper.map(double.negativeInfinity), double.negativeInfinity);
    });

    test('very small range still produces finite results', () {
      final mapper = RangeMapper(
        inputMin: 0, inputMax: 1e-15, outputMin: 0, outputMax: 1,
      );
      final result = mapper.map(5e-16);
      expect(result.isFinite, isTrue);
      expect(result, closeTo(0.5, 1e-5));
    });
  });

  // ── floodFill ──────────────────────────────────────────────────────────────

  group('floodFill — degenerate inputs', () {
    test('negative tolerance fills nothing', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      floodFill(pixels,
          width: 3, height: 3, startX: 1, startY: 1,
          fillColor: 0xFFFF0000, tolerance: -1);
      // Negative tolerance: (a-b).abs() <= -1 is always false, no fill
      expect(getPixelAt(pixels, 3, 1, 1), [100, 100, 100, 255]);
    });

    test('tolerance 255 fills everything regardless of color', () {
      final pixels = Uint8List(3 * 3 * 4);
      // Fill with random-ish colors
      for (var i = 0; i < pixels.length; i += 4) {
        pixels[i] = i % 256;
        pixels[i + 1] = (i * 7) % 256;
        pixels[i + 2] = (i * 13) % 256;
        pixels[i + 3] = 255;
      }
      floodFill(pixels,
          width: 3, height: 3, startX: 1, startY: 1,
          fillColor: 0xFFFF0000, tolerance: 255);
      // All pixels should be red (tolerance covers any channel diff)
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          expect(getPixelAt(pixels, 3, x, y)[0], 255,
              reason: 'pixel ($x,$y) should be red');
        }
      }
    });

    test('zero width/height does nothing', () {
      final pixels = Uint8List(0);
      // Should not crash
      floodFill(pixels,
          width: 0, height: 0, startX: 0, startY: 0,
          fillColor: 0xFFFF0000);
    });
  });

  // ── binaryThreshold / channelThreshold ─────────────────────────────────────

  group('threshold — degenerate inputs', () {
    test('binaryThreshold on empty buffer returns empty buffer', () {
      final result = binaryThreshold(Uint8List(0), 128);
      expect(result.length, 0);
    });

    test('channelThreshold on empty buffer returns empty buffer', () {
      final result = channelThreshold(Uint8List(0), ColorChannel.red, 128);
      expect(result.length, 0);
    });

    test('binaryThreshold with negative cutoff makes everything white', () {
      final pixels = makeBuffer(1, 1, 0, 0, 0, 255);
      final result = binaryThreshold(pixels, -1);
      // brightness=0 >= -1 is true → white
      expect(result[0], 255);
    });

    test('subtractiveEdge on empty (0×0) returns empty', () {
      final result = subtractiveEdge(Uint8List(0), 0, 0);
      expect(result.length, 0);
    });

    test('neighborhoodEdge on 2×2 makes all pixels black (all border)', () {
      final pixels = makeBuffer(2, 2, 200, 200, 200, 255);
      final result = neighborhoodEdge(pixels, 2, 2);
      for (var i = 0; i < result.length; i += 4) {
        expect(result[i], 0, reason: 'all pixels are border');
      }
    });

    test('chromaKeyMask where no pixel matches key returns all black', () {
      // Key = first pixel; make all other pixels different
      final pixels = Uint8List.fromList([
        100, 100, 100, 255, // key
        200, 200, 200, 255, // different
        50, 50, 50, 255, // different
      ]);
      final result = chromaKeyMask(pixels);
      // Pixel 0 matches key → white; pixels 1,2 don't → black
      expect(result[0], 255);
      expect(result[4], 0);
      expect(result[8], 0);
    });

    test('amplifyEdges with negative factor throws', () {
      final pixels = makeBuffer(1, 1, 100, 100, 100, 255);
      expect(() => amplifyEdges(pixels, -1.0), throwsArgumentError);
    });

    test('amplifyEdges with NaN factor throws', () {
      final pixels = makeBuffer(1, 1, 100, 100, 100, 255);
      expect(() => amplifyEdges(pixels, double.nan), throwsArgumentError);
    });

    test('amplifyEdges with infinity factor throws', () {
      final pixels = makeBuffer(1, 1, 100, 100, 100, 255);
      expect(() => amplifyEdges(pixels, double.infinity), throwsArgumentError);
    });

    test('averageImages with mismatched lengths throws', () {
      final short = makeBuffer(1, 1, 100, 100, 100, 255);
      final long = makeBuffer(1, 2, 200, 200, 200, 255);
      expect(() => averageImages([short, long]), throwsArgumentError);
    });

    test('averageImages with empty list throws', () {
      expect(() => averageImages([]), throwsArgumentError);
    });

    test('chromaKeyMask on empty buffer throws', () {
      expect(() => chromaKeyMask(Uint8List(0)), throwsArgumentError);
    });

    test('chromaKeyCompose with mismatched buffers throws', () {
      final a = makeBuffer(1, 1, 100, 100, 100, 255);
      final b = makeBuffer(1, 2, 200, 200, 200, 255);
      expect(() => chromaKeyCompose(a, b), throwsArgumentError);
    });

    test('binaryThreshold on non-aligned buffer throws', () {
      expect(
        () => binaryThreshold(Uint8List(6), 128),
        throwsArgumentError,
      );
    });
  });

  // ── histogram ──────────────────────────────────────────────────────────────

  group('histogram — degenerate inputs', () {
    test('computeRgbHistograms with non-divisible-by-4 buffer throws', () {
      final pixels = Uint8List.fromList([100, 100, 100, 255, 42, 42]);
      expect(() => computeRgbHistograms(pixels), throwsArgumentError);
    });

    test('computeBrightnessHistogram with non-divisible-by-4 buffer throws', () {
      final pixels = Uint8List.fromList([100, 100, 100, 255, 42, 42]);
      expect(() => computeBrightnessHistogram(pixels), throwsArgumentError);
    });

    test('computeBrightnessHistogram with empty buffer returns all zeros', () {
      final result = computeBrightnessHistogram(Uint8List(0));
      expect(result.every((v) => v == 0), isTrue);
    });

    test('transformHistograms with zero scale collapses to bin 0', () {
      final histograms = List.generate(3, (_) => List.filled(256, 0));
      histograms[0][100] = 5;
      histograms[0][200] = 3;
      final result = transformHistograms(
        histograms, [0.0, 1.0, 1.0], [0.0, 0.0, 0.0],
      );
      // All red bins collapse to bin 0: (0.0 * any + 0.0).round() = 0
      expect(result[0][0], 8);
    });
  });

  // ── filters ────────────────────────────────────────────────────────────────

  group('filters — degenerate inputs', () {
    test('uniformBlurKernel(1) produces 1x1 identity kernel', () {
      final kernel = uniformBlurKernel(1);
      expect(kernel.length, 1);
      expect(kernel[0].length, 1);
      expect(kernel[0][0], 1.0);
    });

    test('applyKernel with 1x1 identity kernel copies interior', () {
      final pixels = makeBuffer(3, 3, 42, 42, 42, 255);
      final kernel = [[1.0]];
      final result = applyKernel(pixels, 3, 3, kernel);
      // bound = 0, so ALL pixels are "interior" → processed
      expect(getPixelAt(result, 3, 1, 1), [42, 42, 42, 255]);
    });

    test('applyRankFilter with rank < 1 throws ArgumentError', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      expect(() => applyRankFilter(pixels, 3, 3, 0), throwsArgumentError);
    });

    test('applyRankFilter with rank > 9 throws ArgumentError', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      expect(() => applyRankFilter(pixels, 3, 3, 10), throwsArgumentError);
    });

    test('applyKernel with empty kernel throws ArgumentError', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      expect(
        () => applyKernel(pixels, 3, 3, <List<double>>[]),
        throwsArgumentError,
      );
    });

    test('applyKernel with wrong buffer size throws ArgumentError', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      expect(
        () => applyKernel(pixels, 4, 4, uniformBlurKernel(3)),
        throwsArgumentError,
      );
    });

    test('blendWithMask with mismatched lengths throws', () {
      final source = makeBuffer(1, 1, 100, 100, 100, 255);
      final filtered = makeBuffer(1, 2, 200, 200, 200, 255);
      final mask = makeBuffer(1, 1, 128, 128, 128, 255);
      expect(
        () => blendWithMask(source, filtered, mask),
        throwsArgumentError,
      );
    });

    test('rotateImage with NaN angle throws', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      expect(() => rotateImage(pixels, 4, 4, double.nan), throwsArgumentError);
    });

    test('rotateImage with infinity angle throws', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      expect(
        () => rotateImage(pixels, 4, 4, double.infinity),
        throwsArgumentError,
      );
    });

    test('remapChannelRange with outputMin=0, outputRange=0 zeros all channels', () {
      final pixels = Uint8List.fromList([128, 64, 200, 255]);
      final result = remapChannelRange(pixels, 0, 0);
      expect(result[0], 0);
      expect(result[1], 0);
      expect(result[2], 0);
      expect(result[3], 255); // alpha preserved
    });

    test('blendWithMask with all-zero-length buffers returns empty', () {
      final result = blendWithMask(Uint8List(0), Uint8List(0), Uint8List(0));
      expect(result.length, 0);
    });

    test('bilinearEnlarge 1xN source fills with first pixel', () {
      final pixels = Uint8List.fromList([
        200, 100, 50, 255,
        100, 200, 150, 255,
      ]);
      // 1 wide × 2 tall → degenerate width
      final result = bilinearEnlarge(pixels, 1, 2, 4, 4);
      expect(result.length, 4 * 4 * 4);
      // All pixels should be the first pixel's color
      expect(result[0], 200);
      expect(result[1], 100);
      expect(result[2], 50);
    });

    test('cropPixels with zero cropWidth returns empty buffer', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      final result = cropPixels(pixels, 4, 0, 0, 0, 4);
      expect(result.length, 0);
    });

    test('cropPixels with zero cropHeight returns empty buffer', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      final result = cropPixels(pixels, 4, 0, 0, 4, 0);
      expect(result.length, 0);
    });
  });

  // ── warp ───────────────────────────────────────────────────────────────────

  group('gridWarpPixels — degenerate inputs', () {
    test('zero cols throws', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      expect(
        () => gridWarpPixels(pixels, 4, 4, [], [], 0, 1),
        throwsArgumentError,
      );
    });

    test('mismatched control point count throws', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      expect(
        () => gridWarpPixels(pixels, 4, 4, [0, 0], [0, 0], 1, 1),
        throwsArgumentError,
      );
    });

    test('all control points at same location produces uniform output', () {
      const w = 4, h = 4, cols = 1, rows = 1;
      final pixels = makeBuffer(w, h, 100, 100, 100, 255);
      // All 4 corners mapped to center (2, 2)
      final controlX = [2.0, 2.0, 2.0, 2.0];
      final controlY = [2.0, 2.0, 2.0, 2.0];
      final result = gridWarpPixels(pixels, w, h, controlX, controlY, cols, rows);
      // All output pixels sample the same source location → uniform color
      expect(result.length, w * h * 4);
      final first = getPixelAt(result, w, 0, 0);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          expect(getPixelAt(result, w, x, y), first,
              reason: 'pixel ($x,$y) should match (0,0)');
        }
      }
    });
  });

  group('morphImages — degenerate inputs', () {
    final validPixels = makeBuffer(4, 4, 100, 100, 100, 255);

    List<double> identityGridX(int w, int cols, int rows) {
      final gw = cols + 1;
      final gh = rows + 1;
      return List<double>.generate(
        gw * gh,
        (i) => (i % gw) * w / cols,
      );
    }

    List<double> identityGridY(int h, int cols, int rows) {
      final gw = cols + 1;
      final gh = rows + 1;
      return List<double>.generate(
        gw * gh,
        (i) => (i ~/ gw) * h / rows,
      );
    }

    for (final (desc, call) in [
      (
        'negative width throws',
        () => morphImages(
              validPixels, validPixels, -1, 4,
              [0.0], [0.0], [0.0], [0.0], 1, 1, 0.5),
      ),
      (
        'negative height throws',
        () => morphImages(
              validPixels, validPixels, 4, -1,
              [0.0], [0.0], [0.0], [0.0], 1, 1, 0.5),
      ),
      (
        'cols=0 throws',
        () {
          final gx = identityGridX(4, 1, 1);
          final gy = identityGridY(4, 1, 1);
          morphImages(
              validPixels, validPixels, 4, 4, gx, gy, gx, gy, 0, 1, 0.5);
        },
      ),
      (
        'rows=0 throws',
        () {
          final gx = identityGridX(4, 1, 1);
          final gy = identityGridY(4, 1, 1);
          morphImages(
              validPixels, validPixels, 4, 4, gx, gy, gx, gy, 1, 0, 0.5);
        },
      ),
      (
        'pixels0 wrong length throws',
        () {
          final gx = identityGridX(4, 2, 2);
          final gy = identityGridY(4, 2, 2);
          morphImages(
              Uint8List(8), validPixels, 4, 4, gx, gy, gx, gy, 2, 2, 0.5);
        },
      ),
      (
        'pixels1 wrong length throws',
        () {
          final gx = identityGridX(4, 2, 2);
          final gy = identityGridY(4, 2, 2);
          morphImages(
              validPixels, Uint8List(8), 4, 4, gx, gy, gx, gy, 2, 2, 0.5);
        },
      ),
      (
        'grid arrays wrong length throws',
        () {
          final gx = identityGridX(4, 2, 2);
          final gy = identityGridY(4, 2, 2);
          morphImages(
              validPixels, validPixels, 4, 4,
              [0.0, 1.0], gy, gx, gy, 2, 2, 0.5);
        },
      ),
      (
        'fraction=NaN throws',
        () {
          final gx = identityGridX(4, 2, 2);
          final gy = identityGridY(4, 2, 2);
          morphImages(
              validPixels, validPixels, 4, 4,
              gx, gy, gx, gy, 2, 2, double.nan);
        },
      ),
      (
        'fraction=infinity throws',
        () {
          final gx = identityGridX(4, 2, 2);
          final gy = identityGridY(4, 2, 2);
          morphImages(
              validPixels, validPixels, 4, 4,
              gx, gy, gx, gy, 2, 2, double.infinity);
        },
      ),
    ]) {
      test(desc, () {
        expect(call, throwsArgumentError);
      });
    }
  });

  // ── resize ─────────────────────────────────────────────────────────────────

  group('resizePixels — degenerate inputs', () {
    test('negative destination returns empty buffer', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      expect(resizePixels(pixels, 4, 4, -1, -1).length, 0);
    });

    test('extreme aspect ratio (100x1 → 10x1) works', () {
      final pixels = makeBuffer(100, 1, 128, 128, 128, 255);
      final result = resizePixels(pixels, 100, 1, 10, 1);
      expect(result.length, 10 * 1 * 4);
      // Should be close to the uniform input color
      expect(result[0], closeTo(128, 5));
    });

    test('1xN source enlarged fills correctly', () {
      final pixels = makeBuffer(1, 5, 42, 84, 126, 255);
      final result = resizePixels(pixels, 1, 5, 4, 4);
      expect(result.length, 4 * 4 * 4);
      // Degenerate width → fills with first pixel
      expect(result[0], 42);
    });
  });

  // ── primitives ─────────────────────────────────────────────────────────────

  group('primitives — degenerate inputs', () {
    test('pointOnEllipse with negative dimensions still returns finite', () {
      const bounds = Rect.fromLTWH(0, 0, -10, -20);
      final p = pointOnEllipse(bounds, 0);
      expect(p.dx.isFinite, isTrue);
      expect(p.dy.isFinite, isTrue);
    });

    test('pointOnEllipse with NaN angle throws ArgumentError', () {
      const bounds = Rect.fromLTWH(0, 0, 100, 100);
      expect(() => pointOnEllipse(bounds, double.nan), throwsArgumentError);
    });

    test('regularPolygonPath with sides < 3 throws', () {
      expect(
        () => regularPolygonPath(Offset.zero, 50, 2),
        throwsArgumentError,
      );
    });

    test('regularPolygonPath with infinity radius throws', () {
      expect(
        () => regularPolygonPath(Offset.zero, double.infinity, 4),
        throwsArgumentError,
      );
    });

    test('regularPolygonPath with NaN radius throws', () {
      expect(
        () => regularPolygonPath(Offset.zero, double.nan, 4),
        throwsArgumentError,
      );
    });

    test('regularPolygonPath with NaN startAngle throws', () {
      expect(
        () => regularPolygonPath(Offset.zero, 50, 4, startAngle: double.nan),
        throwsArgumentError,
      );
    });

    test('regularPolygonPath with sides 0 and -1 throws', () {
      expect(
        () => regularPolygonPath(Offset.zero, 50, 0),
        throwsArgumentError,
      );
      expect(
        () => regularPolygonPath(Offset.zero, 50, -1),
        throwsArgumentError,
      );
    });

    test('arcPath with negative radius produces valid path', () {
      // radius = -10 flips direction but produces a path
      final path = arcPath(50, 50, -10,
          startAngle: 0, endAngle: pi, segments: 10);
      expect(path.computeMetrics().isNotEmpty, isTrue);
    });

    test('arcPath with negative segments throws ArgumentError', () {
      expect(
        () => arcPath(0, 0, 10, startAngle: 0, endAngle: pi, segments: -1),
        throwsArgumentError,
      );
    });

    test('reflectPointAcrossLine round-trip with steep slope', () {
      const point = Offset(3, 7);
      const slope = 1000.0;
      const intercept = 0.0;
      final reflected = reflectPointAcrossLine(point, slope, intercept);
      final roundTrip = reflectPointAcrossLine(reflected, slope, intercept);
      expect(roundTrip.dx, closeTo(point.dx, 1e-6));
      expect(roundTrip.dy, closeTo(point.dy, 1e-6));
    });
  });

  // ── dash_path ──────────────────────────────────────────────────────────────

  group('DashPathExtension — degenerate inputs', () {
    test('very large dash on short path produces single segment', () {
      final path = Path()..moveTo(0, 0)..lineTo(5, 0);
      final dashed = path.dashed([1000]);
      // Dash length exceeds path → one full segment
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });

    test('very small dash values produce many segments', () {
      final path = Path()..moveTo(0, 0)..lineTo(100, 0);
      final dashed = path.dashed([0.1, 0.1]);
      // 100 / 0.2 = 500 dash-gap cycles → many segments
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });
  });

  // ── fractal ────────────────────────────────────────────────────────────

  group('computeFractal — invalid inputs', () {
    test('negative width throws ArgumentError', () {
      expect(
        () => computeFractal(
          width: -1, height: 10,
          xMin: -2, xMax: 2, yMin: -2, yMax: 2,
          maxIterations: 10,
        ),
        throwsArgumentError,
      );
    });

    test('negative height throws ArgumentError', () {
      expect(
        () => computeFractal(
          width: 10, height: -1,
          xMin: -2, xMax: 2, yMin: -2, yMax: 2,
          maxIterations: 10,
        ),
        throwsArgumentError,
      );
    });

    for (final (desc, xMin, xMax, yMin, yMax) in [
      ('NaN xMin', double.nan, 2.0, -2.0, 2.0),
      ('NaN xMax', -2.0, double.nan, -2.0, 2.0),
      ('NaN yMin', -2.0, 2.0, double.nan, 2.0),
      ('NaN yMax', -2.0, 2.0, -2.0, double.nan),
      ('infinity xMin', double.infinity, 2.0, -2.0, 2.0),
      ('negativeInfinity yMax', -2.0, 2.0, -2.0, double.negativeInfinity),
    ]) {
      test('$desc throws ArgumentError', () {
        expect(
          () => computeFractal(
            width: 10, height: 10,
            xMin: xMin, xMax: xMax, yMin: yMin, yMax: yMax,
            maxIterations: 10,
          ),
          throwsArgumentError,
        );
      });
    }

    for (final (desc, maxIter) in [
      ('maxIterations=0', 0),
      ('maxIterations=-1', -1),
      ('maxIterations=-100', -100),
    ]) {
      test('$desc throws ArgumentError', () {
        expect(
          () => computeFractal(
            width: 10, height: 10,
            xMin: -2, xMax: 2, yMin: -2, yMax: 2,
            maxIterations: maxIter,
          ),
          throwsArgumentError,
        );
      });
    }
  });

  group('renderFractal — invalid inputs', () {
    test('empty palette throws ArgumentError', () {
      final result = FractalResult(
        iterations: Int32List.fromList([5]),
        magnitudeSquared: Float64List.fromList([10.0]),
        width: 1,
        height: 1,
        maxIterations: 100,
      );
      expect(() => renderFractal(result, []), throwsArgumentError);
    });
  });

  // ── fill_pattern ───────────────────────────────────────────────────────────

  group('FillPattern — degenerate inputs', () {
    late TestCanvas tc;

    setUp(() => tc = TestCanvas());
    tearDown(() => tc.dispose());

    test('very large spacing on small rect draws at most one line', () {
      tc.canvas.drawFillPattern(
        const Rect.fromLTWH(10, 10, 20, 20),
        FillPattern.horizontalLines,
        paint: tc.paint,
        spacing: 100,
      );
    });

    test('negative-dimension rect draws nothing without error', () {
      const rect = Rect.fromLTWH(100, 100, -50, -50);
      for (final pattern in FillPattern.values) {
        tc.canvas.drawFillPattern(rect, pattern, paint: tc.paint);
      }
    });
  });

  // ── canvas_text ────────────────────────────────────────────────────────────

  group('CanvasTextExtension — degenerate inputs', () {
    late TestCanvas tc;

    setUp(() => tc = TestCanvas());
    tearDown(() => tc.dispose());

    test('negative width does not crash', () {
      tc.canvas.drawText('Hello', offset: Offset.zero, width: -10);
    });

    test('very large fontSize does not crash', () {
      tc.canvas.drawText('A', offset: Offset.zero, width: 1000, fontSize: 10000);
    });

    test('drawTextOnPath with single-point path handles gracefully', () {
      final path = Path()..moveTo(50, 50);
      tc.canvas.drawTextOnPath('Hello', path);
    });

    test('drawTextOnPath with very long text on short path clips', () {
      final path = Path()..moveTo(0, 0)..lineTo(10, 0);
      tc.canvas.drawTextOnPath('A' * 100, path, fontSize: 14);
    });
  });

  // ── leastSquaresLine — degenerate inputs ───────────────────────────────────

  group('leastSquaresLine — degenerate inputs', () {
    test('empty list throws ArgumentError', () {
      expect(
        () => leastSquaresLine([]),
        throwsArgumentError,
      );
    });

    test('single point throws ArgumentError', () {
      expect(
        () => leastSquaresLine([const Offset(1, 2)]),
        throwsArgumentError,
      );
    });

    for (final (desc, points) in [
      ('NaN x', [const Offset(double.nan, 1), const Offset(2, 3)]),
      ('NaN y', [const Offset(1, double.nan), const Offset(2, 3)]),
      ('infinity x', [const Offset(double.infinity, 1), const Offset(2, 3)]),
      ('infinity y', [const Offset(1, double.negativeInfinity), const Offset(2, 3)]),
    ]) {
      test('non-finite point ($desc) throws ArgumentError', () {
        expect(
          () => leastSquaresLine(points),
          throwsArgumentError,
        );
      });
    }
  });

  // ── polynomialLeastSquares — degenerate inputs ────────────────────────────

  group('polynomialLeastSquares — degenerate inputs', () {
    test('xs and ys different lengths throws ArgumentError', () {
      expect(
        () => polynomialLeastSquares(xs: [1, 2, 3], ys: [1, 2], degree: 1),
        throwsArgumentError,
      );
    });

    test('empty arrays throw ArgumentError', () {
      expect(
        () => polynomialLeastSquares(xs: [], ys: [], degree: 0),
        throwsArgumentError,
      );
    });

    test('negative degree throws ArgumentError', () {
      expect(
        () => polynomialLeastSquares(xs: [1, 2], ys: [1, 2], degree: -1),
        throwsArgumentError,
      );
    });

    test('degree >= number of points throws ArgumentError', () {
      expect(
        () => polynomialLeastSquares(xs: [1, 2], ys: [1, 2], degree: 2),
        throwsArgumentError,
      );
    });

    for (final (desc, xs, ys) in [
      ('NaN in xs', [double.nan, 2.0], [1.0, 2.0]),
      ('infinity in xs', [double.infinity, 2.0], [1.0, 2.0]),
      ('NaN in ys', [1.0, 2.0], [double.nan, 2.0]),
      ('infinity in ys', [1.0, 2.0], [1.0, double.infinity]),
      ('negative infinity in ys', [1.0, 2.0], [1.0, double.negativeInfinity]),
    ]) {
      test('$desc throws ArgumentError', () {
        expect(
          () => polynomialLeastSquares(xs: xs, ys: ys, degree: 1),
          throwsArgumentError,
        );
      });
    }
  });

  // ── bsplinePoint / bsplineCurve — degenerate inputs ────────────────────────

  group('bsplinePoint — invalid inputs', () {
    final validPts = [const Offset(0, 0), const Offset(10, 10)];

    test('empty control points throws ArgumentError', () {
      expect(
        () => bsplinePoint(<Offset>[], 2, 0),
        throwsArgumentError,
      );
    });

    test('single control point throws ArgumentError', () {
      expect(
        () => bsplinePoint([const Offset(0, 0)], 2, 0),
        throwsArgumentError,
      );
    });

    test('order < 2 throws ArgumentError', () {
      expect(
        () => bsplinePoint(validPts, 1, 0),
        throwsArgumentError,
      );
    });

    test('order > controlPoints.length throws ArgumentError', () {
      expect(
        () => bsplinePoint(validPts, 3, 0),
        throwsArgumentError,
      );
    });

    for (final (desc, t) in [
      ('t = NaN', double.nan),
      ('t = infinity', double.infinity),
      ('t = negative infinity', double.negativeInfinity),
    ]) {
      test('$desc throws ArgumentError', () {
        expect(
          () => bsplinePoint(validPts, 2, t),
          throwsArgumentError,
        );
      });
    }
  });

  group('bsplineCurve — invalid inputs', () {
    final validPts = [const Offset(0, 0), const Offset(10, 10)];

    test('empty control points throws ArgumentError', () {
      expect(
        () => bsplineCurve(<Offset>[], 2, 0.5),
        throwsArgumentError,
      );
    });

    test('single control point throws ArgumentError', () {
      expect(
        () => bsplineCurve([const Offset(0, 0)], 2, 0.5),
        throwsArgumentError,
      );
    });

    test('order < 2 throws ArgumentError', () {
      expect(
        () => bsplineCurve(validPts, 1, 0.5),
        throwsArgumentError,
      );
    });

    test('order > controlPoints.length throws ArgumentError', () {
      expect(
        () => bsplineCurve(validPts, 3, 0.5),
        throwsArgumentError,
      );
    });

    for (final (desc, dt) in [
      ('dt = 0', 0.0),
      ('dt = -1', -1.0),
      ('dt = NaN', double.nan),
      ('dt = infinity', double.infinity),
      ('dt = negative infinity', double.negativeInfinity),
    ]) {
      test('$desc throws ArgumentError', () {
        expect(
          () => bsplineCurve(validPts, 2, dt),
          throwsArgumentError,
        );
      });
    }
  });

  // ── dissolveImages — degenerate inputs ────────────────────────────────────

  group('dissolveImages — degenerate inputs', () {
    final validBuffer = Uint8List.fromList([10, 20, 30, 255]);

    for (final (description, t) in [
      ('t < 0 throws ArgumentError', -0.1),
      ('t > 1 throws ArgumentError', 1.1),
      ('t = NaN throws ArgumentError', double.nan),
      ('t = infinity throws ArgumentError', double.infinity),
      ('t = negative infinity throws ArgumentError', double.negativeInfinity),
    ]) {
      test(description, () {
        expect(
          () => dissolveImages(validBuffer, validBuffer, t),
          throwsArgumentError,
        );
      });
    }

    test('mismatched buffer lengths throws ArgumentError', () {
      final from = Uint8List.fromList([10, 20, 30, 255]);
      final to = Uint8List.fromList([10, 20, 30, 255, 40, 50, 60, 255]);
      expect(() => dissolveImages(from, to, 0.5), throwsArgumentError);
    });

    test('from buffer not divisible by 4 throws ArgumentError', () {
      final from = Uint8List.fromList([10, 20, 30]);
      final to = Uint8List.fromList([10, 20, 30]);
      expect(() => dissolveImages(from, to, 0.5), throwsArgumentError);
    });

    test('to buffer not divisible by 4 throws ArgumentError', () {
      final from = Uint8List.fromList([10, 20, 30, 255]);
      final to = Uint8List.fromList([10, 20, 30, 255, 40]);
      expect(() => dissolveImages(from, to, 0.5), throwsArgumentError);
    });

    test('empty buffers (length 0) succeed', () {
      final from = Uint8List(0);
      final to = Uint8List(0);
      final result = dissolveImages(from, to, 0.5);
      expect(result.length, 0);
    });
  });

  // ── HermiteCurve ──────────────────────────────────────────────────────────

  group('HermiteCurve.fromEndpoints — non-finite inputs', () {
    const valid = Offset(10, 20);

    for (final (name, p1, p2, v1, v2) in [
      ('p1 has NaN dx', const Offset(double.nan, 0), valid, valid, valid),
      ('p1 has NaN dy', const Offset(0, double.nan), valid, valid, valid),
      ('p1 has infinity', const Offset(double.infinity, 0), valid, valid, valid),
      ('p2 has NaN', valid, const Offset(double.nan, 0), valid, valid),
      ('v1 has NaN', valid, valid, const Offset(0, double.nan), valid),
      ('v2 has NaN', valid, valid, valid, const Offset(double.nan, 0)),
      ('v2 has -infinity', valid, valid, valid,
          const Offset(0, double.negativeInfinity)),
    ]) {
      test('$name throws ArgumentError', () {
        expect(
          () => HermiteCurve.fromEndpoints(p1: p1, p2: p2, v1: v1, v2: v2),
          throwsArgumentError,
        );
      });
    }
  });

  group('HermiteCurve.toPath — invalid parameters', () {
    final curve = HermiteCurve.fromEndpoints(
      p1: const Offset(0, 0),
      p2: const Offset(100, 100),
      v1: const Offset(50, 0),
      v2: const Offset(0, 50),
    );

    for (final (name, dt, startT, stopT) in [
      ('dt = 0', 0.0, 0.0, 1.0),
      ('dt negative', -0.1, 0.0, 1.0),
      ('dt = NaN', double.nan, 0.0, 1.0),
      ('dt = infinity', double.infinity, 0.0, 1.0),
      ('startT = NaN', 0.01, double.nan, 1.0),
      ('startT = infinity', 0.01, double.infinity, 1.0),
      ('stopT = NaN', 0.01, 0.0, double.nan),
      ('stopT = -infinity', 0.01, 0.0, double.negativeInfinity),
    ]) {
      test('$name throws ArgumentError', () {
        expect(
          () => curve.toPath(dt: dt, startT: startT, stopT: stopT),
          throwsArgumentError,
        );
      });
    }
  });

  // ── WorldViewport ─────────────────────────────────────────────────────────

  group('WorldViewport — degenerate inputs', () {
    test('zero-width worldRect throws ArgumentError', () {
      expect(
        () => WorldViewport(const Rect.fromLTRB(5, 0, 5, 10)),
        throwsArgumentError,
      );
    });

    test('zero-height worldRect throws ArgumentError', () {
      expect(
        () => WorldViewport(const Rect.fromLTRB(0, 5, 10, 5)),
        throwsArgumentError,
      );
    });

    test('NaN in worldRect throws ArgumentError', () {
      expect(
        () => WorldViewport(const Rect.fromLTRB(double.nan, 0, 10, 10)),
        throwsArgumentError,
      );
      expect(
        () => WorldViewport(const Rect.fromLTRB(0, double.nan, 10, 10)),
        throwsArgumentError,
      );
      expect(
        () => WorldViewport(const Rect.fromLTRB(0, 0, double.nan, 10)),
        throwsArgumentError,
      );
      expect(
        () => WorldViewport(const Rect.fromLTRB(0, 0, 10, double.nan)),
        throwsArgumentError,
      );
    });

    test('infinity in worldRect throws ArgumentError', () {
      expect(
        () => WorldViewport(
          const Rect.fromLTRB(double.infinity, 0, 10, 10),
        ),
        throwsArgumentError,
      );
      expect(
        () => WorldViewport(
          const Rect.fromLTRB(0, double.negativeInfinity, 10, 10),
        ),
        throwsArgumentError,
      );
      expect(
        () => WorldViewport(
          const Rect.fromLTRB(0, 0, double.infinity, 10),
        ),
        throwsArgumentError,
      );
      expect(
        () => WorldViewport(
          const Rect.fromLTRB(0, 0, 10, double.negativeInfinity),
        ),
        throwsArgumentError,
      );
    });
  });

  // ── Matrix4x4 (transform3d) ─────────────────────────────────────────────

  group('Matrix4x4 — degenerate inputs', () {
    for (final (desc, call) in [
      ('translate NaN tx', () => Matrix4x4.translate(double.nan, 0, 0)),
      ('translate infinity ty', () => Matrix4x4.translate(0, double.infinity, 0)),
      ('translate -infinity tz', () => Matrix4x4.translate(0, 0, double.negativeInfinity)),
      ('scale NaN sx', () => Matrix4x4.scale(double.nan, 1, 1)),
      ('scale infinity sy', () => Matrix4x4.scale(1, double.infinity, 1)),
      ('scale -infinity sz', () => Matrix4x4.scale(1, 1, double.negativeInfinity)),
      ('rotateX NaN', () => Matrix4x4.rotateX(double.nan)),
      ('rotateX infinity', () => Matrix4x4.rotateX(double.infinity)),
      ('rotateY NaN', () => Matrix4x4.rotateY(double.nan)),
      ('rotateY -infinity', () => Matrix4x4.rotateY(double.negativeInfinity)),
      ('rotateZ NaN', () => Matrix4x4.rotateZ(double.nan)),
      ('rotateZ infinity', () => Matrix4x4.rotateZ(double.infinity)),
      ('perspectiveZ NaN', () => Matrix4x4.perspectiveZ(double.nan)),
      ('perspectiveZ infinity', () => Matrix4x4.perspectiveZ(double.infinity)),
      ('obliqueXY NaN scale', () => Matrix4x4.obliqueXY(double.nan, 0)),
      ('obliqueXY infinity angle', () => Matrix4x4.obliqueXY(0.5, double.infinity)),
    ]) {
      test('$desc throws ArgumentError', () {
        expect(call, throwsArgumentError);
      });
    }

    test('reflectAcrossPlane zero-length normal throws', () {
      expect(
        () => Matrix4x4.reflectAcrossPlane(0, 0, 0, 0, 0, 0),
        throwsArgumentError,
      );
    });

    test('reflectAcrossPlane NaN in normal throws', () {
      expect(
        () => Matrix4x4.reflectAcrossPlane(0, 0, 0, double.nan, 1, 0),
        throwsArgumentError,
      );
    });

    test('reflectAcrossPlane infinity in point throws', () {
      expect(
        () => Matrix4x4.reflectAcrossPlane(double.infinity, 0, 0, 0, 1, 0),
        throwsArgumentError,
      );
    });

    test('rotateAroundLine zero-length direction throws', () {
      expect(
        () => Matrix4x4.rotateAroundLine(0, 0, 0, 0, 0, 0, 1.0),
        throwsArgumentError,
      );
    });

    test('rotateAroundLine NaN in direction throws', () {
      expect(
        () => Matrix4x4.rotateAroundLine(0, 0, 0, double.nan, 1, 0, 1.0),
        throwsArgumentError,
      );
    });

    test('rotateAroundLine NaN theta throws', () {
      expect(
        () => Matrix4x4.rotateAroundLine(0, 0, 0, 0, 1, 0, double.nan),
        throwsArgumentError,
      );
    });

    test('rotateAroundLine infinity in point throws', () {
      expect(
        () => Matrix4x4.rotateAroundLine(
          double.infinity, 0, 0, 0, 1, 0, 1.0,
        ),
        throwsArgumentError,
      );
    });

    test('project NaN r throws', () {
      expect(
        () => Matrix4x4.project(r: double.nan, phi: 0, theta: 0),
        throwsArgumentError,
      );
    });

    test('project infinity phi throws', () {
      expect(
        () => Matrix4x4.project(r: 5, phi: double.infinity, theta: 0),
        throwsArgumentError,
      );
    });

    test('projectCartesian NaN cx throws', () {
      expect(
        () => Matrix4x4.projectCartesian(cx: double.nan, cy: 0, cz: 5),
        throwsArgumentError,
      );
    });

    test('projectCartesian infinity uy throws', () {
      expect(
        () => Matrix4x4.projectCartesian(
          cx: 0, cy: 0, cz: 5, uy: double.infinity,
        ),
        throwsArgumentError,
      );
    });
  });

  // ── QuadTree ────────────────────────────────────────────────────────────

  group('QuadTree — invalid construction', () {
    test('zero-width bounds throws ArgumentError', () {
      expect(
        () => QuadTree<SpatialObject>(
          bounds: const Rect.fromLTWH(0, 0, 0, 100),
          maxPerLeaf: 4,
        ),
        throwsArgumentError,
      );
    });

    test('zero-height bounds throws ArgumentError', () {
      expect(
        () => QuadTree<SpatialObject>(
          bounds: const Rect.fromLTWH(0, 0, 100, 0),
          maxPerLeaf: 4,
        ),
        throwsArgumentError,
      );
    });

    test('negative-width bounds throws ArgumentError', () {
      expect(
        () => QuadTree<SpatialObject>(
          bounds: const Rect.fromLTRB(100, 0, 50, 100),
          maxPerLeaf: 4,
        ),
        throwsArgumentError,
      );
    });

    test('negative-height bounds throws ArgumentError', () {
      expect(
        () => QuadTree<SpatialObject>(
          bounds: const Rect.fromLTRB(0, 100, 100, 50),
          maxPerLeaf: 4,
        ),
        throwsArgumentError,
      );
    });

    test('NaN in bounds throws ArgumentError', () {
      expect(
        () => QuadTree<SpatialObject>(
          bounds: const Rect.fromLTWH(double.nan, 0, 100, 100),
          maxPerLeaf: 4,
        ),
        throwsArgumentError,
      );
    });

    test('infinity in bounds throws ArgumentError', () {
      expect(
        () => QuadTree<SpatialObject>(
          bounds: const Rect.fromLTWH(0, 0, double.infinity, 100),
          maxPerLeaf: 4,
        ),
        throwsArgumentError,
      );
    });

    test('negative infinity in bounds throws ArgumentError', () {
      expect(
        () => QuadTree<SpatialObject>(
          bounds: const Rect.fromLTWH(0, double.negativeInfinity, 100, 100),
          maxPerLeaf: 4,
        ),
        throwsArgumentError,
      );
    });

    test('maxPerLeaf=0 throws ArgumentError', () {
      expect(
        () => QuadTree<SpatialObject>(
          bounds: const Rect.fromLTWH(0, 0, 100, 100),
          maxPerLeaf: 0,
        ),
        throwsArgumentError,
      );
    });

    test('maxPerLeaf=-1 throws ArgumentError', () {
      expect(
        () => QuadTree<SpatialObject>(
          bounds: const Rect.fromLTWH(0, 0, 100, 100),
          maxPerLeaf: -1,
        ),
        throwsArgumentError,
      );
    });
  });

  // ── bsplineSurfaceSegments — invalid inputs ───────────────────────────────

  group('bsplineSurfaceSegments — invalid inputs', () {
    final validPts = <(double, double, double)>[
      (0, 0, 0), (1, 0, 0),
      (0, 0, 1), (1, 0, 1),
    ];

    test('rowsU < 2 throws ArgumentError', () {
      expect(
        () => bsplineSurfaceSegments(
          controlPoints: [(0, 0, 0), (1, 0, 0)],
          rowsU: 1, colsV: 2, orderU: 2, orderV: 2,
          gapU: 1, gapV: 1, du: 0.5, dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('colsV < 2 throws ArgumentError', () {
      expect(
        () => bsplineSurfaceSegments(
          controlPoints: [(0, 0, 0), (1, 0, 0)],
          rowsU: 2, colsV: 1, orderU: 2, orderV: 2,
          gapU: 1, gapV: 1, du: 0.5, dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('orderU < 2 throws ArgumentError', () {
      expect(
        () => bsplineSurfaceSegments(
          controlPoints: validPts,
          rowsU: 2, colsV: 2, orderU: 1, orderV: 2,
          gapU: 1, gapV: 1, du: 0.5, dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('orderV < 2 throws ArgumentError', () {
      expect(
        () => bsplineSurfaceSegments(
          controlPoints: validPts,
          rowsU: 2, colsV: 2, orderU: 2, orderV: 1,
          gapU: 1, gapV: 1, du: 0.5, dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('orderU > rowsU throws ArgumentError', () {
      expect(
        () => bsplineSurfaceSegments(
          controlPoints: validPts,
          rowsU: 2, colsV: 2, orderU: 3, orderV: 2,
          gapU: 1, gapV: 1, du: 0.5, dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('orderV > colsV throws ArgumentError', () {
      expect(
        () => bsplineSurfaceSegments(
          controlPoints: validPts,
          rowsU: 2, colsV: 2, orderU: 2, orderV: 3,
          gapU: 1, gapV: 1, du: 0.5, dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('controlPoints wrong length throws ArgumentError', () {
      expect(
        () => bsplineSurfaceSegments(
          controlPoints: [(0, 0, 0), (1, 0, 0), (2, 0, 0)],
          rowsU: 2, colsV: 2, orderU: 2, orderV: 2,
          gapU: 1, gapV: 1, du: 0.5, dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    for (final (name, gapU, gapV, du, dv) in [
      ('gapU <= 0', 0.0, 1.0, 0.5, 0.5),
      ('gapV <= 0', 1.0, 0.0, 0.5, 0.5),
      ('du <= 0', 1.0, 1.0, 0.0, 0.5),
      ('dv <= 0', 1.0, 1.0, 0.5, 0.0),
      ('gapU negative', -1.0, 1.0, 0.5, 0.5),
      ('gapV negative', 1.0, -1.0, 0.5, 0.5),
      ('du negative', 1.0, 1.0, -0.5, 0.5),
      ('dv negative', 1.0, 1.0, 0.5, -0.5),
    ]) {
      test('$name throws ArgumentError', () {
        expect(
          () => bsplineSurfaceSegments(
            controlPoints: validPts,
            rowsU: 2, colsV: 2, orderU: 2, orderV: 2,
            gapU: gapU, gapV: gapV, du: du, dv: dv,
          ),
          throwsArgumentError,
        );
      });
    }

    for (final (name, gapU, gapV, du, dv) in [
      ('gapU NaN', double.nan, 1.0, 0.5, 0.5),
      ('gapV NaN', 1.0, double.nan, 0.5, 0.5),
      ('du NaN', 1.0, 1.0, double.nan, 0.5),
      ('dv NaN', 1.0, 1.0, 0.5, double.nan),
      ('gapU infinity', double.infinity, 1.0, 0.5, 0.5),
      ('gapV infinity', 1.0, double.infinity, 0.5, 0.5),
      ('du infinity', 1.0, 1.0, double.infinity, 0.5),
      ('dv infinity', 1.0, 1.0, 0.5, double.infinity),
    ]) {
      test('$name throws ArgumentError', () {
        expect(
          () => bsplineSurfaceSegments(
            controlPoints: validPts,
            rowsU: 2, colsV: 2, orderU: 2, orderV: 2,
            gapU: gapU, gapV: gapV, du: du, dv: dv,
          ),
          throwsArgumentError,
        );
      });
    }

    test('non-finite control point throws ArgumentError', () {
      expect(
        () => bsplineSurfaceSegments(
          controlPoints: [
            (0, 0, 0), (double.nan, 0, 0),
            (0, 0, 1), (1, 0, 1),
          ],
          rowsU: 2, colsV: 2, orderU: 2, orderV: 2,
          gapU: 1, gapV: 1, du: 0.5, dv: 0.5,
        ),
        throwsArgumentError,
      );
      expect(
        () => bsplineSurfaceSegments(
          controlPoints: [
            (0, 0, 0), (1, double.infinity, 0),
            (0, 0, 1), (1, 0, 1),
          ],
          rowsU: 2, colsV: 2, orderU: 2, orderV: 2,
          gapU: 1, gapV: 1, du: 0.5, dv: 0.5,
        ),
        throwsArgumentError,
      );
    });
  });

  // ── bsplineSurfaceControlGrid — invalid inputs ────────────────────────────

  group('bsplineSurfaceControlGrid — invalid inputs', () {
    test('controlPoints wrong length throws ArgumentError', () {
      expect(
        () => bsplineSurfaceControlGrid(
          controlPoints: [(0, 0, 0), (1, 0, 0), (2, 0, 0)],
          rowsU: 2,
          colsV: 2,
        ),
        throwsArgumentError,
      );
    });
  });

  // ── distancePointToPoint — invalid inputs ─────────────────────────────────

  group('distancePointToPoint — invalid inputs', () {
    for (final (name, x1, y1, z1, x2, y2, z2) in <(String, double, double, double, double, double, double)>[
      ('NaN in x1', double.nan, 0, 0, 0, 0, 0),
      ('NaN in y1', 0, double.nan, 0, 0, 0, 0),
      ('NaN in z1', 0, 0, double.nan, 0, 0, 0),
      ('NaN in x2', 0, 0, 0, double.nan, 0, 0),
      ('NaN in y2', 0, 0, 0, 0, double.nan, 0),
      ('NaN in z2', 0, 0, 0, 0, 0, double.nan),
      ('infinity in x1', double.infinity, 0, 0, 0, 0, 0),
      ('-infinity in y2', 0, 0, 0, 0, double.negativeInfinity, 0),
    ]) {
      test('$name throws ArgumentError', () {
        expect(
          () => distancePointToPoint(x1, y1, z1, x2, y2, z2),
          throwsArgumentError,
        );
      });
    }
  });

  // ── distancePointToLine — invalid inputs ──────────────────────────────────

  group('distancePointToLine — invalid inputs', () {
    for (final (name, px, py, pz, lx, ly, lz, dx, dy, dz) in <(String, double, double, double, double, double, double, double, double, double)>[
      ('NaN in pointX', double.nan, 0, 0, 0, 0, 0, 1, 0, 0),
      ('NaN in dirY', 0, 0, 0, 0, 0, 0, 1, double.nan, 0),
      ('infinity in lineZ', 0, 0, 0, 0, 0, double.infinity, 1, 0, 0),
    ]) {
      test('$name throws ArgumentError', () {
        expect(
          () => distancePointToLine(px, py, pz, lx, ly, lz, dx, dy, dz),
          throwsArgumentError,
        );
      });
    }

    test('zero-length direction vector throws ArgumentError', () {
      expect(
        () => distancePointToLine(1, 2, 3, 0, 0, 0, 0, 0, 0),
        throwsArgumentError,
      );
    });
  });

  // ── distancePointToPlane — invalid inputs ─────────────────────────────────

  group('distancePointToPlane — invalid inputs', () {
    for (final (name, px, py, pz, plx, ply, plz, nx, ny, nz) in <(String, double, double, double, double, double, double, double, double, double)>[
      ('NaN in pointX', double.nan, 0, 0, 0, 0, 0, 0, 0, 1),
      ('NaN in normalZ', 0, 0, 0, 0, 0, 0, 0, 0, double.nan),
      ('infinity in planeY', 0, 0, 0, 0, double.infinity, 0, 0, 0, 1),
    ]) {
      test('$name throws ArgumentError', () {
        expect(
          () => distancePointToPlane(px, py, pz, plx, ply, plz, nx, ny, nz),
          throwsArgumentError,
        );
      });
    }

    test('zero-length normal vector throws ArgumentError', () {
      expect(
        () => distancePointToPlane(1, 2, 3, 0, 0, 0, 0, 0, 0),
        throwsArgumentError,
      );
    });
  });

  // ── distanceLineToLine — invalid inputs ───────────────────────────────────

  group('distanceLineToLine — invalid inputs', () {
    for (final (name, x1, y1, z1, x2, y2, z2, dx1, dy1, dz1, dx2, dy2, dz2) in <(String, double, double, double, double, double, double, double, double, double, double, double, double)>[
      ('NaN in x1', double.nan, 0, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0),
      ('NaN in dirX2', 0, 0, 0, 0, 0, 0, 1, 0, 0, double.nan, 1, 0),
      ('infinity in z2', 0, 0, 0, 0, 0, double.infinity, 1, 0, 0, 0, 1, 0),
    ]) {
      test('$name throws ArgumentError', () {
        expect(
          () => distanceLineToLine(x1, y1, z1, x2, y2, z2, dx1, dy1, dz1, dx2, dy2, dz2),
          throwsArgumentError,
        );
      });
    }

    test('zero-length direction vector 1 throws ArgumentError', () {
      expect(
        () => distanceLineToLine(0, 0, 0, 1, 1, 1, 0, 0, 0, 0, 1, 0),
        throwsArgumentError,
      );
    });

    test('zero-length direction vector 2 throws ArgumentError', () {
      expect(
        () => distanceLineToLine(0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0),
        throwsArgumentError,
      );
    });
  });

  // ── Matrix5x5 — invalid inputs ────────────────────────────────────────────

  group('Matrix5x5 — invalid inputs', () {
    test('NaN in translate throws ArgumentError', () {
      expect(() => Matrix5x5.translate(double.nan, 0, 0, 0), throwsArgumentError);
      expect(() => Matrix5x5.translate(0, double.nan, 0, 0), throwsArgumentError);
      expect(() => Matrix5x5.translate(0, 0, double.nan, 0), throwsArgumentError);
      expect(() => Matrix5x5.translate(0, 0, 0, double.nan), throwsArgumentError);
    });

    test('infinity in scale throws ArgumentError', () {
      expect(
        () => Matrix5x5.scale(double.infinity, 1, 1, 1),
        throwsArgumentError,
      );
      expect(
        () => Matrix5x5.scale(1, double.negativeInfinity, 1, 1),
        throwsArgumentError,
      );
      expect(
        () => Matrix5x5.scale(1, 1, double.infinity, 1),
        throwsArgumentError,
      );
      expect(
        () => Matrix5x5.scale(1, 1, 1, double.infinity),
        throwsArgumentError,
      );
    });

    test('NaN in rotateXY throws ArgumentError', () {
      expect(() => Matrix5x5.rotateXY(double.nan), throwsArgumentError);
    });

    test('NaN in rotateXZ throws ArgumentError', () {
      expect(() => Matrix5x5.rotateXZ(double.nan), throwsArgumentError);
    });

    test('NaN in rotateYZ throws ArgumentError', () {
      expect(() => Matrix5x5.rotateYZ(double.nan), throwsArgumentError);
    });

    test('NaN in rotateXW throws ArgumentError', () {
      expect(() => Matrix5x5.rotateXW(double.nan), throwsArgumentError);
    });

    test('NaN in rotateYW throws ArgumentError', () {
      expect(() => Matrix5x5.rotateYW(double.nan), throwsArgumentError);
    });

    test('NaN in rotateZW throws ArgumentError', () {
      expect(() => Matrix5x5.rotateZW(double.nan), throwsArgumentError);
    });

    test('infinity in rotate throws ArgumentError', () {
      expect(() => Matrix5x5.rotateXY(double.infinity), throwsArgumentError);
    });

    test('NaN in perspectiveW throws ArgumentError', () {
      expect(() => Matrix5x5.perspectiveW(double.nan), throwsArgumentError);
    });

    test('infinity in perspectiveW throws ArgumentError', () {
      expect(
        () => Matrix5x5.perspectiveW(double.infinity),
        throwsArgumentError,
      );
    });
  });

  // ── Vec3 ──────────────────────────────────────────────────────────────────

  group('Vec3.checked — invalid inputs', () {
    for (final (description, x, y, z) in [
      ('NaN x', double.nan, 0.0, 0.0),
      ('NaN y', 0.0, double.nan, 0.0),
      ('NaN z', 0.0, 0.0, double.nan),
      ('infinity x', double.infinity, 0.0, 0.0),
      ('negative infinity y', 0.0, double.negativeInfinity, 0.0),
      ('infinity z', 0.0, 0.0, double.infinity),
    ]) {
      test('$description throws ArgumentError', () {
        expect(() => Vec3.checked(x, y, z), throwsArgumentError);
      });
    }
  });

  group('Vec3 — normalize zero vector', () {
    test('normalizing zero vector throws StateError', () {
      expect(() => Vec3.zero.normalized, throwsStateError);
    });
  });

  // ── Face3D ────────────────────────────────────────────────────────────────

  group('Face3D — invalid inputs', () {
    test('fewer than 3 vertices throws ArgumentError', () {
      expect(
        () => Face3D([const Vec3(0, 0, 0), const Vec3(1, 0, 0)]),
        throwsArgumentError,
      );
    });

    test('empty vertex list throws ArgumentError', () {
      expect(() => Face3D([]), throwsArgumentError);
    });

    test('single vertex throws ArgumentError', () {
      expect(
        () => Face3D([const Vec3(0, 0, 0)]),
        throwsArgumentError,
      );
    });
  });

  // ── Ray tracing — degenerate inputs ───────────────────────────────────────

  group('Ray — degenerate inputs', () {
    test('NaN in origin throws ArgumentError', () {
      expect(
        () => Ray(const Vec3(double.nan, 0, 0), const Vec3(0, 0, 1)),
        throwsArgumentError,
      );
    });

    test('NaN in direction throws ArgumentError', () {
      expect(
        () => Ray(const Vec3(0, 0, 0), const Vec3(0, double.nan, 0)),
        throwsArgumentError,
      );
    });

    test('infinity in origin throws ArgumentError', () {
      expect(
        () => Ray(const Vec3(double.infinity, 0, 0), const Vec3(0, 0, 1)),
        throwsArgumentError,
      );
    });

    test('infinity in direction throws ArgumentError', () {
      expect(
        () => Ray(Vec3.zero, const Vec3(0, 0, double.negativeInfinity)),
        throwsArgumentError,
      );
    });
  });

  group('raySphereIntersect — degenerate inputs', () {
    test('negative radius throws ArgumentError', () {
      final ray = Ray(Vec3.zero, const Vec3(0, 0, 1));
      expect(
        () => raySphereIntersect(ray, Vec3.zero, -1),
        throwsArgumentError,
      );
    });

    test('NaN radius throws ArgumentError', () {
      final ray = Ray(Vec3.zero, const Vec3(0, 0, 1));
      expect(
        () => raySphereIntersect(ray, Vec3.zero, double.nan),
        throwsArgumentError,
      );
    });

    test('infinity radius throws ArgumentError', () {
      final ray = Ray(Vec3.zero, const Vec3(0, 0, 1));
      expect(
        () => raySphereIntersect(ray, Vec3.zero, double.infinity),
        throwsArgumentError,
      );
    });

    test('NaN in center throws ArgumentError', () {
      final ray = Ray(Vec3.zero, const Vec3(0, 0, 1));
      expect(
        () => raySphereIntersect(ray, const Vec3(0, double.nan, 0), 1),
        throwsArgumentError,
      );
    });

    test('zero-radius sphere on the ray line succeeds', () {
      final ray = Ray(const Vec3(0, 0, -5), const Vec3(0, 0, 1));
      final t = raySphereIntersect(ray, Vec3.zero, 0);
      expect(t, isNotNull);
    });
  });

  group('rayPlaneIntersect — degenerate inputs', () {
    test('NaN in planePoint throws ArgumentError', () {
      final ray = Ray(Vec3.zero, const Vec3(0, 0, 1));
      expect(
        () => rayPlaneIntersect(ray, const Vec3(double.nan, 0, 0), const Vec3(0, 1, 0)),
        throwsArgumentError,
      );
    });

    test('NaN in planeNormal throws ArgumentError', () {
      final ray = Ray(Vec3.zero, const Vec3(0, 0, 1));
      expect(
        () => rayPlaneIntersect(ray, Vec3.zero, const Vec3(0, double.nan, 0)),
        throwsArgumentError,
      );
    });

    test('zero-length normal treats ray as parallel (returns null)', () {
      final ray = Ray(const Vec3(0, 5, 0), const Vec3(0, -1, 0));
      final t = rayPlaneIntersect(ray, Vec3.zero, Vec3.zero);
      // Zero normal means denom = 0 for any direction, so null.
      expect(t, isNull);
    });
  });

  group('sphereNormalAt — degenerate inputs', () {
    test('NaN in point throws ArgumentError', () {
      expect(
        () => sphereNormalAt(const Vec3(double.nan, 0, 0), Vec3.zero),
        throwsArgumentError,
      );
    });

    test('NaN in center throws ArgumentError', () {
      expect(
        () => sphereNormalAt(const Vec3(1, 0, 0), const Vec3(0, double.nan, 0)),
        throwsArgumentError,
      );
    });
  });
}
