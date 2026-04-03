import 'dart:typed_data';

const _rankBound = 1;
const _rankNeighborCount = 9; // 3×3 neighbourhood

// ── Kernel builders ──────────────────────────────────────────────────────────

/// Returns a uniform (box blur) convolution kernel of the given [size].
/// All [size × size] coefficients are equal and sum to 1.
List<List<double>> uniformBlurKernel(int size) {
  final coeff = 1.0 / (size * size);
  return List.generate(size, (_) => List.filled(size, coeff));
}

/// Returns a peaked (centre-weighted) blur kernel of the given [size].
/// Coefficients decrease linearly with Manhattan distance from the centre and
/// sum to 1.
List<List<double>> peakedBlurKernel(int size) {
  final bound = (size - 1) ~/ 2;
  final raw = List.generate(
    size,
    (dy) => List.generate(
      size,
      (dx) => (2 * bound + 1 - (dy - bound).abs() - (dx - bound).abs()).toDouble(),
    ),
  );
  final total = raw.fold(0.0, (s, row) => s + row.fold(0.0, (t, v) => t + v));
  return List.generate(size, (dy) => List.generate(size, (dx) => raw[dy][dx] / total));
}

/// Returns a 3×3 strongly peaked blur kernel.
/// The centre pixel is weighted 12/20; each of the 8 surrounding pixels is 1/20.
List<List<double>> stronglyPeakedBlurKernel() {
  const size = 3;
  const center = 1; // (size - 1) ~/ 2
  const edgeWeight = 1.0 / 20.0;
  const centerWeight = 12.0 / 20.0;
  final k = List.generate(size, (_) => List.filled(size, edgeWeight));
  k[center][center] = centerWeight;
  return k;
}

// ── Pixel filters ─────────────────────────────────────────────────────────────

/// Applies an NxN convolution kernel to each pixel in an RGBA8888 buffer.
///
/// The [kernel] is indexed `[dy + bound][dx + bound]` where
/// `bound = (kernel.length − 1) ~/ 2` and `dy`, `dx` are the offsets from the
/// centre pixel. Each output channel is the weighted sum of the corresponding
/// input channels in the neighbourhood, clamped to [0, 255]. An optional
/// [offset] is added before clamping — use 127 for embossing to produce a
/// grey background. Edge pixels whose neighbourhood would extend outside the
/// image are left unchanged from the source.
Uint8List applyKernel(
  Uint8List pixels,
  int width,
  int height,
  List<List<double>> kernel, {
  int offset = 0,
}) {
  final bound = (kernel.length - 1) ~/ 2;
  final result = Uint8List.fromList(pixels);

  for (var y = bound; y < height - bound; y++) {
    for (var x = bound; x < width - bound; x++) {
      var r = offset.toDouble();
      var g = offset.toDouble();
      var b = offset.toDouble();

      for (var dy = -bound; dy <= bound; dy++) {
        for (var dx = -bound; dx <= bound; dx++) {
          final coeff = kernel[dy + bound][dx + bound];
          final ni = ((y + dy) * width + (x + dx)) * 4;
          r += pixels[ni] * coeff;
          g += pixels[ni + 1] * coeff;
          b += pixels[ni + 2] * coeff;
        }
      }

      final i = (y * width + x) * 4;
      result[i] = r.clamp(0.0, 255.0).round();
      result[i + 1] = g.clamp(0.0, 255.0).round();
      result[i + 2] = b.clamp(0.0, 255.0).round();
      // Alpha channel (result[i + 3]) is already copied from source.
    }
  }

  return result;
}

/// Applies a 3×3 rank filter to an RGBA8888 buffer.
///
/// For each interior pixel the 9 neighbourhood pixels are sorted by brightness
/// (R + G + B) and the pixel at [rank] position is selected as output:
/// 1 = minimum (darkest), 5 = median, 9 = maximum (brightest).
/// Edge pixels are left unchanged.
Uint8List applyRankFilter(
  Uint8List pixels,
  int width,
  int height,
  int rank,
) {
  final result = Uint8List.fromList(pixels);
  final brightnesses = List<int>.filled(_rankNeighborCount, 0);
  final reds = List<int>.filled(_rankNeighborCount, 0);
  final greens = List<int>.filled(_rankNeighborCount, 0);
  final blues = List<int>.filled(_rankNeighborCount, 0);

  for (var y = _rankBound; y < height - _rankBound; y++) {
    for (var x = _rankBound; x < width - _rankBound; x++) {
      var idx = 0;
      for (var dy = -_rankBound; dy <= _rankBound; dy++) {
        for (var dx = -_rankBound; dx <= _rankBound; dx++) {
          final ni = ((y + dy) * width + (x + dx)) * 4;
          reds[idx] = pixels[ni];
          greens[idx] = pixels[ni + 1];
          blues[idx] = pixels[ni + 2];
          brightnesses[idx] = reds[idx] + greens[idx] + blues[idx];
          idx++;
        }
      }

      // Bubble-sort neighbourhood by brightness.
      var sorted = false;
      while (!sorted) {
        sorted = true;
        for (var k = 0; k < _rankNeighborCount - 1; k++) {
          if (brightnesses[k] > brightnesses[k + 1]) {
            var tmp = brightnesses[k];
            brightnesses[k] = brightnesses[k + 1];
            brightnesses[k + 1] = tmp;
            tmp = reds[k];
            reds[k] = reds[k + 1];
            reds[k + 1] = tmp;
            tmp = greens[k];
            greens[k] = greens[k + 1];
            greens[k + 1] = tmp;
            tmp = blues[k];
            blues[k] = blues[k + 1];
            blues[k + 1] = tmp;
            sorted = false;
          }
        }
      }

      final rankIdx = rank - 1;
      final i = (y * width + x) * 4;
      result[i] = reds[rankIdx];
      result[i + 1] = greens[rankIdx];
      result[i + 2] = blues[rankIdx];
    }
  }

  return result;
}

