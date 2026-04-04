import 'dart:math';

import 'transform3d.dart';

/// Evaluates a Bezier surface defined by a 2D grid of 3D control points and
/// returns a wireframe mesh as [Segment3D] segments.
///
/// The surface uses the tensor-product Bernstein polynomial formulation:
/// each surface point is a weighted sum of control points using the product
/// of Bernstein basis functions in U and V.
///
/// [controlPoints] is a row-major 2D grid with dimensions [rowsU] x [colsV],
/// stored as a flat list of `(x, y, z)` triples:
///   `controlPoints[i * colsV + j]` is the control point at row `i`, column `j`.
///
/// [gapU] / [gapV] are the spacing between iso-parameter curves (both in
/// the [0, 1] parameter domain).
///
/// [du] / [dv] are the step sizes for evaluating points along those curves.
///
/// Returns a list of [Segment3D] line segments representing the wireframe mesh.
///
/// This replicates the algorithm from `vb_reference/Ch14/Bezier3d.cls`.
List<Segment3D> bezierSurfaceSegments({
  required List<(double, double, double)> controlPoints,
  required int rowsU,
  required int colsV,
  required double gapU,
  required double gapV,
  required double du,
  required double dv,
}) {
  _validateInputs(controlPoints, rowsU, colsV, gapU, gapV, du, dv);

  final segments = <Segment3D>[];
  final epsilon = gapU / _loopEpsilonDivisor;

  // Iso-U curves (constant u, varying v).
  var u = 0.0;
  while (u <= 1.0 + epsilon) {
    final uc = u.clamp(0.0, 1.0);
    var (x1, y1, z1) = _surfaceValue(controlPoints, rowsU, colsV, uc, 0);
    var v = dv;
    while (v <= 1.0 + dv / _loopEpsilonDivisor) {
      final vc = v.clamp(0.0, 1.0);
      final (x2, y2, z2) = _surfaceValue(controlPoints, rowsU, colsV, uc, vc);
      segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
      x1 = x2;
      y1 = y2;
      z1 = z2;
      v += dv;
    }
    u += gapU;
  }

  // Iso-V curves (constant v, varying u).
  var v0 = 0.0;
  while (v0 <= 1.0 + epsilon) {
    final vc = v0.clamp(0.0, 1.0);
    var (x1, y1, z1) = _surfaceValue(controlPoints, rowsU, colsV, 0, vc);
    var u2 = du;
    while (u2 <= 1.0 + du / _loopEpsilonDivisor) {
      final uc = u2.clamp(0.0, 1.0);
      final (x2, y2, z2) = _surfaceValue(controlPoints, rowsU, colsV, uc, vc);
      segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
      x1 = x2;
      y1 = y2;
      z1 = z2;
      u2 += du;
    }
    v0 += gapV;
  }

  return segments;
}

// ---------------------------------------------------------------------------
// Surface evaluation
// ---------------------------------------------------------------------------

/// Divisor to compute a small epsilon for preventing loop overshoot.
const double _loopEpsilonDivisor = 100;

/// Evaluates the Bezier surface at parameters (u, v) in [0, 1].
(double, double, double) _surfaceValue(
  List<(double, double, double)> controlPoints,
  int rowsU,
  int colsV,
  double u,
  double v,
) {
  final maxU = rowsU - 1;
  final maxV = colsV - 1;
  var x = 0.0, y = 0.0, z = 0.0;

  for (var i = 0; i <= maxU; i++) {
    final biu = _bernstein(i, maxU, u);
    if (biu == 0) continue;

    for (var j = 0; j <= maxV; j++) {
      final bjv = _bernstein(j, maxV, v);
      if (bjv == 0) continue;

      final w = biu * bjv;
      final (px, py, pz) = controlPoints[i * colsV + j];
      x += px * w;
      y += py * w;
      z += pz * w;
    }
  }

  return (x, y, z);
}

/// Computes the Bernstein basis polynomial B(i, n, t).
double _bernstein(int i, int n, double t) =>
    _binomial(n, i) * pow(t, i) * pow(1 - t, n - i);

/// Computes the binomial coefficient C(n, k) = n! / (k! * (n-k)!).
double _binomial(int n, int k) {
  if (k < 0 || k > n) return 0;
  if (k == 0 || k == n) return 1;
  // Use the smaller k for efficiency.
  if (k > n - k) return _binomial(n, n - k);
  var result = 1.0;
  for (var i = 0; i < k; i++) {
    result = result * (n - i) / (i + 1);
  }
  return result;
}

// ---------------------------------------------------------------------------
// Validation
// ---------------------------------------------------------------------------

void _validateInputs(
  List<(double, double, double)> controlPoints,
  int rowsU,
  int colsV,
  double gapU,
  double gapV,
  double du,
  double dv,
) {
  if (rowsU < 2) {
    throw ArgumentError('rowsU must be >= 2, got $rowsU');
  }
  if (colsV < 2) {
    throw ArgumentError('colsV must be >= 2, got $colsV');
  }
  if (controlPoints.length != rowsU * colsV) {
    throw ArgumentError(
      'controlPoints.length (${controlPoints.length}) must equal '
      'rowsU * colsV ($rowsU * $colsV = ${rowsU * colsV})',
    );
  }
  if (gapU <= 0 || !gapU.isFinite) {
    throw ArgumentError('gapU must be a positive finite value, got $gapU');
  }
  if (gapV <= 0 || !gapV.isFinite) {
    throw ArgumentError('gapV must be a positive finite value, got $gapV');
  }
  if (du <= 0 || !du.isFinite) {
    throw ArgumentError('du must be a positive finite value, got $du');
  }
  if (dv <= 0 || !dv.isFinite) {
    throw ArgumentError('dv must be a positive finite value, got $dv');
  }
  for (var i = 0; i < controlPoints.length; i++) {
    final (x, y, z) = controlPoints[i];
    if (!x.isFinite || !y.isFinite || !z.isFinite) {
      throw ArgumentError(
        'controlPoints[$i] must have finite coordinates, got ($x, $y, $z)',
      );
    }
  }
}
