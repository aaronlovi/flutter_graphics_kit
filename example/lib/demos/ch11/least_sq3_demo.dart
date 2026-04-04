import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/LeastSq3.frm — polynomial least-squares
/// curve fitting. The user clicks to place data points, selects a polynomial
/// degree, and presses "Fit Curve" to compute and draw the best-fit polynomial.
class LeastSq3Demo extends StatefulWidget {
  /// Title for the demo registry.
  static const title = 'Chapter 11: Least Squares - Polynomial Fit';

  static const _minDegree = 1;
  static const _maxDegree = 10;
  static const _defaultDegree = 4;
  static const _pointRadius = 4.0;
  static const _curveStrokeWidth = 2.0;
  static const _pointColor = Color(0xFF000000);
  static const _curveColor = Color(0xFF2196F3);
  static const _axisColor = Color(0xFFBDBDBD);
  static const _axisStrokeWidth = 1.0;
  static const _minPointsForFit = 2;
  static const _curveSampleStep = 1.0;
  static const _coefficientFontSize = 13.0;
  static const _noSolutionFontSize = 14.0;
  static const _controlPanelWidth = 260.0;
  static const _coefficientPrecision = 6;

  const LeastSq3Demo({super.key});

  @override
  State<LeastSq3Demo> createState() => _LeastSq3DemoState();
}

class _LeastSq3DemoState extends State<LeastSq3Demo> {
  final _points = <Offset>[];
  int _degree = LeastSq3Demo._defaultDegree;
  PolynomialFit? _fit;
  bool _noSolution = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(LeastSq3Demo.title)),
    body: Row(
      children: [
        Expanded(child: _buildCanvas()),
        SizedBox(width: LeastSq3Demo._controlPanelWidth, child: _buildControls()),
      ],
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => GestureDetector(
      onTapDown: (details) => _addPoint(details.localPosition),
      child: CustomPaint(
        size: Size(constraints.maxWidth, constraints.maxHeight),
        painter: _LeastSq3Painter(
          points: _points,
          fit: _fit,
          canvasWidth: constraints.maxWidth,
        ),
      ),
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SliderControl(
          label: 'Degree',
          value: _degree.toDouble(),
          min: LeastSq3Demo._minDegree.toDouble(),
          max: LeastSq3Demo._maxDegree.toDouble(),
          divisions: LeastSq3Demo._maxDegree - LeastSq3Demo._minDegree,
          displayValue: '$_degree',
          onChanged: (v) => setState(() {
            _degree = v.round();
            _fit = null;
            _noSolution = false;
          }),
        ),
        const SizedBox(height: 12),
        Text('Points: ${_points.length}'),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _canFit ? _fitCurve : null,
          child: const Text('Fit Curve'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _points.isNotEmpty ? _clear : null,
          child: const Text('Clear'),
        ),
        const SizedBox(height: 16),
        if (_noSolution)
          const Text(
            'No solution — points may be collinear or coincident.',
            style: TextStyle(
              color: Colors.red,
              fontSize: LeastSq3Demo._noSolutionFontSize,
            ),
          ),
        if (_fit != null) _buildCoefficients(),
      ],
    ),
  );

  Widget _buildCoefficients() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Coefficients:', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      for (var i = 0; i < _fit!.coefficients.length; i++)
        Text(
          'a$i = ${_fit!.coefficients[i].toStringAsFixed(LeastSq3Demo._coefficientPrecision)}',
          style: const TextStyle(
            fontFamily: 'Consolas',
            fontSize: LeastSq3Demo._coefficientFontSize,
          ),
        ),
    ],
  );

  bool get _canFit => _points.length >= LeastSq3Demo._minPointsForFit;

  void _addPoint(Offset position) {
    setState(() {
      _points.add(position);
      _fit = null;
      _noSolution = false;
    });
  }

  void _fitCurve() {
    // Clamp degree to be less than the number of points.
    var degree = _degree;
    if (degree >= _points.length) {
      degree = _points.length - 1;
    }

    final xs = _points.map((p) => p.dx).toList();
    final ys = _points.map((p) => p.dy).toList();

    final fit = polynomialLeastSquares(xs: xs, ys: ys, degree: degree);

    setState(() {
      if (fit != null) {
        _fit = fit;
        _noSolution = false;
        _degree = degree;
      } else {
        _fit = null;
        _noSolution = true;
      }
    });
  }

  void _clear() {
    setState(() {
      _points.clear();
      _fit = null;
      _noSolution = false;
    });
  }
}

class _LeastSq3Painter extends CustomPainter {
  final List<Offset> points;
  final PolynomialFit? fit;
  final double canvasWidth;

  _LeastSq3Painter({
    required this.points,
    required this.fit,
    required this.canvasWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawAxes(canvas, size);
    _drawPoints(canvas);
    if (fit != null && points.length >= LeastSq3Demo._minPointsForFit) {
      _drawCurve(canvas, size);
    }
  }

  @override
  bool shouldRepaint(_LeastSq3Painter oldDelegate) =>
      points != oldDelegate.points ||
      fit != oldDelegate.fit ||
      canvasWidth != oldDelegate.canvasWidth;

  void _drawAxes(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = LeastSq3Demo._axisColor
      ..strokeWidth = LeastSq3Demo._axisStrokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawRect(Offset.zero & size, paint);
  }

  void _drawPoints(Canvas canvas) {
    final paint = Paint()..color = LeastSq3Demo._pointColor;

    for (final point in points) {
      canvas.drawCircle(point, LeastSq3Demo._pointRadius, paint);
    }
  }

  void _drawCurve(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final xs = points.map((p) => p.dx).toList()..sort();
    final xMin = xs.first;
    final xMax = xs.last;
    if (xMin == xMax) return;

    final path = Path();
    var first = true;
    var x = xMin;

    while (x <= xMax) {
      final y = fit!.evaluate(x);
      if (first) {
        path.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
      }
      x += LeastSq3Demo._curveSampleStep;
    }

    // Ensure we reach the last point exactly.
    final yEnd = fit!.evaluate(xMax);
    path.lineTo(xMax, yEnd);

    final paint = Paint()
      ..color = LeastSq3Demo._curveColor
      ..strokeWidth = LeastSq3Demo._curveStrokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, paint);
  }
}
