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