/// Applies a morphological erosion filter to an RGBA8888 buffer.
///
/// For each interior pixel, if any neighbourhood pixel's brightness (R + G + B)
/// is below the corresponding [kernel] threshold value, the output pixel is
/// black; otherwise it is white. Edge pixels are left unchanged.
Uint8List applyErosion(
  Uint8List pixels,
  int width,
  int height,
  List<List<double>> kernel,
) {
  final bound = (kernel.length - 1) ~/ 2;
  final result = Uint8List.fromList(pixels);

  for (var y = bound; y < height - bound; y++) {
    for (var x = bound; x < width - bound; x++) {
      var eroded = false;
      outerErosion:
      for (var dy = -bound; dy <= bound; dy++) {
        for (var dx = -bound; dx <= bound; dx++) {
          final ni = ((y + dy) * width + (x + dx)) * 4;
          final brightness = pixels[ni] + pixels[ni + 1] + pixels[ni + 2];
          if (brightness < kernel[dy + bound][dx + bound]) {
            eroded = true;
            break outerErosion;
          }
        }
      }

      final i = (y * width + x) * 4;
      final value = eroded ? 0 : 255;
      result[i] = value;
      result[i + 1] = value;
      result[i + 2] = value;
    }
  }

  return result;
}

/// Applies a morphological dilation filter to an RGBA8888 buffer.
///
/// For each interior pixel, if any neighbourhood pixel's brightness (R + G + B)
/// meets or exceeds the corresponding [kernel] threshold value, the output
/// pixel is white; otherwise it is black. Edge pixels are left unchanged.
Uint8List applyDilation(
  Uint8List pixels,
  int width,
  int height,
  List<List<double>> kernel,
) {
  final bound = (kernel.length - 1) ~/ 2;
  final result = Uint8List.fromList(pixels);

  for (var y = bound; y < height - bound; y++) {
    for (var x = bound; x < width - bound; x++) {
      var dilated = false;
      outerDilation:
      for (var dy = -bound; dy <= bound; dy++) {
        for (var dx = -bound; dx <= bound; dx++) {
          final ni = ((y + dy) * width + (x + dx)) * 4;
          final brightness = pixels[ni] + pixels[ni + 1] + pixels[ni + 2];
          if (brightness >= kernel[dy + bound][dx + bound]) {
            dilated = true;
            break outerDilation;
          }
        }
      }

      final i = (y * width + x) * 4;
      final value = dilated ? 255 : 0;
      result[i] = value;
      result[i + 1] = value;
      result[i + 2] = value;
    }
  }

  return result;
}

/// Linearly remaps each R, G, B channel of every pixel in an RGBA8888 buffer
/// from [0, 255] to `[outputMin, outputMin + outputRange]`. Alpha is preserved.
///
/// Useful for compressing a full-range image into a sub-range to simulate
/// low-contrast input.
///
/// [pixels] must be a raw RGBA8888 buffer.
/// Requires `outputMin >= 0` and `outputMin + outputRange <= 255`.
Uint8List remapChannelRange(Uint8List pixels, int outputMin, int outputRange) {
  const stride = 4;
  const channels = 3;
  const maxValue = 255;
  final result = Uint8List.fromList(pixels);
  for (var i = 0; i < result.length; i += stride) {
    for (var ch = 0; ch < channels; ch++) {
      result[i + ch] = outputMin + (result[i + ch] * outputRange ~/ maxValue);
    }
  }
  return result;
}

/// Blends [source] and [filtered] RGBA8888 buffers using a greyscale [mask].
///
/// For each pixel, the mask's red channel controls the blend:
/// - mask = 0 (black): output equals [filtered] (filter fully applied).
/// - mask = 255 (white): output equals [source] (filter not applied).
/// - Intermediate values produce a proportional blend.
///
/// All three buffers must have the same length (width × height × 4).
Uint8List blendWithMask(
  Uint8List source,
  Uint8List filtered,
  Uint8List mask,
) {
  const stride = 4;
  const channels = 3;
  const maxValue = 255;
  final result = Uint8List.fromList(source);
  for (var i = 0; i < result.length; i += stride) {
    final fraction = (maxValue - mask[i]) / maxValue;
    if (fraction < 0.001) continue; // mask is white — keep source
    for (var ch = 0; ch < channels; ch++) {
      result[i + ch] =
          (fraction * filtered[i + ch] + (1.0 - fraction) * source[i + ch])
              .round()
              .clamp(0, maxValue);
    }
  }
  return result;
}
