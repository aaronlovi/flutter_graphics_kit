import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'primitives.dart' show reflectPointAcrossLine;

const _maxByte = 255;
const _opaqueAlpha = 255;
const _rankBound = 1;
const _rankNeighborCount = 9; // 3×3 neighbourhood

// ── Unsharp masking ───────────────────────────────────────────────────────────

/// Applies unsharp masking to an RGBA8888 pixel buffer.
///
/// Unsharp masking sharpens an image by subtracting a blurred copy from the
/// original. A 3×3 uniform blur is used as the low-pass step. For each channel:
///
///   `output = clamp(original + amount × (original − blurred))`
///
/// When [amount] is 1.0 (the default), this equals `2 × original − blurred`,
/// which matches the VB6 reference implementation in `vb_reference/Ch7/Unsharp.frm`.
/// Higher values increase the sharpening effect. Edge pixels whose neighbourhood
/// would extend outside the image are copied unchanged from [pixels].
///
/// [pixels] must be a raw RGBA8888 buffer of size `width × height × 4`.
Uint8List applyUnsharpMask(
  Uint8List pixels,
  int width,
  int height, {
  double amount = 1.0,
}) {
  const bound = 1; // 3×3 kernel half-width
  const blurKernelSize = bound * 2 + 1; // 3
  const channels = 3; // R, G, B only — alpha is preserved
  final blurred = applyKernel(pixels, width, height, uniformBlurKernel(blurKernelSize));
  final result = Uint8List.fromList(pixels);

  for (var y = bound; y < height - bound; y++) {
    for (var x = bound; x < width - bound; x++) {
      final i = (y * width + x) * 4;
      for (var ch = 0; ch < channels; ch++) {
        final orig = pixels[i + ch];
        final blur = blurred[i + ch];
        result[i + ch] = (orig + amount * (orig - blur)).round().clamp(0, 255);
      }
    }
  }

  return result;
}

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
  _validatePixelBuffer(pixels, width, height);
  if (kernel.isEmpty) {
    throw ArgumentError('kernel must not be empty');
  }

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
  _validatePixelBuffer(pixels, width, height);
  if (rank < 1 || rank > _rankNeighborCount) {
    throw ArgumentError('rank must be 1–$_rankNeighborCount, got $rank');
  }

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

  if (source.length != filtered.length || source.length != mask.length) {
    throw ArgumentError(
      'all buffers must have the same length; '
      'got source=${source.length}, filtered=${filtered.length}, '
      'mask=${mask.length}',
    );
  }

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

// ── Image dissolve ───────────────────────────────────────────────────────────

/// Linearly interpolates between two RGBA8888 pixel buffers.
///
/// For each pixel:
///   `output = (1 - t) × from + t × to`
///
/// When [t] is 0.0, the result equals [from]; when [t] is 1.0, the result
/// equals [to]. Values in between produce a smooth cross-fade (dissolve).
///
/// Both buffers must have the same length (width × height × 4).
/// [t] must be finite and in the range [0.0, 1.0].
///
/// Replicates the dissolve blending logic from `vb_reference/Ch9/Dissolve.frm`.
Uint8List dissolveImages(Uint8List from, Uint8List to, double t) {
  const stride = 4;
  const channels = 3;
  const maxValue = 255;

  if (from.length % stride != 0) {
    throw ArgumentError(
      'from buffer length must be divisible by 4, got ${from.length}',
    );
  }
  if (to.length % stride != 0) {
    throw ArgumentError(
      'to buffer length must be divisible by 4, got ${to.length}',
    );
  }
  if (from.length != to.length) {
    throw ArgumentError(
      'buffers must have the same length; '
      'got from=${from.length}, to=${to.length}',
    );
  }
  if (!t.isFinite) {
    throw ArgumentError('t must be finite, got $t');
  }
  if (t < 0.0 || t > 1.0) {
    throw ArgumentError('t must be in [0.0, 1.0], got $t');
  }

  // Fast paths for boundary values.
  if (t == 0.0) return Uint8List.fromList(from);
  if (t == 1.0) return Uint8List.fromList(to);

  final f0 = 1.0 - t;
  final result = Uint8List(from.length);
  for (var i = 0; i < result.length; i += stride) {
    for (var ch = 0; ch < channels; ch++) {
      result[i + ch] =
          (f0 * from[i + ch] + t * to[i + ch]).round().clamp(0, maxValue);
    }
    result[i + channels] = maxValue; // opaque alpha
  }
  return result;
}

