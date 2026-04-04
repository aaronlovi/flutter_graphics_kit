import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch11/LeastSq.frm — lets the user click to place
/// data points on a canvas, then computes and draws the least-squares best-fit
/// line through them.
class LeastSqDemo extends StatefulWidget {
  const LeastSqDemo({super.key});

  static const _pointSize = 6.0;
  static const _lineStrokeWidth = 2.0;
  static const _lineExtension = 20.0;
  static const _minPointsForFit = 2;
  static const _equationFontSize = 14.0;
  static const _equationPrecision = 3;
  static const _equationPadding = 8.0;
  static const _pointColor = Color(0xFF000000);
  static const _lineColor = Color(0xFF2196F3);

  @override
  State<LeastSqDemo> createState() => _LeastSqDemoState();
}

class _LeastSqDemoState extends State<LeastSqDemo> {
  final List<Offset> _points = [];
  (double m, double b)? _fit;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 11: Parametric Curves - Least Squares'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildFitButton(), _buildClearButton()],
  );

  Widget _buildFitButton() => IconButton(
    icon: const Icon(Icons.show_chart),
    tooltip: 'Fit line',
    onPressed: _points.length >= LeastSqDemo._minPointsForFit
        ? _computeFit
        : null,
  );

  Widget _buildClearButton() => IconButton(
    icon: const Icon(Icons.restart_alt),
    tooltip: 'Clear',
    onPressed: _clear,
  );

  Widget _buildBody() => GestureDetector(
    onTapDown: _handleTap,
    child: CustomPaint(
      size: Size.infinite,
      painter: _LeastSqPainter(
        points: _points,
        fit: _fit,
      ),
      child: _buildEquationOverlay(),
    ),
  );

  Widget _buildEquationOverlay() {
    if (_fit == null) return const SizedBox.expand();
    final (m, b) = _fit!;
    final sign = b >= 0 ? '+' : '-';
    final mStr = m.toStringAsFixed(LeastSqDemo._equationPrecision);
    final bStr = b.abs().toStringAsFixed(LeastSqDemo._equationPrecision);
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(LeastSqDemo._equationPadding),
        child: Text(
          'y = ${mStr}x $sign $bStr',
          style: const TextStyle(
            fontSize: LeastSqDemo._equationFontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _handleTap(TapDownDetails details) {
    setState(() {
      _points.add(details.localPosition);
      _fit = null;
    });
  }

  void _computeFit() {
    final (m, b) = leastSquaresLine(_points);
    setState(() => _fit = (m, b));
  }

  void _clear() {
    setState(() {
      _points.clear();
      _fit = null;
    });
  }
}

class _LeastSqPainter extends CustomPainter {
  final List<Offset> points;
  final (double m, double b)? fit;

  static const _pointSize = LeastSqDemo._pointSize;
  static const _lineStrokeWidth = LeastSqDemo._lineStrokeWidth;
  static const _lineExtension = LeastSqDemo._lineExtension;

  const _LeastSqPainter({required this.points, required this.fit});

  @override
  void paint(Canvas canvas, Size size) {
    _drawPoints(canvas);
    if (fit != null) {
      _drawFitLine(canvas, size);
    }
  }

  void _drawPoints(Canvas canvas) {
    final paint = Paint()
      ..color = LeastSqDemo._pointColor
      ..style = PaintingStyle.fill;
    for (final p in points) {
      canvas.drawRect(
        Rect.fromCenter(center: p, width: _pointSize, height: _pointSize),
        paint,
      );
    }
  }

  void _drawFitLine(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final (m, b) = fit!;

    var xMin = points.first.dx;
    var xMax = xMin;
    for (final p in points) {
      if (p.dx < xMin) xMin = p.dx;
      if (p.dx > xMax) xMax = p.dx;
    }

    // Extend the line slightly beyond the data range.
    xMin -= _lineExtension;
    xMax += _lineExtension;

    // Clamp to canvas bounds.
    xMin = xMin.clamp(0, size.width);
    xMax = xMax.clamp(0, size.width);

    final y1 = m * xMin + b;
    final y2 = m * xMax + b;

    final paint = Paint()
      ..color = LeastSqDemo._lineColor
      ..strokeWidth = _lineStrokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(xMin, y1), Offset(xMax, y2), paint);
  }

  @override
  bool shouldRepaint(covariant _LeastSqPainter oldDelegate) =>
      points != oldDelegate.points || fit != oldDelegate.fit;
}
