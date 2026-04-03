import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

/// Computes the sum of all kernel coefficients.
double _kernelSum(List<List<double>> kernel) =>
    kernel.fold(0.0, (s, row) => s + row.fold(0.0, (t, v) => t + v));

void main() {
  // ── Kernel builders ──────────────────────────────────────────────────────────

  group('kernel builders', () {
    for (final size in [3, 5, 7]) {
      test('uniformBlurKernel($size) sums to 1', () {
        final kernel = uniformBlurKernel(size);
        expect(kernel.length, size);
        expect(_kernelSum(kernel), closeTo(1.0, 1e-10));
      });

      test('peakedBlurKernel($size) sums to 1', () {
        final kernel = peakedBlurKernel(size);
        expect(kernel.length, size);
        expect(_kernelSum(kernel), closeTo(1.0, 1e-10));
      });
    }

    test('uniformBlurKernel(3) has equal coefficients', () {
      final kernel = uniformBlurKernel(3);
      expect(kernel[0][0], closeTo(1.0 / 9.0, 1e-10));
    });

    test('peakedBlurKernel centre is heavier than corners', () {
      final kernel = peakedBlurKernel(3);
      expect(kernel[1][1], greaterThan(kernel[0][0]));
    });

    test('stronglyPeakedBlurKernel sums to 1 with correct weights', () {
      final kernel = stronglyPeakedBlurKernel();
      expect(kernel.length, 3);
      expect(_kernelSum(kernel), closeTo(1.0, 1e-10));
      expect(kernel[1][1], closeTo(12.0 / 20.0, 1e-10));
      expect(kernel[0][0], closeTo(1.0 / 20.0, 1e-10));
    });
  });

  // ── applyKernel ──────────────────────────────────────────────────────────────

  group('applyKernel', () {
    test('uniform blur on uniform image preserves values', () {
      final pixels = makeBuffer(5, 5, 100, 100, 100, 255);
      final result = applyKernel(pixels, 5, 5, uniformBlurKernel(3));
      final p = getPixelAt(result, 5, 2, 2);
      expect(p[0], closeTo(100, 1));
    });

    test('edge pixels are copied from source', () {
      final pixels = makeBuffer(5, 5, 100, 100, 100, 255);
      pixels[0] = 42; pixels[1] = 43; pixels[2] = 44;
      final result = applyKernel(pixels, 5, 5, uniformBlurKernel(3));
      expect(getPixelAt(result, 5, 0, 0), [42, 43, 44, 255]);
    });

    test('offset parameter shifts output values', () {
      final pixels = makeBuffer(3, 3, 0, 0, 0, 255);
      final result = applyKernel(pixels, 3, 3, uniformBlurKernel(3), offset: 127);
      expect(getPixelAt(result, 3, 1, 1)[0], 127);
    });

    test('emboss offset 127 produces grey on uniform image', () {
      final pixels = makeBuffer(5, 5, 128, 128, 128, 255);
      final kernel = [[-1.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 1.0]];
      final result = applyKernel(pixels, 5, 5, kernel, offset: 127);
      final p = getPixelAt(result, 5, 2, 2);
      expect(p[0], 127);
      expect(p[1], 127);
    });

    test('alpha channel is preserved from source', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 128);
      final result = applyKernel(pixels, 3, 3, uniformBlurKernel(3));
      expect(getPixelAt(result, 3, 1, 1)[3], 128);
    });
  });

  // ── applyUnsharpMask ─────────────────────────────────────────────────────────

  group('applyUnsharpMask', () {
    test('uniform image is unchanged', () {
      final pixels = makeBuffer(5, 5, 100, 100, 100, 255);
      final result = applyUnsharpMask(pixels, 5, 5);
      expect(getPixelAt(result, 5, 2, 2)[0], closeTo(100, 1));
    });

    test('edge pixels are copied from source', () {
      final pixels = makeBuffer(5, 5, 100, 100, 100, 255);
      pixels[0] = 42;
      final result = applyUnsharpMask(pixels, 5, 5);
      expect(result[0], 42);
    });

    test('amount 0.0 returns original values', () {
      final pixels = makeBuffer(5, 5, 100, 100, 100, 255);
      // Set center to different value to create an edge
      pixels[(2 * 5 + 2) * 4] = 200;
      final result = applyUnsharpMask(pixels, 5, 5, amount: 0.0);
      // With amount=0: output = orig + 0*(orig-blurred) = orig
      expect(getPixelAt(result, 5, 2, 2)[0], 200);
    });

    test('higher amount increases sharpening effect', () {
      final pixels = makeBuffer(5, 5, 100, 100, 100, 255);
      // Create a bright center pixel surrounded by dark
      pixels[(2 * 5 + 2) * 4] = 200;

      final amount1 = applyUnsharpMask(pixels, 5, 5, amount: 1.0);
      final amount2 = applyUnsharpMask(pixels, 5, 5, amount: 2.0);

      // Higher amount should push the bright pixel further from the blur
      final val1 = getPixelAt(amount1, 5, 2, 2)[0];
      final val2 = getPixelAt(amount2, 5, 2, 2)[0];
      expect(val2, greaterThanOrEqualTo(val1));
    });

    test('sharpening brightens bright spots and darkens dark spots', () {
      // 5x5 with dark left half, bright right half
      final pixels = makeBuffer(5, 5, 50, 50, 50, 255);
      for (var y = 0; y < 5; y++) {
        for (var x = 3; x < 5; x++) {
          final i = (y * 5 + x) * 4;
          pixels[i] = 200;
          pixels[i + 1] = 200;
          pixels[i + 2] = 200;
        }
      }
      final result = applyUnsharpMask(pixels, 5, 5);
      // Interior bright pixel should be >= original
      expect(getPixelAt(result, 5, 3, 2)[0], greaterThanOrEqualTo(200));
      // Interior dark pixel should be <= original
      expect(getPixelAt(result, 5, 1, 2)[0], lessThanOrEqualTo(50));
    });

    test('preserves alpha channel', () {
      final pixels = makeBuffer(5, 5, 100, 100, 100, 128);
      final result = applyUnsharpMask(pixels, 5, 5);
      expect(getPixelAt(result, 5, 2, 2)[3], 128);
    });
  });

  // ── applyRankFilter ──────────────────────────────────────────────────────────

  group('applyRankFilter', () {
    test('median on uniform image preserves values', () {
      final pixels = makeBuffer(5, 5, 100, 100, 100, 255);
      final result = applyRankFilter(pixels, 5, 5, 5);
      expect(getPixelAt(result, 5, 2, 2)[0], 100);
    });

    // Data-driven: rank selection on 3x3 with distinct brightnesses
    test('rank boundaries select correct pixel', () {
      final pixels = Uint8List(3 * 3 * 4);
      final values = [10, 20, 30, 40, 50, 60, 70, 80, 90];
      for (var i = 0; i < 9; i++) {
        pixels[i * 4] = values[i];
        pixels[i * 4 + 1] = values[i];
        pixels[i * 4 + 2] = values[i];
        pixels[i * 4 + 3] = 255;
      }
      for (final (rank, expected) in [(1, 10), (5, 50), (9, 90)]) {
        final result = applyRankFilter(pixels, 3, 3, rank);
        expect(getPixelAt(result, 3, 1, 1)[0], expected,
            reason: 'rank=$rank');
      }
    });

    test('edge pixels are unchanged', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      pixels[0] = 42;
      final result = applyRankFilter(pixels, 3, 3, 5);
      expect(result[0], 42);
    });
  });

  // ── applyErosion / applyDilation ─────────────────────────────────────────────

  group('applyErosion', () {
    test('all-white with low threshold stays white', () {
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final pixels = makeBuffer(3, 3, 255, 255, 255, 255);
      final result = applyErosion(pixels, 3, 3, kernel);
      expect(getPixelAt(result, 3, 1, 1)[0], 255);
    });

    test('black neighbor causes erosion', () {
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final pixels = makeBuffer(3, 3, 255, 255, 255, 255);
      pixels[0] = 0; pixels[1] = 0; pixels[2] = 0;
      final result = applyErosion(pixels, 3, 3, kernel);
      expect(getPixelAt(result, 3, 1, 1)[0], 0);
    });

    test('high threshold erodes even bright pixels', () {
      // threshold = 800 → brightness must be >= 800 (max is 765)
      final kernel = List.generate(3, (_) => List.filled(3, 800.0));
      final pixels = makeBuffer(3, 3, 255, 255, 255, 255);
      final result = applyErosion(pixels, 3, 3, kernel);
      // All neighbors fail threshold → eroded to black
      expect(getPixelAt(result, 3, 1, 1)[0], 0);
    });

    test('zero threshold never erodes', () {
      final kernel = List.generate(3, (_) => List.filled(3, 0.0));
      final pixels = makeBuffer(3, 3, 0, 0, 0, 255);
      final result = applyErosion(pixels, 3, 3, kernel);
      // brightness 0 is not < 0 → not eroded → white
      expect(getPixelAt(result, 3, 1, 1)[0], 255);
    });

    test('edge pixels are unchanged', () {
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      final result = applyErosion(pixels, 3, 3, kernel);
      expect(getPixelAt(result, 3, 0, 0)[0], 100);
    });
  });

  group('applyDilation', () {
    test('all-black with high threshold stays black', () {
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final pixels = makeBuffer(3, 3, 0, 0, 0, 255);
      final result = applyDilation(pixels, 3, 3, kernel);
      expect(getPixelAt(result, 3, 1, 1)[0], 0);
    });

    test('bright neighbor causes dilation', () {
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final pixels = makeBuffer(3, 3, 0, 0, 0, 255);
      pixels[0] = 255; pixels[1] = 255; pixels[2] = 255;
      final result = applyDilation(pixels, 3, 3, kernel);
      expect(getPixelAt(result, 3, 1, 1)[0], 255);
    });

    test('zero threshold dilates everything', () {
      final kernel = List.generate(3, (_) => List.filled(3, 0.0));
      final pixels = makeBuffer(3, 3, 0, 0, 0, 255);
      final result = applyDilation(pixels, 3, 3, kernel);
      // brightness 0 >= 0 → dilated → white
      expect(getPixelAt(result, 3, 1, 1)[0], 255);
    });

    test('very high threshold dilates nothing', () {
      final kernel = List.generate(3, (_) => List.filled(3, 800.0));
      final pixels = makeBuffer(3, 3, 255, 255, 255, 255);
      final result = applyDilation(pixels, 3, 3, kernel);
      // brightness 765 < 800 → not dilated → black
      expect(getPixelAt(result, 3, 1, 1)[0], 0);
    });
  });

  // ── remapChannelRange ────────────────────────────────────────────────────────

  group('remapChannelRange', () {
    test('maps full range to sub-range', () {
      final pixels = Uint8List.fromList([255, 0, 128, 255]);
      final result = remapChannelRange(pixels, 50, 100);
      expect(result[0], 150); // 50 + 255*100~/255
      expect(result[1], 50); // 50 + 0
      expect(result[2], 100); // 50 + 128*100~/255
    });

    test('preserves alpha', () {
      final pixels = Uint8List.fromList([100, 100, 100, 128]);
      final result = remapChannelRange(pixels, 0, 255);
      expect(result[3], 128);
    });
  });

  // ── blendWithMask ────────────────────────────────────────────────────────────

  group('blendWithMask', () {
    // Data-driven: (maskValue, expectedOutput)
    final source = Uint8List.fromList([0, 0, 0, 255]);
    final filtered = Uint8List.fromList([200, 200, 200, 255]);

    for (final (desc, maskVal, expected) in [
      ('white mask keeps source', 255, 0),
      ('black mask uses filtered', 0, 200),
    ]) {
      test(desc, () {
        final mask = Uint8List.fromList([maskVal, maskVal, maskVal, 255]);
        final result = blendWithMask(
          Uint8List.fromList(source), Uint8List.fromList(filtered), mask,
        );
        expect(result[0], expected);
      });
    }

    test('mid-grey mask blends proportionally', () {
      final mask = Uint8List.fromList([128, 128, 128, 255]);
      final result = blendWithMask(
        Uint8List.fromList(source), Uint8List.fromList(filtered), mask,
      );
      expect(result[0], closeTo(100, 2));
    });
  });

  // ── rotateImage ──────────────────────────────────────────────────────────────

  group('rotateImage', () {
    // Data-driven: rotation angles and expected output dimensions for 6x4 image
    final cases = [
      ('0° preserves dimensions', 0.0, 6, 4),
      ('90° swaps dimensions', pi / 2, 4, 6),
      ('180° preserves dimensions', pi, 6, 4),
    ];
    for (final (desc, angle, expectedW, expectedH) in cases) {
      test(desc, () {
        final pixels = makeBuffer(6, 4, 100, 100, 100, 255);
        final (_, outW, outH) = rotateImage(pixels, 6, 4, angle);
        expect(outW, closeTo(expectedW, 1));
        expect(outH, closeTo(expectedH, 1));
      });
    }

    test('result buffer has correct size', () {
      final pixels = makeBuffer(10, 10, 100, 100, 100, 255);
      final (result, outW, outH) = rotateImage(pixels, 10, 10, pi / 4);
      expect(result.length, outW * outH * 4);
    });
  });

  // ── applyFisheyeWarp ─────────────────────────────────────────────────────────

  group('applyFisheyeWarp', () {
    test('center pixel maps to itself', () {
      const w = 5, h = 5;
      final pixels = makeBuffer(w, h, 0, 0, 0, 255);
      const cx = 2, cy = 2;
      pixels[(cy * w + cx) * 4] = 200;
      pixels[(cy * w + cx) * 4 + 1] = 200;
      pixels[(cy * w + cx) * 4 + 2] = 200;
      final result = applyFisheyeWarp(
          pixels, w, h, cx.toDouble(), cy.toDouble(), 5.0);
      expect(getPixelAt(result, w, cx, cy)[0], closeTo(200, 20));
    });

    test('output has same dimensions as input', () {
      const w = 10, h = 10;
      final pixels = makeBuffer(w, h, 100, 100, 100, 255);
      final result = applyFisheyeWarp(pixels, w, h, 5.0, 5.0, 10.0);
      expect(result.length, w * h * 4);
    });
  });

  // ── bilinearEnlarge ──────────────────────────────────────────────────────────

  group('bilinearEnlarge', () {
    test('2x enlargement produces correct size', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      final result = bilinearEnlarge(pixels, 4, 4, 8, 8);
      expect(result.length, 8 * 8 * 4);
    });

    test('uniform image enlarged stays uniform', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      final result = bilinearEnlarge(pixels, 4, 4, 8, 8);
      expect(getPixelAt(result, 8, 4, 4)[0], closeTo(100, 1));
    });

    test('1x1 source fills output with that pixel color', () {
      final pixels = makeBuffer(1, 1, 200, 100, 50, 255);
      final result = bilinearEnlarge(pixels, 1, 1, 4, 4);
      expect(result.length, 4 * 4 * 4);
      for (var i = 0; i < result.length; i += 4) {
        expect(result[i], 200);
        expect(result[i + 1], 100);
        expect(result[i + 2], 50);
      }
    });
  });

  // ── areaAverageReduce ────────────────────────────────────────────────────────

  group('areaAverageReduce', () {
    test('produces correct output size', () {
      final pixels = makeBuffer(8, 8, 100, 100, 100, 255);
      expect(areaAverageReduce(pixels, 8, 8, 4, 4).length, 4 * 4 * 4);
    });

    test('uniform image reduced stays uniform', () {
      final pixels = makeBuffer(8, 8, 100, 100, 100, 255);
      final result = areaAverageReduce(pixels, 8, 8, 4, 4);
      expect(getPixelAt(result, 4, 2, 2)[0], closeTo(100, 1));
    });

    test('alpha is always 255 in output', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 128);
      expect(areaAverageReduce(pixels, 4, 4, 2, 2)[3], 255);
    });

    test('1x1 source fills output with that pixel color', () {
      final pixels = makeBuffer(1, 1, 200, 100, 50, 255);
      final result = areaAverageReduce(pixels, 1, 1, 1, 1);
      expect(result[0], 200);
      expect(result[1], 100);
      expect(result[2], 50);
    });
  });

  // ── reflectImage ─────────────────────────────────────────────────────────────

  group('reflectImage', () {
    test('output has same size as input', () {
      final pixels = makeBuffer(4, 4, 100, 100, 100, 255);
      expect(reflectImage(pixels, 4, 4, 1.0, 0.0).length, pixels.length);
    });

    test('horizontal reflection across y=height/2 flips vertically', () {
      // 4x4 image: top row red, bottom row blue
      final pixels = makeBuffer(4, 4, 0, 0, 255, 255); // all blue
      for (var x = 0; x < 4; x++) {
        final i = (0 * 4 + x) * 4; // row 0
        pixels[i] = 255; pixels[i + 1] = 0; pixels[i + 2] = 0; // red
      }
      // Reflect across y = 0*x + 2 (horizontal line at y=2)
      final result = reflectImage(pixels, 4, 4, 0.0, 2.0);
      // Row 0 (red) should map to row 4 (out of bounds → white)
      // Row 3 (blue) should map to row 1 → should be blue
      final row1 = getPixelAt(result, 4, 2, 1);
      expect(row1[2], closeTo(255, 20)); // blue channel
    });

    test('uniform image reflects to itself', () {
      final pixels = makeBuffer(5, 5, 120, 120, 120, 255);
      final result = reflectImage(pixels, 5, 5, 1.0, 0.0);
      // Interior pixel should be close to original
      final p = getPixelAt(result, 5, 2, 2);
      expect(p[0], closeTo(120, 10));
    });

    test('out-of-bounds reflection fills with white', () {
      // Small image, reflect far off → most pixels map OOB
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      final result = reflectImage(pixels, 3, 3, 0.0, 100.0);
      // With intercept=100, reflection maps pixels far from image → white
      final p = getPixelAt(result, 3, 1, 1);
      expect(p[0], 255);
    });
  });

  // ── applyWarpTransform ───────────────────────────────────────────────────────

  group('applyWarpTransform', () {
    test('output has same size as input for all modes', () {
      final pixels = makeBuffer(10, 10, 100, 100, 100, 255);
      for (final mode in WarpMode.values) {
        final result = applyWarpTransform(pixels, 10, 10, mode);
        expect(result.length, pixels.length, reason: mode.name);
      }
    });

    test('uniform image stays mostly uniform after wave warp', () {
      final pixels = makeBuffer(10, 10, 100, 100, 100, 255);
      final result = applyWarpTransform(pixels, 10, 10, WarpMode.wave);
      final p = getPixelAt(result, 10, 5, 5);
      expect(p[0], anyOf(closeTo(100, 5), closeTo(255, 5)));
    });
  });

  // ── cropPixels ───────────────────────────────────────────────────────────────

  group('cropPixels', () {
    /// Builds a 4x4 image with red = sequential index for easy verification.
    Uint8List buildIndexedImage() {
      final pixels = Uint8List(4 * 4 * 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          final i = (y * 4 + x) * 4;
          pixels[i] = y * 4 + x; // red = sequential
          pixels[i + 1] = 0;
          pixels[i + 2] = 0;
          pixels[i + 3] = 255;
        }
      }
      return pixels;
    }

    test('extracts correct sub-region', () {
      final pixels = buildIndexedImage();
      final result = cropPixels(pixels, 4, 1, 1, 2, 2);
      expect(result.length, 2 * 2 * 4);
      expect(result[0], 5); // (1,1) = 1*4+1
      expect(result[4], 6); // (2,1) = 1*4+2
      expect(result[8], 9); // (1,2) = 2*4+1
      expect(result[12], 10); // (2,2) = 2*4+2
    });

    test('full image crop returns copy', () {
      final pixels = makeBuffer(3, 3, 42, 42, 42, 255);
      final result = cropPixels(pixels, 3, 0, 0, 3, 3);
      expect(result.length, pixels.length);
      expect(result[0], 42);
    });

    test('single row extraction', () {
      final pixels = buildIndexedImage();
      final result = cropPixels(pixels, 4, 0, 2, 4, 1);
      expect(result.length, 4 * 1 * 4);
      for (var x = 0; x < 4; x++) {
        expect(result[x * 4], 2 * 4 + x); // row 2
      }
    });

    test('single column extraction', () {
      final pixels = buildIndexedImage();
      final result = cropPixels(pixels, 4, 1, 0, 1, 4);
      expect(result.length, 1 * 4 * 4);
      for (var y = 0; y < 4; y++) {
        expect(result[y * 4], y * 4 + 1); // column 1
      }
    });

    test('1x1 crop returns single pixel', () {
      final pixels = Uint8List.fromList([10, 20, 30, 255, 40, 50, 60, 255]);
      final result = cropPixels(pixels, 2, 1, 0, 1, 1);
      expect(result, [40, 50, 60, 255]);
    });
  });

  // ── dissolveImages ──────────────────────────────────────────────────────────

  group('dissolveImages', () {
    test('t=0 returns copy of from buffer', () {
      final from = Uint8List.fromList([10, 20, 30, 255]);
      final to = Uint8List.fromList([200, 210, 220, 255]);
      final result = dissolveImages(from, to, 0.0);
      expect(result, [10, 20, 30, 255]);
    });

    test('t=1 returns copy of to buffer', () {
      final from = Uint8List.fromList([10, 20, 30, 255]);
      final to = Uint8List.fromList([200, 210, 220, 255]);
      final result = dissolveImages(from, to, 1.0);
      expect(result, [200, 210, 220, 255]);
    });

    test('t=0.5 returns midpoint of each channel', () {
      final from = Uint8List.fromList([0, 100, 200, 255]);
      final to = Uint8List.fromList([100, 200, 50, 255]);
      final result = dissolveImages(from, to, 0.5);
      expect(result[0], 50);  // (0 + 100) / 2
      expect(result[1], 150); // (100 + 200) / 2
      expect(result[2], 125); // (200 + 50) / 2
      expect(result[3], 255); // alpha always 255
    });

    test('alpha is always 255 for intermediate t regardless of input alpha', () {
      final from = Uint8List.fromList([10, 20, 30, 0]);
      final to = Uint8List.fromList([200, 210, 220, 128]);
      for (final t in [0.25, 0.5, 0.75]) {
        final result = dissolveImages(from, to, t);
        expect(result[3], 255, reason: 'alpha should be 255 at t=$t');
      }
    });

    test('t=0 and t=1 fast paths copy input alpha as-is', () {
      final from = Uint8List.fromList([10, 20, 30, 0]);
      final to = Uint8List.fromList([200, 210, 220, 128]);
      expect(dissolveImages(from, to, 0.0)[3], 0);
      expect(dissolveImages(from, to, 1.0)[3], 128);
    });

    test('single pixel (4 bytes) works correctly', () {
      final from = Uint8List.fromList([255, 0, 0, 255]);
      final to = Uint8List.fromList([0, 0, 255, 255]);
      final result = dissolveImages(from, to, 0.5);
      expect(result[0], 128); // red fades
      expect(result[1], 0);
      expect(result[2], 128); // blue grows
      expect(result[3], 255);
    });

    test('multi-pixel buffer interpolates each pixel independently', () {
      final from = Uint8List.fromList([
        0, 0, 0, 255,     // pixel 0: black
        255, 255, 255, 255, // pixel 1: white
      ]);
      final to = Uint8List.fromList([
        255, 255, 255, 255, // pixel 0: white
        0, 0, 0, 255,       // pixel 1: black
      ]);
      final result = dissolveImages(from, to, 0.25);
      // pixel 0: 0.75*0 + 0.25*255 = 64
      expect(result[0], 64);
      expect(result[1], 64);
      expect(result[2], 64);
      // pixel 1: 0.75*255 + 0.25*0 = 191
      expect(result[4], 191);
      expect(result[5], 191);
      expect(result[6], 191);
    });

    test('black-to-white dissolve produces expected grays', () {
      final from = makeBuffer(1, 1, 0, 0, 0, 255);
      final to = makeBuffer(1, 1, 255, 255, 255, 255);
      for (final (t, expected) in [
        (0.0, 0),
        (0.25, 64),
        (0.5, 128),
        (0.75, 191),
        (1.0, 255),
      ]) {
        final result = dissolveImages(from, to, t);
        expect(result[0], expected, reason: 'red at t=$t');
        expect(result[1], expected, reason: 'green at t=$t');
        expect(result[2], expected, reason: 'blue at t=$t');
      }
    });

    test('result is a new buffer, not same reference as input', () {
      final from = Uint8List.fromList([10, 20, 30, 255]);
      final to = Uint8List.fromList([200, 210, 220, 255]);
      final resultAtZero = dissolveImages(from, to, 0.0);
      final resultAtOne = dissolveImages(from, to, 1.0);
      final resultAtHalf = dissolveImages(from, to, 0.5);
      expect(identical(resultAtZero, from), isFalse);
      expect(identical(resultAtOne, to), isFalse);
      expect(identical(resultAtHalf, from), isFalse);
      expect(identical(resultAtHalf, to), isFalse);
    });

    test('empty buffers (length 0) returns empty result', () {
      final from = Uint8List(0);
      final to = Uint8List(0);
      final result = dissolveImages(from, to, 0.5);
      expect(result.length, 0);
    });
  });
}
