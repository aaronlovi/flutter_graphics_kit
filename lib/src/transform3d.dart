import 'dart:math';

/// A 4x4 transformation matrix for 3D graphics operations.
///
/// Ported from the VB6 `M3Ops.bas` module in "Visual Basic Graphics
/// Programming" by Rod Stephens. Supports affine transforms (translate, scale,
/// rotate), orthographic and perspective projections, reflection across an
/// arbitrary plane, and rotation around an arbitrary line.
///
/// Matrices are stored as a 4x4 list-of-lists in **row-major** order with
/// 0-based indexing. Row 3 holds the translation; column 3 holds the
/// perspective divisor.
///
/// Use [apply] to project a 3D point to 2D (dividing by w), or [apply3d] to
/// get the full 3D transformed result (also dividing by w).
class Matrix4x4 {
  /// The 4x4 matrix values in row-major order.
  final List<List<double>> m;

  /// Creates a matrix from a 4x4 list of doubles.
  Matrix4x4(this.m);

  // ---------------------------------------------------------------------------
  // Identity
  // ---------------------------------------------------------------------------

  /// Creates a 4x4 identity matrix.
  factory Matrix4x4.identity() => Matrix4x4(
    List.generate(4, (i) => List.generate(4, (j) => i == j ? 1.0 : 0.0)),
  );

  // ---------------------------------------------------------------------------
  // Basic transforms
  // ---------------------------------------------------------------------------

  /// Creates a translation matrix that shifts by ([tx], [ty], [tz]).
  ///
  /// Throws [ArgumentError] if any argument is not finite.
  factory Matrix4x4.translate(double tx, double ty, double tz) {
    _validateFinite(tx, 'tx');
    _validateFinite(ty, 'ty');
    _validateFinite(tz, 'tz');
    final mat = Matrix4x4.identity();
    mat.m[3][0] = tx;
    mat.m[3][1] = ty;
    mat.m[3][2] = tz;
    return mat;
  }

  /// Creates a scaling matrix with factors ([sx], [sy], [sz]).
  ///
  /// Throws [ArgumentError] if any argument is not finite.
  factory Matrix4x4.scale(double sx, double sy, double sz) {
    _validateFinite(sx, 'sx');
    _validateFinite(sy, 'sy');
    _validateFinite(sz, 'sz');
    final mat = Matrix4x4.identity();
    mat.m[0][0] = sx;
    mat.m[1][1] = sy;
    mat.m[2][2] = sz;
    return mat;
  }

  /// Creates a rotation matrix around the X axis by [theta] radians.
  ///
  /// Throws [ArgumentError] if [theta] is not finite.
  factory Matrix4x4.rotateX(double theta) {
    _validateFinite(theta, 'theta');
    final mat = Matrix4x4.identity();
    final c = cos(theta);
    final s = sin(theta);
    mat.m[1][1] = c;
    mat.m[1][2] = s;
    mat.m[2][1] = -s;
    mat.m[2][2] = c;
    return mat;
  }

  /// Creates a rotation matrix around the Y axis by [theta] radians.
  ///
  /// Throws [ArgumentError] if [theta] is not finite.
  factory Matrix4x4.rotateY(double theta) {
    _validateFinite(theta, 'theta');
    final mat = Matrix4x4.identity();
    final c = cos(theta);
    final s = sin(theta);
    mat.m[0][0] = c;
    mat.m[0][2] = -s;
    mat.m[2][0] = s;
    mat.m[2][2] = c;
    return mat;
  }

  /// Creates a rotation matrix around the Z axis by [theta] radians.
  ///
  /// Throws [ArgumentError] if [theta] is not finite.
  factory Matrix4x4.rotateZ(double theta) {
    _validateFinite(theta, 'theta');
    final mat = Matrix4x4.identity();
    final c = cos(theta);
    final s = sin(theta);
    mat.m[0][0] = c;
    mat.m[0][1] = s;
    mat.m[1][0] = -s;
    mat.m[1][1] = c;
    return mat;
  }

  // ---------------------------------------------------------------------------
  // Orthographic projections
  // ---------------------------------------------------------------------------

  /// Orthographic projection along the Y axis (top-down view).
  ///
  /// Projects 3D points onto the X-Z plane, with Z mapped to the negative
  /// Y direction so that looking down shows the expected orientation.
  factory Matrix4x4.orthoTop() {
    final mat = Matrix4x4.identity();
    mat.m[1][1] = 0;
    mat.m[2][1] = -1;
    mat.m[2][2] = 0;
    return mat;
  }

