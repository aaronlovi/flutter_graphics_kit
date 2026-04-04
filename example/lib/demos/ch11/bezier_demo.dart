import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Bezier.frm — interactive cubic Bezier curve
/// with draggable control points and adjustable parametric step size.
///
/// The four control points define a cubic Bezier: points 0 and 3 are the
/// endpoints; points 1 and 2 are the control handles. The curve is drawn by
/// evaluating the parametric cubic polynomial at increments of dt from t=0
/// to t=1. Dotted lines connect the control points when the overlay is enabled.
class BezierDemo extends StatefulWidget {
  static const title = 'Chapter 11: Curves - Bezier';

  static const _controlPanelWidth = 220.0;
  static const _defaultDt = 0.01;
  static const _minDt = 0.001;
  static const _maxDt = 0.2;
  static const _curveColor = Color(0xFF1565C0);
  static const _controlPointColor = Color(0xFF000000);
  static const _handleLineColor = Color(0xFF888888);
  static const _curveStrokeWidth = 2.0;
  static const _handleLineStrokeWidth = 1.0;
  static const _controlPointRadius = 5.0;
  static const _hitTestRadius = 12.0;
  static const _dtDisplayPrecision = 3;

  /// Initial control point positions as fractions of the canvas size.
  static const _initialFractions = [
    (x: 0.4, y: 0.8), // endpoint 1
    (x: 0.1, y: 0.3), // control point 1
    (x: 0.8, y: 0.2), // control point 2
    (x: 0.6, y: 0.7), // endpoint 2
  ];
  static const _pointCount = 4;

  const BezierDemo({super.key});

  @override
  State<BezierDemo> createState() => _BezierDemoState();
}

class _BezierDemoState extends State<BezierDemo> {
  double _dt = BezierDemo._defaultDt;
  bool _showControlPoints = true;
  int _draggingIndex = -1;

  /// Control point positions in canvas coordinates, initialized on first
  /// layout via [_ensurePointsInitialized].
  List<Offset>? _points;
  Size? _lastCanvasSize;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(BezierDemo.title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: BezierDemo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SliderControl(
            label: 'dt',
            value: _dt,
            min: BezierDemo._minDt,
            max: BezierDemo._maxDt,
            displayValue: _dt.toStringAsFixed(BezierDemo._dtDisplayPrecision),
            onChanged: (v) => setState(() => _dt = v),
          ),
          const SizedBox(height: 8),
          _buildShowControlPointsCheckbox(),
        ],
      ),
    ),
  );

  Widget _buildShowControlPointsCheckbox() => Row(
    children: [
      Checkbox(
        value: _showControlPoints,
        onChanged: (v) => setState(() => _showControlPoints = v ?? true),
      ),
      const Text('Show Control Points'),
    ],
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) {
      final size = Size(constraints.maxWidth, constraints.maxHeight);
      _ensurePointsInitialized(size);
      return GestureDetector(
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        child: CustomPaint(
          size: size,
          painter: _BezierPainter(
            points: _points!,
            dt: _dt,
            showControlPoints: _showControlPoints,
          ),
        ),
      );
    },
  );

  /// Initializes control points on first layout or rescales them when the
  /// canvas size changes.
  void _ensurePointsInitialized(Size size) {
    if (_points == null) {
      _points = [
        for (final f in BezierDemo._initialFractions)
          Offset(f.x * size.width, f.y * size.height),
      ];
      _lastCanvasSize = size;
      return;
    }
    if (_lastCanvasSize != null && _lastCanvasSize != size) {
      final sx = size.width / _lastCanvasSize!.width;
      final sy = size.height / _lastCanvasSize!.height;
      _points = [
        for (final p in _points!) Offset(p.dx * sx, p.dy * sy),
      ];
      _lastCanvasSize = size;
    }
  }

  void _onPanStart(DragStartDetails details) {
    final pos = details.localPosition;
    for (var i = 0; i < BezierDemo._pointCount; i++) {
      if ((pos - _points![i]).distance <= BezierDemo._hitTestRadius) {
        _draggingIndex = i;
        return;
      }
    }
    _draggingIndex = -1;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_draggingIndex < 0) return;
    setState(() {
      _points![_draggingIndex] = details.localPosition;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    _draggingIndex = -1;
  }
}

