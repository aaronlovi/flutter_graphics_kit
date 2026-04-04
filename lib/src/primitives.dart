import 'dart:math';
import 'dart:ui';

void _validateFinitePoint(String name, Offset point) {
  if (!point.dx.isFinite || !point.dy.isFinite) {
    throw ArgumentError('$name must have finite coordinates, got $point');
  }
}

/// Reflects a [point] across the line y = [slope] * x + [intercept].
///
/// Uses a translate–rotate–flip–rotate–translate sequence:
///   1. Translate by (0, -intercept) to move the intercept to the origin.
///   2. Rotate by angle theta = atan(slope) to align the line with the x-axis.
///   3. Negate y (reflect across the x-axis).
///   4. Rotate by -theta to restore the original orientation.
///   5. Translate by (0, +intercept) to restore the intercept.
///
/// This matches the VB6 reference implementation in `vb_reference/Ch7/Reflect.frm`.
Offset reflectPointAcrossLine(Offset point, double slope, double intercept) {
  _validateFinitePoint('point', point);
  if (!slope.isFinite) {
    throw ArgumentError('slope must be finite, got $slope');
  }
  if (!intercept.isFinite) {
    throw ArgumentError('intercept must be finite, got $intercept');
  }

  final denom = sqrt(slope * slope + 1.0);
  final sinTheta = -slope / denom;
  final cosTheta = 1.0 / denom;

  // Step 1: translate by (0, -intercept).
  final x1 = point.dx;
  final y1 = point.dy - intercept;

  // Step 2: rotate by theta.
  final x2 = x1 * cosTheta - y1 * sinTheta;
  final y2 = x1 * sinTheta + y1 * cosTheta;

  // Step 3: reflect (negate y).
  // Step 4: rotate by -theta (inverse rotation).
  final x4 = x2 * cosTheta + (-y2) * sinTheta;
  final y4 = -x2 * sinTheta + (-y2) * cosTheta;

  // Step 5: translate by (0, +intercept).
  return Offset(x4, y4 + intercept);
}

/// Rotates [point] around [pivot] by [angleRadians].
Offset rotatePointAround(Offset point, Offset pivot, double angleRadians) {
  _validateFinitePoint('point', point);
  _validateFinitePoint('pivot', pivot);
  if (!angleRadians.isFinite) {
    throw ArgumentError('angleRadians must be finite, got $angleRadians');
  }

  final dx = point.dx - pivot.dx;
  final dy = point.dy - pivot.dy;
  final cosTheta = cos(angleRadians);
  final sinTheta = sin(angleRadians);
  return Offset(
    pivot.dx + dx * cosTheta - dy * sinTheta,
    pivot.dy + dx * sinTheta + dy * cosTheta,
  );
}

/// Scales [point] around [pivot] using [scaleX] and [scaleY].
Offset scalePointAround(
  Offset point,
  Offset pivot,
  double scaleX,
  double scaleY,
) {
  _validateFinitePoint('point', point);
  _validateFinitePoint('pivot', pivot);
  if (!scaleX.isFinite) {
    throw ArgumentError('scaleX must be finite, got $scaleX');
  }
  if (!scaleY.isFinite) {
    throw ArgumentError('scaleY must be finite, got $scaleY');
  }

  return Offset(
    pivot.dx + (point.dx - pivot.dx) * scaleX,
    pivot.dy + (point.dy - pivot.dy) * scaleY,
  );
}

/// A rectangle paired with a color, used for batch drawing of filled shapes.
class ColoredRect {
  /// The axis-aligned rectangle bounds.
  final Rect rect;

  /// The fill color.
  final Color color;

  /// Creates a colored rectangle.
  const ColoredRect({required this.rect, required this.color});
}

/// Returns the point on the ellipse inscribed in [bounds] at the given
/// [angle] in radians (measured clockwise from the positive X axis,
/// matching Flutter's convention).
Offset pointOnEllipse(Rect bounds, double angle) {
  if (!bounds.left.isFinite ||
      !bounds.top.isFinite ||
      !bounds.width.isFinite ||
      !bounds.height.isFinite) {
    throw ArgumentError('bounds must be finite, got $bounds');
  }
  if (!angle.isFinite) {
    throw ArgumentError('angle must be finite, got $angle');
  }

  final cx = bounds.center.dx;
  final cy = bounds.center.dy;
  final rx = bounds.width / 2;
  final ry = bounds.height / 2;
  return Offset(cx + rx * cos(angle), cy + ry * sin(angle));
}

