import 'dart:typed_data';

import 'filters.dart';

// ── Image resize ──────────────────────────────────────────────────────────────

/// Resizes an RGBA8888 pixel buffer to new dimensions.
///
/// When shrinking (either dimension of the output is smaller than the
/// corresponding input dimension), each output pixel is computed as the
/// **area-weighted average** of all input pixels that map into its footprint.
/// This avoids aliasing by ensuring every input pixel contributes to exactly
/// one output pixel.
///
/// When enlarging (both output dimensions are >= input dimensions), each output
/// pixel is computed via **bilinear interpolation** of the four nearest input
/// pixels, producing smooth results with no visible block artefacts.
/// Delegates to [bilinearEnlarge] for the enlarge path.
///
/// [pixels] must be a raw RGBA8888 buffer of exactly `srcWidth × srcHeight × 4`
/// bytes. Returns a new buffer of `dstWidth × dstHeight × 4` bytes.
Uint8List resizePixels(
  Uint8List pixels,
  int srcWidth,
  int srcHeight,
  int dstWidth,
  int dstHeight,
) {
  if (dstWidth <= 0 || dstHeight <= 0) return Uint8List(0);
  final shrink = dstWidth < srcWidth || dstHeight < srcHeight;
  return shrink
      ? _shrinkPixels(pixels, srcWidth, srcHeight, dstWidth, dstHeight)
      : bilinearEnlarge(pixels, srcWidth, srcHeight, dstWidth, dstHeight);
}

// ── Area-averaging downscale ──────────────────────────────────────────────────

Uint8List _shrinkPixels(
  Uint8List src,
  int srcW,
  int srcH,
  int dstW,
  int dstH,
) {
  const rgbaStride = 4;
  final dst = Uint8List(dstW * dstH * rgbaStride);

  // Scale factors: how many src pixels map to one dst pixel.
  final xScale = srcW / dstW;
  final yScale = srcH / dstH;

  for (var iy = 0; iy < dstH; iy++) {
    for (var ix = 0; ix < dstW; ix++) {
      // Compute the footprint in source coordinates (inclusive range).
      final x1 = (ix * xScale).floor();
      final x2 = ((ix + 1) * xScale).ceil() - 1;
      final y1 = (iy * yScale).floor();
      final y2 = ((iy + 1) * yScale).ceil() - 1;

      var r = 0, g = 0, b = 0, a = 0;
      var count = 0;

      for (var sy = y1; sy <= y2; sy++) {
        final clampY = sy.clamp(0, srcH - 1);
        for (var sx = x1; sx <= x2; sx++) {
          final clampX = sx.clamp(0, srcW - 1);
          final srcIdx = (clampY * srcW + clampX) * rgbaStride;
          r += src[srcIdx];
          g += src[srcIdx + 1];
          b += src[srcIdx + 2];
          a += src[srcIdx + 3];
          count++;
        }
      }

      if (count == 0) continue;
      final dstIdx = (iy * dstW + ix) * rgbaStride;
      dst[dstIdx] = (r / count).round();
      dst[dstIdx + 1] = (g / count).round();
      dst[dstIdx + 2] = (b / count).round();
      dst[dstIdx + 3] = (a / count).round();
    }
  }

  return dst;
}
