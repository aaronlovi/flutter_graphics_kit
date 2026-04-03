import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Creates a pixel buffer filled with a single RGBA color.
Uint8List _makeBuffer(int pixelCount, int r, int g, int b, int a) {
  final pixels = Uint8List(pixelCount * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    pixels[i] = r;
    pixels[i + 1] = g;
    pixels[i + 2] = b;
    pixels[i + 3] = a;
  }
  return pixels;
}

/// Gets the RGBA values at a pixel index.
List<int> _getPixel(Uint8List pixels, int index) {
  final offset = index * 4;
  return [pixels[offset], pixels[offset + 1], pixels[offset + 2], pixels[offset + 3]];
}

void main() {
  group('binaryThreshold', () {
    test('pixels above cutoff become white', () {
      // brightness = (200+200+200) ~/ 3 = 200
      final pixels = _makeBuffer(1, 200, 200, 200, 255);
      final result = binaryThreshold(pixels, 100);
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
    });

    test('pixels below cutoff become black', () {
      // brightness = (50+50+50) ~/ 3 = 50
      final pixels = _makeBuffer(1, 50, 50, 50, 255);
      final result = binaryThreshold(pixels, 100);
      expect(_getPixel(result, 0), [0, 0, 0, 255]);
    });

    test('pixel at exact cutoff becomes white', () {
      // brightness = (150+150+150) ~/ 3 = 150
      final pixels = _makeBuffer(1, 150, 150, 150, 255);
      final result = binaryThreshold(pixels, 150);
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
    });

    test('preserves alpha channel', () {
      final pixels = _makeBuffer(1, 200, 200, 200, 128);
      final result = binaryThreshold(pixels, 100);
      expect(result[3], 128);
    });

    test('handles multiple pixels', () {
      final pixels = Uint8List.fromList([
        200, 200, 200, 255, // bright — above 100
        30, 30, 30, 255, // dark — below 100
      ]);
      final result = binaryThreshold(pixels, 100);
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
      expect(_getPixel(result, 1), [0, 0, 0, 255]);
    });

    test('cutoff 0 makes everything white', () {
      final pixels = _makeBuffer(1, 0, 0, 0, 255);
      final result = binaryThreshold(pixels, 0);
      // brightness = 0, which is >= 0
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
    });

    test('cutoff 256 makes everything black', () {
      final pixels = _makeBuffer(1, 255, 255, 255, 255);
      final result = binaryThreshold(pixels, 256);
      // brightness = 255, which is < 256
      expect(_getPixel(result, 0), [0, 0, 0, 255]);
    });

    test('does not modify source buffer', () {
      final pixels = _makeBuffer(1, 100, 100, 100, 255);
      binaryThreshold(pixels, 50);
      expect(_getPixel(pixels, 0), [100, 100, 100, 255]);
    });
  });

  group('binaryThreshold — edge cases', () {
    test('asymmetric RGB uses average brightness', () {
      // R=255, G=0, B=0 → brightness = (255+0+0) ~/ 3 = 85
      final pixels = Uint8List.fromList([255, 0, 0, 255]);
      expect(_getPixel(binaryThreshold(pixels, 85), 0), [255, 255, 255, 255]); // 85 >= 85
      expect(_getPixel(binaryThreshold(pixels, 86), 0), [0, 0, 0, 255]); // 85 < 86
    });
  });

  group('channelThreshold', () {
    test('thresholds on red channel', () {
      final pixels = Uint8List.fromList([200, 50, 50, 255]);
      final result = channelThreshold(pixels, ColorChannel.red, 100);
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
    });

    test('thresholds on green channel', () {
      final pixels = Uint8List.fromList([200, 50, 200, 255]);
      final result = channelThreshold(pixels, ColorChannel.green, 100);
      expect(_getPixel(result, 0), [0, 0, 0, 255]);
    });

    test('thresholds on blue channel', () {
      final pixels = Uint8List.fromList([50, 50, 200, 255]);
      final result = channelThreshold(pixels, ColorChannel.blue, 100);
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
    });

    test('preserves alpha channel', () {
      final pixels = Uint8List.fromList([200, 50, 50, 128]);
      final result = channelThreshold(pixels, ColorChannel.red, 100);
      expect(result[3], 128);
    });

    test('exact cutoff yields white', () {
      final pixels = Uint8List.fromList([100, 0, 0, 255]);
      final result = channelThreshold(pixels, ColorChannel.red, 100);
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
    });
  });

  group('subtractiveEdge', () {
    test('uniform image produces black edges', () {
      // 3x3 uniform white image
      final pixels = _makeBuffer(9, 200, 200, 200, 255);
      final result = subtractiveEdge(pixels, 3, 3);
      // Interior pixel (1,1) has diagonal neighbor (2,2), same color → 0 diff
      expect(_getPixel(result, 4), [0, 0, 0, 255]); // pixel (1,1) = index 4
    });

    test('border pixels are black', () {
      final pixels = _makeBuffer(4, 200, 100, 50, 255);
      final result = subtractiveEdge(pixels, 2, 2);
      // Last row (y=1) and last col (x=1) should be black
      expect(_getPixel(result, 1)[0], 0); // (1,0) — last column
      expect(_getPixel(result, 2)[0], 0); // (0,1) — last row
      expect(_getPixel(result, 3)[0], 0); // (1,1) — both
    });

    test('detects edge between different colors', () {
      // 2x2 image: top-left white, bottom-right black
      final pixels = Uint8List.fromList([
        255, 255, 255, 255, 100, 100, 100, 255, // row 0
        100, 100, 100, 255, 0, 0, 0, 255, // row 1
      ]);
      final result = subtractiveEdge(pixels, 2, 2);
      // (0,0) has diagonal neighbor (1,1): |255-0| = 255
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
    });

    test('preserves alpha', () {
      final pixels = _makeBuffer(4, 200, 200, 200, 128);
      final result = subtractiveEdge(pixels, 2, 2);
      expect(result[3], 128);
    });
  });

  group('subtractiveEdge — edge cases', () {
    test('1x1 image returns black with preserved alpha', () {
      final pixels = Uint8List.fromList([200, 150, 100, 128]);
      final result = subtractiveEdge(pixels, 1, 1);
      expect(_getPixel(result, 0), [0, 0, 0, 128]);
    });
  });

  group('neighborhoodEdge', () {
    test('uniform image produces zero edges', () {
      // 3x3 uniform image
      final pixels = _makeBuffer(9, 100, 100, 100, 255);
      final result = neighborhoodEdge(pixels, 3, 3);
      // Interior pixel (1,1) — all neighbors same → 0
      expect(_getPixel(result, 4), [0, 0, 0, 255]);
    });

    test('border pixels are black', () {
      final pixels = _makeBuffer(9, 100, 100, 100, 255);
      final result = neighborhoodEdge(pixels, 3, 3);
      expect(_getPixel(result, 0), [0, 0, 0, 255]); // (0,0) corner
      expect(_getPixel(result, 1), [0, 0, 0, 255]); // (1,0) top edge
    });

    test('detects edges in varied image', () {
      // 3x3 image with bright center surrounded by dark
      final pixels = _makeBuffer(9, 0, 0, 0, 255);
      // Set center pixel to white
      pixels[4 * 4] = 255;
      pixels[4 * 4 + 1] = 255;
      pixels[4 * 4 + 2] = 255;
      final result = neighborhoodEdge(pixels, 3, 3);
      // Center pixel differs from all 8 neighbors: sum = 8 * 255 = 2040
      // But clamped to 255
      expect(_getPixel(result, 4)[0], 255);
    });

    test('preserves alpha', () {
      final pixels = _makeBuffer(9, 100, 100, 100, 128);
      final result = neighborhoodEdge(pixels, 3, 3);
      expect(result[4 * 4 + 3], 128);
    });
  });

  group('chromaKeyMask', () {
    test('key color pixels become white', () {
      final pixels = Uint8List.fromList([
        100, 150, 200, 255, // pixel 0 — this is the key
        100, 150, 200, 255, // pixel 1 — matches key
        50, 50, 50, 255, // pixel 2 — different
      ]);
      final result = chromaKeyMask(pixels);
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
      expect(_getPixel(result, 1), [255, 255, 255, 255]);
      expect(_getPixel(result, 2), [0, 0, 0, 255]);
    });

    test('single pixel image returns white', () {
      final pixels = Uint8List.fromList([42, 42, 42, 255]);
      final result = chromaKeyMask(pixels);
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
    });

    test('alpha is always 255 in output', () {
      final pixels = Uint8List.fromList([
        100, 100, 100, 128,
        50, 50, 50, 64,
      ]);
      final result = chromaKeyMask(pixels);
      expect(result[3], 255);
      expect(result[7], 255);
    });
  });

  group('chromaKeyCompose', () {
    test('key pixels use background', () {
      final bg = Uint8List.fromList([
        10, 20, 30, 255,
        40, 50, 60, 255,
      ]);
      final fg = Uint8List.fromList([
        0, 255, 0, 255, // pixel 0 — this is the key
        0, 255, 0, 255, // pixel 1 — matches key → use bg
      ]);
      final result = chromaKeyCompose(bg, fg);
      expect(_getPixel(result, 1), [40, 50, 60, 255]);
    });

    test('non-key pixels use foreground', () {
      final bg = Uint8List.fromList([
        10, 20, 30, 255,
        40, 50, 60, 255,
      ]);
      final fg = Uint8List.fromList([
        0, 255, 0, 255, // key color
        200, 100, 50, 255, // different — use fg
      ]);
      final result = chromaKeyCompose(bg, fg);
      expect(_getPixel(result, 1), [200, 100, 50, 255]);
    });

    test('alpha is always 255 in output', () {
      final bg = Uint8List.fromList([10, 20, 30, 128]);
      final fg = Uint8List.fromList([10, 20, 30, 64]);
      final result = chromaKeyCompose(bg, fg);
      expect(result[3], 255);
    });
  });

  group('chromaKeyComposeAntiAliased', () {
    test('key pixel uses background', () {
      // 3x3 image, all key color → all should use background
      final keyR = 0, keyG = 255, keyB = 0;
      final bg = _makeBuffer(9, 100, 50, 25, 255);
      final fg = _makeBuffer(9, keyR, keyG, keyB, 255);
      final result = chromaKeyComposeAntiAliased(bg, fg, 3, 3);
      // Center pixel (1,1) is key → uses bg
      expect(_getPixel(result, 4)[0], 100);
    });

    test('border pixels use background', () {
      final bg = _makeBuffer(9, 100, 50, 25, 255);
      final fg = _makeBuffer(9, 200, 150, 75, 255);
      final result = chromaKeyComposeAntiAliased(bg, fg, 3, 3);
      // (0,0) is border → uses background
      expect(_getPixel(result, 0)[0], 100);
    });

    test('non-key interior pixel blends based on key neighbors', () {
      final bg = _makeBuffer(9, 100, 50, 25, 255);
      final fg = _makeBuffer(9, 200, 150, 75, 255);
      // key = fg[0..2] = (200, 150, 75). Pixel (0,0) IS key.
      // Make all non-(0,0) pixels a different color so they're not key.
      for (var i = 1; i < 9; i++) {
        fg[i * 4] = 180;
        fg[i * 4 + 1] = 130;
        fg[i * 4 + 2] = 60;
      }
      final result = chromaKeyComposeAntiAliased(bg, fg, 3, 3);
      // Center pixel (1,1) has 1 key neighbor out of 9 → mostly fg, slight bg blend
      final p = _getPixel(result, 4);
      // Should be close to fg (180) but shifted slightly toward bg (100)
      expect(p[0], closeTo(171, 2)); // (8/9)*180 + (1/9)*100 ≈ 171
    });
  });

  group('averageImages', () {
    test('average of identical buffers equals the original', () {
      final buf = _makeBuffer(2, 100, 150, 200, 255);
      final result = averageImages([buf, Uint8List.fromList(buf)]);
      expect(_getPixel(result, 0), [100, 150, 200, 255]);
    });

    test('average of black and white is grey', () {
      final black = _makeBuffer(1, 0, 0, 0, 255);
      final white = _makeBuffer(1, 254, 254, 254, 255);
      final result = averageImages([black, white]);
      // (0 + 254) ~/ 2 = 127
      expect(_getPixel(result, 0), [127, 127, 127, 255]);
    });

    test('single buffer returns a copy', () {
      final buf = _makeBuffer(1, 42, 43, 44, 255);
      final result = averageImages([buf]);
      expect(_getPixel(result, 0), [42, 43, 44, 255]);
    });

    test('alpha comes from first buffer', () {
      final buf1 = _makeBuffer(1, 100, 100, 100, 128);
      final buf2 = _makeBuffer(1, 100, 100, 100, 64);
      final result = averageImages([buf1, buf2]);
      expect(result[3], 128);
    });
  });

  group('averageImages — edge cases', () {
    test('averages three buffers correctly', () {
      final buf1 = _makeBuffer(1, 90, 0, 0, 255);
      final buf2 = _makeBuffer(1, 0, 90, 0, 255);
      final buf3 = _makeBuffer(1, 0, 0, 90, 255);
      final result = averageImages([buf1, buf2, buf3]);
      expect(_getPixel(result, 0), [30, 30, 30, 255]);
    });
  });

  group('amplifyEdges', () {
    test('factor 1.0 returns unchanged values', () {
      final pixels = _makeBuffer(1, 100, 150, 200, 255);
      final result = amplifyEdges(pixels, 1.0);
      expect(_getPixel(result, 0), [100, 150, 200, 255]);
    });

    test('factor 2.0 doubles values', () {
      final pixels = _makeBuffer(1, 50, 60, 70, 255);
      final result = amplifyEdges(pixels, 2.0);
      expect(_getPixel(result, 0), [100, 120, 140, 255]);
    });

    test('clamps to 255', () {
      final pixels = _makeBuffer(1, 200, 200, 200, 255);
      final result = amplifyEdges(pixels, 2.0);
      expect(_getPixel(result, 0), [255, 255, 255, 255]);
    });

    test('preserves alpha', () {
      final pixels = _makeBuffer(1, 100, 100, 100, 128);
      final result = amplifyEdges(pixels, 2.0);
      expect(result[3], 128);
    });

    test('factor 0.0 produces black with preserved alpha', () {
      final pixels = _makeBuffer(1, 128, 64, 200, 180);
      final result = amplifyEdges(pixels, 0.0);
      expect(_getPixel(result, 0), [0, 0, 0, 180]);
    });
  });
}
