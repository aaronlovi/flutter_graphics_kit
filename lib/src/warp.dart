import 'dart:typed_data';

// ── Grid warp ─────────────────────────────────────────────────────────────────

const _maxByte = 255;
const _opaqueAlpha = 255;

/// Warps an RGBA8888 image using a deformable grid of control points.
///
/// The image is divided into a uniform grid of `cols × rows` rectangular cells.
/// Each cell corner has a corresponding entry in [controlX] / [controlY],
/// which are `(cols+1) × (rows+1)` flat arrays (row-major: index = r*(cols+1) + c).
/// The control point positions define where each cell corner has been moved in
/// the source image coordinate space.
///
/// For each output pixel, the function:
/// 1. Finds which grid cell it falls in (using the original uniform grid).
/// 2. Computes bilinear weights from the pixel's position within that cell.
/// 3. Maps the output pixel to a source coordinate using the control points.
/// 4. Bilinearly samples the source image at that coordinate.
///
/// Output pixels that map outside the source image bounds are filled with
/// [backgroundColor] (defaults to opaque white).
///
/// [pixels]   Raw RGBA8888 buffer of size `width × height × 4` bytes.
/// [controlX] Flat row-major array of X positions for each control point.
/// [controlY] Flat row-major array of Y positions for each control point.
/// [cols]     Number of grid columns (cells across).
/// [rows]     Number of grid rows (cells down).
///
/// Returns a new RGBA8888 buffer of the same size as [pixels].
Uint8List gridWarpPixels(
  Uint8List pixels,
  int width,
  int height,
  List<double> controlX,
  List<double> controlY,
  int cols,
  int rows,
) {
  if (cols <= 0 || rows <= 0) {
    throw ArgumentError('cols and rows must be positive, got ${cols}x$rows');
  }
  final expectedGridSize = (cols + 1) * (rows + 1);
  if (controlX.length != expectedGridSize) {
    throw ArgumentError(
      'controlX.length must be $expectedGridSize, got ${controlX.length}',
    );
  }
  if (controlY.length != expectedGridSize) {
    throw ArgumentError(
      'controlY.length must be $expectedGridSize, got ${controlY.length}',
    );
  }

  final dst = Uint8List(width * height * 4);
  // Fill with opaque white by default.
  for (var i = 0; i < dst.length; i += 4) {
    dst[i] = _maxByte;
    dst[i + 1] = _maxByte;
    dst[i + 2] = _maxByte;
    dst[i + 3] = _opaqueAlpha;
  }

  final cellW = width / cols;
  final cellH = height / rows;
  final gridStride = cols + 1;

  for (var iy = 0; iy < height; iy++) {
    for (var ix = 0; ix < width; ix++) {
      // Determine which grid cell this output pixel falls in.
      final col = (ix / cellW).floor().clamp(0, cols - 1);
      final row = (iy / cellH).floor().clamp(0, rows - 1);

      // Fractional position within the cell.
      final fx = (ix - col * cellW) / cellW;
      final fy = (iy - row * cellH) / cellH;
      final fx2 = 1.0 - fx;
      final fy2 = 1.0 - fy;

      // Bilinearly interpolate the source coordinate from the four corners.
      final i00 = row * gridStride + col;
      final i01 = (row + 1) * gridStride + col;
      final i10 = row * gridStride + (col + 1);
      final i11 = (row + 1) * gridStride + (col + 1);

      final xSrc = controlX[i00] * fx2 * fy2 +
          controlX[i01] * fx2 * fy +
          controlX[i10] * fx * fy2 +
          controlX[i11] * fx * fy;
      final ySrc = controlY[i00] * fx2 * fy2 +
          controlY[i01] * fx2 * fy +
          controlY[i10] * fx * fy2 +
          controlY[i11] * fx * fy;

      // Bilinearly sample the source image.
      final ixSrc = xSrc.floor();
      final iySrc = ySrc.floor();

      if (ixSrc < 0 || ixSrc >= width - 1 || iySrc < 0 || iySrc >= height - 1) {
        continue; // out of bounds → leave as white
      }

      final dx1 = xSrc - ixSrc;
      final dy1 = ySrc - iySrc;
      final dx2 = 1.0 - dx1;
      final dy2 = 1.0 - dy1;

      final s00 = (iySrc * width + ixSrc) * 4;
      final s01 = ((iySrc + 1) * width + ixSrc) * 4;
      final s10 = (iySrc * width + (ixSrc + 1)) * 4;
      final s11 = ((iySrc + 1) * width + (ixSrc + 1)) * 4;

      final dstIdx = (iy * width + ix) * 4;
      for (var ch = 0; ch < 4; ch++) {
        final v = pixels[s00 + ch] * dx2 * dy2 +
            pixels[s01 + ch] * dx2 * dy1 +
            pixels[s10 + ch] * dx1 * dy2 +
            pixels[s11 + ch] * dx1 * dy1;
        dst[dstIdx + ch] = v.round().clamp(0, _maxByte);
      }
    }
  }

  return dst;
}