class _BezierPainter extends CustomPainter {
  final List<Offset> points;
  final double dt;
  final bool showControlPoints;

  _BezierPainter({
    required this.points,
    required this.dt,
    required this.showControlPoints,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawCurve(canvas);
    if (showControlPoints) {
      _drawHandleLines(canvas);
      _drawControlPoints(canvas);
    }
  }

  void _drawCurve(Canvas canvas) {
    final coeffs = _computeCoefficients();
    final path = Path();
    path.moveTo(
      _evalCubic(coeffs.ax, coeffs.bx, coeffs.cx, coeffs.dx, 0),
      _evalCubic(coeffs.ay, coeffs.by, coeffs.cy, coeffs.dy, 0),
    );

    var t = dt;
    while (t < 1.0) {
      path.lineTo(
        _evalCubic(coeffs.ax, coeffs.bx, coeffs.cx, coeffs.dx, t),
        _evalCubic(coeffs.ay, coeffs.by, coeffs.cy, coeffs.dy, t),
      );
      t += dt;
    }
    // Always include the final endpoint at t=1.
    path.lineTo(
      _evalCubic(coeffs.ax, coeffs.bx, coeffs.cx, coeffs.dx, 1),
      _evalCubic(coeffs.ay, coeffs.by, coeffs.cy, coeffs.dy, 1),
    );

    final paint = Paint()
      ..color = BezierDemo._curveColor
      ..strokeWidth = BezierDemo._curveStrokeWidth
      ..style = PaintingStyle.stroke
      ..strokeJoin = ui.StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  void _drawHandleLines(Canvas canvas) {
    final handlePath = Path()
      ..moveTo(points[0].dx, points[0].dy)
      ..lineTo(points[1].dx, points[1].dy)
      ..lineTo(points[2].dx, points[2].dy)
      ..lineTo(points[3].dx, points[3].dy);

    final dashedPath = handlePath.dashed(DashPattern.dot);
    final paint = Paint()
      ..color = BezierDemo._handleLineColor
      ..strokeWidth = BezierDemo._handleLineStrokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawPath(dashedPath, paint);
  }

  void _drawControlPoints(Canvas canvas) {
    final paint = Paint()..color = BezierDemo._controlPointColor;
    for (final p in points) {
      canvas.drawCircle(p, BezierDemo._controlPointRadius, paint);
    }
  }

  /// Computes the cubic polynomial coefficients for the Bezier curve.
  ///
  /// Uses the standard cubic Bezier formulation:
  ///   B(t) = (1-t)^3 * P0 + 3(1-t)^2*t * P1 + 3(1-t)*t^2 * P2 + t^3 * P3
  ///
  /// Expanded into At^3 + Bt^2 + Ct + D form matching the VB6 source.
  _BezierCoefficients _computeCoefficients() {
    final ex1 = points[0].dx;
    final ey1 = points[0].dy;
    final x1 = points[1].dx;
    final y1 = points[1].dy;
    final x2 = points[2].dx;
    final y2 = points[2].dy;
    final ex2 = points[3].dx;
    final ey2 = points[3].dy;

    return _BezierCoefficients(
      ax: ex2 - ex1 - 3 * x2 + 3 * x1,
      bx: 3 * ex1 - 6 * x1 + 3 * x2,
      cx: -3 * ex1 + 3 * x1,
      dx: ex1,
      ay: ey2 - ey1 - 3 * y2 + 3 * y1,
      by: 3 * ey1 - 6 * y1 + 3 * y2,
      cy: -3 * ey1 + 3 * y1,
      dy: ey1,
    );
  }

  /// Evaluates a cubic polynomial at + bt^2 + ct + d.
  double _evalCubic(double a, double b, double c, double d, double t) =>
      a * t * t * t + b * t * t + c * t + d;

  @override
  bool shouldRepaint(_BezierPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.dt != dt ||
      oldDelegate.showControlPoints != showControlPoints;
}

class _BezierCoefficients {
  final double ax, bx, cx, dx;
  final double ay, by, cy, dy;

  const _BezierCoefficients({
    required this.ax,
    required this.bx,
    required this.cx,
    required this.dx,
    required this.ay,
    required this.by,
    required this.cy,
    required this.dy,
  });
}
