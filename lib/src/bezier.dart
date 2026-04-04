import 'dart:math';
import 'dart:ui';

/// Evaluates a Bezier curve at parameter [t].
///
/// [controlPoints] must contain at least 2 points. [t] must be finite.
/// The parameter is not clamped, so values outside [0, 1] extrapolate.
Offset bezierPoint(List<Offset> controlPoints, double t) {
  _validateBezierInputs(controlPoints, t);

  final n = controlPoints.length - 1;
  var x = 0.0;
  var y = 0.0;
  for (var i = 0; i <= n; i++) {
    final weight = _bernstein(i, n, t);
    x += controlPoints[i].dx * weight;
    y += controlPoints[i].dy * weight;
  }
  return Offset(x, y);
}

/// Samples a Bezier curve from t=0 to t=1 at step size [dt].
///
/// The returned list always includes the endpoint at t=1.
List<Offset> bezierCurve(List<Offset> controlPoints, double dt) {
  if (!dt.isFinite || dt <= 0) {
    throw ArgumentError('dt must be a positive finite value, got $dt');
  }
  _validateBezierControlPoints(controlPoints);

  final points = <Offset>[bezierPoint(controlPoints, 0.0)];
  var t = dt;
  while (t < 1.0) {
    points.add(bezierPoint(controlPoints, t));
    t += dt;
  }
  points.add(bezierPoint(controlPoints, 1.0));
  return points;
}

void _validateBezierInputs(List<Offset> controlPoints, double t) {
  _validateBezierControlPoints(controlPoints);
  if (!t.isFinite) {
    throw ArgumentError('t must be finite, got $t');
  }
}

void _validateBezierControlPoints(List<Offset> controlPoints) {
  if (controlPoints.length < 2) {
    throw ArgumentError(
      'controlPoints must have at least 2 entries, '
      'got ${controlPoints.length}',
    );
  }

  for (var i = 0; i < controlPoints.length; i++) {
    final point = controlPoints[i];
    if (!point.dx.isFinite || !point.dy.isFinite) {
      throw ArgumentError(
        'controlPoints[$i] must have finite coordinates, got $point',
      );
    }
  }
}

double _bernstein(int i, int n, double t) =>
    _binomialCoefficient(n, i) * pow(t, i) * pow(1 - t, n - i);

double _binomialCoefficient(int n, int k) {
  if (k > n) return 0.0;
  if (k == 0 || k == n) return 1.0;

  final terms = min(k, n - k);
  var result = 1.0;
  for (var i = 0; i < terms; i++) {
    result *= (n - i) / (i + 1);
  }
  return result;
}
