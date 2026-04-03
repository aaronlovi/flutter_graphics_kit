import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Creates a [ui.Image] from raw RGBA8888 pixel data.
Future<ui.Image> _createImage(int width, int height, Uint8List pixels) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pixels,
    width,
    height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

/// Creates a uniform-color [ui.Image].
Future<ui.Image> _createUniformImage(int width, int height, int r, int g, int b) {
  final pixels = Uint8List(width * height * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    pixels[i] = r;
    pixels[i + 1] = g;
    pixels[i + 2] = b;
    pixels[i + 3] = 255;
  }
  return _createImage(width, height, pixels);
}

/// Reads back the raw RGBA8888 bytes from a [ui.Image].
Future<Uint8List> _readPixels(ui.Image image) async {
  final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  return byteData!.buffer.asUint8List();
}

/// Gets the RGBA values at pixel (x, y).
List<int> _getPixelAt(Uint8List pixels, int width, int x, int y) {
  final offset = (y * width + x) * 4;
  return [pixels[offset], pixels[offset + 1], pixels[offset + 2], pixels[offset + 3]];
}

void main() {
  group('stretchCentreCrop', () {
    test('output has same dimensions as source', () async {
      const w = 20, h = 20;
      final source = await _createUniformImage(w, h, 100, 150, 200);
      final result = await stretchCentreCrop(source, 2.0);

      expect(result.width, w);
      expect(result.height, h);
      result.dispose();
      source.dispose();
    });

    test('scaleFactor 1.0 preserves image content', () async {
      const w = 10, h = 10;
      final source = await _createUniformImage(w, h, 100, 150, 200);
      final result = await stretchCentreCrop(source, 1.0);

      expect(result.width, w);
      expect(result.height, h);

      final resultPixels = await _readPixels(result);
      // With scaleFactor 1.0, crop = full image → output should match input
      final center = _getPixelAt(resultPixels, w, w ~/ 2, h ~/ 2);
      expect(center[0], closeTo(100, 5));
      expect(center[1], closeTo(150, 5));
      expect(center[2], closeTo(200, 5));

      result.dispose();
      source.dispose();
    });

    test('scaleFactor 2.0 magnifies centre region', () async {
      const w = 20, h = 20;
      // Create image with distinct centre: blue border, red centre
      final pixels = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final isCentre = x >= 5 && x < 15 && y >= 5 && y < 15;
          pixels[i] = isCentre ? 255 : 0; // R
          pixels[i + 1] = 0; // G
          pixels[i + 2] = isCentre ? 0 : 255; // B
          pixels[i + 3] = 255;
        }
      }
      final source = await _createImage(w, h, pixels);
      final result = await stretchCentreCrop(source, 2.0);

      // With scaleFactor 2.0, a 10x10 centre crop is stretched to fill 20x20.
      // The centre crop (5..14, 5..14) is entirely red,
      // so the entire output should be red.
      final resultPixels = await _readPixels(result);
      final corner = _getPixelAt(resultPixels, w, 0, 0);
      // Corner of output maps to centre of crop → should be red
      expect(corner[0], closeTo(255, 10));
      expect(corner[2], closeTo(0, 10));

      result.dispose();
      source.dispose();
    });

    test('scaleFactor 4.0 produces 4x magnification', () async {
      const w = 40, h = 40;
      final source = await _createUniformImage(w, h, 80, 160, 240);
      final result = await stretchCentreCrop(source, 4.0);

      // Crop is 10x10 centre stretched to 40x40
      expect(result.width, w);
      expect(result.height, h);

      // Uniform input → uniform output regardless of magnification
      final resultPixels = await _readPixels(result);
      final center = _getPixelAt(resultPixels, w, w ~/ 2, h ~/ 2);
      expect(center[0], closeTo(80, 5));
      expect(center[1], closeTo(160, 5));
      expect(center[2], closeTo(240, 5));

      result.dispose();
      source.dispose();
    });

    test('uses nearest-neighbour sampling (no interpolation)', () async {
      // Create a 4x4 image with a 2x2 checkerboard pattern
      const w = 4, h = 4;
      final pixels = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final isBlack = (x + y) % 2 == 0;
          pixels[i] = isBlack ? 0 : 255;
          pixels[i + 1] = isBlack ? 0 : 255;
          pixels[i + 2] = isBlack ? 0 : 255;
          pixels[i + 3] = 255;
        }
      }
      final source = await _createImage(w, h, pixels);
      final result = await stretchCentreCrop(source, 2.0);

      // With FilterQuality.none, we expect sharp pixel boundaries
      // (no blurred grey from bilinear sampling)
      final resultPixels = await _readPixels(result);
      // Each output pixel should be close to either 0 or 255, not ~128
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final p = _getPixelAt(resultPixels, w, x, y);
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