// ── Image rotation ────────────────────────────────────────────────────────────

/// Rotates an RGBA8888 image by [angleRadians] around its centre using inverse
/// mapping with bilinear interpolation.
///
/// For each pixel in the output image the corresponding source position is
/// found by rotating the displacement from the output centre by the negative
/// of [angleRadians]. Pixels that map outside the source image are filled with
/// opaque white (0xFF, 0xFF, 0xFF, 0xFF).
///
/// The output dimensions expand to fit the rotated content:
///   `outW = |cos(a)| × w + |sin(a)| × h`
///   `outH = |sin(a)| × w + |cos(a)| × h`
///
/// Returns the rotated pixel buffer and the output [width] and [height] as a
/// record `(pixels, width, height)`.
///
/// Replicates the `RotateImage` / `ArrangeControls` logic from
/// `vb_reference/Ch7/Rotate.frm`.
(Uint8List pixels, int width, int height) rotateImage(
  Uint8List pixels,
  int srcWidth,
  int srcHeight,
  double angleRadians,
) {
  const channels = 4;
  const rgbChannels = 3; // R, G, B — alpha handled separately
  const maxChannel = 255;

  _validatePixelBuffer(pixels, srcWidth, srcHeight);
  if (!angleRadians.isFinite) {
    throw ArgumentError('angleRadians must be finite, got $angleRadians');
  }

  final cosA = cos(angleRadians);
  final sinA = sin(angleRadians);

  final outW = (cosA.abs() * srcWidth + sinA.abs() * srcHeight).ceil();
  final outH = (sinA.abs() * srcWidth + cosA.abs() * srcHeight).ceil();

  final cxIn = (srcWidth - 1) / 2.0;
  final cyIn = (srcHeight - 1) / 2.0;
  final cxOut = (outW - 1) / 2.0;
  final cyOut = (outH - 1) / 2.0;

  final result = Uint8List(outW * outH * channels);

  for (var iyOut = 0; iyOut < outH; iyOut++) {
    for (var ixOut = 0; ixOut < outW; ixOut++) {
      final dx = ixOut - cxOut;
      final dy = iyOut - cyOut;
      final radius = sqrt(dx * dx + dy * dy);
      final theta = atan2(dy, dx);
      final xIn = cxIn + radius * cos(theta + angleRadians);
      final yIn = cyIn + radius * sin(theta + angleRadians);

      final ixIn = xIn.floor();
      final iyIn = yIn.floor();

      final outIdx = (iyOut * outW + ixOut) * channels;

      if (ixIn >= 0 && ixIn < srcWidth - 1 && iyIn >= 0 && iyIn < srcHeight - 1) {
        final dx1 = xIn - ixIn;
        final dy1 = yIn - iyIn;
        final dx2 = 1.0 - dx1;
        final dy2 = 1.0 - dy1;

        final i11 = (iyIn * srcWidth + ixIn) * channels;
        final i12 = ((iyIn + 1) * srcWidth + ixIn) * channels;
        final i21 = (iyIn * srcWidth + (ixIn + 1)) * channels;
        final i22 = ((iyIn + 1) * srcWidth + (ixIn + 1)) * channels;

        for (var ch = 0; ch < rgbChannels; ch++) {
          final v11 = pixels[i11 + ch];
          final v12 = pixels[i12 + ch];
          final v21 = pixels[i21 + ch];
          final v22 = pixels[i22 + ch];
          result[outIdx + ch] = (v11 * dx2 * dy2 +
                  v12 * dx2 * dy1 +
                  v21 * dx1 * dy2 +
                  v22 * dx1 * dy1)
              .round()
              .clamp(0, maxChannel);
        }
        result[outIdx + rgbChannels] = maxChannel; // alpha = fully opaque
      } else {
        // Out of bounds — fill with white.
        result[outIdx] = maxChannel;
        result[outIdx + 1] = maxChannel;
        result[outIdx + 2] = maxChannel;
        result[outIdx + 3] = maxChannel;
      }
    }
  }

  return (result, outW, outH);
}

