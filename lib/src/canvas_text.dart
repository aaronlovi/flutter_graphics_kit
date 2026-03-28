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
}