  /// Orthographic projection along the X axis (side view).
  ///
  /// Projects 3D points onto the Y-Z plane, with Z mapped to the negative
  /// X direction.
  factory Matrix4x4.orthoSide() {
    final mat = Matrix4x4.identity();
    mat.m[0][0] = 0;
    mat.m[2][0] = -1;
    mat.m[2][2] = 0;
    return mat;
  }

  /// Orthographic projection along the Z axis (front view).
  ///
  /// Projects 3D points onto the X-Y plane by dropping the Z coordinate.
  factory Matrix4x4.orthoFront() {
    final mat = Matrix4x4.identity();
    mat.m[2][2] = 0;
    return mat;
  }

  // ---------------------------------------------------------------------------
  // Perspective and oblique projections
  // ---------------------------------------------------------------------------

  /// Perspective projection along the Z axis onto the XY plane.
  ///
  /// The centre of projection is at `(0, 0, distance)` and the focus is at
  /// the origin. When [distance] is 0, no perspective division is applied
  /// (equivalent to a parallel projection).
  ///
  /// Throws [ArgumentError] if [distance] is not finite.
  factory Matrix4x4.perspectiveZ(double distance) {
    _validateFinite(distance, 'distance');
    final mat = Matrix4x4.identity();
    if (distance != 0) {
      mat.m[2][3] = -1.0 / distance;
    }
    return mat;
  }

  /// Oblique projection onto the XY plane.
  ///
  /// [scale] controls the foreshortening of the Z axis and [angle] (in
  /// radians) controls the direction of the oblique offset.
  ///
  /// Throws [ArgumentError] if any argument is not finite.
  factory Matrix4x4.obliqueXY(double scale, double angle) {
    _validateFinite(scale, 'scale');
    _validateFinite(angle, 'angle');
    final mat = Matrix4x4.identity();
    mat.m[2][0] = -scale * cos(angle);
    mat.m[2][1] = -scale * sin(angle);
    mat.m[2][2] = 0;
    return mat;
  }

  // ---------------------------------------------------------------------------
  // Full projection pipelines
  // ---------------------------------------------------------------------------

  /// Creates a full projection matrix from spherical camera coordinates.
  ///
  /// The camera is at distance [r] from the focus, with elevation angle [phi]
  /// and azimuth [theta] (both in radians). The focus point defaults to the
  /// origin and the up vector defaults to `(0, 1, 0)`.
  ///
  /// When [perspective] is true (default), a perspective projection is applied;
  /// when false, a parallel (orthographic) projection is used.
  ///
  /// Matches the VB6 `m3PProject` subroutine.
  ///
  /// Throws [ArgumentError] if any numeric argument is not finite.
  factory Matrix4x4.project({
    required double r,
    required double phi,
    required double theta,
    double focusX = 0,
    double focusY = 0,
    double focusZ = 0,
    double upX = 0,
    double upY = 1,
    double upZ = 0,
    bool perspective = true,
  }) {
    for (final (name, value) in [
      ('r', r), ('phi', phi), ('theta', theta),
      ('focusX', focusX), ('focusY', focusY), ('focusZ', focusZ),
      ('upX', upX), ('upY', upY), ('upZ', upZ),
    ]) {
      _validateFinite(value, name);
    }

    // Convert spherical to Cartesian.
    final cy = r * sin(phi);
    final r2 = r * cos(phi);
    final cx = r2 * cos(theta);
    final cz = r2 * sin(theta);

    return Matrix4x4.projectCartesian(
      cx: cx, cy: cy, cz: cz,
      fx: focusX, fy: focusY, fz: focusZ,
      ux: upX, uy: upY, uz: upZ,
      perspective: perspective,
    );
  }

