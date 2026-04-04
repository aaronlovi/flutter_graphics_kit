import 'transform3d.dart';

/// Sweeps a 2D curve through a sequence of 3D transformations, connecting
/// successive transformed copies with lateral segments to form a wireframe
/// surface.
///
/// This implements the algorithm from VB6's `Transformed3d.Transform`:
/// 1. Draw the original curve at the origin.
/// 2. For each transformation, apply it to the original curve points
///    (each transform is independent, not cumulative).
/// 3. Draw the transformed curve and connect it to the previous copy.
///
/// [curve] is the 2D profile curve as `(x, y)` pairs. The curve is placed
/// in the XZ plane (y=0) internally: x maps to X, y maps to Z.
///
/// [transforms] is the sequence of [Matrix4x4] transformations to sweep
/// through. Each transform is applied independently to the original curve
/// points (not cumulatively).
///
/// Returns a list of [Segment3D] forming the complete wireframe.
List<Segment3D> sweepCurve({
  required List<(double x, double y)> curve,
  required List<Matrix4x4> transforms,
}) {
  _validateCurve(curve);

  if (curve.length < 2) return [];

  final segments = <Segment3D>[];

  // Convert 2D curve to 3D points in the XZ plane.
  final curvePoints = curve.map((p) => (p.$1, 0.0, p.$2)).toList();

  // Draw the original curve.
  for (var j = 0; j < curvePoints.length - 1; j++) {
    final (x1, y1, z1) = curvePoints[j];
    final (x2, y2, z2) = curvePoints[j + 1];
    segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
  }

  // Working copy of the previous set of transformed points.
  var prevPoints = List<(double, double, double)>.from(curvePoints);

  for (final mat in transforms) {
    final newPoints = <(double, double, double)>[];
    for (final (ox, oy, oz) in curvePoints) {
      newPoints.add(mat.apply3d(ox, oy, oz));
    }

    // Lateral connectors from previous to new.
    for (var j = 0; j < curvePoints.length; j++) {
      final (px, py, pz) = prevPoints[j];
      final (nx, ny, nz) = newPoints[j];
      segments.add(Segment3D(px, py, pz, nx, ny, nz));
    }

    // Draw the new curve.
    for (var j = 0; j < newPoints.length - 1; j++) {
      final (x1, y1, z1) = newPoints[j];
      final (x2, y2, z2) = newPoints[j + 1];
      segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
    }

    prevPoints = newPoints;
  }

  return segments;
}

// ---------------------------------------------------------------------------
// Validation
// ---------------------------------------------------------------------------

void _validateCurve(List<(double, double)> curve) {
  for (var i = 0; i < curve.length; i++) {
    final (x, y) = curve[i];
    if (x.isNaN || x.isInfinite || y.isNaN || y.isInfinite) {
      throw ArgumentError(
        'Curve point $i has non-finite coordinates: ($x, $y)',
      );
    }
  }
}
