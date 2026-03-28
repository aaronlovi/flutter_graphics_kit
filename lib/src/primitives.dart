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
