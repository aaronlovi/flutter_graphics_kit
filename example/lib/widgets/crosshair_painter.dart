import 'package:flutter/material.dart';

/// A [CustomPainter] that overlays a crosshair (horizontal line, vertical
/// line, and circle) at a fractional position within the widget bounds.
///
/// The position is specified as fractions of the widget's width and height,
/// so the crosshair tracks correctly regardless of display size.
class CrosshairPainter extends CustomPainter {
  static const _defaultRadius = 8.0;
  static const _defaultStrokeWidth = 1.5;
  static const _defaultColor = Colors.red;

  final double fractionX;
  final double fractionY;
  final double radius;
  final double strokeWidth;
  final Color color;

  const CrosshairPainter({
    required this.fractionX,
    required this.fractionY,
    this.radius = _defaultRadius,
    this.strokeWidth = _defaultStrokeWidth,
    this.color = _defaultColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = fractionX * size.width;
    final cy = fractionY * size.height;
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(cx - radius, cy), Offset(cx + radius, cy), paint);
    canvas.drawLine(Offset(cx, cy - radius), Offset(cx, cy + radius), paint);
    canvas.drawCircle(Offset(cx, cy), radius, paint);
  }

  @override
  bool shouldRepaint(CrosshairPainter old) =>
      old.fractionX != fractionX ||
      old.fractionY != fractionY ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth ||
      old.color != color;
}
