import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

final rng = Random();

/// Returns a random opaque color.
Color randomColor() => Color.fromARGB(
  255,
  rng.nextInt(256),
  rng.nextInt(256),
  rng.nextInt(256),
);

/// Generates a [ui.Image] filled with random colorful shapes on a white
/// background. Useful as a sample source image for image processing demos.
Future<ui.Image> generateRandomShapesImage({
  required double size,
  int shapeCount = 12,
  double minRadius = 15.0,
  double maxRadius = 45.0,
  Color backgroundColor = const Color(0xFFFFFFFF),
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  canvas.drawRect(
    Rect.fromLTWH(0, 0, size, size),
    Paint()..color = backgroundColor,
  );

  for (var i = 0; i < shapeCount; i++) {
    final color = randomColor();
    final paint = Paint()..color = color;
    final cx = rng.nextDouble() * size;
    final cy = rng.nextDouble() * size;
    final radius = minRadius + rng.nextDouble() * (maxRadius - minRadius);

    if (rng.nextBool()) {
      canvas.drawCircle(Offset(cx, cy), radius, paint);
    } else {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: radius * 2,
          height: radius * 2,
        ),
        paint,
      );
    }
  }

  final picture = recorder.endRecording();
  return picture.toImage(size.toInt(), size.toInt());
}

/// Generates a greyscale image with gradients, fine structure, and impulse
/// noise so rank filters have meaningful local variation to operate on.
Future<ui.Image> generateRankFilterSourceImage({
  required double size,
  double noiseFraction = 0.08,
  int speckCount = 180,
  int lineCount = 14,
}) async {
  final dimension = size.toInt();
  final pixels = Uint8List(dimension * dimension * 4);

  for (var y = 0; y < dimension; y++) {
    final fy = y / (dimension - 1);
    for (var x = 0; x < dimension; x++) {
      final fx = x / (dimension - 1);
      final diagonal = (fx + fy) * 0.5;
      final ripple = 0.5 + 0.5 * sin(fx * pi * 10);
      final band = 0.5 + 0.5 * sin((fx + fy) * pi * 6);
      final value = (diagonal * 120 + ripple * 70 + band * 40)
          .round()
          .clamp(0, 255);
      _setPixel(pixels, dimension, x, y, value);
    }
  }

  for (var i = 0; i < lineCount; i++) {
    final x0 = rng.nextInt(dimension);
    final y0 = rng.nextInt(dimension);
    final x1 = rng.nextInt(dimension);
    final y1 = rng.nextInt(dimension);
    final shade = rng.nextBool() ? rng.nextInt(48) : 208 + rng.nextInt(48);
    _drawLine(pixels, dimension, x0, y0, x1, y1, shade);
  }

  for (var i = 0; i < speckCount; i++) {
    final cx = rng.nextInt(dimension);
    final cy = rng.nextInt(dimension);
    final radius = rng.nextInt(3) + 1;
    final shade = rng.nextBool() ? rng.nextInt(36) : 220 + rng.nextInt(36);
    _drawSpot(pixels, dimension, cx, cy, radius, shade);
  }

  final noisyPixels = (dimension * dimension * noiseFraction).round();
  for (var i = 0; i < noisyPixels; i++) {
    final x = rng.nextInt(dimension);
    final y = rng.nextInt(dimension);
    final shade = rng.nextBool() ? 0 : 255;
    _setPixel(pixels, dimension, x, y, shade);
  }

  return imageFromBytes(pixels, dimension, dimension);
}

