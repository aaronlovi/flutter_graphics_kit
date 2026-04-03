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

/// Builds a test image with four coloured quadrants:
///   top-left: red, top-right: green,
///   bottom-left: blue, bottom-right: yellow.
/// The centre 50% is where the crop will come from at scaleFactor 2.0.
Uint8List _buildQuadrantPattern(int width, int height) {
  final pixels = Uint8List(width * height * 4);
  final midX = width ~/ 2;
  final midY = height ~/ 2;

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * 4;
      final isLeft = x < midX;
      final isTop = y < midY;

      if (isTop && isLeft) {
        // Red
        pixels[i] = 255;
        pixels[i + 1] = 0;
        pixels[i + 2] = 0;
      } else if (isTop && !isLeft) {
        // Green
        pixels[i] = 0;
        pixels[i + 1] = 255;
        pixels[i + 2] = 0;
      } else if (!isTop && isLeft) {
        // Blue
        pixels[i] = 0;
        pixels[i + 1] = 0;
        pixels[i + 2] = 255;
      } else {
        // Yellow
        pixels[i] = 255;
        pixels[i + 1] = 255;
        pixels[i + 2] = 0;
      }
      pixels[i + 3] = 255;
    }
  }
  return pixels;
}

/// Builds a gradient image where red increases left-to-right and
/// green increases top-to-bottom. Good for verifying spatial mapping.
Uint8List _buildGradientPattern(int width, int height) {
  final pixels = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * 4;
      pixels[i] = (x * 255 ~/ (width - 1)).clamp(0, 255); // R = x gradient
      pixels[i + 1] = (y * 255 ~/ (height - 1)).clamp(0, 255); // G = y gradient
      pixels[i + 2] = 128; // constant blue
      pixels[i + 3] = 255;
    }
  }
  return pixels;
}

/// Builds a concentric ring pattern — alternating black and white rings
/// from the centre. Good for verifying magnification symmetry.
Uint8List _buildRingPattern(int width, int height) {
  final pixels = Uint8List(width * height * 4);
  final cx = width / 2;
  final cy = height / 2;
  const ringWidth = 4.0;

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * 4;
      final dx = x - cx;
      final dy = y - cy;
      final dist = (dx * dx + dy * dy);
      // Use sqrt-free ring index to avoid sqrt per pixel
      final ring = (dist / (ringWidth * ringWidth)).floor();
      final isWhite = ring % 2 == 0;
      final v = isWhite ? 255 : 0;
      pixels[i] = v;
      pixels[i + 1] = v;
      pixels[i + 2] = v;
      pixels[i + 3] = 255;
    }
  }
  return pixels;
}

/// A stateless widget that displays a [ui.Image] at its exact pixel size.
class _RawImageDisplay extends StatelessWidget {
  final ui.Image image;

  const _RawImageDisplay(this.image);

  @override
  Widget build(BuildContext context) => RawImage(
        image: image,
        width: image.width.toDouble(),
        height: image.height.toDouble(),
        filterQuality: FilterQuality.none,
      );
}

void main() {
  group('stretchCentreCrop golden', () {
    const size = 40; // 40x40 — small enough for fast tests, large enough for detail

    testWidgets('quadrant pattern at scaleFactor 2.0', (tester) async {
      final images = await tester.runAsync(() async {
        final inputPixels = _buildQuadrantPattern(size, size);
        final source = await _createImage(size, size, inputPixels);
        final result = await stretchCentreCrop(source, 2.0);
        return (source: source, result: result);
      });

      await tester.pumpWidget(Center(child: _RawImageDisplay(images!.result)));
      await expectLater(
        find.byType(_RawImageDisplay),
        matchesGoldenFile('golden/stretch_quadrant_2x.png'),
      );

      images.source.dispose();
      images.result.dispose();
    });

    testWidgets('quadrant pattern at scaleFactor 4.0', (tester) async {
      final images = await tester.runAsync(() async {
        final inputPixels = _buildQuadrantPattern(size, size);
        final source = await _createImage(size, size, inputPixels);
        final result = await stretchCentreCrop(source, 4.0);
        return (source: source, result: result);
      });

      await tester.pumpWidget(Center(child: _RawImageDisplay(images!.result)));
      await expectLater(
        find.byType(_RawImageDisplay),
        matchesGoldenFile('golden/stretch_quadrant_4x.png'),
      );

      images.source.dispose();
      images.result.dispose();
    });

    testWidgets('gradient pattern at scaleFactor 2.0', (tester) async {
      final images = await tester.runAsync(() async {
        final inputPixels = _buildGradientPattern(size, size);
        final source = await _createImage(size, size, inputPixels);
        final result = await stretchCentreCrop(source, 2.0);
        return (source: source, result: result);
      });

      await tester.pumpWidget(Center(child: _RawImageDisplay(images!.result)));
      await expectLater(
        find.byType(_RawImageDisplay),
        matchesGoldenFile('golden/stretch_gradient_2x.png'),
      );

      images.source.dispose();
      images.result.dispose();
    });

    testWidgets('ring pattern at scaleFactor 2.0', (tester) async {
      final images = await tester.runAsync(() async {
        final inputPixels = _buildRingPattern(size, size);
        final source = await _createImage(size, size, inputPixels);
        final result = await stretchCentreCrop(source, 2.0);
        return (source: source, result: result);
      });

      await tester.pumpWidget(Center(child: _RawImageDisplay(images!.result)));
      await expectLater(
        find.byType(_RawImageDisplay),
        matchesGoldenFile('golden/stretch_ring_2x.png'),
      );

      images.source.dispose();
      images.result.dispose();
    });

    testWidgets('scaleFactor 1.0 is identity', (tester) async {
      final images = await tester.runAsync(() async {
        final inputPixels = _buildQuadrantPattern(size, size);
        final source = await _createImage(size, size, inputPixels);
        final result = await stretchCentreCrop(source, 1.0);
        return (source: source, result: result);
      });

      await tester.pumpWidget(Center(child: _RawImageDisplay(images!.result)));
      await expectLater(
        find.byType(_RawImageDisplay),
        matchesGoldenFile('golden/stretch_quadrant_1x.png'),
      );

      images.source.dispose();
      images.result.dispose();
    });
  });
}
