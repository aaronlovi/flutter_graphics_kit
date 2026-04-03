import 'dart:typed_data';

/// Number of bytes per pixel in a raw RGBA8888 pixel buffer.
const rgbaStride = 4;

/// Number of colour channels per pixel (R, G, B — alpha excluded).
const rgbChannelCount = 3;

/// Number of discrete values per channel (0–255 inclusive).
const channelValueCount = 256;

/// Maximum value of a single channel (255).
const channelValueMax = 255;

/// Computes per-channel histograms from an RGBA8888 pixel buffer.
///
/// Returns a list of 3 histograms (R, G, B), each a [List<int>] of 256
/// entries representing the count of pixels at each brightness level.
///
/// [pixels] must be a raw RGBA8888 buffer of size width * height * 4.
List<List<int>> computeRgbHistograms(Uint8List pixels) {
  if (pixels.length % rgbaStride != 0) {
    throw ArgumentError(
      'pixels.length must be a multiple of $rgbaStride, got ${pixels.length}',
    );
  }
  final histograms = List.generate(
    rgbChannelCount,
    (_) => List.filled(channelValueCount, 0),
  );

  for (var i = 0; i < pixels.length; i += rgbaStride) {
    histograms[0][pixels[i]]++;
    histograms[1][pixels[i + 1]]++;
    histograms[2][pixels[i + 2]]++;
  }

  return histograms;
}

/// Applies a per-channel linear transform to histogram bin indices.
///
/// For each channel [ch] and each bin [i], the count at bin [i] is moved to
/// `(scales[ch] * i + offsets[ch]).round().clamp(0, 255)` in the output.
/// Counts that map to the same output bin are accumulated.
///
/// [histograms] must contain exactly [rgbChannelCount] channels, each a
/// [List<int>] of [channelValueCount] entries (as returned by
/// [computeRgbHistograms]).
/// [scales] and [offsets] must each have [rgbChannelCount] entries.
List<List<int>> transformHistograms(
  List<List<int>> histograms,
  List<double> scales,
  List<double> offsets,
) {
  final result = List.generate(
    rgbChannelCount,
    (_) => List.filled(channelValueCount, 0),
  );
  for (var ch = 0; ch < rgbChannelCount; ch++) {
    for (var i = 0; i < channelValueCount; i++) {
      if (histograms[ch][i] == 0) continue;
      final newBin =
          (scales[ch] * i + offsets[ch]).round().clamp(0, channelValueMax);
      result[ch][newBin] += histograms[ch][i];
    }
  }
  return result;
}

/// Computes a brightness histogram from an RGBA8888 pixel buffer.
///
/// Brightness is calculated as `(R + G + B) ~/ 3` for each pixel.
/// Returns a [List<int>] of 256 entries representing the count of pixels
/// at each brightness level (0 = black, 255 = white).
///
/// [pixels] must be a raw RGBA8888 buffer of size width * height * 4.
List<int> computeBrightnessHistogram(Uint8List pixels) {
  if (pixels.length % rgbaStride != 0) {
    throw ArgumentError(
      'pixels.length must be a multiple of $rgbaStride, got ${pixels.length}',
    );
  }
  final histogram = List.filled(channelValueCount, 0);

  for (var i = 0; i < pixels.length; i += rgbaStride) {
    final brightness = (pixels[i] + pixels[i + 1] + pixels[i + 2]) ~/ rgbChannelCount;
    histogram[brightness]++;
  }

  return histogram;
}
