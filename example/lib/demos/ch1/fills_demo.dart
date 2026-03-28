import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch1/Fills.frm — draws labeled rectangles showing
/// each FillPattern from the library.
class FillsDemo extends StatelessWidget {
  static const _columns = 3;

  const FillsDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Fills'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(24.0),
    child: CustomPaint(
      size: Size.infinite,
      painter: _FillsPainter(),
    ),
  );
}

class _FillsPainter extends CustomPainter {
  static const _padding = 16.0;
  static const _labelHeight = 20.0;
  static const _labelGap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final patterns = FillPattern.values;
    final columns = FillsDemo._columns;
    final rows = (patterns.length / columns).ceil();
    final cellWidth = size.width / columns;
    final cellHeight = size.height / rows;

    final outlinePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 1.0;

    for (var i = 0; i < patterns.length; i++) {
      final col = i % columns;
      final row = i ~/ columns;

      final cellX = col * cellWidth + _padding;
      final cellY = row * cellHeight + _padding;
      final boxWidth = cellWidth - _padding * 2;
      final boxHeight = cellHeight - _padding * 2 - _labelHeight - _labelGap;

      // Draw label.
      _drawLabel(canvas, patterns[i].name, cellX, cellY, boxWidth);

      // Draw filled rectangle.
      final rect = Rect.fromLTWH(
        cellX,
        cellY + _labelHeight + _labelGap,
        boxWidth,
        boxHeight,
      );
      canvas.drawFillPattern(rect, patterns[i], paint: fillPaint);
      canvas.drawRect(rect, outlinePaint);
    }
  }

  void _drawLabel(
    Canvas canvas,
    String label,
    double x,
    double y,
    double width,
  ) {
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(
      textAlign: TextAlign.center,
      fontSize: 12,
    ))
      ..pushStyle(ui.TextStyle(color: const Color(0xFF000000)))
      ..addText(label);

    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: width));

    canvas.drawParagraph(paragraph, Offset(x, y));
  }

  @override
  bool shouldRepaint(covariant _FillsPainter oldDelegate) => false;
}
