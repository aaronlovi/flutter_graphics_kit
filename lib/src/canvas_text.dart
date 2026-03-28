import 'dart:math';
import 'dart:ui';

/// Extension on [Canvas] for simplified text drawing.
extension CanvasTextExtension on Canvas {
  /// Draws [text] within a region of the given [width], starting at [offset].
  ///
  /// Uses [textAlign], [fontSize], [color], [fontFamily], [fontWeight], and
  /// [fontStyle] to style the text.
  /// Returns the laid-out [Paragraph] for further measurement if needed.
  Paragraph drawText(
    String text, {
    required Offset offset,
    required double width,
    TextAlign textAlign = TextAlign.center,
    double fontSize = 14,
    Color color = const Color(0xFF000000),
    String? fontFamily,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
  }) {
    final builder = ParagraphBuilder(ParagraphStyle(
      textAlign: textAlign,
      fontSize: fontSize,
      fontFamily: fontFamily,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
    ))
      ..pushStyle(TextStyle(color: color))
      ..addText(text);

    final paragraph = builder.build()
      ..layout(ParagraphConstraints(width: width));

    drawParagraph(paragraph, offset);
    return paragraph;
  }

  /// Draws [text] along [path], rotating each character to follow the
  /// path's tangent direction.
  ///
  /// [spacing] multiplier controls character spacing (1.0 = tight, 1.2 =
  /// comfortable). Characters that don't fit on the path are clipped.
  ///
  /// If [above] is true, text is offset above the path by the font height;
  /// if false, text sits on the path baseline.
  void drawTextOnPath(
    String text,
    Path path, {
    double fontSize = 14,
    Color color = const Color(0xFF000000),
    String? fontFamily,
    FontWeight? fontWeight,
    double spacing = 1.2,
    bool above = true,
  }) {
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;

    var metricIndex = 0;
    var distanceAlongMetric = 0.0;
    var metric = metrics[metricIndex];

    for (var i = 0; i < text.length; i++) {
      final ch = text[i];

      // Measure character width.
      final charParagraph = _buildParagraph(
        ch,
        fontSize: fontSize,
        color: color,
        fontFamily: fontFamily,
        fontWeight: fontWeight,
      );
      final charWidth = charParagraph.maxIntrinsicWidth * spacing;

      // Advance to find the position for this character.
      // Skip to next path metric if needed.
      while (distanceAlongMetric > metric.length) {
        distanceAlongMetric -= metric.length;
        metricIndex++;
        if (metricIndex >= metrics.length) return;
        metric = metrics[metricIndex];
      }

      // Get position and tangent at current distance.
      final tangent = metric.getTangentForOffset(distanceAlongMetric);
      if (tangent == null) return;

      final angle = atan2(tangent.vector.dy, tangent.vector.dx);
      final pos = tangent.position;

      // Calculate offset perpendicular to path for "above" placement.
      final offsetX = above ? -sin(angle) * fontSize : 0.0;
      final offsetY = above ? cos(angle) * fontSize : 0.0;

      save();
      translate(pos.dx + offsetX, pos.dy - offsetY);
      rotate(angle);
      drawParagraph(charParagraph, Offset.zero);
      restore();

      distanceAlongMetric += charWidth;
    }
  }

  Paragraph _buildParagraph(
    String text, {
    required double fontSize,
    required Color color,
    String? fontFamily,
    FontWeight? fontWeight,
  }) {
    final builder = ParagraphBuilder(ParagraphStyle(
      fontSize: fontSize,
      fontFamily: fontFamily,
      fontWeight: fontWeight,
    ))
      ..pushStyle(TextStyle(color: color))
      ..addText(text);
    return builder.build()
      ..layout(const ParagraphConstraints(width: double.infinity));
  }
}
