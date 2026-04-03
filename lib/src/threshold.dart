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

  _validatePixelBuffer(pixels);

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

  _validatePixelBuffer(pixels);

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

  _validatePixelBuffer(pixels);
  _validateDimensions(pixels, width, height);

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

  _validatePixelBuffer(pixels);
  _validateDimensions(pixels, width, height);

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

/// Generates a black-and-white mask from a foreground RGBA8888 buffer.
///
/// The color of the top-left pixel is treated as the transparent (chroma key)
/// color. Pixels matching that color become white (255, 255, 255); all other
/// pixels become black (0, 0, 0). Alpha is set to 255 throughout.
///
/// Returns a new [Uint8List] with the mask pixels.
///
/// [pixels] must be a raw RGBA8888 buffer of size [width] * [height] * 4.
Uint8List chromaKeyMask(Uint8List pixels) {
  const rgbaStride = 4;
  const maxValue = 255;

  _validatePixelBuffer(pixels);
  if (pixels.isEmpty) {
    throw ArgumentError('pixels must not be empty');
  }

  final keyR = pixels[0];
  final keyG = pixels[1];
  final keyB = pixels[2];
  final result = Uint8List(pixels.length);

  for (var i = 0; i < pixels.length; i += rgbaStride) {
    final isKey = pixels[i] == keyR &&
        pixels[i + 1] == keyG &&
        pixels[i + 2] == keyB;
    final v = isKey ? maxValue : 0;
    result[i] = v;
    result[i + 1] = v;
    result[i + 2] = v;
    result[i + 3] = maxValue;
  }

  return result;
}

/// Composites a foreground image over a background using chroma keying.
///
/// The color of the top-left pixel of [foreground] is treated as the
/// transparent color. Where the foreground pixel matches that color, the
/// corresponding [background] pixel is used. Everywhere else, the foreground
/// pixel is used. Alpha is set to 255 throughout.
///
/// Both buffers must be raw RGBA8888 and the same length.
///
/// Returns a new [Uint8List] with the composited pixels.
Uint8List chromaKeyCompose(Uint8List background, Uint8List foreground) {
  const rgbaStride = 4;
  const maxValue = 255;

  _validateBufferPair(background, foreground);

  final keyR = foreground[0];
  final keyG = foreground[1];
  final keyB = foreground[2];
  final result = Uint8List(background.length);

  for (var i = 0; i < background.length; i += rgbaStride) {
    final isKey = foreground[i] == keyR &&
        foreground[i + 1] == keyG &&
        foreground[i + 2] == keyB;
    final src = isKey ? background : foreground;
    result[i] = src[i];
    result[i + 1] = src[i + 1];
    result[i + 2] = src[i + 2];
    result[i + 3] = maxValue;
  }

  return result;
}

/// Composites a foreground image over a background using chroma keying
/// with anti-aliased edges.
///
/// Like [chromaKeyCompose], the top-left pixel of [foreground] is the key
/// color. Transparent pixels are replaced by the background. For opaque
/// pixels, the 3×3 neighborhood is examined: each transparent neighbor
/// contributes a proportional blend toward the background, smoothing the
/// hard edge that plain chroma keying produces.
///
/// Border pixels (within 1 pixel of any edge) are copied from [background].
/// Both buffers must be raw RGBA8888 and the same length.
///
/// Returns a new [Uint8List] with the composited pixels.
Uint8List chromaKeyComposeAntiAliased(
  Uint8List background,
  Uint8List foreground,
  int width,
  int height,
) {
  const rgbaStride = 4;

  _validateBufferPair(background, foreground);
  _validateDimensions(background, width, height);
  const neighborhoodSize = 9;
  const maxValue = 255;

  final keyR = foreground[0];
  final keyG = foreground[1];
  final keyB = foreground[2];
  final result = Uint8List(background.length);

  bool isKey(int i) =>
      foreground[i] == keyR &&
      foreground[i + 1] == keyG &&
      foreground[i + 2] == keyB;

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * rgbaStride;
      result[i + 3] = maxValue;

      // Border pixels always use background.
      if (x < 1 || x >= width - 1 || y < 1 || y >= height - 1) {
        result[i] = background[i];
        result[i + 1] = background[i + 1];
        result[i + 2] = background[i + 2];
        continue;
      }

      if (isKey(i)) {
        result[i] = background[i];
        result[i + 1] = background[i + 1];
        result[i + 2] = background[i + 2];
        continue;
      }

      // Count transparent neighbors in 3×3 window.
      var numTransparent = 0;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final j = ((y + dy) * width + (x + dx)) * rgbaStride;
          if (isKey(j)) numTransparent++;
        }
      }

      final bgFraction = numTransparent / neighborhoodSize;
      final fgFraction = 1.0 - bgFraction;
      result[i] = (fgFraction * foreground[i] + bgFraction * background[i]).round().clamp(0, maxValue);
      result[i + 1] = (fgFraction * foreground[i + 1] + bgFraction * background[i + 1]).round().clamp(0, maxValue);
      result[i + 2] = (fgFraction * foreground[i + 2] + bgFraction * background[i + 2]).round().clamp(0, maxValue);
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
  const rgbaStride = 4;

  if (buffers.isEmpty) {
    throw ArgumentError('buffers must not be empty');
  }
  final expectedLength = buffers[0].length;
  for (var i = 1; i < buffers.length; i++) {
    if (buffers[i].length != expectedLength) {
      throw ArgumentError(
        'all buffers must have the same length; '
        'buffer[0].length = $expectedLength, '
        'buffer[$i].length = ${buffers[i].length}',
      );
    }
  }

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

  _validatePixelBuffer(pixels);
  if (factor < 0) {
    throw ArgumentError('factor must be non-negative, got $factor');
  }
  if (!factor.isFinite) {
    throw ArgumentError('factor must be finite, got $factor');
  }

  final result = Uint8List(pixels.length);

  for (var i = 0; i < pixels.length; i += rgbaStride) {
    result[i] = min((pixels[i] * factor).round(), maxValue);
    result[i + 1] = min((pixels[i + 1] * factor).round(), maxValue);
    result[i + 2] = min((pixels[i + 2] * factor).round(), maxValue);
    result[i + 3] = pixels[i + 3]; // preserve alpha
  }

  return result;
}

/// Validates that a pixel buffer has a length that is a multiple of 4.
void _validatePixelBuffer(Uint8List pixels) {
  if (pixels.length % 4 != 0) {
    throw ArgumentError(
      'pixels.length must be a multiple of 4, got ${pixels.length}',
    );
  }
}

/// Validates that width × height × 4 matches the buffer length.
void _validateDimensions(Uint8List pixels, int width, int height) {
  if (width < 0 || height < 0) {
    throw ArgumentError(
      'width and height must be non-negative, got ${width}x$height',
    );
  }
  final expected = width * height * 4;
  if (pixels.length != expected) {
    throw ArgumentError(
      'pixels.length (${pixels.length}) does not match '
      '${width}x$height x 4 = $expected',
    );
  }
}

/// Validates that two buffers are non-empty, properly aligned, and the same
/// length.
void _validateBufferPair(Uint8List a, Uint8List b) {
  _validatePixelBuffer(a);
  _validatePixelBuffer(b);
  if (a.isEmpty || b.isEmpty) {
    throw ArgumentError('buffers must not be empty');
  }
  if (a.length != b.length) {
    throw ArgumentError(
      'buffers must have the same length; '
      'got ${a.length} and ${b.length}',
    );
  }
}