// ── Fisheye warp ─────────────────────────────────────────────────────────────

/// Applies a radial fisheye warp to an RGBA8888 pixel buffer.
///
/// Each output pixel is reverse-mapped to a fractional input coordinate using a
/// quadratic radial distortion centred at ([hitX], [hitY]):
///
/// 1. Compute `r` = distance from hit point to the output pixel.
/// 2. Normalise the direction vector `(dx, dy) = (xOut − hitX, yOut − hitY) / r`.
/// 3. Compute warped radius: `rWarp = (r / rMax)²  × rMax`.
/// 4. Input position: `(xIn, yIn) = hitPoint + direction × rWarp`.
///
/// Pixels near the hit point are magnified (zoomed in); pixels far from it are
/// compressed toward the edges. Replicates the algorithm in
/// `vb_reference/Ch7/Fish.frm`.
///
/// [rMax] is typically the distance from the hit point to the farthest corner of
/// the image — the caller computes this to control the warp extent. Out-of-bounds
/// source pixels are filled with opaque white. Bilinear interpolation is used for
/// smooth results.
///
/// [pixels] must be a raw RGBA8888 buffer of size `width × height × 4`.
Uint8List applyFisheyeWarp(
  Uint8List pixels,
  int width,
  int height,
  double hitX,
  double hitY,
  double rMax,
) {
  const rgbaStride = 4;
  const maxValue = 255;
  const minR = 1.0;

  final ixMax = width - 2;
  final iyMax = height - 2;

  final result = Uint8List(width * height * rgbaStride);

  for (var yOut = 0; yOut < height; yOut++) {
    for (var xOut = 0; xOut < width; xOut++) {
      double xIn;
      double yIn;

      final rawDx = xOut - hitX;
      final rawDy = yOut - hitY;
      final r = sqrt(rawDx * rawDx + rawDy * rawDy);

      if (r < minR) {
        xIn = xOut.toDouble();
        yIn = yOut.toDouble();
      } else {
        final dx = rawDx / r;
        final dy = rawDy / r;
        final rNorm = r / rMax;
        final rWarp = rNorm * rNorm * rMax;
        xIn = hitX + dx * rWarp;
        yIn = hitY + dy * rWarp;
      }

      final ixIn = xIn.floor();
      final iyIn = yIn.floor();
      final outIdx = (yOut * width + xOut) * rgbaStride;

      if (ixIn < 0 || ixIn > ixMax || iyIn < 0 || iyIn > iyMax) {
        result[outIdx] = maxValue;
        result[outIdx + 1] = maxValue;
        result[outIdx + 2] = maxValue;
        result[outIdx + 3] = maxValue;
        continue;
      }

      final dx1 = xIn - ixIn;
      final dy1 = yIn - iyIn;
      final dx2 = 1.0 - dx1;
      final dy2 = 1.0 - dy1;

      final i11 = (iyIn * width + ixIn) * rgbaStride;
      final i12 = ((iyIn + 1) * width + ixIn) * rgbaStride;
      final i21 = (iyIn * width + (ixIn + 1)) * rgbaStride;
      final i22 = ((iyIn + 1) * width + (ixIn + 1)) * rgbaStride;

      for (var ch = 0; ch < 3; ch++) {
        final v11 = pixels[i11 + ch];
        final v12 = pixels[i12 + ch];
        final v21 = pixels[i21 + ch];
        final v22 = pixels[i22 + ch];
        result[outIdx + ch] = (v11 * dx2 * dy2 +
                v12 * dx2 * dy1 +
                v21 * dx1 * dy2 +
                v22 * dx1 * dy1)
            .round()
            .clamp(0, maxValue);
      }
      result[outIdx + 3] = maxValue; // fully opaque
    }
  }

  return result;
}

