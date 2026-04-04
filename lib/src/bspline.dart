import 'dart:ui';

/// Evaluates a point on a periodic uniform B-spline curve at parameter [t].
///
/// [controlPoints] — the control polygon vertices (at least 2).
/// [order] — the B-spline order (degree + 1). Must be >= 2 and
///   <= [controlPoints.length].
/// [t] — parameter value in the range [0, controlPoints.length].
///
/// Uses uniform integer knots (knot(i) = i) and the Cox-de Boor recursion
/// to evaluate the blending functions. The curve is periodic: the parameter
/// domain wraps around so the curve forms a closed loop when the last control
/// point connects back to the first.
///
/// This replicates the algorithm from `vb_reference/Ch11/BSpline2.frm`.
Offset bsplinePoint(List<Offset> controlPoints, int order, double t) {
  if (controlPoints.length < 2) {
    throw ArgumentError(
      'controlPoints must have at least 2 entries, '
      'got ${controlPoints.length}',
    );
  }
  if (order < 2) {
    throw ArgumentError('order must be >= 2, got $order');
  }
  if (order > controlPoints.length) {
    throw ArgumentError(
      'order ($order) must be <= controlPoints.length '
      '(${controlPoints.length})',
    );
  }
  if (!t.isFinite) {
    throw ArgumentError('t must be finite, got $t');
  }

  final n = controlPoints.length;
  final maxT = n.toDouble();

  var x = 0.0;
  var y = 0.0;
  for (var i = 0; i < n; i++) {
    final b = _blend(i, order, t, n, maxT);
    x += controlPoints[i].dx * b;
    y += controlPoints[i].dy * b;
  }
  return Offset(x, y);
}

/// Evaluates a list of points along a periodic uniform B-spline curve.
///
/// Returns points sampled at intervals of [dt] from 0 to
/// controlPoints.length (inclusive). Smaller [dt] values produce
/// smoother curves.
///
/// See [bsplinePoint] for parameter details.
List<Offset> bsplineCurve(List<Offset> controlPoints, int order, double dt) {
  if (dt <= 0 || !dt.isFinite) {
    throw ArgumentError('dt must be a positive finite value, got $dt');
  }
  // Validate via bsplinePoint for the other params.
  if (controlPoints.length < 2) {
    throw ArgumentError(
      'controlPoints must have at least 2 entries, '
      'got ${controlPoints.length}',
    );
  }
  if (order < 2) {
    throw ArgumentError('order must be >= 2, got $order');
  }
  if (order > controlPoints.length) {
    throw ArgumentError(
      'order ($order) must be <= controlPoints.length '
      '(${controlPoints.length})',
    );
  }

  final maxT = controlPoints.length.toDouble();
  final points = <Offset>[];
  var t = 0.0;
  while (t < maxT) {
    points.add(bsplinePoint(controlPoints, order, t));
    t += dt;
  }
  // Always include the endpoint.
  points.add(bsplinePoint(controlPoints, order, maxT));
  return points;
}

/// Recursive Cox-de Boor blending function for uniform integer knots.
///
/// [i] — control point index.
/// [k] — current recursion order.
/// [t] — parameter value.
/// [n] — number of control points.
/// [maxT] — maximum parameter value (= n for periodic).
double _blend(int i, int k, double t, int n, double maxT) {
  // For i > 0, wrap the parameter to evaluate B_0 at a shifted t.
  if (i > 0) {
    var newT = t - i + n;
    // Wrap into [0, n).
    while (newT >= n) {
      newT -= n;
    }
    while (newT < 0) {
      newT += n;
    }
    return _blend(0, k, newT, n, maxT);
  }

  // Base case: order 1.
  if (k == 1) {
    final ki = _knot(i);
    final ki1 = _knot(i + 1);
    if (ki <= t && t < ki1) return 1.0;
    if (t == maxT && ki <= t && t <= ki1) return 1.0;
    return 0.0;
  }

  // Recursive case.
  final ki = _knot(i);
  final kikm1 = _knot(i + k - 1);
  final kik = _knot(i + k);
  final ki1 = _knot(i + 1);

  var value = 0.0;

  final denom1 = kikm1 - ki;
  if (denom1 != 0.0) {
    value += (t - ki) * _blend(i, k - 1, t, n, maxT) / denom1;
  }

  final denom2 = kik - ki1;
  if (denom2 != 0.0) {
    value += (kik - t) * _blend(i + 1, k - 1, t, n, maxT) / denom2;
  }

  return value;
}

/// Uniform knot function: knot(i) = i.
double _knot(int i) => i.toDouble();
