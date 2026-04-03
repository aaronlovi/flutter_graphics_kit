import 'dart:math';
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

/// Applies diagonal subtractive edge detection to an RGBA8888 pixel buffer.
///
/// For each pixel at (x, y), computes the absolute per-channel difference
/// between that pixel and its diagonal neighbor at (x+1, y+1). The result
/// highlights edges where diagonally-adjacent pixels differ significantly
/// in color. Dark areas indicate similarity; bright areas indicate edges.
///
/// Pixels on the last row or last column have no diagonal neighbor and are
/// set to black (0, 0, 0). Alpha is preserved from the source pixel.
///
/// Returns a new [Uint8List] with the edge-detected pixels.
///
/// [pixels] must be a raw RGBA8888 buffer of size [width] * [height] * 4.
Uint8List subtractiveEdge(Uint8List pixels, int width, int height) {
  const rgbaStride = 4;

  final result = Uint8List(pixels.length);

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * rgbaStride;
      result[i + 3] = pixels[i + 3]; // preserve alpha

      if (x >= width - 1 || y >= height - 1) {
        // No diagonal neighbor — output black.
        result[i] = 0;
        result[i + 1] = 0;
        result[i + 2] = 0;
        continue;
      }

      final j = ((y + 1) * width + (x + 1)) * rgbaStride;
      result[i] = (pixels[i].toInt() - pixels[j].toInt()).abs();
      result[i + 1] = (pixels[i + 1].toInt() - pixels[j + 1].toInt()).abs();
      result[i + 2] = (pixels[i + 2].toInt() - pixels[j + 2].toInt()).abs();
    }
  }

  return result;
}

/// Applies omnidirectional edge detection to an RGBA8888 pixel buffer.
///
/// For each pixel at (x, y), accumulates the sum of absolute per-channel
/// differences between that pixel and all 8 neighbors in the 3x3 window
/// centered at (x, y). Pixels at the image border (within 1 pixel of any
/// edge) are set to black (0, 0, 0). Per-channel sums are clamped to 0–255.
/// Alpha is preserved from the source pixel.
///
/// Unlike [subtractiveEdge] which compares only against the (x+1, y+1)
/// neighbor, this detects edges in all directions simultaneously, producing
/// stronger responses at boundaries.
///
/// Returns a new [Uint8List] with the edge-detected pixels.
///
/// [pixels] must be a raw RGBA8888 buffer of size [width] * [height] * 4.
Uint8List neighborhoodEdge(Uint8List pixels, int width, int height) {
  const rgbaStride = 4;
  const maxChannel = 255;

  final result = Uint8List(pixels.length);

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * rgbaStride;
      result[i + 3] = pixels[i + 3]; // preserve alpha

      if (x < 1 || x >= width - 1 || y < 1 || y >= height - 1) {
        result[i] = 0;
        result[i + 1] = 0;
        result[i + 2] = 0;
        continue;
      }

      var r = 0;
      var g = 0;
      var b = 0;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final j = ((y + dy) * width + (x + dx)) * rgbaStride;
          r += (pixels[i].toInt() - pixels[j].toInt()).abs();
          g += (pixels[i + 1].toInt() - pixels[j + 1].toInt()).abs();
          b += (pixels[i + 2].toInt() - pixels[j + 2].toInt()).abs();
        }
      }
      result[i] = r.clamp(0, maxChannel);
      result[i + 1] = g.clamp(0, maxChannel);
      result[i + 2] = b.clamp(0, maxChannel);
    }
  }

  return result;
}

/// Averages a list of RGBA8888 pixel buffers into a single buffer.
///
/// Each output pixel's R, G, B channels are the integer mean of the
/// corresponding channel values across all input buffers. Alpha is taken
/// from the first buffer. All buffers must be the same length.
///
/// Returns a new [Uint8List] with the averaged pixels.
Uint8List averageImages(List<Uint8List> buffers) {
  assert(buffers.isNotEmpty);
  const rgbaStride = 4;

  final count = buffers.length;
  final length = buffers[0].length;
  final result = Uint8List(length);

  for (var i = 0; i < length; i += rgbaStride) {
    var r = 0, g = 0, b = 0;
    for (final buf in buffers) {
      r += buf[i];
      g += buf[i + 1];
      b += buf[i + 2];
    }
    result[i] = r ~/ count;
    result[i + 1] = g ~/ count;
    result[i + 2] = b ~/ count;
    result[i + 3] = buffers[0][i + 3]; // alpha from first buffer
  }

  return result;
}

/// Amplifies each RGB channel in an RGBA8888 pixel buffer by [factor],
/// clamping results to 0–255. Alpha is preserved.
///
/// Useful for making faint edges more visible after [subtractiveEdge].
/// A [factor] of 1.0 leaves values unchanged; higher values brighten edges.
///
/// [pixels] must be a raw RGBA8888 buffer.
Uint8List amplifyEdges(Uint8List pixels, double factor) {
  const rgbaStride = 4;
  const maxValue = 255;

  final result = Uint8List(pixels.length);

  for (var i = 0; i < pixels.length; i += rgbaStride) {
    result[i] = min((pixels[i] * factor).round(), maxValue);
    result[i + 1] = min((pixels[i + 1] * factor).round(), maxValue);
    result[i + 2] = min((pixels[i + 2] * factor).round(), maxValue);
    result[i + 3] = pixels[i + 3]; // preserve alpha
  }

  return result;
}
