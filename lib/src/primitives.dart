import 'dart:math';
import 'dart:ui';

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
