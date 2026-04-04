import 'dart:ui';

/// Coefficients for a cubic Hermite parametric curve in one dimension.
///
/// The curve is defined as `f(t) = a*t^3 + b*t^2 + c*t + d` for t in [0, 1].
class HermiteCoefficients {
  /// Cubic coefficient.
  final double a;

  /// Quadratic coefficient.
  final double b;

  /// Linear coefficient.
  final double c;

  /// Constant coefficient.
  final double d;

  const HermiteCoefficients(this.a, this.b, this.c, this.d);

  /// Evaluates the polynomial at parameter [t].
  double evaluate(double t) => a * t * t * t + b * t * t + c * t + d;
}

/// A parametric cubic Hermite curve in 2D.
///
/// Given two endpoints (p1, p2) and tangent vectors (v1, v2), the curve
/// interpolates p1 at t=0 and p2 at t=1, with derivatives v1 and v2 at
/// those endpoints.
///
/// The Hermite basis produces coefficients:
/// ```
/// A = v2 + v1 - 2*(p2 - p1)
/// B = 3*(p2 - p1) - 2*v1 - v2
/// C = v1
/// D = p1
/// ```
class HermiteCurve {
  /// Coefficients for the x-dimension.
  final HermiteCoefficients x;

  /// Coefficients for the y-dimension.
  final HermiteCoefficients y;

  const HermiteCurve(this.x, this.y);

  /// Creates a Hermite curve from endpoints and tangent vectors.
  ///
  /// - [p1], [p2]: the two endpoints.
  /// - [v1], [v2]: the tangent vectors at p1 and p2 respectively.
  ///
  /// Throws [ArgumentError] if any coordinate is non-finite.
  factory HermiteCurve.fromEndpoints({
    required Offset p1,
    required Offset p2,
    required Offset v1,
    required Offset v2,
  }) {
    _validateOffset(p1, 'p1');
    _validateOffset(p2, 'p2');
    _validateOffset(v1, 'v1');
    _validateOffset(v2, 'v2');

    return HermiteCurve(
      _computeCoefficients(p1.dx, p2.dx, v1.dx, v2.dx),
      _computeCoefficients(p1.dy, p2.dy, v1.dy, v2.dy),
    );
  }

  /// Evaluates the curve at parameter [t], returning the (x, y) point.
  Offset evaluate(double t) => Offset(x.evaluate(t), y.evaluate(t));

  /// Generates a [Path] by sampling the curve from [startT] to [stopT]
  /// with step size [dt].
  ///
  /// Throws [ArgumentError] if [dt] is not positive or any parameter is
  /// non-finite.
  Path toPath({
    double startT = 0.0,
    double stopT = 1.0,
    double dt = 0.01,
  }) {
    if (!dt.isFinite || dt <= 0) {
      throw ArgumentError('dt must be positive and finite, got $dt');
    }
    if (!startT.isFinite) {
      throw ArgumentError('startT must be finite, got $startT');
    }
    if (!stopT.isFinite) {
      throw ArgumentError('stopT must be finite, got $stopT');
    }

    final path = Path();
    final start = evaluate(startT);
    path.moveTo(start.dx, start.dy);

    var t = startT + dt;
    while (t < stopT) {
      final p = evaluate(t);
      path.lineTo(p.dx, p.dy);
      t += dt;
    }

    final end = evaluate(stopT);
    path.lineTo(end.dx, end.dy);

    return path;
  }

  static HermiteCoefficients _computeCoefficients(
    double e1,
    double e2,
    double v1,
    double v2,
  ) =>
      HermiteCoefficients(
        v2 + v1 - 2 * e2 + 2 * e1,
        3 * e2 - 2 * v1 - 3 * e1 - v2,
        v1,
        e1,
      );

  static void _validateOffset(Offset o, String name) {
    if (!o.dx.isFinite || !o.dy.isFinite) {
      throw ArgumentError('$name must have finite coordinates, got $o');
    }
  }
}
