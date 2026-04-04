import 'dart:math';

import 'transform3d.dart';

/// A 5x5 transformation matrix for 4D graphics operations.
///
/// Ported from the VB6 `M4Ops.bas` module in "Visual Basic Graphics
/// Programming" by Rod Stephens. Supports affine transforms (translate, scale),
/// six 4D rotation planes (XY, XZ, YZ, XW, YW, ZW), and perspective projection
/// along the W axis.
///
/// Matrices are stored as a 5x5 list-of-lists in **row-major** order with
/// 0-based indexing. Row 4 holds the translation; column 4 holds the
/// perspective divisor.
///
/// Use [applyFull] to project a 4D point to 2D (dividing by the homogeneous
/// coordinate), or [apply] for an affine-only transform (no perspective
/// division).
class Matrix5x5 {
  /// The 5x5 matrix values in row-major order.
  final List<List<double>> m;

  /// Creates a matrix from a 5x5 list of doubles.
  Matrix5x5(this.m);

  // ---------------------------------------------------------------------------
  // Identity
  // ---------------------------------------------------------------------------

  /// Creates a 5x5 identity matrix.
  factory Matrix5x5.identity() => Matrix5x5(
    List.generate(5, (i) => List.generate(5, (j) => i == j ? 1.0 : 0.0)),
  );

  // ---------------------------------------------------------------------------
  // Basic transforms
  // ---------------------------------------------------------------------------

  /// Creates a translation matrix that shifts by ([tx], [ty], [tz], [tw]).
  ///
  /// Throws [ArgumentError] if any argument is not finite.
  factory Matrix5x5.translate(double tx, double ty, double tz, double tw) {
    _validateFinite(tx, 'tx');
    _validateFinite(ty, 'ty');
    _validateFinite(tz, 'tz');
    _validateFinite(tw, 'tw');
    final mat = Matrix5x5.identity();
    mat.m[4][0] = tx;
    mat.m[4][1] = ty;
    mat.m[4][2] = tz;
    mat.m[4][3] = tw;
    return mat;
  }

  /// Creates a scaling matrix with factors ([sx], [sy], [sz], [sw]).
  ///
  /// Throws [ArgumentError] if any argument is not finite.
  factory Matrix5x5.scale(double sx, double sy, double sz, double sw) {
    _validateFinite(sx, 'sx');
    _validateFinite(sy, 'sy');
    _validateFinite(sz, 'sz');
    _validateFinite(sw, 'sw');
    final mat = Matrix5x5.identity();
    mat.m[0][0] = sx;
    mat.m[1][1] = sy;
    mat.m[2][2] = sz;
    mat.m[3][3] = sw;
    return mat;
  }

  // ---------------------------------------------------------------------------
  // 4D rotations — six planes
  // ---------------------------------------------------------------------------

  /// Rotation in the XY plane by [theta] radians.
  ///
  /// Rotates the Z and W axes while X and Y remain fixed.
  ///
  /// Throws [ArgumentError] if [theta] is not finite.
  factory Matrix5x5.rotateXY(double theta) {
    _validateFinite(theta, 'theta');
    final mat = Matrix5x5.identity();
    final c = cos(theta);
    final s = sin(theta);
    mat.m[2][2] = c;
    mat.m[3][3] = c;
    mat.m[2][3] = s;
    mat.m[3][2] = -s;
    return mat;
  }

  /// Rotation in the XZ plane by [theta] radians.
  ///
  /// Rotates the Y and W axes while X and Z remain fixed.
  ///
  /// Throws [ArgumentError] if [theta] is not finite.
  factory Matrix5x5.rotateXZ(double theta) {
    _validateFinite(theta, 'theta');
    final mat = Matrix5x5.identity();
    final c = cos(theta);
    final s = sin(theta);
    mat.m[1][1] = c;
    mat.m[3][3] = c;
    mat.m[1][3] = s;
    mat.m[3][1] = -s;
    return mat;
  }