// ── Bilinear enlargement ──────────────────────────────────────────────────────

/// Enlarges an RGBA8888 pixel buffer using bilinear interpolation.
///
/// Each output pixel at `(xOut, yOut)` is reverse-mapped to a fractional
/// input coordinate and its value is computed as a weighted average of the
/// four surrounding source pixels. Out-of-bounds areas are filled with white
/// (255, 255, 255, 255).
///
/// The scale factor is computed from the output dimensions: a pixel at the
/// far corner of the output maps to the far corner of the input, so
/// `xScale = outWidth / (inWidth − 1)` (matching the VB6 reference formula
/// in `vb_reference/Ch7/Enlarge.frm`).
///
/// [pixels] must be a raw RGBA8888 buffer of size `inWidth × inHeight × 4`.
/// [outWidth] and [outHeight] must be >= 1. Returns a new buffer of size
/// `outWidth × outHeight × 4`.
Uint8List bilinearEnlarge(
  Uint8List pixels,
  int inWidth,
  int inHeight,
  int outWidth,
  int outHeight,
) {
  const rgbaStride = 4;
  const colorChannels = 3; // R, G, B — alpha handled separately
  const maxValue = 255;

  // A 1×N or N×1 source has no second pixel along that axis to interpolate
  // with, so fill the output with the single source pixel's colour.
  if (inWidth <= 1 || inHeight <= 1) {
    return _fillFromSinglePixel(pixels, outWidth, outHeight);
  }

  final xScale = outWidth / (inWidth - 1);
  final yScale = outHeight / (inHeight - 1);

  final result = Uint8List(outWidth * outHeight * rgbaStride);

  for (var yOut = 0; yOut < outHeight; yOut++) {
    for (var xOut = 0; xOut < outWidth; xOut++) {
      final outIdx = (yOut * outWidth + xOut) * rgbaStride;

      // Reverse-map output pixel to fractional input coordinate.
      final xIn = xOut / xScale;
      final yIn = yOut / yScale;

      final ixIn = xIn.floor();
      final iyIn = yIn.floor();

      // Clamp check: need a 2×2 neighbourhood.
      if (ixIn < 0 || ixIn >= inWidth - 1 || iyIn < 0 || iyIn >= inHeight - 1) {
        result[outIdx] = maxValue;
        result[outIdx + 1] = maxValue;
        result[outIdx + 2] = maxValue;
        result[outIdx + 3] = maxValue;
        continue;
      }

      final dx1 = xIn - ixIn;
      final dy1 = yIn - iyIn;
      final dx2 = 1.0 - dx1;
      final dy2 = 1.0 - dy1;

      final i11 = (iyIn * inWidth + ixIn) * rgbaStride;
      final i12 = ((iyIn + 1) * inWidth + ixIn) * rgbaStride;
      final i21 = (iyIn * inWidth + (ixIn + 1)) * rgbaStride;
      final i22 = ((iyIn + 1) * inWidth + (ixIn + 1)) * rgbaStride;

      for (var ch = 0; ch < colorChannels; ch++) {
        final v11 = pixels[i11 + ch];
        final v12 = pixels[i12 + ch];
        final v21 = pixels[i21 + ch];
        final v22 = pixels[i22 + ch];
        result[outIdx + ch] = (v11 * dx2 * dy2 +
                v12 * dx2 * dy1 +
                v21 * dx1 * dy2 +
                v22 * dx1 * dy1)
            .round()
            .clamp(0, maxValue);
      }
      result[outIdx + 3] = maxValue; // fully opaque
    }
  }

  return result;
}