  /// Creates a full projection matrix from Cartesian camera coordinates.
  ///
  /// Places the camera at ([cx], [cy], [cz]) looking at the focus point
  /// ([fx], [fy], [fz]) with the up direction ([ux], [uy], [uz]).
  ///
  /// When [perspective] is true (default), a perspective projection is applied;
  /// when false, a parallel (orthographic) projection is used.
  ///
  /// Matches the VB6 `m3Project` subroutine.
  ///
  /// Throws [ArgumentError] if any numeric argument is not finite.
  factory Matrix4x4.projectCartesian({
    required double cx,
    required double cy,
    required double cz,
    double fx = 0,
    double fy = 0,
    double fz = 0,
    double ux = 0,
    double uy = 1,
    double uz = 0,
    bool perspective = true,
  }) {
    for (final (name, value) in [
      ('cx', cx), ('cy', cy), ('cz', cz),
      ('fx', fx), ('fy', fy), ('fz', fz),
      ('ux', ux), ('uy', uy), ('uz', uz),
    ]) {
      _validateFinite(value, name);
    }

    final a = cx - fx;
    final b = cy - fy;
    final c = cz - fz;
    final d1 = sqrt(a * a + c * c);
    final d2 = sqrt(a * a + b * b + c * c);

    // M1: translate focus to origin.
    final m1 = Matrix4x4.translate(-fx, -fy, -fz);

    // M2: rotate around Y axis to place centre of projection in Y-Z plane.
    final m2 = Matrix4x4.identity();
    if (d1 != 0) {
      final sin1 = -a / d1;
      final cos1 = c / d1;
      m2.m[0][0] = cos1;
      m2.m[0][2] = -sin1;
      m2.m[2][0] = sin1;
      m2.m[2][2] = cos1;
    }

    // M3: rotate around X axis to place centre of projection on Z axis.
    final m3 = Matrix4x4.identity();
    if (d2 != 0) {
      final sin2 = b / d2;
      final cos2 = d1 / d2;
      m3.m[1][1] = cos2;
      m3.m[1][2] = sin2;
      m3.m[2][1] = -sin2;
      m3.m[2][2] = cos2;
    }

    // Apply M2 and M3 to the UP vector to find its new orientation.
    final up1 = m2._applyAffine(ux, uy, uz);
    final up2 = m3._applyAffine(up1.$1, up1.$2, up1.$3);

    // M4: rotate around Z axis to put UP vector in Y-Z plane.
    final d3 = sqrt(up2.$1 * up2.$1 + up2.$2 * up2.$2);
    final m4 = Matrix4x4.identity();
    if (d3 != 0) {
      final sin3 = up2.$1 / d3;
      final cos3 = up2.$2 / d3;
      m4.m[0][0] = cos3;
      m4.m[0][1] = sin3;
      m4.m[1][0] = -sin3;
      m4.m[1][1] = cos3;
    }

    // M5: perspective or parallel projection.
    final m5 = (perspective && d2 != 0)
        ? Matrix4x4.perspectiveZ(d2)
        : Matrix4x4.identity();

    // Combine: M = M1 * M2 * M3 * M4 * M5.
    final m12 = m1 * m2;
    final m34 = m3 * m4;
    final m1234 = m12 * m34;
    return m1234 * m5;
  }

  // ---------------------------------------------------------------------------
  // Reflection and rotation around arbitrary geometry
  // ---------------------------------------------------------------------------

  /// Creates a matrix that reflects across the plane passing through
  /// ([px], [py], [pz]) with normal vector ([nx], [ny], [nz]).
  ///
  /// Throws [ArgumentError] if any argument is not finite or if the normal
  /// vector has zero length.
  factory Matrix4x4.reflectAcrossPlane(
    double px, double py, double pz,
    double nx, double ny, double nz,
  ) {
    for (final (name, value) in [
      ('px', px), ('py', py), ('pz', pz),
      ('nx', nx), ('ny', ny), ('nz', nz),
    ]) {
      _validateFinite(value, name);
    }

    final length = sqrt(nx * nx + ny * ny + nz * nz);
    if (length == 0) {
      throw ArgumentError('Normal vector must have non-zero length');
    }

    final dXY = sqrt(nx * nx + ny * ny);

    // Translate the plane point to the origin, then back.
    final t = Matrix4x4.translate(-px, -py, -pz);
    final ti = Matrix4x4.translate(px, py, pz);

    // Rotate around Z to put normal in Y-Z plane.
    final r1 = Matrix4x4.identity();
    final r1i = Matrix4x4.identity();
    if (dXY != 0) {
      r1.m[0][0] = ny / dXY;
      r1.m[0][1] = nx / dXY;
      r1.m[1][0] = -nx / dXY;
      r1.m[1][1] = ny / dXY;

      r1i.m[0][0] = r1.m[0][0];
      r1i.m[0][1] = -r1.m[0][1];
      r1i.m[1][0] = -r1.m[1][0];
      r1i.m[1][1] = r1.m[1][1];
    }

    // Rotate around X to put normal along Y axis.
    final r2 = Matrix4x4.identity();
    r2.m[1][1] = dXY / length;
    r2.m[1][2] = -nz / length;
    r2.m[2][1] = nz / length;
    r2.m[2][2] = dXY / length;

    final r2i = Matrix4x4.identity();
    r2i.m[1][1] = r2.m[1][1];
    r2i.m[1][2] = -r2.m[1][2];
    r2i.m[2][1] = -r2.m[2][1];
    r2i.m[2][2] = r2.m[2][2];

    // Reflect across X-Z plane (negate Y).
    final s = Matrix4x4.scale(1, -1, 1);

    // Combine: T * R1 * R2 * S * R2i * R1i * Ti
    final m12 = t * r1;
    final m34 = r2 * s;
    final m1234 = m12 * m34;
    final m56 = r2i * r1i;
    final m567 = m56 * ti;
    return m1234 * m567;
  }

