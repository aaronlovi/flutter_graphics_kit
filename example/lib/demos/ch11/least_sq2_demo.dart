import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch11/LeastSq2.frm — click to place data points,
/// then fit a quadratic least-squares curve (y = ax^2 + bx + c) through them.
class LeastSq2Demo extends StatefulWidget {
  static const _pointRadius = 4.0;
  static const _curveStrokeWidth = 2.0;
  static const _pointColor = Color(0xFF000000);
  static const _curveColor = Color(0xFF2196F3);
  static const _gridColor = Color(0xFFE0E0E0);
  static const _minPointsForFit = 3;
  static const _curveStepPixels = 1.0;
  static const _equationFontSize = 14.0;
  static const _coefficientPrecision = 4;
  static const _gridSpacing = 50.0;
  static const _quadraticDegree = 2;

  const LeastSq2Demo({super.key});

  @override
  State<LeastSq2Demo> createState() => _LeastSq2DemoState();
}

class _LeastSq2DemoState extends State<LeastSq2Demo> {
  final List<Offset> _points = [];
  PolynomialFit? _fit;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 11: Curve Fitting - Quadratic Least Squares'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildFitButton(), _buildClearButton()],
  );

  Widget _buildFitButton() => TextButton.icon(
    onPressed: _points.length >= LeastSq2Demo._minPointsForFit ? _fitCurve : null,
    icon: const Icon(Icons.show_chart),
    label: const Text('Fit'),
  );

  Widget _buildClearButton() => IconButton(
    icon: const Icon(Icons.restart_alt),
    tooltip: 'Clear',
    onPressed: _clear,
  );

  Widget _buildBody() => Column(
    children: [
      Expanded(child: _buildCanvas()),
      _buildStatusBar(),
    ],
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => GestureDetector(
      onTapDown: (details) => _addPoint(details.localPosition),
      child: CustomPaint(
        size: Size(constraints.maxWidth, constraints.maxHeight),
        painter: _LeastSq2Painter(
          points: _points,
          fit: _fit,
        ),
      ),
    ),
  );

  Widget _buildStatusBar() {
    final equation = _fit != null
        ? _formatEquation(_fit!)
        : 'Click to add points (${_points.length} placed, '
            'need ${LeastSq2Demo._minPointsForFit} for fit)';
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        equation,
        style: const TextStyle(fontSize: LeastSq2Demo._equationFontSize),
      ),
    );
  }

  void _addPoint(Offset position) {
    setState(() {
      _points.add(position);
      _fit = null;
    });
  }

  void _fitCurve() {
    if (_points.length < LeastSq2Demo._minPointsForFit) return;
    setState(() {
      _fit = polynomialLeastSquares(
        xs: _points.map((p) => p.dx).toList(),
        ys: _points.map((p) => p.dy).toList(),
        degree: LeastSq2Demo._quadraticDegree,
      );
    });
  }

  void _clear() {
    setState(() {
      _points.clear();
      _fit = null;
    });
  }

  String _formatEquation(PolynomialFit fit) {
    final p = LeastSq2Demo._coefficientPrecision;
    final c = fit.coefficients;
    return 'y = ${c[2].toStringAsFixed(p)}x\u00B2 '
        '+ ${c[1].toStringAsFixed(p)}x '
        '+ ${c[0].toStringAsFixed(p)}';
  }
}

class _LeastSq2Painter extends CustomPainter {
  final List<Offset> points;
  final PolynomialFit? fit;

  _LeastSq2Painter({required this.points, this.fit});

  @override
  void paint(Canvas canvas, Size size) {
    _drawGrid(canvas, size);
    _drawPoints(canvas);
    if (fit != null && points.length >= LeastSq2Demo._minPointsForFit) {
      _drawCurve(canvas, size);
    }
  }

  void _drawGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = LeastSq2Demo._gridColor
      ..style = PaintingStyle.stroke;

    for (var x = LeastSq2Demo._gridSpacing; x < size.width; x += LeastSq2Demo._gridSpacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = LeastSq2Demo._gridSpacing; y < size.height; y += LeastSq2Demo._gridSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _drawPoints(Canvas canvas) {
    final paint = Paint()..color = LeastSq2Demo._pointColor;
    for (final pt in points) {
      canvas.drawCircle(pt, LeastSq2Demo._pointRadius, paint);
    }
  }

  void _drawCurve(Canvas canvas, Size size) {
    final polynomial = fit!;

    // Find x range from data points.
    var xMin = points.first.dx;
    var xMax = xMin;
    for (final pt in points) {
      if (pt.dx < xMin) xMin = pt.dx;
      if (pt.dx > xMax) xMax = pt.dx;
    }

    // Build a path stepping one pixel at a time, matching the VB6 approach.
    final path = ui.Path();
    path.moveTo(xMin, polynomial.evaluate(xMin));

    var x = xMin + LeastSq2Demo._curveStepPixels;
    while (x < xMax) {
      path.lineTo(x, polynomial.evaluate(x));
      x += LeastSq2Demo._curveStepPixels;
    }
    path.lineTo(xMax, polynomial.evaluate(xMax));

    final paint = Paint()
      ..color = LeastSq2Demo._curveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = LeastSq2Demo._curveStrokeWidth;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LeastSq2Painter oldDelegate) =>
      points != oldDelegate.points || fit != oldDelegate.fit;
}