// ── Area-average reduction ────────────────────────────────────────────────────

/// Reduces an RGBA8888 pixel buffer using area averaging.
///
/// Each output pixel at `(xOut, yOut)` collects all input pixels whose centres
/// fall in the corresponding region `[x1, x2] × [y1, y2]`, and averages their
/// R, G, B values. This produces a high-quality result when downscaling because
/// each output pixel represents the true average colour of the source region,
/// minimising aliasing.
///
/// The mapping formulas match the VB6 reference implementation in
/// `vb_reference/Ch7/Reduce.frm`:
///
/// ```
/// xScale = outWidth / (inWidth − 1)
/// x1 = floor(xOut / xScale)
/// x2 = floor((xOut + 1) / xScale) − 1
/// ```
///
/// Alpha is always set to 255 (fully opaque) in the output.
///
/// [pixels] must be a raw RGBA8888 buffer of size `inWidth × inHeight × 4`.
/// [outWidth] and [outHeight] must be >= 1 and <= the corresponding input
/// dimensions (this function only shrinks, not enlarges).
/// Returns a new buffer of size `outWidth × outHeight × 4`.
Uint8List areaAverageReduce(
  Uint8List pixels,
  int inWidth,
  int inHeight,
  int outWidth,
  int outHeight,
) {
  const rgbaStride = 4;
  const maxValue = 255;

  if (inWidth <= 1 || inHeight <= 1) {
    return _fillFromSinglePixel(pixels, outWidth, outHeight);
  }

  final xScale = outWidth / (inWidth - 1);
  final yScale = outHeight / (inHeight - 1);
  final ixMax = inWidth - 2;
  final iyMax = inHeight - 2;

  final result = Uint8List(outWidth * outHeight * rgbaStride);

  for (var yOut = 0; yOut < outHeight; yOut++) {
    final y1 = (yOut / yScale).floor().clamp(0, iyMax);
    final y2 = (((yOut + 1) / yScale).floor() - 1).clamp(y1, iyMax);

    for (var xOut = 0; xOut < outWidth; xOut++) {
      final x1 = (xOut / xScale).floor().clamp(0, ixMax);
      final x2 = (((xOut + 1) / xScale).floor() - 1).clamp(x1, ixMax);

      var r = 0;
      var g = 0;
      var b = 0;
      var count = 0;

      for (var y = y1; y <= y2; y++) {
        for (var x = x1; x <= x2; x++) {
          final i = (y * inWidth + x) * rgbaStride;
          r += pixels[i];
          g += pixels[i + 1];
          b += pixels[i + 2];
          count++;
        }
      }

      if (count == 0) count = 1; // safety guard for degenerate scale regions
      final outIdx = (yOut * outWidth + xOut) * rgbaStride;
      result[outIdx] = (r ~/ count).clamp(0, maxValue);
      result[outIdx + 1] = (g ~/ count).clamp(0, maxValue);
      result[outIdx + 2] = (b ~/ count).clamp(0, maxValue);
      result[outIdx + 3] = maxValue; // fully opaque
    }
  }

  return result;
}

// ── Line reflection ───────────────────────────────────────────────────────────