  /// Creates a matrix that rotates by [theta] radians around the line passing
  /// through ([px], [py], [pz]) in direction ([dx], [dy], [dz]).
  ///
  /// Theta is measured counterclockwise when looking down the line opposite
  /// the direction vector.
  ///
  /// Throws [ArgumentError] if any argument is not finite or if the direction
  /// vector has zero length.
  factory Matrix4x4.rotateAroundLine(
    double px, double py, double pz,
    double dx, double dy, double dz,
    double theta,
  ) {
    for (final (name, value) in [
      ('px', px), ('py', py), ('pz', pz),
      ('dx', dx), ('dy', dy), ('dz', dz),
      ('theta', theta),
    ]) {
      _validateFinite(value, name);
    }

    final length = sqrt(dx * dx + dy * dy + dz * dz);
    if (length == 0) {
      throw ArgumentError('Direction vector must have non-zero length');
    }

    final dXY = sqrt(dx * dx + dy * dy);

    // Translate the line point to the origin, then back.
    final t = Matrix4x4.translate(-px, -py, -pz);
    final ti = Matrix4x4.translate(px, py, pz);

    // Rotate around Z to put direction in Y-Z plane.
    final r1 = Matrix4x4.identity();
    final r1i = Matrix4x4.identity();
    if (dXY != 0) {
      r1.m[0][0] = dy / dXY;
      r1.m[0][1] = dx / dXY;
      r1.m[1][0] = -dx / dXY;
      r1.m[1][1] = dy / dXY;

      r1i.m[0][0] = r1.m[0][0];
      r1i.m[0][1] = -r1.m[0][1];
      r1i.m[1][0] = -r1.m[1][0];
      r1i.m[1][1] = r1.m[1][1];
    }

    // Rotate around X to put direction along Y axis.
    final r2 = Matrix4x4.identity();
    r2.m[1][1] = dXY / length;
    r2.m[1][2] = -dz / length;
    r2.m[2][1] = dz / length;
    r2.m[2][2] = dXY / length;

    final r2i = Matrix4x4.identity();
    r2i.m[1][1] = r2.m[1][1];
    r2i.m[1][2] = -r2.m[1][2];
    r2i.m[2][1] = -r2.m[2][1];
    r2i.m[2][2] = r2.m[2][2];

    // Rotate around the Y axis by theta.
    final rot = Matrix4x4.rotateY(theta);

    // Combine: T * R1 * R2 * Rot * R2i * R1i * Ti
    final m12 = t * r1;
    final m34 = r2 * rot;
    final m1234 = m12 * m34;
    final m56 = r2i * r1i;
    final m567 = m56 * ti;
    return m1234 * m567;
  }

  // ---------------------------------------------------------------------------
  // Matrix multiplication
  // ---------------------------------------------------------------------------

