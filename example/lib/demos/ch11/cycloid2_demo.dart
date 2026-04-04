import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Cycloid2.frm -- parametric epitrochoid curve
/// with adjustable parameter range, step size, x/y scaling, and rotation.
///
/// The curve is defined by the parametric equations:
///   X(t) = (27*cos(t) + 15*cos(t*20/7)) / 42
///   Y(t) = (27*sin(t) + 15*sin(t*20/7)) / 42
/// scaled to the canvas, with independent x/y scale and a rotation angle.
class Cycloid2Demo extends StatefulWidget {
  static const title = 'Chapter 11: Curves - Cycloid 2';

  // --- Parametric curve coefficients ---
  static const _primaryAmplitude = 27.0;
  static const _secondaryAmplitude = 15.0;
  static const _frequencyRatio = 20.0 / 7.0;
  static const _amplitudeDivisor = 42.0;

  // --- t parameter defaults and bounds ---
  static const _defaultTMin = 0.0;
  static const _defaultTMax = 43.98; // 14 * pi
  static const _tMinBound = 0.0;
  static const _tMaxBound = 100.0;

  static const _defaultDt = 0.1;
  static const _dtMin = 0.01;
  static const _dtMax = 1.0;

  // --- Scale defaults and bounds ---
  static const _defaultXScale = 0.5;
  static const _defaultYScale = 1.0;
  static const _scaleMin = 0.1;
  static const _scaleMax = 3.0;

  // --- Rotation defaults and bounds ---
  static const _defaultTheta = 30.0;
  static const _thetaMin = 0.0;
  static const _thetaMax = 360.0;

  // --- Drawing ---
  static const _strokeWidth = 1.5;
  static const _curveColor = Color(0xFF1565C0);

  /// Canvas fill fraction used to size the curve within the available area.
  static const _canvasFillFraction = 0.85;

  /// Degrees-to-radians conversion factor.
  static const _degreesToRadians = pi / 180;

  const Cycloid2Demo({super.key});

  @override
  State<Cycloid2Demo> createState() => _Cycloid2DemoState();
}

class _Cycloid2DemoState extends State<Cycloid2Demo> {
  double _tMin = Cycloid2Demo._defaultTMin;
  double _tMax = Cycloid2Demo._defaultTMax;
  double _dt = Cycloid2Demo._defaultDt;
  double _xScale = Cycloid2Demo._defaultXScale;
  double _yScale = Cycloid2Demo._defaultYScale;
  double _theta = Cycloid2Demo._defaultTheta;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Cycloid2Demo.title)),
    body: Column(
      children: [
        _buildControls(),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: CustomPaint(
                painter: _CycloidPainter(
                  tMin: _tMin,
                  tMax: _tMax,
                  dt: _dt,
                  xScale: _xScale,
                  yScale: _yScale,
                  thetaDegrees: _theta,
                ),
                size: Size.infinite,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: SliderControl(
                label: 't min',
                value: _tMin,
                min: Cycloid2Demo._tMinBound,
                max: _tMax - Cycloid2Demo._defaultDt,
                displayValue: _tMin.toStringAsFixed(2),
                onChanged: (v) => setState(() => _tMin = v),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SliderControl(
                label: 't max',
                value: _tMax,
                min: _tMin + Cycloid2Demo._defaultDt,
                max: Cycloid2Demo._tMaxBound,
                displayValue: _tMax.toStringAsFixed(2),
                onChanged: (v) => setState(() => _tMax = v),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SliderControl(
                label: 'dt',
                value: _dt,
                min: Cycloid2Demo._dtMin,
                max: Cycloid2Demo._dtMax,
                displayValue: _dt.toStringAsFixed(2),
                onChanged: (v) => setState(() => _dt = v),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: SliderControl(
                label: 'X Scale',
                value: _xScale,
                min: Cycloid2Demo._scaleMin,
                max: Cycloid2Demo._scaleMax,
                displayValue: _xScale.toStringAsFixed(2),
                onChanged: (v) => setState(() => _xScale = v),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SliderControl(
                label: 'Y Scale',
                value: _yScale,
                min: Cycloid2Demo._scaleMin,
                max: Cycloid2Demo._scaleMax,
                displayValue: _yScale.toStringAsFixed(2),
                onChanged: (v) => setState(() => _yScale = v),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SliderControl(
                label: 'Theta',
                value: _theta,
                min: Cycloid2Demo._thetaMin,
                max: Cycloid2Demo._thetaMax,
                displayValue: '${_theta.toStringAsFixed(0)}\u00B0',
                onChanged: (v) => setState(() => _theta = v),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _CycloidPainter extends CustomPainter {
  final double tMin;
  final double tMax;
  final double dt;
  final double xScale;
  final double yScale;
  final double thetaDegrees;

  const _CycloidPainter({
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
    final halfSize =
        min(size.width, size.height) * Cycloid2Demo._canvasFillFraction / 2;

    final thetaRad = thetaDegrees * Cycloid2Demo._degreesToRadians;
    final sinTheta = sin(thetaRad);
    final cosTheta = cos(thetaRad);

    final path = Path();
    var first = true;

    for (var t = tMin; t <= tMax; t += dt) {
      final rawX = _curveX(t) * xScale;
      final rawY = _curveY(t) * yScale;

      // Rotate and scale to canvas.
      final px = cx + (rawX * cosTheta - rawY * sinTheta) * halfSize;
      final py = cy + (rawX * sinTheta + rawY * cosTheta) * halfSize;

      if (first) {
        path.moveTo(px, py);
        first = false;
      } else {
        path.lineTo(px, py);
      }
    }

    // Ensure the final point at tMax is included.
    if (!first) {
      final rawX = _curveX(tMax) * xScale;
      final rawY = _curveY(tMax) * yScale;
      final px = cx + (rawX * cosTheta - rawY * sinTheta) * halfSize;
      final py = cy + (rawX * sinTheta + rawY * cosTheta) * halfSize;
      path.lineTo(px, py);
    }

    final paint = Paint()
      ..color = Cycloid2Demo._curveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = Cycloid2Demo._strokeWidth;

    canvas.drawPath(path, paint);
  }

  /// Parametric X(t): normalized to [-1, 1] range.
  double _curveX(double t) =>
      (Cycloid2Demo._primaryAmplitude * cos(t) +
          Cycloid2Demo._secondaryAmplitude *
              cos(t * Cycloid2Demo._frequencyRatio)) /
      Cycloid2Demo._amplitudeDivisor;

  /// Parametric Y(t): normalized to [-1, 1] range.
  double _curveY(double t) =>
      (Cycloid2Demo._primaryAmplitude * sin(t) +
          Cycloid2Demo._secondaryAmplitude *
              sin(t * Cycloid2Demo._frequencyRatio)) /
      Cycloid2Demo._amplitudeDivisor;

  @override
  bool shouldRepaint(covariant _CycloidPainter oldDelegate) =>
      tMin != oldDelegate.tMin ||
      tMax != oldDelegate.tMax ||
      dt != oldDelegate.dt ||
      xScale != oldDelegate.xScale ||
      yScale != oldDelegate.yScale ||
      thetaDegrees != oldDelegate.thetaDegrees;
}
