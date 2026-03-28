import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch2/Curves.frm — demonstrates four curve types:
/// Ellipse, Arc, Chord, and Pie, each in its own panel with guide lines
/// showing start/end points.
class CurvesDemo extends StatelessWidget {
  const CurvesDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 2: Drawing - Curves'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        Expanded(child: _buildRow(_CurveType.ellipse, _CurveType.arc)),
        const SizedBox(height: 16),
        Expanded(child: _buildRow(_CurveType.chord, _CurveType.pie)),
      ],
    ),
  );

  Widget _buildRow(_CurveType left, _CurveType right) => Row(
    children: [
      Expanded(child: _buildPanel(left)),
      const SizedBox(width: 16),
      Expanded(child: _buildPanel(right)),
    ],
  );

  Widget _buildPanel(_CurveType type) => Column(
    children: [
      Text(type.label, style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _CurvePainter(type: type),
        ),
      ),
    ],
  );
}

enum _CurveType {
  ellipse('Ellipse'),
  arc('Arc'),
  chord('Chord'),
  pie('Pie');

  final String label;
  const _CurveType(this.label);
}

class _CurvePainter extends CustomPainter {
  static const _inset = 5.0;
  static const _curveStrokeWidth = 3.0;
  static const _startPointRatio = Offset(0.9, 0.9);
  static const _endPointRatio = Offset(0.45, 0.25);

  final _CurveType type;

  _CurvePainter({required this.type});

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Rect.fromLTRB(
      _inset, _inset, size.width - _inset, size.height - _inset,
    );
    final center = bounds.center;

    // Compute start/end angles from the reference points (matching VB's
    // X3,Y3 and X4,Y4 which define points on rays from the ellipse center).
    final startAngle = atan2(
      size.height * _startPointRatio.dy - center.dy,
      size.width * _startPointRatio.dx - center.dx,
    );
    final endAngle = atan2(
      size.height * _endPointRatio.dy - center.dy,
      size.width * _endPointRatio.dx - center.dx,
    );
    final sweepAngle = endAngle - startAngle;

    final curvePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = _curveStrokeWidth;

    switch (type) {
      case _CurveType.ellipse:
        _drawEllipse(canvas, bounds, curvePaint);
      case _CurveType.arc:
        _drawArc(canvas, bounds, startAngle, sweepAngle, center, curvePaint);
      case _CurveType.chord:
        _drawChord(canvas, bounds, startAngle, sweepAngle, center, curvePaint);
      case _CurveType.pie:
        _drawPie(canvas, bounds, startAngle, sweepAngle, center, curvePaint);
    }
  }

  void _drawEllipse(Canvas canvas, Rect bounds, Paint paint) {
    canvas.save();
    canvas.clipPath(Path()..addOval(bounds));
    canvas.drawFillPattern(
      bounds,
      FillPattern.diagonalCross,
      paint: Paint()..color = Colors.black,
    );
    canvas.restore();
    canvas.drawOval(bounds, paint);
  }

  void _drawArc(
    Canvas canvas, Rect bounds, double startAngle, double sweepAngle,
    Offset center, Paint paint,
  ) {
    canvas.drawArc(bounds, startAngle, sweepAngle, false, paint);
    _drawGuideLines(canvas, bounds, startAngle, sweepAngle, center);
  }

  void _drawChord(
    Canvas canvas, Rect bounds, double startAngle, double sweepAngle,
    Offset center, Paint paint,
  ) {
    final rx = bounds.width / 2;
    final ry = bounds.height / 2;
    final arcStart = Offset(
      center.dx + rx * cos(startAngle),
      center.dy + ry * sin(startAngle),
    );
    final path = Path()
      ..moveTo(arcStart.dx, arcStart.dy)
      ..arcTo(bounds, startAngle, sweepAngle, false)
      ..close();

    canvas.save();
    canvas.clipPath(path);
    canvas.drawFillPattern(
      bounds,
      FillPattern.diagonalCross,
      paint: Paint()..color = Colors.black,
    );
    canvas.restore();
    canvas.drawPath(path, paint);
    _drawGuideLines(canvas, bounds, startAngle, sweepAngle, center);
  }

  void _drawPie(
    Canvas canvas, Rect bounds, double startAngle, double sweepAngle,
    Offset center, Paint paint,
  ) {
    final rx = bounds.width / 2;
    final ry = bounds.height / 2;
    final arcStart = Offset(
      center.dx + rx * cos(startAngle),
      center.dy + ry * sin(startAngle),
    );

    final path = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(arcStart.dx, arcStart.dy)
      ..arcTo(bounds, startAngle, sweepAngle, false)
      ..close();

    canvas.save();
    canvas.clipPath(path);
    canvas.drawFillPattern(
      bounds,
      FillPattern.diagonalCross,
      paint: Paint()..color = Colors.black,
    );
    canvas.restore();
    canvas.drawPath(path, paint);
    _drawGuideLines(canvas, bounds, startAngle, sweepAngle, center);
  }

  void _drawGuideLines(
    Canvas canvas, Rect bounds, double startAngle, double sweepAngle,
    Offset center,
  ) {
    final rx = bounds.width / 2;
    final ry = bounds.height / 2;
    final startPoint = Offset(
      center.dx + rx * cos(startAngle),
      center.dy + ry * sin(startAngle),
    );
    final endPoint = Offset(
      center.dx + rx * cos(startAngle + sweepAngle),
      center.dy + ry * sin(startAngle + sweepAngle),
    );

    final guidePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke;

    final guidePath = Path()
      ..moveTo(startPoint.dx, startPoint.dy)
      ..lineTo(center.dx, center.dy)
      ..lineTo(endPoint.dx, endPoint.dy);
    canvas.drawPath(guidePath.dashed(DashPattern.dot), guidePaint);
  }

  @override
  bool shouldRepaint(covariant _CurvePainter oldDelegate) =>
      oldDelegate.type != type;
}
