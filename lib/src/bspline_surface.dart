import 'transform3d.dart';

/// Divisor used to compute a small epsilon fraction from the loop step size.
/// Prevents floating-point accumulation from skipping the final iteration.
const double _loopEpsilonDivisor = 10;

/// Evaluates a clamped B-spline surface defined by a 2D grid of 3D control
/// points and returns a wireframe mesh as [Segment3D] segments.
///
/// The surface is evaluated using the tensor-product formulation: each surface
/// point is a weighted sum of control points using the product of clamped
/// B-spline basis functions in U and V.
///
/// [controlPoints] is a row-major 2D grid with dimensions [rowsU] x [colsV],
/// stored as a flat list of `(x, y, z)` triples:
///   `controlPoints[i * colsV + j]` is the control point at row `i`, column `j`.
///
/// [orderU] and [orderV] are the B-spline orders (degree + 1) in each direction.
///
/// [gapU] / [gapV] are the spacing between iso-parameter curves, and [du] / [dv]
/// are the step sizes for evaluating points along those curves.
///
/// Returns a list of [Segment3D] line segments representing the wireframe mesh.
///
/// This replicates the algorithm from `vb_reference/Ch14/Bspline.cls`.
List<Segment3D> bsplineSurfaceSegments({
  required List<(double, double, double)> controlPoints,
  required int rowsU,
  required int colsV,
  required int orderU,
  required int orderV,
  required double gapU,
  required double gapV,
  required double du,
  required double dv,
}) {
  _validateSurfaceInputs(
    controlPoints, rowsU, colsV, orderU, orderV, gapU, gapV, du, dv,
  );

  final maxU = rowsU - 1;
  final maxV = colsV - 1;
  final degreeU = orderU;
  final degreeV = orderV;

  final segments = <Segment3D>[];

  final stopU = maxU - degreeU + 2;
  final stopV = maxV - degreeV + 2;

  // Iso-U curves (varying v at fixed u).
  // The epsilon fractions prevent floating-point accumulation from skipping
  // the final loop iteration (matches the VB6 `Stop + Gap/10` pattern).
  final uEpsilon = gapU / _loopEpsilonDivisor;
  final vStepEpsilon = dv / _loopEpsilonDivisor;
  var u = 0.0;
  while (u <= stopU + uEpsilon) {
    final uClamped = u.clamp(0.0, stopU.toDouble());
    var (x1, y1, z1) = _surfaceValue(
      controlPoints, maxU, maxV, degreeU, degreeV, uClamped, 0,
    );
    var v = dv;
    while (v <= stopV + vStepEpsilon) {
      final vClamped = v.clamp(0.0, stopV.toDouble());
      final (x, y, z) = _surfaceValue(
        controlPoints, maxU, maxV, degreeU, degreeV, uClamped, vClamped,
      );
      segments.add(Segment3D(x1, y1, z1, x, y, z));
      x1 = x;
      y1 = y;
      z1 = z;
      v += dv;
    }
    u += gapU;
  }

  // Iso-V curves (varying u at fixed v).
  final vEpsilon = gapV / _loopEpsilonDivisor;
  final uStepEpsilon = du / _loopEpsilonDivisor;
  var vv = 0.0;
  while (vv <= stopV + vEpsilon) {
    final vClamped = vv.clamp(0.0, stopV.toDouble());
    var (x1, y1, z1) = _surfaceValue(
      controlPoints, maxU, maxV, degreeU, degreeV, 0, vClamped,
    );
    var uu = du;
    while (uu <= stopU + uStepEpsilon) {
      final uClamped = uu.clamp(0.0, stopU.toDouble());
      final (x, y, z) = _surfaceValue(
        controlPoints, maxU, maxV, degreeU, degreeV, uClamped, vClamped,
      );
      segments.add(Segment3D(x1, y1, z1, x, y, z));
      x1 = x;
      y1 = y;
      z1 = z;
      uu += du;
    }
    vv += gapV;
  }

  return segments;
}

