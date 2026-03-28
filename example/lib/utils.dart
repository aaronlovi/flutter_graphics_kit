import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

final rng = Random();

/// Returns a random opaque color.
Color randomColor() => Color.fromARGB(
  255,
  rng.nextInt(256),
  rng.nextInt(256),
  rng.nextInt(256),
);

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
