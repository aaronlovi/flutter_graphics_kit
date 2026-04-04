import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

void main() {
  // ── binaryThreshold ──────────────────────────────────────────────────────────

  group('binaryThreshold', () {
    // Data-driven: (description, r, g, b, cutoff, expectedValue)
    final cases = [
      ('pixels above cutoff become white', 200, 200, 200, 100, 255),
      ('pixels below cutoff become black', 50, 50, 50, 100, 0),
      ('pixel at exact cutoff becomes white', 150, 150, 150, 150, 255),
      ('cutoff 0 makes everything white', 0, 0, 0, 0, 255),
      ('cutoff 256 makes everything black', 255, 255, 255, 256, 0),
    ];
    for (final (desc, r, g, b, cutoff, expected) in cases) {
      test(desc, () {
        final pixels = makeBuffer(1, 1, r, g, b, 255);
        final result = binaryThreshold(pixels, cutoff);
        expect(result[0], expected);
        expect(result[1], expected);
        expect(result[2], expected);
      });
    }

    test('preserves alpha channel', () {
      final pixels = makeBuffer(1, 1, 200, 200, 200, 128);
      final result = binaryThreshold(pixels, 100);
      expect(result[3], 128);
    });

    test('handles multiple pixels', () {
      final pixels = Uint8List.fromList([
        200, 200, 200, 255, // bright — above 100
        30, 30, 30, 255, // dark — below 100
      ]);
      final result = binaryThreshold(pixels, 100);
      expect(getPixelAt(result, 2, 0, 0), [255, 255, 255, 255]);
      expect(getPixelAt(result, 2, 1, 0), [0, 0, 0, 255]);
    });

    test('does not modify source buffer', () {
      final pixels = makeBuffer(1, 1, 100, 100, 100, 255);
      binaryThreshold(pixels, 50);
      expect(getPixelAt(pixels, 1, 0, 0), [100, 100, 100, 255]);
    });

    test('asymmetric RGB uses average brightness', () {
      // R=255, G=0, B=0 → brightness = (255+0+0) ~/ 3 = 85
      final pixels = Uint8List.fromList([255, 0, 0, 255]);
      expect(binaryThreshold(pixels, 85)[0], 255); // 85 >= 85
      expect(binaryThreshold(pixels, 86)[0], 0); // 85 < 86
    });
  });

  // ── channelThreshold ────────────────────────────────────────────────────────

  group('channelThreshold', () {
    for (final (desc, channel, value, cutoff, expected) in [
      ('red above cutoff → white', ColorChannel.red, 200, 100, 255),
      ('green below cutoff → black', ColorChannel.green, 50, 100, 0),
      ('blue above cutoff → white', ColorChannel.blue, 200, 100, 255),
      ('exact cutoff → white', ColorChannel.red, 100, 100, 255),
    ]) {
      test(desc, () {
        final pixels = Uint8List(4);
        pixels[channel.index] = value;
        pixels[3] = 255;
        final result = channelThreshold(pixels, channel, cutoff);
        expect(result[0], expected);
      });
    }

    test('preserves alpha channel', () {
      final pixels = Uint8List.fromList([200, 50, 50, 128]);
      final result = channelThreshold(pixels, ColorChannel.red, 100);
      expect(result[3], 128);
    });
  });

  // ── subtractiveEdge ──────────────────────────────────────────────────────────

  group('subtractiveEdge', () {
    test('uniform image produces black edges', () {
      final pixels = makeBuffer(3, 3, 200, 200, 200, 255);
      final result = subtractiveEdge(pixels, 3, 3);
      expect(getPixelAt(result, 3, 1, 1), [0, 0, 0, 255]);
    });

    test('border pixels are black', () {
      final pixels = makeBuffer(2, 2, 200, 100, 50, 255);
      final result = subtractiveEdge(pixels, 2, 2);
      for (var i = 0; i < 4; i++) {
        expect(result[i * 4], 0, reason: 'pixel $i should be black');
      }
    });

    test('detects edge between different colors', () {
      final pixels = Uint8List.fromList([
        255, 255, 255, 255, 100, 100, 100, 255,
        100, 100, 100, 255, 0, 0, 0, 255,
      ]);
      final result = subtractiveEdge(pixels, 2, 2);
      // (0,0) diagonal to (1,1): |255-0| = 255
      expect(getPixelAt(result, 2, 0, 0), [255, 255, 255, 255]);
    });

    test('preserves alpha', () {
      final pixels = makeBuffer(2, 2, 200, 200, 200, 128);
      final result = subtractiveEdge(pixels, 2, 2);
      expect(result[3], 128);
    });

    test('1x1 image returns black with preserved alpha', () {
      final pixels = Uint8List.fromList([200, 150, 100, 128]);
      final result = subtractiveEdge(pixels, 1, 1);
      expect(result[0], 0);
      expect(result[3], 128);
    });
  });

  // ── neighborhoodEdge ────────────────────────────────────────────────────────

  group('neighborhoodEdge', () {
    test('uniform image produces zero edges', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      final result = neighborhoodEdge(pixels, 3, 3);
      expect(getPixelAt(result, 3, 1, 1), [0, 0, 0, 255]);
    });

    test('border pixels are black', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 255);
      final result = neighborhoodEdge(pixels, 3, 3);
      expect(getPixelAt(result, 3, 0, 0), [0, 0, 0, 255]);
      expect(getPixelAt(result, 3, 1, 0), [0, 0, 0, 255]);
    });

    test('bright center surrounded by dark produces max edge', () {
      final pixels = makeBuffer(3, 3, 0, 0, 0, 255);
      setPixelAt(pixels, 3, 1, 1, 255, 255, 255, 255);
      final result = neighborhoodEdge(pixels, 3, 3);
      // 8 * 255 = 2040, clamped to 255
      expect(getPixelAt(result, 3, 1, 1)[0], 255);
    });

    test('preserves alpha', () {
      final pixels = makeBuffer(3, 3, 100, 100, 100, 128);
      final result = neighborhoodEdge(pixels, 3, 3);
      final centerAlpha = result[(1 * 3 + 1) * 4 + 3];
      expect(centerAlpha, 128);
    });
  });

  // ── chromaKeyMask ──────────────────────────────────────────────────────────

  group('chromaKeyMask', () {
    test('key color pixels become white, others black', () {
      final pixels = Uint8List.fromList([
        100, 150, 200, 255, // pixel 0 — key
        100, 150, 200, 255, // pixel 1 — matches key
        50, 50, 50, 255, // pixel 2 — different
      ]);
      final result = chromaKeyMask(pixels);
      expect(getPixelAt(result, 3, 0, 0), [255, 255, 255, 255]);
      expect(getPixelAt(result, 3, 1, 0), [255, 255, 255, 255]);
      expect(getPixelAt(result, 3, 2, 0), [0, 0, 0, 255]);
    });

    test('single pixel image returns white', () {
      final result = chromaKeyMask(Uint8List.fromList([42, 42, 42, 255]));
      expect(result[0], 255);
    });

    test('alpha is always 255 in output', () {
      final result = chromaKeyMask(Uint8List.fromList([100, 100, 100, 64]));
      expect(result[3], 255);
    });
  });

  // ── chromaKeyCompose ────────────────────────────────────────────────────────

  group('chromaKeyCompose', () {
    test('key pixels use background, non-key use foreground', () {
      final bg = Uint8List.fromList([10, 20, 30, 255, 40, 50, 60, 255]);
      final fg = Uint8List.fromList([
        0, 255, 0, 255, // key
        200, 100, 50, 255, // non-key
      ]);
      final result = chromaKeyCompose(bg, fg);
      // Pixel 0 matches key → bg; pixel 1 doesn't → fg
      expect(getPixelAt(result, 2, 0, 0), [10, 20, 30, 255]);
      expect(getPixelAt(result, 2, 1, 0), [200, 100, 50, 255]);
    });

    test('alpha is always 255 in output', () {
      final bg = Uint8List.fromList([10, 20, 30, 128]);
      final fg = Uint8List.fromList([10, 20, 30, 64]);
      final result = chromaKeyCompose(bg, fg);
      expect(result[3], 255);
    });
  });

  // ── chromaKeyComposeAntiAliased ──────────────────────────────────────────────

  group('chromaKeyComposeAntiAliased', () {
    test('all-key image uses background', () {
      final bg = makeBuffer(3, 3, 100, 50, 25, 255);
      final fg = makeBuffer(3, 3, 0, 255, 0, 255); // key = (0,255,0)
      final result = chromaKeyComposeAntiAliased(bg, fg, 3, 3);
      expect(getPixelAt(result, 3, 1, 1)[0], 100);
    });

    test('border pixels always use background', () {
      final bg = makeBuffer(3, 3, 100, 50, 25, 255);
      final fg = makeBuffer(3, 3, 200, 150, 75, 255);
      final result = chromaKeyComposeAntiAliased(bg, fg, 3, 3);
      expect(getPixelAt(result, 3, 0, 0)[0], 100);
    });

    test('interior pixel blends proportionally to key neighbors', () {
      final bg = makeBuffer(3, 3, 100, 50, 25, 255);
      final fg = makeBuffer(3, 3, 200, 150, 75, 255);
      // key = fg[0..2] = (200,150,75); make all but pixel 0 non-key
      for (var i = 1; i < 9; i++) {
        fg[i * 4] = 180;
        fg[i * 4 + 1] = 130;
        fg[i * 4 + 2] = 60;
      }
      final result = chromaKeyComposeAntiAliased(bg, fg, 3, 3);
      // Center has 1 key neighbor / 9 → (8/9)*180 + (1/9)*100 ≈ 171
      expect(getPixelAt(result, 3, 1, 1)[0], closeTo(171, 2));
    });
  });

  // ── averageImages ──────────────────────────────────────────────────────────

  group('averageImages', () {
    test('identical buffers equal original', () {
      final buf = makeBuffer(1, 2, 100, 150, 200, 255);
      final result = averageImages([buf, Uint8List.fromList(buf)]);
      expect(getPixelAt(result, 2, 0, 0), [100, 150, 200, 255]);
    });

    test('black + white averages to grey', () {
      final result = averageImages([
        makeBuffer(1, 1, 0, 0, 0, 255),
        makeBuffer(1, 1, 254, 254, 254, 255),
      ]);
      expect(getPixelAt(result, 1, 0, 0), [127, 127, 127, 255]);
    });

    test('single buffer returns a copy', () {
      final buf = makeBuffer(1, 1, 42, 43, 44, 255);
      final result = averageImages([buf]);
      expect(getPixelAt(result, 1, 0, 0), [42, 43, 44, 255]);
    });

    test('three buffers average correctly', () {
      final result = averageImages([
        makeBuffer(1, 1, 90, 0, 0, 255),
        makeBuffer(1, 1, 0, 90, 0, 255),
        makeBuffer(1, 1, 0, 0, 90, 255),
      ]);
      expect(getPixelAt(result, 1, 0, 0), [30, 30, 30, 255]);
    });

    test('alpha comes from first buffer', () {
      final result = averageImages([
        makeBuffer(1, 1, 100, 100, 100, 128),
        makeBuffer(1, 1, 100, 100, 100, 64),
      ]);
      expect(result[3], 128);
    });
  });

  // ── amplifyEdges ──────────────────────────────────────────────────────────

  group('amplifyEdges', () {
    for (final (desc, factor, input, expected) in [
      ('factor 1.0 unchanged', 1.0, 100, 100),
      ('factor 2.0 doubles', 2.0, 50, 100),
      ('factor 2.0 clamps to 255', 2.0, 200, 255),
      ('factor 0.0 produces black', 0.0, 128, 0),
      ('factor 0.5 halves', 0.5, 200, 100),
    ]) {
      test(desc, () {
        final pixels = makeBuffer(1, 1, input, input, input, 255);
        final result = amplifyEdges(pixels, factor);
        expect(result[0], expected);
      });
    }

    test('preserves alpha', () {
      final pixels = makeBuffer(1, 1, 100, 100, 100, 128);
      final result = amplifyEdges(pixels, 2.0);
      expect(result[3], 128);
    });
  });
}