  /// Rotation in the YZ plane by [theta] radians.
  ///
  /// Rotates the X and W axes while Y and Z remain fixed.
  ///
  /// Throws [ArgumentError] if [theta] is not finite.
  factory Matrix5x5.rotateYZ(double theta) {
    _validateFinite(theta, 'theta');
    final mat = Matrix5x5.identity();
    final c = cos(theta);
    final s = sin(theta);
    mat.m[0][0] = c;
    mat.m[3][3] = c;
    mat.m[0][3] = s;
    mat.m[3][0] = -s;
    return mat;
  }

  /// Rotation in the XW plane by [theta] radians.
  ///
  /// Rotates the Y and Z axes while X and W remain fixed.
  ///
  /// Throws [ArgumentError] if [theta] is not finite.
  factory Matrix5x5.rotateXW(double theta) {
    _validateFinite(theta, 'theta');
    final mat = Matrix5x5.identity();
    final c = cos(theta);
    final s = sin(theta);
    mat.m[1][1] = c;
    mat.m[2][2] = c;
    mat.m[1][2] = s;
    mat.m[2][1] = -s;
    return mat;
  }

  /// Rotation in the YW plane by [theta] radians.
  ///
  /// Rotates the X and Z axes while Y and W remain fixed.
  ///
  /// Throws [ArgumentError] if [theta] is not finite.
  factory Matrix5x5.rotateYW(double theta) {
    _validateFinite(theta, 'theta');
    final mat = Matrix5x5.identity();
    final c = cos(theta);
    final s = sin(theta);
    mat.m[0][0] = c;
    mat.m[2][2] = c;
    mat.m[2][0] = s;
    mat.m[0][2] = -s;
    return mat;
  }

  /// Rotation in the ZW plane by [theta] radians.
  ///
  /// Rotates the X and Y axes while Z and W remain fixed.
  ///
  /// Throws [ArgumentError] if [theta] is not finite.
  factory Matrix5x5.rotateZW(double theta) {
    _validateFinite(theta, 'theta');
    final mat = Matrix5x5.identity();
    final c = cos(theta);
    final s = sin(theta);
    mat.m[0][0] = c;
    mat.m[1][1] = c;
    mat.m[0][1] = s;
    mat.m[1][0] = -s;
    return mat;
  }

  // ---------------------------------------------------------------------------
  // Perspective projection
  // ---------------------------------------------------------------------------

  /// Perspective projection along the W axis onto X-Y-Z space.
  ///
  /// The centre of projection is at `(0, 0, 0, distance)` and the focus is at
  /// the origin. When [distance] is 0, no perspective division is applied.
  ///
  /// Throws [ArgumentError] if [distance] is not finite.
  factory Matrix5x5.perspectiveW(double distance) {
    _validateFinite(distance, 'distance');
    final mat = Matrix5x5.identity();
    if (distance != 0) {
      mat.m[3][4] = -1.0 / distance;
    }
    return mat;
  }

  // ---------------------------------------------------------------------------
  // Matrix multiplication
  // ---------------------------------------------------------------------------

  /// Full 5x5 matrix multiplication.
  Matrix5x5 operator *(Matrix5x5 other) {
    final r = List.generate(5, (_) => List.filled(5, 0.0));
    for (var i = 0; i < 5; i++) {
      for (var j = 0; j < 5; j++) {
        var sum = 0.0;
        for (var k = 0; k < 5; k++) {
          sum += m[i][k] * other.m[k][j];
        }
        r[i][j] = sum;
      }
    }
    return Matrix5x5(r);
  }

  // ---------------------------------------------------------------------------
  // Applying transforms to points
  // ---------------------------------------------------------------------------

