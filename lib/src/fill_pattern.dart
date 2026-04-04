import 'dart:ui';

/// Hatch fill patterns for use with [Canvas], inspired by VB6's FillStyle.
enum FillPattern {
  /// Solid fill — the entire rectangle is filled with the paint color.
  solid,

  /// Transparent — no fill is drawn.
  transparent,

  /// Horizontal lines spaced evenly across the rectangle.
  horizontalLines,

  /// Vertical lines spaced evenly across the rectangle.
  verticalLines,

  /// Diagonal lines running from lower-left to upper-right.
  upwardDiagonal,

  /// Diagonal lines running from upper-left to lower-right.
  downwardDiagonal,

  /// Horizontal and vertical lines forming a grid.
  cross,

  /// Diagonal lines in both directions forming an X pattern.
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

  /// Draws a checkerboard pattern filling [rect].
  ///
  /// Alternating cells of [color] and transparent (or the existing canvas
  /// content). Each cell is [cellSize] logical pixels square. Commonly used
  /// as a background to visualize transparency.
  void drawCheckerboard(
    Rect rect, {
    required double cellSize,
    Color color = const Color(0xFF808080),
  }) {
    if (cellSize <= 0) {
      throw ArgumentError('cellSize must be positive, got $cellSize');
    }

    final paint = Paint()..color = color;
    var offsetRow = false;
    for (var y = rect.top; y < rect.bottom; y += cellSize) {
      final startX = offsetRow ? rect.left + cellSize : rect.left;
      for (var x = startX; x < rect.right; x += cellSize * 2) {
        drawRect(
          Rect.fromLTWH(x, y, cellSize, cellSize),
          paint,
        );
      }
      offsetRow = !offsetRow;
    }
  }

  /// Clips to [path], fills it with [pattern], then draws the stroke.
  ///
  /// This is a convenience method that handles the common clip/fill/restore/
  /// stroke sequence for drawing shapes with hatch fill patterns.
  void drawFilledPath(
    Path path, {
    required FillPattern pattern,
    required Paint strokePaint,
    required Paint fillPaint,
    double spacing = 6.0,
    Color? backgroundColor,
  }) {
    final bounds = path.getBounds();

    save();
    clipPath(path);
    drawFillPattern(
      bounds,
      pattern,
      paint: fillPaint,
      spacing: spacing,
      backgroundColor: backgroundColor,
    );
    restore();

    drawPath(path, strokePaint);
  }
}