/// Returns the control points of a B-spline surface grid as [Segment3D]
/// segments connecting adjacent control points.
///
/// Generates segments along rows (constant i, varying j) and columns
/// (constant j, varying i) of the control grid.
List<Segment3D> bsplineSurfaceControlGrid({
  required List<(double, double, double)> controlPoints,
  required int rowsU,
  required int colsV,
}) {
  if (controlPoints.length != rowsU * colsV) {
    throw ArgumentError(
      'controlPoints.length (${controlPoints.length}) must equal '
      'rowsU * colsV ($rowsU * $colsV = ${rowsU * colsV})',
    );
  }

  final segments = <Segment3D>[];

  // Row lines (constant i).
  for (var i = 0; i < rowsU; i++) {
    for (var j = 0; j < colsV - 1; j++) {
      final (x1, y1, z1) = controlPoints[i * colsV + j];
      final (x2, y2, z2) = controlPoints[i * colsV + j + 1];
      segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
    }
  }

  // Column lines (constant j).
  for (var j = 0; j < colsV; j++) {
    for (var i = 0; i < rowsU - 1; i++) {
      final (x1, y1, z1) = controlPoints[i * colsV + j];
      final (x2, y2, z2) = controlPoints[(i + 1) * colsV + j];
      segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
    }
  }

  return segments;
}

// ---------------------------------------------------------------------------
// Surface evaluation
// ---------------------------------------------------------------------------

(double, double, double) _surfaceValue(
  List<(double, double, double)> controlPoints,
  int maxU,
  int maxV,
  int degreeU,
  int degreeV,
  double u,
  double v,
) {
  var x = 0.0;
  var y = 0.0;
  var z = 0.0;

  for (var i = 0; i <= maxU; i++) {
    final ni = _nValue(i, maxU, degreeU, degreeU, u);
    if (ni == 0) continue;
    for (var j = 0; j <= maxV; j++) {
      final nj = _nValue(j, maxV, degreeV, degreeV, v);
      if (nj == 0) continue;
      final w = ni * nj;
      final (px, py, pz) = controlPoints[i * (maxV + 1) + j];
      x += px * w;
      y += py * w;
      z += pz * w;
    }
  }

  return (x, y, z);
}

// ---------------------------------------------------------------------------
// Clamped B-spline basis function (Cox-de Boor recursion)
// ---------------------------------------------------------------------------

/// Tolerance for the endpoint check in the basis function.
const double _endpointTolerance = 0.001;

double _nValue(int i, int max, int degree, int maxDegree, double u) {
  if (degree == 1) {
    final ki = _knot(i, max, maxDegree);
    final ki1 = _knot(i + 1, max, maxDegree);
    if (ki <= u && u < ki1) return 1.0;
    // Handle u == maxT endpoint.
    if (i == max && ki <= u && u <= ki1 + _endpointTolerance) return 1.0;
    return 0.0;
  }

  final ki = _knot(i, max, maxDegree);
  final kiDm1 = _knot(i + degree - 1, max, maxDegree);
  final kiD = _knot(i + degree, max, maxDegree);
  final ki1 = _knot(i + 1, max, maxDegree);

  var value = 0.0;

  final denom1 = kiDm1 - ki;
  if (denom1 != 0) {
    value += (u - ki) * _nValue(i, max, degree - 1, maxDegree, u) / denom1;
  }

  final denom2 = kiD - ki1;
  if (denom2 != 0) {
    value += (kiD - u) * _nValue(i + 1, max, degree - 1, maxDegree, u) / denom2;
  }

  return value;
}

int _knot(int i, int max, int degree) {
  if (i < degree) return 0;
  if (i <= max) return i - degree + 1;
  return max - degree + 2;
}

// ---------------------------------------------------------------------------
// Validation
// ---------------------------------------------------------------------------

void _validateSurfaceInputs(
  List<(double, double, double)> controlPoints,
  int rowsU,
  int colsV,
  int orderU,
  int orderV,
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
  if (orderU < 2) {
    throw ArgumentError('orderU must be >= 2, got $orderU');
  }
  if (orderV < 2) {
    throw ArgumentError('orderV must be >= 2, got $orderV');
  }
  if (orderU > rowsU) {
    throw ArgumentError('orderU ($orderU) must be <= rowsU ($rowsU)');
  }
  if (orderV > colsV) {
    throw ArgumentError('orderV ($orderV) must be <= colsV ($colsV)');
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
