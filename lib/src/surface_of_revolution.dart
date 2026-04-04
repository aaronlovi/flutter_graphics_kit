import 'dart:math';

import 'transform3d.dart';
import 'vec3.dart';

/// Rotates a 2D profile curve around the Y axis to generate a 3D wireframe
/// surface of revolution, returned as a list of [Segment3D] line segments.
///
/// [profile] is a list of `(x, y)` pairs defining the 2D cross-section curve.
/// The x coordinate is treated as the radial distance from the Y axis.
///
/// [divisions] is the number of angular steps around the full revolution
/// (default 20). Must be at least 1.
///
/// The resulting wireframe includes both the profile curves at each angular
/// step and the connecting circles of revolution.
List<Segment3D> surfaceOfRevolution({
  required List<(double x, double y)> profile,
  int divisions = 20,
}) {
  _validateProfile(profile);
  _validateDivisions(divisions);

  if (profile.length < 2) return [];

  final segments = <Segment3D>[];
  final dtheta = 2 * pi / divisions;

  // For each rotation step, draw the profile curve rotated by theta.
  for (var step = 0; step < divisions; step++) {
    final theta = step * dtheta;
    for (var i = 0; i < profile.length - 1; i++) {
      final p1 = _rotateAroundY(profile[i], theta);
      final p2 = _rotateAroundY(profile[i + 1], theta);
      segments.add(Segment3D(p1.x, p1.y, p1.z, p2.x, p2.y, p2.z));
    }
  }

  // For each profile point, draw the circle of revolution around Y.
  for (var i = 0; i < profile.length; i++) {
    for (var step = 0; step < divisions; step++) {
      final theta1 = step * dtheta;
      final theta2 = (step + 1) * dtheta;
      final p1 = _rotateAroundY(profile[i], theta1);
      final p2 = _rotateAroundY(profile[i], theta2);
      segments.add(Segment3D(p1.x, p1.y, p1.z, p2.x, p2.y, p2.z));
    }
  }

  return segments;
}

/// Rotates a 2D profile curve around the Y axis to generate a 3D surface
/// as a list of quad faces, suitable for filled/hidden-surface rendering.
///
/// Each face is returned as a tuple of `(vertices, normal)` where `vertices`
/// is a list of four [Vec3] corners in winding order and `normal` is the
/// face normal vector.
///
/// [profile] is a list of `(x, y)` pairs defining the 2D cross-section curve.
///
/// [divisions] is the number of angular steps around the full revolution
/// (default 20). Must be at least 1.
List<(List<Vec3> vertices, Vec3 normal)> surfaceOfRevolutionFaces({
  required List<(double x, double y)> profile,
  int divisions = 20,
}) {
  _validateProfile(profile);
  _validateDivisions(divisions);

  if (profile.length < 2) return [];

  final faces = <(List<Vec3> vertices, Vec3 normal)>[];
  final dtheta = 2 * pi / divisions;

  for (var step = 0; step < divisions; step++) {
    final theta1 = step * dtheta;
    final theta2 = (step + 1) * dtheta;
    for (var i = 0; i < profile.length - 1; i++) {
      final a = _rotateAroundY(profile[i], theta1);
      final b = _rotateAroundY(profile[i + 1], theta1);
      final c = _rotateAroundY(profile[i + 1], theta2);
      final d = _rotateAroundY(profile[i], theta2);

      // Compute face normal via cross product of two edges.
      final edge1 = b - a;
      final edge2 = d - a;
      final n = edge1.cross(edge2);
      final len = n.length;
      final normal = len == 0 ? Vec3.zero : n * (1.0 / len);

      faces.add((
        [a, b, c, d],
        normal,
      ));
    }
  }

  return faces;
}

// ---------------------------------------------------------------------------
// Validation
// ---------------------------------------------------------------------------

void _validateProfile(List<(double, double)> profile) {
  for (var i = 0; i < profile.length; i++) {
    final (x, y) = profile[i];
    if (x.isNaN || x.isInfinite || y.isNaN || y.isInfinite) {
      throw ArgumentError(
        'Profile point $i has non-finite coordinates: ($x, $y)',
      );
    }
  }
}

void _validateDivisions(int divisions) {
  if (divisions < 1) {
    throw ArgumentError('divisions must be at least 1, got $divisions');
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Rotates a 2D profile point around the Y axis by [theta] radians.
Vec3 _rotateAroundY((double x, double y) pt, double theta) {
  final (x, y) = pt;
  return Vec3(x * cos(theta), y, x * sin(theta));
}