/// Reflects an RGBA8888 image across the line `y = slope * x + intercept`.
///
/// For each output pixel the inverse mapping calls [reflectPointAcrossLine]
/// to find the corresponding source coordinate, then samples the source with
/// bilinear interpolation. Out-of-bounds source coordinates are filled with
/// opaque white.
///
/// Replicates the pixel-level transform from `vb_reference/Ch7/Reflect.frm`.
///
/// [pixels] must be a raw RGBA8888 buffer of size `width × height × 4`.
/// Returns a new buffer of the same size.
Uint8List reflectImage(
  Uint8List pixels,
  int width,
  int height,
  double slope,
  double intercept,
) {
  const rgbaStride = 4;
  const rgbChannels = 3;
  const maxValue = 255;

  final result = Uint8List(width * height * rgbaStride);
  final ixMax = width - 2;
  final iyMax = height - 2;

  for (var iyOut = 0; iyOut < height; iyOut++) {
    for (var ixOut = 0; ixOut < width; ixOut++) {
      final mapped = reflectPointAcrossLine(
        Offset(ixOut.toDouble(), iyOut.toDouble()),
        slope,
        intercept,
      );
      final xIn = mapped.dx;
      final yIn = mapped.dy;
      final ixIn = xIn.floor();
      final iyIn = yIn.floor();

      final outIdx = (iyOut * width + ixOut) * rgbaStride;

      if (ixIn < 0 || ixIn > ixMax || iyIn < 0 || iyIn > iyMax) {
        result[outIdx] = maxValue;
        result[outIdx + 1] = maxValue;
        result[outIdx + 2] = maxValue;
        result[outIdx + 3] = maxValue;
        continue;
      }

      final dx1 = xIn - ixIn;
      final dy1 = yIn - iyIn;
      final dx2 = 1.0 - dx1;
      final dy2 = 1.0 - dy1;

      final i11 = (iyIn * width + ixIn) * rgbaStride;
      final i12 = ((iyIn + 1) * width + ixIn) * rgbaStride;
      final i21 = (iyIn * width + (ixIn + 1)) * rgbaStride;
      final i22 = ((iyIn + 1) * width + (ixIn + 1)) * rgbaStride;

      for (var ch = 0; ch < rgbChannels; ch++) {
        result[outIdx + ch] = (pixels[i11 + ch] * dx2 * dy2 +
                pixels[i12 + ch] * dx2 * dy1 +
                pixels[i21 + ch] * dx1 * dy2 +
                pixels[i22 + ch] * dx1 * dy1)
            .round()
            .clamp(0, maxValue);
      }
      result[outIdx + 3] = maxValue;
    }
  }

  return result;
}

// ── Formula-based warp transforms ────────────────────────────────────────────

/// Named warp transforms implemented by [applyWarpTransform].
///
/// Each mode uses inverse mapping: for every output pixel the corresponding
/// source coordinate is computed analytically, then bilinearly interpolated.
enum WarpMode {
  /// Barrel / fish-eye distortion centred at the image midpoint.
  /// Uses the formula `r2 = rMax/2 × (1/(1 − r1/rMax) − 1)`.
  fishEye,

  /// Rotational twist: pixels are rotated by an angle proportional to their
  /// distance from the image centre.
  twist,

  /// Horizontal sine wave: each row is shifted vertically by a sine function
  /// of its x-coordinate.
  wave,

  /// Perspective "small top" effect: columns converge toward the top, creating
  /// a trapezoid-like projection.
  smallTop,

  /// Wiggles: a symmetric barrel-type distortion modulated by a sine wave
  /// of the y-coordinate.
  wiggles,

  /// Double wave: combines horizontal and vertical sine waves simultaneously.
  doubleWave,
}

// Warp algorithm parameters ported from vb_reference/Ch7/Warp.frm.
const _warpTwistK = 50.0;
const _warpTwistOffset = -pi / 2;
const _warpRmaxRatio = 0.75;
const _warpWaveAmplitude = 10.0;
const _warpWavePeriod = 50.0;
const _warpWaveShift = 5.0;
const _warpWigglesHalfDiv = 2.0;
const _warpWigglesBase = 1.5;
const _warpSmallTopScale = 2.0;
const _warpSmallTopDenomOffset = 1.0;
const _warpHalf = 2.0;
const _warpSineOffset = 1.0;

