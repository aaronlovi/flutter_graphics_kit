import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch1/StyleBox.frm — draws rectangles using each
/// of VB's DrawStyle line patterns. Flutter doesn't have a built-in dash API,
/// so patterns are drawn manually via Path.computeMetrics.
class StyleBoxDemo extends StatelessWidget {
  const StyleBoxDemo({super.key});

  static const _styles = [
    (name: 'Solid', pattern: <double>[]),
    (name: 'Dash', pattern: DashPattern.dash),
    (name: 'Dot', pattern: DashPattern.dot),
    (name: 'Dash-Dot', pattern: DashPattern.dashDot),
    (name: 'Dash-Dot-Dot', pattern: DashPattern.dashDotDot),
    (name: 'Invisible', pattern: <double>[0.0]),
    (name: 'Inside Solid', pattern: <double>[]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Style Box'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(24.0),
    child: CustomPaint(
      size: Size.infinite,
      painter: _StyleBoxPainter(),
    ),
  );
}

class _StyleBoxPainter extends CustomPainter {
  static const _columns = 3;
  static const _strokeWidth = 2.0;
  static const _padding = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final styles = StyleBoxDemo._styles;
    final rows = (styles.length / _columns).ceil();
    final cellWidth = size.width / _columns;
    final cellHeight = size.height / rows;

    for (var i = 0; i < styles.length; i++) {
      final col = i % _columns;
      final row = i ~/ _columns;
      final cellRect = Rect.fromLTWH(
        col * cellWidth + _padding,
        row * cellHeight + _padding,
        cellWidth - _padding * 2,
        cellHeight - _padding * 2,
      );

      _drawStyledRect(canvas, cellRect, styles[i]);
      _drawLabel(canvas, cellRect, styles[i].name);
    }
  }

  void _drawStyledRect(
    Canvas canvas,
    Rect rect,
    ({String name, List<double> pattern}) style,
  ) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;

    // "Inside Solid" draws the stroke fully inside the rect.
    if (style.name == 'Inside Solid') {
      final inset = _strokeWidth / 2;
      final insideRect = rect.deflate(inset);
      canvas.drawRect(insideRect, paint);
      return;
    }

    // "Invisible" draws nothing.
    if (style.pattern.length == 1 && style.pattern[0] == 0.0) {
      return;
    }

    // Solid or no pattern.
    if (style.pattern.isEmpty) {
      canvas.drawRect(rect, paint);
      return;
    }

    // Dashed pattern.
    final rectPath = Path()..addRect(rect);
    canvas.drawPath(rectPath.dashed(style.pattern), paint);
  }

  void _drawLabel(Canvas canvas, Rect rect, String label) {
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(
      textAlign: TextAlign.center,
      fontSize: 14,
    ))
      ..pushStyle(ui.TextStyle(color: const Color(0xFF000000)))
      ..addText(label);

    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: rect.width));

    final offset = Offset(
      rect.left,
      rect.center.dy - paragraph.height / 2,
    );
    canvas.drawParagraph(paragraph, offset);
  }

  @override
  bool shouldRepaint(covariant _StyleBoxPainter oldDelegate) => false;
}