/// Builds a closed [Path] tracing a regular polygon with [sides] vertices,
/// centered at [center] with the given [radius]. The first vertex is placed
/// at [startAngle] radians (default 0, pointing right) and subsequent
/// vertices are equally spaced around the circle.
Path regularPolygonPath(
  Offset center,
  double radius,
  int sides, {
  double startAngle = 0,
}) {
  _validateFinitePoint('center', center);
  if (sides < 3) {
    throw ArgumentError('sides must be >= 3, got $sides');
  }
  if (!radius.isFinite) {
    throw ArgumentError('radius must be finite, got $radius');
  }
  if (!startAngle.isFinite) {
    throw ArgumentError('startAngle must be finite, got $startAngle');
  }

  final path = Path();
  for (var i = 0; i < sides; i++) {
    final angle = startAngle + i * 2 * pi / sides;
    final point = Offset(
      center.dx + radius * cos(angle),
      center.dy + radius * sin(angle),
    );
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  path.close();
  return path;
}

/// Builds a closed [Path] tracing a star polygon with [points] tips,
/// alternating between [outerRadius] and [innerRadius] from [center].
/// The first outer vertex is placed at [startAngle] radians (default -pi/2,
/// pointing up).
///
/// This is the star-shaped companion to [regularPolygonPath].
Path starPolygonPath(
  Offset center,
  double outerRadius,
  double innerRadius,
  int points, {
  double startAngle = -pi / 2,
}) {
  _validateFinitePoint('center', center);
  if (!outerRadius.isFinite) {
    throw ArgumentError('outerRadius must be finite, got $outerRadius');
  }
  if (!innerRadius.isFinite) {
    throw ArgumentError('innerRadius must be finite, got $innerRadius');
  }
  if (points < 2) {
    throw ArgumentError('points must be >= 2, got $points');
  }
  if (!startAngle.isFinite) {
    throw ArgumentError('startAngle must be finite, got $startAngle');
  }

  final path = Path();
  final totalVertices = points * 2;
  for (var i = 0; i < totalVertices; i++) {
    final angle = startAngle + i * pi / points;
    final r = i.isEven ? outerRadius : innerRadius;
    final px = center.dx + r * cos(angle);
    final py = center.dy + r * sin(angle);
    if (i == 0) {
      path.moveTo(px, py);
    } else {
      path.lineTo(px, py);
    }
  }
  path.close();
  return path;
}

/// Computes the least-squares best-fit line y = m*x + b for the given points.
///
/// Returns the pair (m, b) where m is the slope and b is the y-intercept.
/// Requires at least 2 points. If all x-values are identical (vertical line),
/// the denominator is zero and the returned slope will be infinity or NaN.
///
/// Uses the standard linear regression formula:
///   m = (n*sum(xy) - sum(x)*sum(y)) / (n*sum(x^2) - sum(x)^2)
///   b = (sum(y) - m*sum(x)) / n
///
/// This matches the VB6 reference implementation in
/// `vb_reference/Ch11/LeastSq.frm`.
(double m, double b) leastSquaresLine(List<Offset> points) {
  if (points.length < 2) {
    throw ArgumentError(
      'leastSquaresLine requires at least 2 points, got ${points.length}',
    );
  }
  for (final p in points) {
    if (!p.dx.isFinite || !p.dy.isFinite) {
      throw ArgumentError('All points must be finite, got $p');
    }
  }

  final n = points.length;
  var sumX = 0.0;
  var sumY = 0.0;
  var sumXX = 0.0;
  var sumXY = 0.0;

  for (final p in points) {
    sumX += p.dx;
    sumY += p.dy;
    sumXX += p.dx * p.dx;
    sumXY += p.dx * p.dy;
  }

  final denom = n * sumXX - sumX * sumX;
  final m = (n * sumXY - sumX * sumY) / denom;
  final b = (sumY - m * sumX) / n;

  return (m, b);
}

/// Returns the shortest distance from [point] to the line segment from
/// [segStart] to [segEnd].
///
/// This is the distance to the closest point on the segment, not the infinite
/// line. If the segment has zero length, returns the distance to [segStart].
double distancePointToSegment2D(Offset point, Offset segStart, Offset segEnd) {
  _validateFinitePoint('point', point);
  _validateFinitePoint('segStart', segStart);
  _validateFinitePoint('segEnd', segEnd);

  final ab = segEnd - segStart;
  final lengthSquared = ab.dx * ab.dx + ab.dy * ab.dy;
  if (lengthSquared == 0) return (point - segStart).distance;
  final t = ((point - segStart).dx * ab.dx + (point - segStart).dy * ab.dy) /
      lengthSquared;
  final clamped = t.clamp(0.0, 1.0);
  final projection =
      Offset(segStart.dx + clamped * ab.dx, segStart.dy + clamped * ab.dy);
  return (point - projection).distance;
}

/// Returns `true` if [point] lies inside [polygon] using the even-odd
/// (ray-casting) rule.
///
/// The polygon is defined as a list of vertices in order; the last vertex is
/// implicitly connected back to the first. A polygon with fewer than 3
/// vertices always returns `false`.
bool isInsidePolygon(Offset point, List<Offset> polygon) {
  _validateFinitePoint('point', point);
  for (var i = 0; i < polygon.length; i++) {
    _validateFinitePoint('polygon[$i]', polygon[i]);
  }

  if (polygon.length < 3) return false;

  var inside = false;
  for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    if ((polygon[i].dy > point.dy) != (polygon[j].dy > point.dy) &&
        point.dx <
            (polygon[j].dx - polygon[i].dx) *
                    (point.dy - polygon[i].dy) /
                    (polygon[j].dy - polygon[i].dy) +
                polygon[i].dx) {
      inside = !inside;
    }
  }
  return inside;
}

