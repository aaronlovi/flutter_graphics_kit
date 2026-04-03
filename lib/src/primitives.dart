import 'dart:math';
import 'dart:ui';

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

/// A rectangle paired with a color.
class ColoredRect {
  final Rect rect;
  final Color color;

  const ColoredRect({required this.rect, required this.color});
}

/// Returns the point on the ellipse inscribed in [bounds] at the given
/// [angle] in radians (measured clockwise from the positive X axis,
/// matching Flutter's convention).
Offset pointOnEllipse(Rect bounds, double angle) {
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