/// Applies a formula-based pixel warp to an RGBA8888 image buffer.
///
/// For each output pixel the corresponding source coordinate is computed
/// analytically by [mode], then bilinearly interpolated from [pixels].
/// Out-of-bounds source coordinates are filled with opaque white.
///
/// Replicates the warp algorithms from `vb_reference/Ch7/Warp.frm`.
///
/// [pixels] must be a raw RGBA8888 buffer of size `width × height × 4`.
/// Returns a new buffer of the same size.
Uint8List applyWarpTransform(
  Uint8List pixels,
  int width,
  int height,
  WarpMode mode,
) {
  const rgbaStride = 4;
  const rgbChannels = 3;
  const bilinearMargin = 2;

  final result = Uint8List(width * height * rgbaStride);
  final xmid = width / _warpHalf;
  final ymid = height / _warpHalf;
  final rmax = width * _warpRmaxRatio;
  final ixMax = width - bilinearMargin;
  final iyMax = height - bilinearMargin;

  for (var iyOut = 0; iyOut < height; iyOut++) {
    for (var ixOut = 0; ixOut < width; ixOut++) {
      final mapped = _warpMapPixel(
        ixOut.toDouble(),
        iyOut.toDouble(),
        xmid,
        ymid,
        rmax,
        mode,
      );
      final xIn = mapped.$1;
      final yIn = mapped.$2;

      final dstIdx = (iyOut * width + ixOut) * rgbaStride;
      final ixIn = xIn.floor();
      final iyIn = yIn.floor();

      if (ixIn < 0 || ixIn > ixMax || iyIn < 0 || iyIn > iyMax) {
        for (var c = 0; c < rgbaStride; c++) {
          result[dstIdx + c] = _maxByte;
        }
        continue;
      }

      final dx1 = xIn - ixIn;
      final dy1 = yIn - iyIn;
      final dx2 = 1.0 - dx1;
      final dy2 = 1.0 - dy1;

      final i11 = (iyIn * width + ixIn) * rgbaStride;
      final i12 = ((iyIn + 1) * width + ixIn) * rgbaStride;
      final i21 = (iyIn * width + (ixIn + 1)) * rgbaStride;
      final i22 = ((iyIn + 1) * width + (ixIn + 1)) * rgbaStride;

      for (var c = 0; c < rgbChannels; c++) {
        result[dstIdx + c] = (pixels[i11 + c] * dx2 * dy2 +
                pixels[i12 + c] * dx2 * dy1 +
                pixels[i21 + c] * dx1 * dy2 +
                pixels[i22 + c] * dx1 * dy1)
            .round()
            .clamp(0, _maxByte);
      }
      result[dstIdx + 3] = _opaqueAlpha;
    }
  }

  return result;
}

/// Inverse-maps output pixel ([xOut], [yOut]) to its source coordinate using
/// the given [mode]. Returns `(xIn, yIn)`.
(double xIn, double yIn) _warpMapPixel(
  double xOut,
  double yOut,
  double xmid,
  double ymid,
  double rmax,
  WarpMode mode,
) {
  switch (mode) {
    case WarpMode.fishEye:
      final dx = xOut - xmid;
      final dy = yOut - ymid;
      final r1 = sqrt(dx * dx + dy * dy);
      if (r1 == 0) return (xmid, ymid);
      final r2 = rmax / _warpHalf * (1 / (1 - r1 / rmax) - 1);
      return (dx * r2 / r1 + xmid, dy * r2 / r1 + ymid);

    case WarpMode.twist:
      final dx = xOut - xmid;
      final dy = yOut - ymid;
      final r1 = sqrt(dx * dx + dy * dy);
      if (r1 == 0) return (xmid, ymid);
      final theta = atan2(dx, dy) - r1 / _warpTwistK - _warpTwistOffset;
      return (r1 * cos(theta) + xmid, r1 * sin(theta) + ymid);

    case WarpMode.wave:
      return (
        xOut,
        yOut -
            _warpWaveAmplitude *
                (sin(xOut / _warpWavePeriod * pi) + _warpSineOffset) +
            _warpWaveShift,
      );

    case WarpMode.smallTop:
      final dx = (xmid - xOut) *
          ymid *
          _warpSmallTopScale /
          (yOut + _warpSmallTopDenomOffset);
      return (xmid - dx, yOut);

    case WarpMode.wiggles:
      final dx = (xmid - xOut) *
          (sin(yOut / _warpWavePeriod * pi) / _warpWigglesHalfDiv +
              _warpWigglesBase);
      return (xmid - dx, yOut);

    case WarpMode.doubleWave:
      return (
        xOut -
            _warpWaveAmplitude *
                (sin(yOut / _warpWavePeriod * pi) + _warpSineOffset) +
            _warpWaveShift,
        yOut -
            _warpWaveAmplitude *
                (sin(xOut / _warpWavePeriod * pi) + _warpSineOffset) +
            _warpWaveShift,
      );
  }
}