/// Interpolates between two angles [from] and [to] using the shortest arc.
///
/// Both angles are in radians. The interpolation parameter [t] ranges from
/// 0.0 (returns [from]) to 1.0 (returns [to]). The angles are adjusted so
/// they differ by at most pi before interpolating, ensuring the shortest
/// rotational path is taken.
///
/// Values of [t] outside [0, 1] extrapolate along the same arc.
double lerpAngle(double from, double to, double t) {
  if (!from.isFinite) {
    throw ArgumentError('from must be finite, got $from');
  }
  if (!to.isFinite) {
    throw ArgumentError('to must be finite, got $to');
  }
  if (!t.isFinite) {
    throw ArgumentError('t must be finite, got $t');
  }

  const twoPi = 2 * pi;
  var a = from;
  var b = to;
  if ((a - b).abs() > pi) {
    if (a > b) {
      while (a > b) {
        a -= twoPi;
      }
    } else {
      while (b > a) {
        b -= twoPi;
      }
    }
  }
  return a + (b - a) * t;
}

/// Builds a [Path] tracing a circular arc from [startAngle] to [endAngle]
/// (in radians) around center ([cx], [cy]) with the given [radius].
///
/// The arc is approximated with [segments] line segments. Negative sweep
/// (endAngle < startAngle) traces clockwise; positive traces counterclockwise.
///
/// Unlike [Path.addArc], this returns an open polyline path suitable for
/// use with [drawTextOnPath] and other path-walking utilities.
Path arcPath(
  double cx,
  double cy,
  double radius, {
  required double startAngle,
  required double endAngle,
  int segments = 60,
}) {
  if (!cx.isFinite) {
    throw ArgumentError('cx must be finite, got $cx');
  }
  if (!cy.isFinite) {
    throw ArgumentError('cy must be finite, got $cy');
  }
  if (!radius.isFinite) {
    throw ArgumentError('radius must be finite, got $radius');
  }
  if (!startAngle.isFinite) {
    throw ArgumentError('startAngle must be finite, got $startAngle');
  }
  if (!endAngle.isFinite) {
    throw ArgumentError('endAngle must be finite, got $endAngle');
  }
  if (segments < 1) {
    throw ArgumentError('segments must be >= 1, got $segments');
  }

  final path = Path();
  final sweep = endAngle - startAngle;
  for (var i = 0; i <= segments; i++) {
    final a = startAngle + sweep * i / segments;
    final x = cx + radius * cos(a);
    final y = cy + radius * sin(a);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  return path;
}