/// Generates a high-contrast black/white source image for morphology demos.
///
/// The image contains white blobs, thin bridges, holes, and speckle noise so
/// erosion and dilation clearly show shrinking, growth, removal, and gap
/// filling.
Future<ui.Image> generateMorphologySourceImage({
  required double size,
  int blobCount = 8,
  int lineCount = 10,
  int whiteSpeckCount = 120,
  int blackHoleCount = 80,
}) async {
  final dimension = size.toInt();
  final pixels = Uint8List(dimension * dimension * 4);

  for (var y = 0; y < dimension; y++) {
    for (var x = 0; x < dimension; x++) {
      _setPixel(pixels, dimension, x, y, 0);
    }
  }

  for (var i = 0; i < blobCount; i++) {
    final cx = rng.nextInt(dimension);
    final cy = rng.nextInt(dimension);
    final radius = max(8, dimension ~/ 12) + rng.nextInt(max(1, dimension ~/ 10));
    _drawSpot(pixels, dimension, cx, cy, radius, 255);
  }

  for (var i = 0; i < lineCount; i++) {
    final x0 = rng.nextInt(dimension);
    final y0 = rng.nextInt(dimension);
    final x1 = rng.nextInt(dimension);
    final y1 = rng.nextInt(dimension);
    _drawThickLine(pixels, dimension, x0, y0, x1, y1, 255, 1 + rng.nextInt(2));
  }

  for (var i = 0; i < blackHoleCount; i++) {
    final cx = rng.nextInt(dimension);
    final cy = rng.nextInt(dimension);
    final radius = 1 + rng.nextInt(3);
    _drawSpot(pixels, dimension, cx, cy, radius, 0);
  }

  for (var i = 0; i < whiteSpeckCount; i++) {
    final x = rng.nextInt(dimension);
    final y = rng.nextInt(dimension);
    _setPixel(pixels, dimension, x, y, 255);
  }

  return imageFromBytes(pixels, dimension, dimension);
}

/// Generates a slightly soft image designed for unsharp-mask demos.
///
/// Draws colored shapes with anti-aliased edges, fine crosshatch lines, and
/// small text-like detail, then applies a light 3×3 box blur to the whole
/// image. The result has the kind of subtle softness that unsharp masking
/// is designed to recover — much more effective than hard-edged shapes or
/// pure noise.
Future<ui.Image> generateSoftDetailImage({
  required double size,
  int shapeCount = 10,
  int crosshatchCount = 20,
  int detailDotCount = 60,
}) async {
  final dim = size.toInt();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  // Warm-toned background gradient
  canvas.drawRect(
    Rect.fromLTWH(0, 0, size, size),
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF5F0E8), Color(0xFFE0D8CC)],
      ).createShader(Rect.fromLTWH(0, 0, size, size)),
  );

  // Soft-edged colored shapes (anti-aliased, semi-transparent)
  const minRadius = 15.0;
  const maxRadius = 50.0;
  const shapeAlphaMin = 120;
  const shapeAlphaRange = 136;
  for (var i = 0; i < shapeCount; i++) {
    final x = rng.nextDouble() * size;
    final y = rng.nextDouble() * size;
    final r = minRadius + rng.nextDouble() * (maxRadius - minRadius);
    final paint = Paint()
      ..color = Color.fromARGB(
        shapeAlphaMin + rng.nextInt(shapeAlphaRange),
        rng.nextInt(256),
        rng.nextInt(256),
        rng.nextInt(256),
      )
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0);

    if (rng.nextBool()) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: r * 2, height: r * 1.4), paint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: r * 1.8, height: r * 1.6),
          Radius.circular(r * 0.3),
        ),
        paint,
      );
    }
  }

  // Fine crosshatch lines (thin, subtle, provide detail for sharpening)
  const lineAlpha = 80;
  const lineStrokeWidth = 0.8;
  for (var i = 0; i < crosshatchCount; i++) {
    final paint = Paint()
      ..color = Color.fromARGB(
        lineAlpha,
        rng.nextInt(128),
        rng.nextInt(128),
        rng.nextInt(128),
      )
      ..strokeWidth = lineStrokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(rng.nextDouble() * size, rng.nextDouble() * size),
      Offset(rng.nextDouble() * size, rng.nextDouble() * size),
      paint,
    );
  }

  // Small detail dots (simulate fine texture)
  const dotMinRadius = 1.0;
  const dotMaxRadius = 3.0;
  for (var i = 0; i < detailDotCount; i++) {
    final x = rng.nextDouble() * size;
    final y = rng.nextDouble() * size;
    final r = dotMinRadius + rng.nextDouble() * (dotMaxRadius - dotMinRadius);
    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()..color = Color.fromARGB(
        100 + rng.nextInt(100),
        rng.nextInt(200),
        rng.nextInt(200),
        rng.nextInt(200),
      ),
    );
  }

  // Rasterize, then apply a light blur via pixel processing
  final sharpPicture = recorder.endRecording();
  final sharpImage = await sharpPicture.toImage(dim, dim);
  final byteData = await sharpImage.toByteData(format: ui.ImageByteFormat.rawRgba);
  sharpImage.dispose();
  final sharpPixels = byteData!.buffer.asUint8List();

  // Apply a 3×3 uniform blur to soften everything slightly
  final blurKernel = List.generate(3, (_) => List.filled(3, 1.0 / 9.0));
  final softPixels = Uint8List.fromList(sharpPixels);
  const stride = 4;
  for (var y = 1; y < dim - 1; y++) {
    for (var x = 1; x < dim - 1; x++) {
      for (var ch = 0; ch < 3; ch++) {
        var sum = 0.0;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            sum += sharpPixels[((y + dy) * dim + (x + dx)) * stride + ch] *
                blurKernel[dy + 1][dx + 1];
          }
        }
        softPixels[(y * dim + x) * stride + ch] = sum.round().clamp(0, 255);
      }
    }
  }

  return imageFromBytes(softPixels, dim, dim);
}

