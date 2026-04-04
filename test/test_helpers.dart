import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Creates a pixel buffer of [width] × [height] filled with a single RGBA color.
Uint8List makeBuffer(int width, int height, int r, int g, int b, int a) {
  final pixels = Uint8List(width * height * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    pixels[i] = r;
    pixels[i + 1] = g;
    pixels[i + 2] = b;
    pixels[i + 3] = a;
  }
  return pixels;
}

/// Gets the RGBA values at pixel (x, y) in a buffer of the given [width].
List<int> getPixelAt(Uint8List pixels, int width, int x, int y) {
  final offset = (y * width + x) * 4;
  return [pixels[offset], pixels[offset + 1], pixels[offset + 2], pixels[offset + 3]];
}

/// Draws a horizontal line in the pixel buffer.
void drawHLine(
  Uint8List pixels, int width, int y, int x1, int x2,
  int r, int g, int b, int a,
) {
  for (var x = x1; x <= x2; x++) {
    final offset = (y * width + x) * 4;
    pixels[offset] = r;
    pixels[offset + 1] = g;
    pixels[offset + 2] = b;
    pixels[offset + 3] = a;
  }
}

/// Draws a vertical line in the pixel buffer.
void drawVLine(
  Uint8List pixels, int width, int x, int y1, int y2,
  int r, int g, int b, int a,
) {
  for (var y = y1; y <= y2; y++) {
    final offset = (y * width + x) * 4;
    pixels[offset] = r;
    pixels[offset + 1] = g;
    pixels[offset + 2] = b;
    pixels[offset + 3] = a;
  }
}

/// Sets a single pixel at (x, y) in a buffer of the given [width].
void setPixelAt(
  Uint8List pixels, int width, int x, int y,
  int r, int g, int b, int a,
) {
  final offset = (y * width + x) * 4;
  pixels[offset] = r;
  pixels[offset + 1] = g;
  pixels[offset + 2] = b;
  pixels[offset + 3] = a;
}

/// Creates a 3×3 erosion/dilation kernel filled with the given [threshold].
List<List<double>> makeKernel3x3(double threshold) =>
    List.generate(3, (_) => List.filled(3, threshold));

/// Creates a [ui.Image] from raw RGBA8888 pixel data.
Future<ui.Image> createImage(int width, int height, Uint8List pixels) {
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
Future<ui.Image> createUniformImage(int width, int height, int r, int g, int b) =>
    createImage(width, height, makeBuffer(width, height, r, g, b, 255));

/// Reads back the raw RGBA8888 bytes from a [ui.Image].
Future<Uint8List> readPixels(ui.Image image) async {
  final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  return byteData!.buffer.asUint8List();
}

/// A test Canvas backed by a [PictureRecorder].
///
/// Use in setUp/tearDown to avoid duplicating PictureRecorder boilerplate:
/// ```dart
/// late TestCanvas tc;
/// setUp(() => tc = TestCanvas());
/// tearDown(() => tc.dispose());
/// ```
class TestCanvas {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  late final ui.Canvas canvas;
  late final ui.Paint paint;

  TestCanvas() {
    canvas = ui.Canvas(recorder);
    paint = ui.Paint()..color = const ui.Color(0xFF000000);
  }

  void dispose() {
    recorder.endRecording();
  }
}
