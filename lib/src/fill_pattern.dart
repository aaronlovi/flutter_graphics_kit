import 'dart:ui';

/// Hatch fill patterns for use with [Canvas], inspired by VB6's FillStyle.
enum FillPattern {
  solid,
  transparent,
  horizontalLines,
  verticalLines,
  upwardDiagonal,
  downwardDiagonal,
  cross,
  diagonalCross,
}

/// Extension on [Canvas] for drawing hatch fill patterns inside a rectangle.
extension FillPatternExtension on Canvas {
  /// Fills [rect] with the given [pattern] using [paint] for the stroke/fill
  /// color and style. Lines are spaced [spacing] logical pixels apart.
  ///
  /// If [backgroundColor] is provided, the rect is first filled with that
  /// color before the pattern is drawn (opaque mode). Otherwise the pattern
  /// is drawn over whatever is already on the canvas (transparent mode).
  void drawFillPattern(
    Rect rect,
    FillPattern pattern, {
    required Paint paint,
    double spacing = 6.0,
    Color? backgroundColor,
  }) {
    if (spacing <= 0) {
      throw ArgumentError('spacing must be positive, got $spacing');
    }

    save();
    clipRect(rect);

    if (backgroundColor != null) {
      drawRect(rect, Paint()..color = backgroundColor);
    }

    switch (pattern) {
      case FillPattern.solid:
        drawRect(rect, paint);
      case FillPattern.transparent:
        break;
      case FillPattern.horizontalLines:
        _drawHorizontalLines(rect, paint, spacing);
      case FillPattern.verticalLines:
        _drawVerticalLines(rect, paint, spacing);
      case FillPattern.upwardDiagonal:
        _drawUpwardDiagonal(rect, paint, spacing);
      case FillPattern.downwardDiagonal:
        _drawDownwardDiagonal(rect, paint, spacing);
      case FillPattern.cross:
        _drawHorizontalLines(rect, paint, spacing);
        _drawVerticalLines(rect, paint, spacing);
      case FillPattern.diagonalCross:
        _drawUpwardDiagonal(rect, paint, spacing);
        _drawDownwardDiagonal(rect, paint, spacing);
    }

    restore();
  }

  void _drawHorizontalLines(Rect rect, Paint paint, double spacing) {
    for (var y = rect.top; y <= rect.bottom; y += spacing) {
      drawLine(Offset(rect.left, y), Offset(rect.right, y), paint);
    }
  }

  void _drawVerticalLines(Rect rect, Paint paint, double spacing) {
    for (var x = rect.left; x <= rect.right; x += spacing) {
      drawLine(Offset(x, rect.top), Offset(x, rect.bottom), paint);
    }
  }

  void _drawUpwardDiagonal(Rect rect, Paint paint, double spacing) {
    for (var d = rect.left - rect.height; d <= rect.right; d += spacing) {
      drawLine(
        Offset(d, rect.bottom),
        Offset(d + rect.height, rect.top),
        paint,
      );
    }
  }

  void _drawDownwardDiagonal(Rect rect, Paint paint, double spacing) {
    for (var d = rect.left - rect.height; d <= rect.right; d += spacing) {
      drawLine(
        Offset(d, rect.top),
        Offset(d + rect.height, rect.bottom),
        paint,
      );
    }
  }
}