// ── Pixel-buffer crop ─────────────────────────────────────────────────────────

/// Extracts a rectangular sub-region from a raw RGBA8888 pixel buffer.
///
/// [pixels]    Source buffer of size `srcWidth × srcHeight × 4` bytes.
/// [srcWidth]  Width of the source buffer in pixels.
/// [x0], [y0]  Top-left corner of the crop region.
/// [cropWidth], [cropHeight]  Dimensions of the region to extract.
///
/// Returns a new buffer of `cropWidth × cropHeight × 4` bytes containing
/// the copied pixels. No bounds-checking is performed — the crop region
/// must lie entirely within the source buffer.
Uint8List cropPixels(
  Uint8List pixels,
  int srcWidth,
  int x0,
  int y0,
  int cropWidth,
  int cropHeight,
) {
  const rgbaStride = 4;
  final crop = Uint8List(cropWidth * cropHeight * rgbaStride);
  for (var y = 0; y < cropHeight; y++) {
    for (var x = 0; x < cropWidth; x++) {
      final srcIdx = ((y0 + y) * srcWidth + (x0 + x)) * rgbaStride;
      final dstIdx = (y * cropWidth + x) * rgbaStride;
      crop[dstIdx] = pixels[srcIdx];
      crop[dstIdx + 1] = pixels[srcIdx + 1];
      crop[dstIdx + 2] = pixels[srcIdx + 2];
      crop[dstIdx + 3] = pixels[srcIdx + 3];
    }
  }
  return crop;
}

// ── Helpers ──────────────────────────────────────────────────────────────────

/// Fills an output buffer of [outWidth] × [outHeight] with the colour of the
/// first pixel in [pixels]. Used by [bilinearEnlarge] and [areaAverageReduce]
/// when the source has a degenerate dimension (1×N or N×1).
/// Validates that a pixel buffer's length matches width × height × 4 and that
/// dimensions are non-negative.
void _validatePixelBuffer(Uint8List pixels, int width, int height) {
  if (width < 0 || height < 0) {
    throw ArgumentError(
      'width and height must be non-negative, got ${width}x$height',
    );
  }
  if (pixels.length % 4 != 0) {
    throw ArgumentError(
      'pixels.length must be a multiple of 4, got ${pixels.length}',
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

Uint8List _fillFromSinglePixel(Uint8List pixels, int outWidth, int outHeight) {
  const rgbaStride = 4;
  final result = Uint8List(outWidth * outHeight * rgbaStride);
  final r = pixels[0];
  final g = pixels[1];
  final b = pixels[2];
  final a = pixels[3];
  for (var i = 0; i < result.length; i += rgbaStride) {
    result[i] = r;
    result[i + 1] = g;
    result[i + 2] = b;
    result[i + 3] = a;
  }
  return result;
}