  /// Transforms the 4D point ([x], [y], [z], [w]) using an affine transform
  /// (no perspective division). Returns `(x', y', z', w')`.
  ///
  /// This matches the VB6 `m4Apply` behaviour.
  (double, double, double, double) apply(
    double x, double y, double z, double w,
  ) {
    final rx = x * m[0][0] + y * m[1][0] + z * m[2][0] + w * m[3][0] + m[4][0];
    final ry = x * m[0][1] + y * m[1][1] + z * m[2][1] + w * m[3][1] + m[4][1];
    final rz = x * m[0][2] + y * m[1][2] + z * m[2][2] + w * m[3][2] + m[4][2];
    final rw = x * m[0][3] + y * m[1][3] + z * m[2][3] + w * m[3][3] + m[4][3];
    return (rx, ry, rz, rw);
  }

  /// Transforms the 4D point ([x], [y], [z], [w]) using a full perspective
  /// transform. Divides X, Y, Z by the homogeneous coordinate and returns
  /// `(x/h, y/h, z/h)`.
  ///
  /// This matches the VB6 `m4ApplyFull` behaviour. If the homogeneous
  /// coordinate is zero, X/Y/Z are returned as-is.
  (double, double, double) applyFull(
    double x, double y, double z, double w,
  ) {
    final rx = x * m[0][0] + y * m[1][0] + z * m[2][0] + w * m[3][0] + m[4][0];
    final ry = x * m[0][1] + y * m[1][1] + z * m[2][1] + w * m[3][1] + m[4][1];
    final rz = x * m[0][2] + y * m[1][2] + z * m[2][2] + w * m[3][2] + m[4][2];
    final rh = x * m[0][4] + y * m[1][4] + z * m[2][4] + w * m[3][4] + m[4][4];
    if (rh != 0 && rh != 1) {
      return (rx / rh, ry / rh, rz / rh);
    }
    return (rx, ry, rz);
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  static void _validateFinite(double value, String name) {
    if (!value.isFinite) {
      throw ArgumentError('$name must be finite, got $value');
    }
  }

  @override
  String toString() {
    final buf = StringBuffer('Matrix5x5(\n');
    for (var r = 0; r < 5; r++) {
      buf.write('  [');
      for (var c = 0; c < 5; c++) {
        if (c > 0) buf.write(', ');
        buf.write(m[r][c].toStringAsFixed(4));
      }
      buf.writeln(']');
    }
    buf.write(')');
    return buf.toString();
  }
}

// ---------------------------------------------------------------------------
// 4D segment data class
// ---------------------------------------------------------------------------

/// An immutable 4D line segment defined by two endpoints.
///
/// Used to represent hypercube (tesseract) edges before projection.
class Segment4D {
  /// X coordinate of the start point.
  final double x1;

  /// Y coordinate of the start point.
  final double y1;

  /// Z coordinate of the start point.
  final double z1;

  /// W coordinate of the start point.
  final double w1;

  /// X coordinate of the end point.
  final double x2;

  /// Y coordinate of the end point.
  final double y2;

  /// Z coordinate of the end point.
  final double z2;

  /// W coordinate of the end point.
  final double w2;

  /// Creates a 4D line segment from ([x1],[y1],[z1],[w1]) to
  /// ([x2],[y2],[z2],[w2]).
  const Segment4D(
    this.x1, this.y1, this.z1, this.w1,
    this.x2, this.y2, this.z2, this.w2,
  );
}

// ---------------------------------------------------------------------------
// Projection helper
// ---------------------------------------------------------------------------

/// Projects a list of 4D segments to 2D using [matrix].
///
/// Each endpoint is transformed via [Matrix5x5.applyFull], which performs the
/// perspective divide and returns 3D coordinates; only X and Y are kept for
/// the 2D result.
List<Segment2D> projectSegments4D(
  List<Segment4D> segments,
  Matrix5x5 matrix,
) =>
    segments.map((s) {
      final (x1, y1, _) = matrix.applyFull(s.x1, s.y1, s.z1, s.w1);
      final (x2, y2, _) = matrix.applyFull(s.x2, s.y2, s.z2, s.w2);
      return Segment2D(x1, y1, x2, y2);
    }).toList();
