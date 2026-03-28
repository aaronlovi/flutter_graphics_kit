import 'dart:ui';

/// Extension on [Canvas] for simplified text drawing.
extension CanvasTextExtension on Canvas {
  /// Draws [text] within a region of the given [width], starting at [offset].
  ///
  /// Uses [textAlign], [fontSize], and [color] to style the text.
  /// Returns the laid-out [Paragraph] for further measurement if needed.
  Paragraph drawText(
    String text, {
    required Offset offset,
    required double width,
    TextAlign textAlign = TextAlign.center,
    double fontSize = 14,
    Color color = const Color(0xFF000000),
  }) {
    final builder = ParagraphBuilder(ParagraphStyle(
      textAlign: textAlign,
      fontSize: fontSize,
    ))
      ..pushStyle(TextStyle(color: color))
      ..addText(text);

    final paragraph = builder.build()
      ..layout(ParagraphConstraints(width: width));

    drawParagraph(paragraph, offset);
    return paragraph;
  }
}
