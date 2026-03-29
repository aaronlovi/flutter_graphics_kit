import 'dart:typed_data';

/// Applies a binary brightness threshold to an RGBA8888 pixel buffer.
///
/// Brightness is calculated as `(R + G + B) ~/ 3` for each pixel.
/// Pixels with brightness >= [cutoff] become white (255, 255, 255);
/// pixels below become black (0, 0, 0). Alpha is preserved.
///
/// Returns a new [Uint8List] with the thresholded pixels.
///
/// [pixels] must be a raw RGBA8888 buffer of size width * height * 4.
/// [cutoff] must be in the range 0–255.
Uint8List binaryThreshold(Uint8List pixels, int cutoff) {
  const rgbaStride = 4;
  const channelCount = 3;
  const maxBrightness = 255;

  final result = Uint8List(pixels.length);

  for (var i = 0; i < pixels.length; i += rgbaStride) {
    final brightness =
        (pixels[i] + pixels[i + 1] + pixels[i + 2]) ~/ channelCount;
    final value = brightness >= cutoff ? maxBrightness : 0;
    result[i] = value;
    result[i + 1] = value;
    result[i + 2] = value;
    result[i + 3] = pixels[i + 3]; // preserve alpha
  }

  return result;
}

/// The color channel to use for [channelThreshold].
enum ColorChannel {
  /// Red channel (RGBA byte offset 0).
  red,

  /// Green channel (RGBA byte offset 1).
  green,

  /// Blue channel (RGBA byte offset 2).
  blue,
}

/// Applies a binary threshold on a single color channel of an RGBA8888 buffer.
///
/// Reads the [channel] value (R, G, or B) for each pixel. If it is >= [cutoff],
/// the pixel becomes white (255, 255, 255); otherwise it becomes black
/// (0, 0, 0). Alpha is preserved.
///
/// Returns a new [Uint8List] with the thresholded pixels.
///
/// [pixels] must be a raw RGBA8888 buffer of size width * height * 4.
/// [cutoff] must be in the range 0-255.
Uint8List channelThreshold(Uint8List pixels, ColorChannel channel, int cutoff) {
  const rgbaStride = 4;
  const maxBrightness = 255;

  final channelOffset = channel.index; // red=0, green=1, blue=2
  final result = Uint8List(pixels.length);

  for (var i = 0; i < pixels.length; i += rgbaStride) {
    final value = pixels[i + channelOffset] >= cutoff ? maxBrightness : 0;
    result[i] = value;
    result[i + 1] = value;
    result[i + 2] = value;
    result[i + 3] = pixels[i + 3]; // preserve alpha
  }

  return result;
}
