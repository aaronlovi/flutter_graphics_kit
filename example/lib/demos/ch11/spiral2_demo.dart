import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Spiral2.frm — draws a parametric spiral curve
/// X(t) = 7*t^2*cos(t), Y(t) = -7*t^2*sin(t) with adjustable t range,
/// step size dt, independent X/Y scaling, and rotation angle theta.
/// Demonstrates how scaling and rotation transform a parametric curve.
class Spiral2Demo extends StatefulWidget {
  static const title = 'Chapter 11: Curves - Parametric Spiral';

  static const _defaultTMin = 0.0;
  static const _defaultTMax = 7 * pi;
  static const _defaultDt = 0.1;
  static const _defaultXScale = 1.0;
  static const _defaultYScale = 0.5;
  static const _defaultTheta = 30.0;

  static const _tMinRange = 0.0;
  static const _tMaxRange = 10 * pi;
  static const _tDivisions = 200;
  static const _dtMin = 0.01;
  static const _dtMax = 1.0;
  static const _dtDivisions = 99;
  static const _scaleMin = 0.1;
  static const _scaleMax = 3.0;
  static const _scaleDivisions = 29;
  static const _thetaMin = -180.0;
  static const _thetaMax = 180.0;
  static const _thetaDivisions = 360;

  static const _strokeWidth = 1.5;
  static const _curveColor = Color(0xFF1565C0);
  static const _controlPanelWidth = 220.0;

  /// Amplitude factor from the VB6 parametric functions.
  static const _amplitude = 7.0;

  /// Degrees-to-radians conversion factor.
  static const _degreesToRadians = pi / 180;

  /// Fraction of canvas to use (leaving a margin).
  static const _marginFraction = 0.9;

  /// Epsilon for near-zero extent detection.
  static const _extentEpsilon = 1e-10;

  const Spiral2Demo({super.key});

  @override
  State<Spiral2Demo> createState() => _Spiral2DemoState();
}

class _Spiral2DemoState extends State<Spiral2Demo> {
  double _tMin = Spiral2Demo._defaultTMin;
  double _tMax = Spiral2Demo._defaultTMax;
  double _dt = Spiral2Demo._defaultDt;
  double _xScale = Spiral2Demo._defaultXScale;
  double _yScale = Spiral2Demo._defaultYScale;
  double _theta = Spiral2Demo._defaultTheta;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Spiral2Demo.title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: Spiral2Demo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SliderControl(
              label: 't min',
              value: _tMin,
              min: Spiral2Demo._tMinRange,
              max: Spiral2Demo._tMaxRange,
              divisions: Spiral2Demo._tDivisions,
              displayValue: _tMin.toStringAsFixed(2),
              onChanged: (v) => setState(() => _tMin = v),
            ),
            SliderControl(
              label: 't max',
              value: _tMax,
              min: Spiral2Demo._tMinRange,
              max: Spiral2Demo._tMaxRange,
              divisions: Spiral2Demo._tDivisions,
              displayValue: _tMax.toStringAsFixed(2),
              onChanged: (v) => setState(() => _tMax = v),
            ),
            SliderControl(
              label: 'dt',
              value: _dt,
              min: Spiral2Demo._dtMin,
              max: Spiral2Demo._dtMax,
              divisions: Spiral2Demo._dtDivisions,
              displayValue: _dt.toStringAsFixed(2),
              onChanged: (v) => setState(() => _dt = v),
            ),
            const SizedBox(height: 8),
            SliderControl(
              label: 'X Scale',
              value: _xScale,
              min: Spiral2Demo._scaleMin,
              max: Spiral2Demo._scaleMax,
              divisions: Spiral2Demo._scaleDivisions,
              displayValue: _xScale.toStringAsFixed(1),
              onChanged: (v) => setState(() => _xScale = v),
            ),
            SliderControl(
              label: 'Y Scale',
              value: _yScale,
              min: Spiral2Demo._scaleMin,
              max: Spiral2Demo._scaleMax,
              divisions: Spiral2Demo._scaleDivisions,
              displayValue: _yScale.toStringAsFixed(1),
              onChanged: (v) => setState(() => _yScale = v),
            ),
            const SizedBox(height: 8),
            SliderControl(
              label: 'Theta',
              value: _theta,
              min: Spiral2Demo._thetaMin,
              max: Spiral2Demo._thetaMax,
              divisions: Spiral2Demo._thetaDivisions,
              displayValue: '${_theta.toStringAsFixed(0)}\u00B0',
              onChanged: (v) => setState(() => _theta = v),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => CustomPaint(
      size: Size(constraints.maxWidth, constraints.maxHeight),
      painter: _SpiralPainter(
        tMin: _tMin,
        tMax: _tMax,
        dt: _dt,
        xScale: _xScale,
        yScale: _yScale,
        thetaDegrees: _theta,
      ),
    ),
  );
}

