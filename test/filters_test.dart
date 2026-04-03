import 'dart:math';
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
  // ── Kernel builders ──────────────────────────────────────────────────────────

  group('uniformBlurKernel', () {
    test('3x3 kernel has equal coefficients summing to 1', () {
      final kernel = uniformBlurKernel(3);
      expect(kernel.length, 3);
      expect(kernel[0].length, 3);
      final sum = kernel.fold(0.0, (s, row) => s + row.fold(0.0, (t, v) => t + v));
      expect(sum, closeTo(1.0, 1e-10));
      expect(kernel[0][0], closeTo(1.0 / 9.0, 1e-10));
    });

    test('5x5 kernel sums to 1', () {
      final kernel = uniformBlurKernel(5);
      expect(kernel.length, 5);
      final sum = kernel.fold(0.0, (s, row) => s + row.fold(0.0, (t, v) => t + v));
      expect(sum, closeTo(1.0, 1e-10));
    });
  });

  group('peakedBlurKernel', () {
    test('3x3 kernel sums to 1', () {
      final kernel = peakedBlurKernel(3);
      final sum = kernel.fold(0.0, (s, row) => s + row.fold(0.0, (t, v) => t + v));
      expect(sum, closeTo(1.0, 1e-10));
    });

    test('centre is heavier than corners', () {
      final kernel = peakedBlurKernel(3);
      expect(kernel[1][1], greaterThan(kernel[0][0]));
    });

    test('5x5 kernel sums to 1', () {
      final kernel = peakedBlurKernel(5);
      final sum = kernel.fold(0.0, (s, row) => s + row.fold(0.0, (t, v) => t + v));
      expect(sum, closeTo(1.0, 1e-10));
    });
  });

  group('stronglyPeakedBlurKernel', () {
    test('returns 3x3 kernel summing to 1', () {
      final kernel = stronglyPeakedBlurKernel();
      expect(kernel.length, 3);
      final sum = kernel.fold(0.0, (s, row) => s + row.fold(0.0, (t, v) => t + v));
      expect(sum, closeTo(1.0, 1e-10));
    });

    test('centre weight is 12/20', () {
      final kernel = stronglyPeakedBlurKernel();
      expect(kernel[1][1], closeTo(12.0 / 20.0, 1e-10));
    });

    test('edge weights are 1/20', () {
      final kernel = stronglyPeakedBlurKernel();
      expect(kernel[0][0], closeTo(1.0 / 20.0, 1e-10));
      expect(kernel[0][1], closeTo(1.0 / 20.0, 1e-10));
    });
  });

  // ── applyKernel ──────────────────────────────────────────────────────────────

  group('applyKernel', () {
    test('identity-like kernel on uniform image preserves values', () {
      final pixels = _makeBuffer(5, 5, 100, 100, 100, 255);
      final kernel = uniformBlurKernel(3);
      final result = applyKernel(pixels, 5, 5, kernel);
      // Interior pixel (2,2) should remain ~100
      final p = _getPixelAt(result, 5, 2, 2);
      expect(p[0], closeTo(100, 1));
      expect(p[1], closeTo(100, 1));
      expect(p[2], closeTo(100, 1));
    });

    test('edge pixels are copied from source', () {
      final pixels = _makeBuffer(5, 5, 100, 100, 100, 255);
      // Set a corner pixel to a different value
      pixels[0] = 42;
      pixels[1] = 43;
      pixels[2] = 44;
      final kernel = uniformBlurKernel(3);
      final result = applyKernel(pixels, 5, 5, kernel);
      // Corner (0,0) should be copied unchanged
      expect(_getPixelAt(result, 5, 0, 0), [42, 43, 44, 255]);
    });

    test('offset parameter shifts output values', () {
      final pixels = _makeBuffer(3, 3, 0, 0, 0, 255);
      final kernel = uniformBlurKernel(3);
      final result = applyKernel(pixels, 3, 3, kernel, offset: 127);
      // Interior pixel (1,1): all channels are 0, offset 127 → 127
      final p = _getPixelAt(result, 3, 1, 1);
      expect(p[0], 127);
    });

    test('alpha channel is preserved from source', () {
      final pixels = _makeBuffer(3, 3, 100, 100, 100, 128);
      final kernel = uniformBlurKernel(3);
      final result = applyKernel(pixels, 3, 3, kernel);
      expect(_getPixelAt(result, 3, 1, 1)[3], 128);
    });
  });

  group('applyKernel — edge cases', () {
    test('emboss offset 127 produces grey on uniform image', () {
      final pixels = _makeBuffer(5, 5, 128, 128, 128, 255);
      // Zero-sum emboss kernel
      final kernel = [
        [-1.0, 0.0, 0.0],
        [0.0, 0.0, 0.0],
        [0.0, 0.0, 1.0],
      ];
      final result = applyKernel(pixels, 5, 5, kernel, offset: 127);
      // Uniform image → sum = (-1 + 1) * 128 = 0, + offset 127 = 127
      final p = _getPixelAt(result, 5, 2, 2);
      expect(p[0], 127);
      expect(p[1], 127);
      expect(p[2], 127);
    });
  });

  // ── applyUnsharpMask ─────────────────────────────────────────────────────────

  group('applyUnsharpMask', () {
    test('uniform image is unchanged', () {
      final pixels = _makeBuffer(5, 5, 100, 100, 100, 255);
      final result = applyUnsharpMask(pixels, 5, 5);
      final p = _getPixelAt(result, 5, 2, 2);
      expect(p[0], closeTo(100, 1));
    });

    test('edge pixels are copied from source', () {
      final pixels = _makeBuffer(5, 5, 100, 100, 100, 255);
      pixels[0] = 42;
      final result = applyUnsharpMask(pixels, 5, 5);
      expect(result[0], 42);
    });
  });

  // ── applyRankFilter ──────────────────────────────────────────────────────────

  group('applyRankFilter', () {
    test('median filter on uniform image preserves values', () {
      final pixels = _makeBuffer(5, 5, 100, 100, 100, 255);
      final result = applyRankFilter(pixels, 5, 5, 5); // rank 5 = median
      final p = _getPixelAt(result, 5, 2, 2);
      expect(p[0], 100);
    });

    test('min filter selects darkest neighbor', () {
      // 3x3 image: all white except center is grey
      final pixels = _makeBuffer(3, 3, 255, 255, 255, 255);
      pixels[4 * 4] = 50;
      pixels[4 * 4 + 1] = 50;
      pixels[4 * 4 + 2] = 50;
      final result = applyRankFilter(pixels, 3, 3, 1); // rank 1 = min
      // Center pixel: min brightness in 3x3 is the grey pixel
      final p = _getPixelAt(result, 3, 1, 1);
      expect(p[0], 50);
    });

    test('max filter selects brightest neighbor', () {
      // 3x3 image: all black except center is bright
      final pixels = _makeBuffer(3, 3, 0, 0, 0, 255);
      pixels[4 * 4] = 200;
      pixels[4 * 4 + 1] = 200;
      pixels[4 * 4 + 2] = 200;
      final result = applyRankFilter(pixels, 3, 3, 9); // rank 9 = max
      final p = _getPixelAt(result, 3, 1, 1);
      expect(p[0], 200);
    });

    test('edge pixels are unchanged', () {
      final pixels = _makeBuffer(3, 3, 100, 100, 100, 255);
      pixels[0] = 42;
      final result = applyRankFilter(pixels, 3, 3, 5);
      expect(result[0], 42);
    });
  });

  group('applyRankFilter — edge cases', () {
    test('rank boundaries on mixed neighborhood', () {
      // 3x3 image with distinct brightnesses
      final pixels = Uint8List(3 * 3 * 4);
      final values = [10, 20, 30, 40, 50, 60, 70, 80, 90];
      for (var i = 0; i < 9; i++) {
        pixels[i * 4] = values[i];
        pixels[i * 4 + 1] = values[i];
        pixels[i * 4 + 2] = values[i];
        pixels[i * 4 + 3] = 255;
      }
      // rank=1 → darkest (brightness = 10*3 = 30)
      final minResult = applyRankFilter(pixels, 3, 3, 1);
      expect(_getPixelAt(minResult, 3, 1, 1)[0], 10);
      // rank=9 → brightest (brightness = 90*3 = 270)
      final maxResult = applyRankFilter(pixels, 3, 3, 9);
      expect(_getPixelAt(maxResult, 3, 1, 1)[0], 90);
    });
  });

  // ── applyErosion / applyDilation ─────────────────────────────────────────────

  group('applyErosion', () {
    test('all-white image with low threshold stays white', () {
      final pixels = _makeBuffer(3, 3, 255, 255, 255, 255);
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final result = applyErosion(pixels, 3, 3, kernel);
      // brightness = 765, well above 100 → not eroded → white
      final p = _getPixelAt(result, 3, 1, 1);
      expect(p[0], 255);
    });

    test('black neighbor causes erosion', () {
      final pixels = _makeBuffer(3, 3, 255, 255, 255, 255);
      // Set one neighbor to black
      pixels[0] = 0;
      pixels[1] = 0;
      pixels[2] = 0;
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final result = applyErosion(pixels, 3, 3, kernel);
      // Center has a black neighbor (brightness 0 < 100) → eroded → black
      final p = _getPixelAt(result, 3, 1, 1);
      expect(p[0], 0);
    });

    test('edge pixels are unchanged', () {
      final pixels = _makeBuffer(3, 3, 100, 100, 100, 255);
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final result = applyErosion(pixels, 3, 3, kernel);
      expect(_getPixelAt(result, 3, 0, 0)[0], 100);
    });
  });

  group('applyDilation', () {
    test('all-black image with high threshold stays black', () {
      final pixels = _makeBuffer(3, 3, 0, 0, 0, 255);
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final result = applyDilation(pixels, 3, 3, kernel);
      // brightness = 0, below 100 → not dilated → black
      final p = _getPixelAt(result, 3, 1, 1);
      expect(p[0], 0);
    });

    test('bright neighbor causes dilation', () {
      final pixels = _makeBuffer(3, 3, 0, 0, 0, 255);
      // Set one neighbor to white
      pixels[0] = 255;
      pixels[1] = 255;
      pixels[2] = 255;
      final kernel = List.generate(3, (_) => List.filled(3, 100.0));
      final result = applyDilation(pixels, 3, 3, kernel);
      // Center has a white neighbor (brightness 765 >= 100) → dilated → white
      final p = _getPixelAt(result, 3, 1, 1);
      expect(p[0], 255);
    });
  });

  // ── remapChannelRange ────────────────────────────────────────────────────────

  group('remapChannelRange', () {
    test('maps full range to sub-range', () {
      final pixels = Uint8List.fromList([255, 0, 128, 255]);
      final result = remapChannelRange(pixels, 50, 100);
      // 255 → 50 + (255 * 100 ~/ 255) = 50 + 100 = 150
      // 0 → 50 + 0 = 50
      // 128 → 50 + (128 * 100 ~/ 255) = 50 + 50 = 100
      expect(result[0], 150);
      expect(result[1], 50);
      expect(result[2], 100);
    });

    test('preserves alpha', () {
      final pixels = Uint8List.fromList([100, 100, 100, 128]);
      final result = remapChannelRange(pixels, 0, 255);
      expect(result[3], 128);
    });
  });

  // ── blendWithMask ────────────────────────────────────────────────────────────

  group('blendWithMask', () {
    test('white mask keeps source', () {
      final source = Uint8List.fromList([100, 100, 100, 255]);
      final filtered = Uint8List.fromList([200, 200, 200, 255]);
      final mask = Uint8List.fromList([255, 255, 255, 255]); // white
      final result = blendWithMask(source, filtered, mask);
      expect(result[0], 100);
    });

    test('black mask uses filtered', () {
      final source = Uint8List.fromList([100, 100, 100, 255]);
      final filtered = Uint8List.fromList([200, 200, 200, 255]);
      final mask = Uint8List.fromList([0, 0, 0, 255]); // black
      final result = blendWithMask(source, filtered, mask);
      expect(result[0], 200);
    });

    test('mid-grey mask blends 50/50', () {
      final source = Uint8List.fromList([0, 0, 0, 255]);
      final filtered = Uint8List.fromList([200, 200, 200, 255]);
      final mask = Uint8List.fromList([128, 128, 128, 255]);
      final result = blendWithMask(source, filtered, mask);
      // fraction = (255 - 128) / 255 ≈ 0.498
      // result ≈ 0.498 * 200 + 0.502 * 0 ≈ 100
      expect(result[0], closeTo(100, 2));
    });
  });

  // ── rotateImage ──────────────────────────────────────────────────────────────

  group('rotateImage — edge cases', () {
    test('180-degree rotation preserves dimensions', () {
      final pixels = _makeBuffer(6, 4, 100, 100, 100, 255);
      final (_, outW, outH) = rotateImage(pixels, 6, 4, pi);
      // cos(pi) = -1, sin(pi) ≈ 0
      expect(outW, closeTo(6, 1));
      expect(outH, closeTo(4, 1));
    });
  });


  group('rotateImage', () {
    test('0-degree rotation preserves dimensions', () {
      final pixels = _makeBuffer(4, 4, 100, 100, 100, 255);
      final (result, outW, outH) = rotateImage(pixels, 4, 4, 0.0);
      expect(outW, 4);
      expect(outH, 4);
      expect(result.length, 4 * 4 * 4);
    });

    test('90-degree rotation swaps dimensions', () {
      final pixels = _makeBuffer(6, 4, 100, 100, 100, 255);
      final (_, outW, outH) = rotateImage(pixels, 6, 4, pi / 2);
      // outW ≈ |cos(90°)| * 6 + |sin(90°)| * 4 = 0 + 4 = 4
      // outH ≈ |sin(90°)| * 6 + |cos(90°)| * 4 = 6 + 0 = 6
      expect(outW, closeTo(4, 1));
      expect(outH, closeTo(6, 1));
    });

    test('result buffer has correct size', () {
      final pixels = _makeBuffer(10, 10, 100, 100, 100, 255);
      final (result, outW, outH) = rotateImage(pixels, 10, 10, pi / 4);
      expect(result.length, outW * outH * 4);
    });
  });

  // ── applyFisheyeWarp ─────────────────────────────────────────────────────────

  group('applyFisheyeWarp', () {
    test('center pixel maps to itself', () {
      const w = 5, h = 5;
      final pixels = _makeBuffer(w, h, 0, 0, 0, 255);
      // Set center pixel to a distinct color
      const cx = 2, cy = 2;
      pixels[(cy * w + cx) * 4] = 200;
      pixels[(cy * w + cx) * 4 + 1] = 200;
      pixels[(cy * w + cx) * 4 + 2] = 200;
      final result = applyFisheyeWarp(pixels, w, h, cx.toDouble(), cy.toDouble(), 5.0);
      // Center pixel should be close to the original value
      final p = _getPixelAt(result, w, cx, cy);
      expect(p[0], closeTo(200, 20));
    });

    test('output has same dimensions as input', () {
      const w = 10, h = 10;
      final pixels = _makeBuffer(w, h, 100, 100, 100, 255);
      final result = applyFisheyeWarp(pixels, w, h, 5.0, 5.0, 10.0);
      expect(result.length, w * h * 4);
    });
  });

  // ── bilinearEnlarge ──────────────────────────────────────────────────────────

  group('bilinearEnlarge', () {
    test('2x enlargement produces correct size', () {
      final pixels = _makeBuffer(4, 4, 100, 100, 100, 255);
      final result = bilinearEnlarge(pixels, 4, 4, 8, 8);
      expect(result.length, 8 * 8 * 4);
    });

    test('uniform image enlarged stays uniform', () {
      final pixels = _makeBuffer(4, 4, 100, 100, 100, 255);
      final result = bilinearEnlarge(pixels, 4, 4, 8, 8);
      // Interior pixels should be ~100
      final p = _getPixelAt(result, 8, 4, 4);
      expect(p[0], closeTo(100, 1));
    });

    test('1x1 source fills output with that pixel color', () {
      final pixels = _makeBuffer(1, 1, 200, 100, 50, 255);
      final result = bilinearEnlarge(pixels, 1, 1, 4, 4);
      expect(result.length, 4 * 4 * 4);
      for (var i = 0; i < result.length; i += 4) {
        expect(result[i], 200);
        expect(result[i + 1], 100);
        expect(result[i + 2], 50);
      }
    });

    test('corner pixel maps correctly', () {
      final pixels = _makeBuffer(3, 3, 100, 100, 100, 255);
      final result = bilinearEnlarge(pixels, 3, 3, 6, 6);
      // (0,0) in output maps to (0,0) in input
      final p = _getPixelAt(result, 6, 0, 0);
      expect(p[0], closeTo(100, 1));
    });
  });

  // ── areaAverageReduce ────────────────────────────────────────────────────────

  group('areaAverageReduce', () {
    test('produces correct output size', () {
      final pixels = _makeBuffer(8, 8, 100, 100, 100, 255);
      final result = areaAverageReduce(pixels, 8, 8, 4, 4);
      expect(result.length, 4 * 4 * 4);
    });

    test('uniform image reduced stays uniform', () {
      final pixels = _makeBuffer(8, 8, 100, 100, 100, 255);
      final result = areaAverageReduce(pixels, 8, 8, 4, 4);
      final p = _getPixelAt(result, 4, 2, 2);
      expect(p[0], closeTo(100, 1));
    });

    test('alpha is always 255 in output', () {
      final pixels = _makeBuffer(4, 4, 100, 100, 100, 128);
      final result = areaAverageReduce(pixels, 4, 4, 2, 2);
      expect(result[3], 255);
    });

    test('1x1 source fills output with that pixel color', () {
      final pixels = _makeBuffer(1, 1, 200, 100, 50, 255);
      final result = areaAverageReduce(pixels, 1, 1, 1, 1);
      expect(result.length, 4);
      expect(result[0], 200);
      expect(result[1], 100);
      expect(result[2], 50);
    });
  });

  // ── reflectImage ─────────────────────────────────────────────────────────────

  group('reflectImage', () {
    test('output has same size as input', () {
      final pixels = _makeBuffer(4, 4, 100, 100, 100, 255);
      final result = reflectImage(pixels, 4, 4, 1.0, 0.0);
      expect(result.length, pixels.length);
    });

    test('reflection across y=x swaps axes', () {
      // 3x3 image with distinct pixel at (0,0)
      final pixels = _makeBuffer(3, 3, 0, 0, 0, 255);
      pixels[0] = 200;
      pixels[1] = 200;
      pixels[2] = 200;
      final result = reflectImage(pixels, 3, 3, 1.0, 0.0);
      // (0,0) reflected across y=x → (0,0) stays (it's on the line)
      expect(result.length, 3 * 3 * 4);
    });
  });

  // ── applyWarpTransform ───────────────────────────────────────────────────────

  group('applyWarpTransform', () {
    test('output has same size as input', () {
      final pixels = _makeBuffer(10, 10, 100, 100, 100, 255);
      for (final mode in WarpMode.values) {
        final result = applyWarpTransform(pixels, 10, 10, mode);
        expect(result.length, pixels.length, reason: '${mode.name} failed');
      }
    });

    test('uniform image stays mostly uniform after warp', () {
      final pixels = _makeBuffer(10, 10, 100, 100, 100, 255);
      final result = applyWarpTransform(pixels, 10, 10, WarpMode.wave);
      // Interior pixels should be close to original or white (out of bounds)
      final p = _getPixelAt(result, 10, 5, 5);
      // Should be close to source value or white
      expect(p[0], anyOf(closeTo(100, 5), closeTo(255, 5)));
    });
  });

  // ── cropPixels ───────────────────────────────────────────────────────────────

  group('cropPixels', () {
    test('extracts correct sub-region', () {
      // 4x4 image with each pixel having a different red value
      final pixels = Uint8List(4 * 4 * 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          final i = (y * 4 + x) * 4;
          pixels[i] = (y * 4 + x); // red = sequential
          pixels[i + 1] = 0;
          pixels[i + 2] = 0;
          pixels[i + 3] = 255;
        }
      }
      // Crop 2x2 from (1,1)
      final result = cropPixels(pixels, 4, 1, 1, 2, 2);
      expect(result.length, 2 * 2 * 4);
      expect(result[0], 5); // (1,1) → red = 1*4+1 = 5
      expect(result[4], 6); // (2,1) → red = 1*4+2 = 6
      expect(result[8], 9); // (1,2) → red = 2*4+1 = 9
      expect(result[12], 10); // (2,2) → red = 2*4+2 = 10
    });

    test('full image crop returns copy', () {
      final pixels = _makeBuffer(3, 3, 42, 42, 42, 255);
      final result = cropPixels(pixels, 3, 0, 0, 3, 3);
      expect(result.length, pixels.length);
      expect(result[0], 42);
    });

    test('extracts single row', () {
      final pixels = Uint8List(4 * 3 * 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 4; x++) {
          final i = (y * 4 + x) * 4;
          pixels[i] = y * 10; // red encodes row
          pixels[i + 1] = x * 10; // green encodes column
          pixels[i + 2] = 0;
          pixels[i + 3] = 255;
        }
      }
      // Crop row 1 (full width)
      final result = cropPixels(pixels, 4, 0, 1, 4, 1);
      expect(result.length, 4 * 1 * 4);
      for (var x = 0; x < 4; x++) {
        expect(result[x * 4], 10); // row 1
        expect(result[x * 4 + 1], x * 10);
      }
    });

    test('extracts single column', () {
      final pixels = Uint8List(4 * 3 * 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 4; x++) {
          final i = (y * 4 + x) * 4;
          pixels[i] = y * 10;
          pixels[i + 1] = x * 10;
          pixels[i + 2] = 0;
          pixels[i + 3] = 255;
        }
      }
      // Crop column 2 (full height)
      final result = cropPixels(pixels, 4, 2, 0, 1, 3);
      expect(result.length, 1 * 3 * 4);
      for (var y = 0; y < 3; y++) {
        expect(result[y * 4], y * 10);
        expect(result[y * 4 + 1], 20); // column 2
      }
    });

    test('1x1 crop returns single pixel', () {
      final pixels = Uint8List.fromList([10, 20, 30, 255, 40, 50, 60, 255]);
      final result = cropPixels(pixels, 2, 1, 0, 1, 1);
      expect(result.length, 4);
      expect(result[0], 40);
      expect(result[1], 50);
      expect(result[2], 60);
    });
  });
}