  /// Multiplies this matrix by [other] using full 4x4 multiplication and
  /// returns the result.
  Matrix4x4 operator *(Matrix4x4 other) {
    final r = List.generate(4, (_) => List.filled(4, 0.0));
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 4; j++) {
        var sum = 0.0;
        for (var k = 0; k < 4; k++) {
          sum += m[i][k] * other.m[k][j];
        }
        r[i][j] = sum;
      }
    }
    return Matrix4x4(r);
  }

  // ---------------------------------------------------------------------------
  // Applying transforms to points
  // ---------------------------------------------------------------------------

  /// Transforms the 3D point ([x], [y], [z]) and returns the projected 2D
  /// coordinates `(x/w, y/w)`.
  ///
  /// This matches the VB6 `m3ApplyFull` behaviour: the result is normalised
  /// by dividing X and Y by the homogeneous coordinate W.
  (double, double) apply(double x, double y, double z) {
    final rx = x * m[0][0] + y * m[1][0] + z * m[2][0] + m[3][0];
    final ry = x * m[0][1] + y * m[1][1] + z * m[2][1] + m[3][1];
    final rw = x * m[0][3] + y * m[1][3] + z * m[2][3] + m[3][3];
    if (rw != 0 && rw != 1) {
      return (rx / rw, ry / rw);
    }
    return (rx, ry);
  }

  /// Transforms the 3D point ([x], [y], [z]) and returns `(x/w, y/w, rawZ)`
  /// where `rawZ` is the **un-divided** Z coordinate.
  ///
  /// This is needed for Z-clipping: the raw (pre-division) Z value indicates
  /// whether a point is behind the centre of projection, which cannot be
  /// determined from the perspective-divided Z.
  ///
  /// Returns `(0, 0, double.infinity)` when `w == 0`.
  (double, double, double) applyWithZ(double x, double y, double z) {
    final rx = x * m[0][0] + y * m[1][0] + z * m[2][0] + m[3][0];
    final ry = x * m[0][1] + y * m[1][1] + z * m[2][1] + m[3][1];
    final rz = x * m[0][2] + y * m[1][2] + z * m[2][2] + m[3][2];
    final rw = x * m[0][3] + y * m[1][3] + z * m[2][3] + m[3][3];
    if (rw == 0) return (0, 0, double.infinity);
    return (rx / rw, ry / rw, rz);
  }

  /// Transforms the 3D point ([x], [y], [z]) and returns the full 3D result
  /// `(x/w, y/w, z/w)`.
  ///
  /// Unlike [apply], this preserves the Z coordinate. Both X, Y, and Z are
  /// divided by the homogeneous W coordinate.
  (double, double, double) apply3d(double x, double y, double z) {
    final rx = x * m[0][0] + y * m[1][0] + z * m[2][0] + m[3][0];
    final ry = x * m[0][1] + y * m[1][1] + z * m[2][1] + m[3][1];
    final rz = x * m[0][2] + y * m[1][2] + z * m[2][2] + m[3][2];
    final rw = x * m[0][3] + y * m[1][3] + z * m[2][3] + m[3][3];
    if (rw != 0 && rw != 1) {
      return (rx / rw, ry / rw, rz / rw);
    }
    return (rx, ry, rz);
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  /// Applies this matrix to a 3D point as an affine transform (no perspective
  /// division). Used internally for rotating the UP vector during projection
  /// setup.
  (double, double, double) _applyAffine(double x, double y, double z) {
    final rx = x * m[0][0] + y * m[1][0] + z * m[2][0] + m[3][0];
    final ry = x * m[0][1] + y * m[1][1] + z * m[2][1] + m[3][1];
    final rz = x * m[0][2] + y * m[1][2] + z * m[2][2] + m[3][2];
    return (rx, ry, rz);
  }

  static void _validateFinite(double value, String name) {
    if (!value.isFinite) {
      throw ArgumentError('$name must be finite, got $value');
    }
  }

  @override
  String toString() {
    final buf = StringBuffer('Matrix4x4(\n');
    for (var r = 0; r < 4; r++) {
      buf.write('  [');
      for (var c = 0; c < 4; c++) {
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
// 3D / 2D line-segment data classes
// ---------------------------------------------------------------------------

/// An immutable 3D line segment defined by two endpoints.
///
/// Used to represent wireframe edges before projection. The six fields
/// [x1], [y1], [z1], [x2], [y2], [z2] define the start and end points.
class Segment3D {
  /// X coordinate of the start point.
  final double x1;

  /// Y coordinate of the start point.
  final double y1;

  /// Z coordinate of the start point.
  final double z1;

  /// X coordinate of the end point.
  final double x2;

  /// Y coordinate of the end point.
  final double y2;

  /// Z coordinate of the end point.
  final double z2;

  /// Creates a 3D line segment from ([x1], [y1], [z1]) to ([x2], [y2], [z2]).
  const Segment3D(this.x1, this.y1, this.z1, this.x2, this.y2, this.z2);
}

/// An immutable 2D line segment defined by two endpoints.
///
/// Typically produced by projecting a [Segment3D] through a [Matrix4x4].
class Segment2D {
  /// X coordinate of the start point.
  final double x1;

  /// Y coordinate of the start point.
  final double y1;

  /// X coordinate of the end point.
  final double x2;

  /// Y coordinate of the end point.
  final double y2;

  /// Creates a 2D line segment from ([x1], [y1]) to ([x2], [y2]).
  const Segment2D(this.x1, this.y1, this.x2, this.y2);
}

// ---------------------------------------------------------------------------
// Projection helper
// ---------------------------------------------------------------------------

/// Projects a list of 3D segments to 2D using [matrix].
///
/// Each endpoint is transformed via [Matrix4x4.apply], which performs the
/// perspective divide and returns the projected (x, y) coordinates.
List<Segment2D> projectSegments(
  List<Segment3D> segments,
  Matrix4x4 matrix,
) =>
    segments.map((s) {
      final (x1, y1) = matrix.apply(s.x1, s.y1, s.z1);
      final (x2, y2) = matrix.apply(s.x2, s.y2, s.z2);
      return Segment2D(x1, y1, x2, y2);
    }).toList();