class _SpiralPainter extends CustomPainter {
  final double tMin;
  final double tMax;
  final double dt;
  final double xScale;
  final double yScale;
  final double thetaDegrees;

  _SpiralPainter({
    required this.tMin,
    required this.tMax,
    required this.dt,
    required this.xScale,
    required this.yScale,
    required this.thetaDegrees,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (tMin >= tMax) return;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final thetaRad = thetaDegrees * Spiral2Demo._degreesToRadians;
    final cosTheta = cos(thetaRad);
    final sinTheta = sin(thetaRad);

    // Compute the maximum extent of the curve to auto-fit within the canvas.
    final fitScale = _computeFitScale(size, cosTheta, sinTheta);

    final path = Path();
    var first = true;

    var t = tMin;
    while (t <= tMax) {
      final rawX = xScale * _curveX(t) * fitScale;
      final rawY = yScale * _curveY(t) * fitScale;
      final px = cx + rawX * cosTheta - rawY * sinTheta;
      final py = cy + rawX * sinTheta + rawY * cosTheta;

      if (first) {
        path.moveTo(px, py);
        first = false;
      } else {
        path.lineTo(px, py);
      }
      t += dt;
    }

    // Ensure the final point at tMax is included.
    if (t - dt < tMax) {
      final rawX = xScale * _curveX(tMax) * fitScale;
      final rawY = yScale * _curveY(tMax) * fitScale;
      path.lineTo(
        cx + rawX * cosTheta - rawY * sinTheta,
        cy + rawX * sinTheta + rawY * cosTheta,
      );
    }

    final paint = Paint()
      ..color = Spiral2Demo._curveColor
      ..strokeWidth = Spiral2Demo._strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  /// The parametric X function: 7 * t^2 * cos(t).
  double _curveX(double t) => Spiral2Demo._amplitude * t * t * cos(t);

  /// The parametric Y function: -7 * t^2 * sin(t).
  double _curveY(double t) => -Spiral2Demo._amplitude * t * t * sin(t);

  /// Computes a uniform scale factor that fits the entire rotated and scaled
  /// curve within the canvas, using a margin fraction.
  double _computeFitScale(Size size, double cosTheta, double sinTheta) {
    var maxExtent = 0.0;

    var t = tMin;
    while (t <= tMax) {
      final rawX = xScale * _curveX(t);
      final rawY = yScale * _curveY(t);
      final px = (rawX * cosTheta - rawY * sinTheta).abs();
      final py = (rawX * sinTheta + rawY * cosTheta).abs();
      if (px > maxExtent) maxExtent = px;
      if (py > maxExtent) maxExtent = py;
      t += dt;
    }

    // Also check tMax.
    final rawX = xScale * _curveX(tMax);
    final rawY = yScale * _curveY(tMax);
    final px = (rawX * cosTheta - rawY * sinTheta).abs();
    final py = (rawX * sinTheta + rawY * cosTheta).abs();
    if (px > maxExtent) maxExtent = px;
    if (py > maxExtent) maxExtent = py;

    if (maxExtent < Spiral2Demo._extentEpsilon) return 1.0;

    final halfSize = size.shortestSide / 2 * Spiral2Demo._marginFraction;
    return halfSize / maxExtent;
  }

  @override
  bool shouldRepaint(_SpiralPainter oldDelegate) =>
      oldDelegate.tMin != tMin ||
      oldDelegate.tMax != tMax ||
      oldDelegate.dt != dt ||
      oldDelegate.xScale != xScale ||
      oldDelegate.yScale != yScale ||
      oldDelegate.thetaDegrees != thetaDegrees;
}
