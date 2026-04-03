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
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  canvas.drawRect(
    Rect.fromLTWH(0, 0, size, size),
    Paint()..color = const Color(0xFFFFFFFF),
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