/// Loads an asset image and returns it together with its raw RGBA8888 pixels.
///
/// The returned [ui.Image] must be disposed by the caller when no longer needed.
Future<(ui.Image, Uint8List)> imageFromAsset(String assetPath) async {
  final bytes = await rootBundle.load(assetPath);
  final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
  final image = (await codec.getNextFrame()).image;
  final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  return (image, byteData!.buffer.asUint8List());
}

/// Creates a [ui.Image] from a raw RGBA8888 pixel buffer.
Future<ui.Image> imageFromBytes(Uint8List bytes, int width, int height) async {
  final codec = await ui.ImageDescriptor.raw(
    await ui.ImmutableBuffer.fromUint8List(bytes),
    width: width,
    height: height,
    pixelFormat: ui.PixelFormat.rgba8888,
  ).instantiateCodec();
  final frame = await codec.getNextFrame();
  return frame.image;
}

void _drawLine(
  Uint8List pixels,
  int dimension,
  int x0,
  int y0,
  int x1,
  int y1,
  int shade,
) {
  final dx = (x1 - x0).abs();
  final dy = -(y1 - y0).abs();
  final sx = x0 < x1 ? 1 : -1;
  final sy = y0 < y1 ? 1 : -1;
  var error = dx + dy;
  var x = x0;
  var y = y0;

  while (true) {
    _setPixel(pixels, dimension, x, y, shade);
    if (x == x1 && y == y1) return;
    final twiceError = 2 * error;
    if (twiceError >= dy) {
      error += dy;
      x += sx;
    }
    if (twiceError <= dx) {
      error += dx;
      y += sy;
    }
  }
}

void _drawSpot(
  Uint8List pixels,
  int dimension,
  int cx,
  int cy,
  int radius,
  int shade,
) {
  for (var dy = -radius; dy <= radius; dy++) {
    for (var dx = -radius; dx <= radius; dx++) {
      if (dx * dx + dy * dy > radius * radius) continue;
      _setPixel(pixels, dimension, cx + dx, cy + dy, shade);
    }
  }
}

void _drawThickLine(
  Uint8List pixels,
  int dimension,
  int x0,
  int y0,
  int x1,
  int y1,
  int shade,
  int radius,
) {
  final dx = (x1 - x0).abs();
  final dy = -(y1 - y0).abs();
  final sx = x0 < x1 ? 1 : -1;
  final sy = y0 < y1 ? 1 : -1;
  var error = dx + dy;
  var x = x0;
  var y = y0;

  while (true) {
    _drawSpot(pixels, dimension, x, y, radius, shade);
    if (x == x1 && y == y1) return;
    final twiceError = 2 * error;
    if (twiceError >= dy) {
      error += dy;
      x += sx;
    }
    if (twiceError <= dx) {
      error += dx;
      y += sy;
    }
  }
}

void _setPixel(Uint8List pixels, int dimension, int x, int y, int shade) {
  if (x < 0 || y < 0 || x >= dimension || y >= dimension) return;
  final index = (y * dimension + x) * 4;
  pixels[index] = shade;
  pixels[index + 1] = shade;
  pixels[index + 2] = shade;
  pixels[index + 3] = 255;
}

/// Tracks a mutable drawing position for recursive curve generation.
///
/// Mirrors VB6's CurrentX/CurrentY pattern. The [lineBy] method appends a
/// relative line segment to a [Path] and advances the cursor.
class Cursor {
  double x;
  double y;

  Cursor(this.x, this.y);

  /// Appends a line from the current position to (x+dx, y+dy) and advances.
  void lineBy(Path path, double dx, double dy) {
    x += dx;
    y += dy;
    path.lineTo(x, y);
  }
}
