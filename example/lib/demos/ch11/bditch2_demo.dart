/// Replicates vb_reference/Ch11/Bditch2.frm — Lissajous curve with
/// adjustable parametric range, step size, x/y scale, and rotation.
///
/// The VB6 original draws X(t) = sin(4t), Y(t) = sin(5t) scaled and
/// rotated by theta. This port replaces the text fields with sliders
/// and renders via CustomPaint.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Demonstrates parametric Lissajous curves with scale and rotation controls.
class Bditch2Demo extends StatefulWidget {
  const Bditch2Demo({super.key});

  /// Title shown in the app bar.
  static const title = 'Chapter 11: Curves - Lissajous (Bditch2)';

  // --- parametric function frequency constants ---
  static const double xFrequency = 4.0;
  static const double yFrequency = 5.0;

  // --- slider defaults ---
  static const double defaultTMin = 0.0;
  static const double defaultTMax = 6.28;
  static const double defaultDt = 0.01;
  static const double defaultXScale = 0.5;
  static const double defaultYScale = 1.0;
  static const double defaultTheta = 30.0;

  // --- slider ranges ---
  static const double tMinMin = 0.0;
  static const double tMinMax = 6.0;
  static const double tMaxMin = 0.5;
  static const double tMaxMax = 12.57;
  static const double dtMin = 0.005;
  static const double dtMax = 0.5;
  static const double scaleMin = 0.1;
  static const double scaleMax = 3.0;
  static const double thetaMin = 0.0;
  static const double thetaMax = 360.0;

  // --- slider divisions ---
  static const int tDivisions = 100;
  static const int dtDivisions = 99;
  static const int scaleDivisions = 58;
  static const int thetaDivisions = 360;

  // --- drawing ---
  static const double strokeWidth = 1.5;
  static const Color curveColor = Color(0xFF2196F3);
  static const double controlPanelWidth = 260.0;
  static const double degreesToRadians = pi / 180.0;

  @override
  State<Bditch2Demo> createState() => _Bditch2DemoState();
}

class _Bditch2DemoState extends State<Bditch2Demo> {
  double _tMin = Bditch2Demo.defaultTMin;
  double _tMax = Bditch2Demo.defaultTMax;
  double _dt = Bditch2Demo.defaultDt;
  double _xScale = Bditch2Demo.defaultXScale;
  double _yScale = Bditch2Demo.defaultYScale;
  double _thetaDegrees = Bditch2Demo.defaultTheta;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Bditch2Demo.title)),
    body: Row(
      children: [
        SizedBox(
          width: Bditch2Demo.controlPanelWidth,
          child: _buildControlPanel(),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: CustomPaint(
              painter: _LissajousPainter(
                tMin: _tMin,
                tMax: _tMax,
                dt: _dt,
                xScale: _xScale,
                yScale: _yScale,
                thetaRadians: _thetaDegrees * Bditch2Demo.degreesToRadians,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildControlPanel() => ListView(
    padding: const EdgeInsets.all(12.0),
    children: [
      SliderControl(
        label: 't min',
        value: _tMin,
        min: Bditch2Demo.tMinMin,
        max: Bditch2Demo.tMinMax,
        divisions: Bditch2Demo.tDivisions,
        displayValue: _tMin.toStringAsFixed(2),
        onChanged: (v) => setState(() => _tMin = v),
      ),
      SliderControl(
        label: 't max',
        value: _tMax,
        min: Bditch2Demo.tMaxMin,
        max: Bditch2Demo.tMaxMax,
        divisions: Bditch2Demo.tDivisions,
        displayValue: _tMax.toStringAsFixed(2),
        onChanged: (v) => setState(() => _tMax = v),
      ),
      SliderControl(
        label: 'dt',
        value: _dt,
        min: Bditch2Demo.dtMin,
        max: Bditch2Demo.dtMax,
        divisions: Bditch2Demo.dtDivisions,
        displayValue: _dt.toStringAsFixed(3),
        onChanged: (v) => setState(() => _dt = v),
      ),
      SliderControl(
        label: 'X Scale',
        value: _xScale,
        min: Bditch2Demo.scaleMin,
        max: Bditch2Demo.scaleMax,
        divisions: Bditch2Demo.scaleDivisions,
        displayValue: _xScale.toStringAsFixed(2),
        onChanged: (v) => setState(() => _xScale = v),
      ),
      SliderControl(
        label: 'Y Scale',
        value: _yScale,
        min: Bditch2Demo.scaleMin,
        max: Bditch2Demo.scaleMax,
        divisions: Bditch2Demo.scaleDivisions,
        displayValue: _yScale.toStringAsFixed(2),
        onChanged: (v) => setState(() => _yScale = v),
      ),
      SliderControl(
        label: 'Theta',
        value: _thetaDegrees,
        min: Bditch2Demo.thetaMin,
        max: Bditch2Demo.thetaMax,
        divisions: Bditch2Demo.thetaDivisions,
        displayValue: '${_thetaDegrees.toStringAsFixed(0)}\u00B0',
        onChanged: (v) => setState(() => _thetaDegrees = v),
      ),
    ],
  );
}

class _LissajousPainter extends CustomPainter {
  final double tMin;
  final double tMax;
  final double dt;
  final double xScale;
  final double yScale;
  final double thetaRadians;

  static const double _halfNormalize = 0.5;

  const _LissajousPainter({
    required this.tMin,
    required this.tMax,
    required this.dt,
    required this.xScale,
    required this.yScale,
    required this.thetaRadians,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (tMax <= tMin || dt <= 0) return;

    final cx = size.width * _halfNormalize;
    final cy = size.height * _halfNormalize;
    final halfExtent = min(cx, cy) * _halfNormalize;
    final sinTheta = sin(thetaRadians);
    final cosTheta = cos(thetaRadians);

    final path = Path();
    var t = tMin;
    var first = true;

    while (t <= tMax) {
      final rawX = xScale * sin(Bditch2Demo.xFrequency * t);
      final rawY = yScale * sin(Bditch2Demo.yFrequency * t);
      final px = cx + (rawX * cosTheta - rawY * sinTheta) * halfExtent;
      final py = cy + (rawX * sinTheta + rawY * cosTheta) * halfExtent;

      if (first) {
        path.moveTo(px, py);
        first = false;
      } else {
        path.lineTo(px, py);
      }
      t += dt;
    }

    // Ensure we draw through the exact endpoint.
    final rawX = xScale * sin(Bditch2Demo.xFrequency * tMax);
    final rawY = yScale * sin(Bditch2Demo.yFrequency * tMax);
    final px = cx + (rawX * cosTheta - rawY * sinTheta) * halfExtent;
    final py = cy + (rawX * sinTheta + rawY * cosTheta) * halfExtent;
    path.lineTo(px, py);

    final paint = Paint()
      ..color = Bditch2Demo.curveColor
      ..strokeWidth = Bditch2Demo.strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LissajousPainter oldDelegate) =>
      tMin != oldDelegate.tMin ||
      tMax != oldDelegate.tMax ||
      dt != oldDelegate.dt ||
      xScale != oldDelegate.xScale ||
      yScale != oldDelegate.yScale ||
      thetaRadians != oldDelegate.thetaRadians;
}
