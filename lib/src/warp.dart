import 'dart:math' show sqrt;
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

// ── Image morphing ───────────────────────────────────────────────────────────

/// Morphs between two RGBA8888 images of the same dimensions using deformable
/// control grids and bilinear interpolation.
///
/// Each source image has its own control grid defining how its regions are
/// mapped. At the given [fraction] (0.0 = fully image 0, 1.0 = fully image 1),
/// an intermediate "morph grid" is computed by linearly interpolating between
/// the two grids. For each output pixel:
///
/// 1. Find which cell in the morph grid contains the pixel using quadrilateral
///    inverse mapping (converting pixel coordinates to (s, t) parameters).
/// 2. Forward-map (s, t) back into each source image's coordinate space using
///    the respective source grid.
/// 3. Bilinearly sample both source images at the mapped positions.
/// 4. Blend the two sampled colours by [fraction].
///
/// [pixels0]   Raw RGBA8888 buffer for the first source image.
/// [pixels1]   Raw RGBA8888 buffer for the second source image.
/// [width]     Image width in pixels (both sources must share this).
/// [height]    Image height in pixels (both sources must share this).
/// [grid0X], [grid0Y]  Flat row-major control points for source image 0.
/// [grid1X], [grid1Y]  Flat row-major control points for source image 1.
/// [cols]      Number of grid columns (cells across).
/// [rows]      Number of grid rows (cells down).
/// [fraction]  Morph progress from 0.0 (image 0) to 1.0 (image 1).
///
/// Returns a new RGBA8888 buffer of size `width × height × 4`.
Uint8List morphImages(
  Uint8List pixels0,
  Uint8List pixels1,
  int width,
  int height,
  List<double> grid0X,
  List<double> grid0Y,
  List<double> grid1X,
  List<double> grid1Y,
  int cols,
  int rows,
  double fraction,
) {
  if (width < 0 || height < 0) {
    throw ArgumentError('width and height must be non-negative');
  }
  if (cols <= 0 || rows <= 0) {
    throw ArgumentError('cols and rows must be positive, got ${cols}x$rows');
  }
  final bufLen = width * height * 4;
  if (pixels0.length != bufLen) {
    throw ArgumentError(
      'pixels0.length must be $bufLen, got ${pixels0.length}',
    );
  }
  if (pixels1.length != bufLen) {
    throw ArgumentError(
      'pixels1.length must be $bufLen, got ${pixels1.length}',
    );
  }
  final expectedGridSize = (cols + 1) * (rows + 1);
  if (grid0X.length != expectedGridSize ||
      grid0Y.length != expectedGridSize ||
      grid1X.length != expectedGridSize ||
      grid1Y.length != expectedGridSize) {
    throw ArgumentError(
      'All grid arrays must have length $expectedGridSize',
    );
  }
  if (!fraction.isFinite) {
    throw ArgumentError('fraction must be finite, got $fraction');
  }

  final f = fraction.clamp(0.0, 1.0);
  final f1 = 1.0 - f;
  final gridStride = cols + 1;

  // Compute the interpolated morph grid.
  final morphX = List<double>.filled(expectedGridSize, 0.0);
  final morphY = List<double>.filled(expectedGridSize, 0.0);
  for (var i = 0; i < expectedGridSize; i++) {
    morphX[i] = grid0X[i] * f1 + grid1X[i] * f;
    morphY[i] = grid0Y[i] * f1 + grid1Y[i] * f;
  }

  final dst = Uint8List(bufLen);
  final xMax = width - 2;
  final yMax = height - 2;

  for (var iy = 0; iy < height; iy++) {
    for (var ix = 0; ix < width; ix++) {
      // Find which morph grid cell contains this pixel.
      var foundRow = -1;
      var foundCol = -1;
      var s = 0.0;
      var t = 0.0;
      for (var r = 0; r < rows && foundRow < 0; r++) {
        for (var c = 0; c < cols; c++) {
          final i00 = r * gridStride + c;
          final i01 = r * gridStride + (c + 1);
          final i10 = (r + 1) * gridStride + c;
          final i11 = (r + 1) * gridStride + (c + 1);
          final result = _pointsToST(
            ix.toDouble(),
            iy.toDouble(),
            morphX[i00],
            morphY[i00],
            morphX[i01],
            morphY[i01],
            morphX[i10],
            morphY[i10],
            morphX[i11],
            morphY[i11],
          );
          if (result != null) {
            foundRow = r;
            foundCol = c;
            s = result.$1;
            t = result.$2;
            break;
          }
        }
      }

      final dstIdx = (iy * width + ix) * 4;
      if (foundRow < 0) {
        // Not in any grid cell — fill with opaque black.
        dst[dstIdx + 3] = _opaqueAlpha;
        continue;
      }

      // Map (s, t) back into each source image's coordinate space.
      final i00 = foundRow * gridStride + foundCol;
      final i01 = foundRow * gridStride + (foundCol + 1);
      final i10 = (foundRow + 1) * gridStride + foundCol;
      final i11 = (foundRow + 1) * gridStride + (foundCol + 1);

      // Sample from source 0.
      final src0 = _bilinearSampleST(
        pixels0,
        width,
        xMax,
        yMax,
        s,
        t,
        grid0X[i00],
        grid0Y[i00],
        grid0X[i01],
        grid0Y[i01],
        grid0X[i10],
        grid0Y[i10],
        grid0X[i11],
        grid0Y[i11],
      );

      // Sample from source 1.
      final src1 = _bilinearSampleST(
        pixels1,
        width,
        xMax,
        yMax,
        s,
        t,
        grid1X[i00],
        grid1Y[i00],
        grid1X[i01],
        grid1Y[i01],
        grid1X[i10],
        grid1Y[i10],
        grid1X[i11],
        grid1Y[i11],
      );

      // Blend the two colours.
      for (var ch = 0; ch < 3; ch++) {
        dst[dstIdx + ch] =
            (src0[ch] * f1 + src1[ch] * f).round().clamp(0, _maxByte);
      }
      dst[dstIdx + 3] = _opaqueAlpha;
    }
  }

  return dst;
}

