import 'dart:typed_data';

/// Computes per-channel histograms from an RGBA8888 pixel buffer.
///
/// Returns a list of 3 histograms (R, G, B), each a [List<int>] of 256
/// entries representing the count of pixels at each brightness level.
///
/// [pixels] must be a raw RGBA8888 buffer of size width * height * 4.
List<List<int>> computeRgbHistograms(Uint8List pixels) {
  const channelCount = 3;
  const brightnessLevels = 256;
  const rgbaStride = 4;

  final histograms = List.generate(
    channelCount,
    (_) => List.filled(brightnessLevels, 0),
  );

  for (var i = 0; i < pixels.length; i += rgbaStride) {
    histograms[0][pixels[i]]++;
    histograms[1][pixels[i + 1]]++;
    histograms[2][pixels[i + 2]]++;
  }

  return histograms;
}

/// Computes a brightness histogram from an RGBA8888 pixel buffer.
///
/// Brightness is calculated as `(R + G + B) ~/ 3` for each pixel.
/// Returns a [List<int>] of 256 entries representing the count of pixels
/// at each brightness level (0 = black, 255 = white).
///
/// [pixels] must be a raw RGBA8888 buffer of size width * height * 4.
List<int> computeBrightnessHistogram(Uint8List pixels) {
  const brightnessLevels = 256;
  const rgbaStride = 4;

  final histogram = List.filled(brightnessLevels, 0);

  for (var i = 0; i < pixels.length; i += rgbaStride) {
    final brightness = (pixels[i] + pixels[i + 1] + pixels[i + 2]) ~/ 3;
    histogram[brightness]++;
  }

  return histogram;
}
