import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Circle3.frm — draws a parametric circle
/// (x = R*cos(t), y = R*sin(t)) with adjustable X/Y scaling and rotation,
/// demonstrating how scaling transforms a circle into an ellipse and how
/// rotation tilts it.
class Circle3Demo extends StatefulWidget {
  const Circle3Demo({super.key});

  static const _defaultTMin = 0.0;
  static const _defaultTMax = 2 * pi;
  static const _defaultDt = 0.1;
  static const _defaultXScale = 2.0;
  static const _defaultYScale = 1.0;
  static const _defaultTheta = 30.0;

  static const _tMinRange = 0.0;
  static const _tMaxRange = 4 * pi;
  static const _dtMin = 0.01;
  static const _dtMax = 1.0;
  static const _scaleMin = 0.1;
  static const _scaleMax = 5.0;
  static const _thetaMin = 0.0;
  static const _thetaMax = 360.0;
  static const _thetaDivisions = 360;
  static const _dtDivisions = 99;
  static const _scaleDivisions = 49;

  static const _radiusFraction = 0.45;
  static const _canvasFlex = 3;
  static const _controlsFlex = 2;

  @override
  State<Circle3Demo> createState() => _Circle3DemoState();
}

class _Circle3DemoState extends State<Circle3Demo> {
  double _tMin = Circle3Demo._defaultTMin;
  double _tMax = Circle3Demo._defaultTMax;
  double _dt = Circle3Demo._defaultDt;
  double _xScale = Circle3Demo._defaultXScale;
  double _yScale = Circle3Demo._defaultYScale;
  double _theta = Circle3Demo._defaultTheta;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 11: Curves - Scaled & Rotated Circle'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: Circle3Demo._canvasFlex, child: _buildCanvas()),
        const SizedBox(width: 16),
        Expanded(flex: Circle3Demo._controlsFlex, child: _buildControls()),
      ],
    ),
  );

  Widget _buildCanvas() => AspectRatio(
    aspectRatio: 1.0,
    child: CustomPaint(
      size: Size.infinite,
      painter: _Circle3Painter(
        tMin: _tMin,
        tMax: _tMax,
        dt: _dt,
        xScale: _xScale,
        yScale: _yScale,
        thetaDegrees: _theta,
      ),
    ),
  );

  Widget _buildControls() => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SliderControl(
          label: 't min',
          value: _tMin,
          min: Circle3Demo._tMinRange,
          max: Circle3Demo._tMaxRange,
          displayValue: _tMin.toStringAsFixed(2),
          onChanged: (v) => setState(() => _tMin = v),
        ),
        SliderControl(
          label: 't max',
          value: _tMax,
          min: Circle3Demo._tMinRange,
          max: Circle3Demo._tMaxRange,
          displayValue: _tMax.toStringAsFixed(2),
          onChanged: (v) => setState(() => _tMax = v),
        ),
        SliderControl(
          label: 'dt',
          value: _dt,
          min: Circle3Demo._dtMin,
          max: Circle3Demo._dtMax,
          divisions: Circle3Demo._dtDivisions,
          displayValue: _dt.toStringAsFixed(2),
          onChanged: (v) => setState(() => _dt = v),
        ),
        SliderControl(
          label: 'X Scale',
          value: _xScale,
          min: Circle3Demo._scaleMin,
          max: Circle3Demo._scaleMax,
          divisions: Circle3Demo._scaleDivisions,
          displayValue: _xScale.toStringAsFixed(1),
          onChanged: (v) => setState(() => _xScale = v),
        ),
        SliderControl(
          label: 'Y Scale',
          value: _yScale,
          min: Circle3Demo._scaleMin,
          max: Circle3Demo._scaleMax,
          divisions: Circle3Demo._scaleDivisions,
          displayValue: _yScale.toStringAsFixed(1),
          onChanged: (v) => setState(() => _yScale = v),
        ),
        SliderControl(
          label: 'Theta',
          value: _theta,
          min: Circle3Demo._thetaMin,
          max: Circle3Demo._thetaMax,
          divisions: Circle3Demo._thetaDivisions,
          displayValue: '${_theta.toStringAsFixed(0)}°',
          onChanged: (v) => setState(() => _theta = v),
        ),
      ],
    ),
  );
}

class _Circle3Painter extends CustomPainter {
  static const _strokeWidth = 2.0;
  static const _axisStrokeWidth = 0.5;
  static const _axisColor = Color(0xFFBDBDBD);
  static const _curveColor = Color(0xFF1565C0);
  static const _degreesToRadians = pi / 180.0;

  final double tMin;
  final double tMax;
  final double dt;
  final double xScale;
  final double yScale;
  final double thetaDegrees;

  _Circle3Painter({
    required this.tMin,
    required this.tMax,
    required this.dt,
    required this.xScale,
    required this.yScale,
    required this.thetaDegrees,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    _drawAxes(canvas, size, cx, cy);

    if (tMax <= tMin || dt <= 0) return;

    final maxScale = max(xScale, yScale);
    final radius = min(size.width, size.height) *
        Circle3Demo._radiusFraction /
        maxScale;
    final thetaRad = thetaDegrees * _degreesToRadians;
    final sinTheta = sin(thetaRad);
    final cosTheta = cos(thetaRad);

    final path = Path();
    var first = true;
    var t = tMin;

    while (t < tMax) {
      final point = _transformedPoint(
        t, radius, cx, cy, sinTheta, cosTheta,
      );
      if (first) {
        path.moveTo(point.dx, point.dy);
        first = false;
      } else {
        path.lineTo(point.dx, point.dy);
      }
      t += dt;
    }

    // Draw final point at exactly tMax.
    final endPoint = _transformedPoint(
      tMax, radius, cx, cy, sinTheta, cosTheta,
    );
    path.lineTo(endPoint.dx, endPoint.dy);

    final paint = Paint()
      ..color = _curveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  Offset _transformedPoint(
    double t,
    double radius,
    double cx,
    double cy,
    double sinTheta,
    double cosTheta,
  ) {
    final rawX = xScale * radius * cos(t);
    final rawY = yScale * radius * sin(t);
    return Offset(
      cx + rawX * cosTheta - rawY * sinTheta,
      cy + rawX * sinTheta + rawY * cosTheta,
    );
  }

  void _drawAxes(Canvas canvas, Size size, double cx, double cy) {
    final axisPaint = Paint()
      ..color = _axisColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _axisStrokeWidth;

    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), axisPaint);
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), axisPaint);
  }

  @override
  bool shouldRepaint(covariant _Circle3Painter oldDelegate) =>
      tMin != oldDelegate.tMin ||
      tMax != oldDelegate.tMax ||
      dt != oldDelegate.dt ||
      xScale != oldDelegate.xScale ||
      yScale != oldDelegate.yScale ||
      thetaDegrees != oldDelegate.thetaDegrees;
}