/// Inverse-maps a point (px, py) into the quadrilateral defined by corners
/// (x1,y1)–(x2,y2)–(x3,y3)–(x4,y4), returning (s, t) parameters if the
/// point lies inside (both in [0, 1]), or null otherwise.
///
/// Corner layout:
///   (x1,y1)───(x2,y2)     (row, col)───(row, col+1)
///      │          │            │              │
///   (x3,y3)───(x4,y4)     (row+1,col)──(row+1,col+1)
///
/// This matches the VB6 Morph.frm PointsToST function.
(double, double)? _pointsToST(
  double px,
  double py,
  double x1,
  double y1,
  double x2,
  double y2,
  double x3,
  double y3,
  double x4,
  double y4,
) {
  const epsilon = 0.001;
  const tolerance = 0.00001;

  final ax = x2 - x1;
  final ay = y2 - y1;
  final bx = x4 - x3;
  final by = y4 - y3;
  final cx = x3 - x1;
  final cy = y3 - y1;
  final dx = px - x1;
  final dy = py - y1;
  final ex = bx - ax;
  final ey = by - ay;

  final a = -ax * ey + ay * ex;
  final b = ey * dx - dy * ex + ay * cx - ax * cy;
  final c = dx * cy - dy * cx;

  final det = b * b - 4.0 * a * c;
  if (det < 0) return null;

  double t;
  if (a.abs() < epsilon) {
    if (b.abs() < epsilon) return null;
    t = -c / b;
  } else {
    // Use the negative-root branch as in the VB6 original.
    final sqrtDet = sqrt(det);
    t = (-b - sqrtDet) / (2.0 * a);
  }

  double s;
  final denomX = cx + ex * t;
  if (denomX.abs() > epsilon) {
    s = (dx - ax * t) / denomX;
  } else {
    final denomY = cy + ey * t;
    if (denomY.abs() > epsilon) {
      s = (dy - ay * t) / denomY;
    } else {
      return null;
    }
  }

  if (t < -tolerance || t > 1.0 + tolerance) return null;
  if (s < -tolerance || s > 1.0 + tolerance) return null;
  return (s, t);
}

/// Forward-maps (s, t) into a quadrilateral and bilinearly samples [pixels].
/// Returns a 4-element list [r, g, b, a].
List<int> _bilinearSampleST(
  Uint8List pixels,
  int width,
  int xMax,
  int yMax,
  double s,
  double t,
  double x1,
  double y1,
  double x2,
  double y2,
  double x3,
  double y3,
  double x4,
  double y4,
) {
  // STToPoints: forward map (s, t) → (xIn, yIn).
  final xa = x1 + t * (x2 - x1);
  final ya = y1 + t * (y2 - y1);
  final xb = x3 + t * (x4 - x3);
  final yb = y3 + t * (y4 - y3);
  final xIn = xa + s * (xb - xa);
  final yIn = ya + s * (yb - ya);

  final ixIn = xIn.floor();
  final iyIn = yIn.floor();

  if (ixIn < 0 || ixIn > xMax || iyIn < 0 || iyIn > yMax) {
    return [0, 0, 0, _opaqueAlpha];
  }

  final dx1 = xIn - ixIn;
  final dy1 = yIn - iyIn;
  final dx2 = 1.0 - dx1;
  final dy2 = 1.0 - dy1;

  final s00 = (iyIn * width + ixIn) * 4;
  final s01 = ((iyIn + 1) * width + ixIn) * 4;
  final s10 = (iyIn * width + (ixIn + 1)) * 4;
  final s11 = ((iyIn + 1) * width + (ixIn + 1)) * 4;

  final result = List<int>.filled(4, 0);
  for (var ch = 0; ch < 4; ch++) {
    final v = pixels[s00 + ch] * dx2 * dy2 +
        pixels[s01 + ch] * dx2 * dy1 +
        pixels[s10 + ch] * dx1 * dy2 +
        pixels[s11 + ch] * dx1 * dy1;
    result[ch] = v.round().clamp(0, _maxByte);
  }
  return result;
}

