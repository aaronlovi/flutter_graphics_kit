import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Bditch.frm — Lissajous (Bowditch) curve drawn
/// via parametric equations X(t) = A*sin(a*t), Y(t) = A*sin(b*t).
///
/// The user can adjust tMin, tMax, dt (step size), and the frequency
/// parameters a and b to explore different Lissajous figures.
class BditchDemo extends StatefulWidget {
  const BditchDemo({super.key});

  static const _title = 'Chapter 11: Parametric Curves - Bowditch';

  // Default parameter range matching VB6 Form_Load
  static const _defaultTMin = 0.0;
  static const _defaultTMax = 2 * pi;
  static const _defaultDt = 0.01;

  // Frequency defaults from VB6 source
  static const _defaultFreqX = 4.0;
  static const _defaultFreqY = 5.0;

  // Slider bounds
  static const _tMinMin = 0.0;
  static const _tMinMax = 6.0;
  static const _tMaxMin = 0.5;
  static const _tMaxMax = 12.0;
  static const _dtMin = 0.001;
  static const _dtMax = 0.5;
  static const _freqMin = 1.0;
  static const _freqMax = 12.0;
  static const _freqDivisions = 11;

  // Display precision
  static const _tDisplayPrecision = 2;
  static const _dtDisplayPrecision = 3;
  static const _freqDisplayPrecision = 0;

  // Drawing
  static const _strokeWidth = 1.5;
  static const _curveColor = Color(0xFF1565C0);
  static const _axisDashPattern = [4.0, 4.0];
  static const _axisStrokeWidth = 0.5;
  static const _axisColor = Color(0x44000000);
  static const _controlPanelWidth = 260.0;

  @override
  State<BditchDemo> createState() => _BditchDemoState();
}

class _BditchDemoState extends State<BditchDemo> {
  double _tMin = BditchDemo._defaultTMin;
  double _tMax = BditchDemo._defaultTMax;
  double _dt = BditchDemo._defaultDt;
  double _freqX = BditchDemo._defaultFreqX;
  double _freqY = BditchDemo._defaultFreqY;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(BditchDemo._title)),
    body: Row(
      children: [
        SizedBox(
          width: BditchDemo._controlPanelWidth,
          child: _buildControls(),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: LayoutBuilder(
              builder: (context, constraints) => CustomPaint(
                size: Size(constraints.maxWidth, constraints.maxHeight),
                painter: _BditchPainter(
                  tMin: _tMin,
                  tMax: _tMax,
                  dt: _dt,
                  freqX: _freqX,
                  freqY: _freqY,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildControls() => ListView(
    padding: const EdgeInsets.all(12.0),
    children: [
      SliderControl(
        label: 't min',
        value: _tMin,
        min: BditchDemo._tMinMin,
        max: BditchDemo._tMinMax,
        displayValue: _tMin.toStringAsFixed(BditchDemo._tDisplayPrecision),
        onChanged: (v) => setState(() => _tMin = v),
      ),
      SliderControl(
        label: 't max',
        value: _tMax,
        min: BditchDemo._tMaxMin,
        max: BditchDemo._tMaxMax,
        displayValue: _tMax.toStringAsFixed(BditchDemo._tDisplayPrecision),
        onChanged: (v) => setState(() => _tMax = v),
      ),
      SliderControl(
        label: 'dt',
        value: _dt,
        min: BditchDemo._dtMin,
        max: BditchDemo._dtMax,
        displayValue: _dt.toStringAsFixed(BditchDemo._dtDisplayPrecision),
        onChanged: (v) => setState(() => _dt = v),
      ),
      const SizedBox(height: 12),
      SliderControl(
        label: 'Freq X (a)',
        value: _freqX,
        min: BditchDemo._freqMin,
        max: BditchDemo._freqMax,
        divisions: BditchDemo._freqDivisions,
        displayValue: _freqX.toStringAsFixed(BditchDemo._freqDisplayPrecision),
        onChanged: (v) => setState(() => _freqX = v),
      ),
      SliderControl(
        label: 'Freq Y (b)',
        value: _freqY,
        min: BditchDemo._freqMin,
        max: BditchDemo._freqMax,
        divisions: BditchDemo._freqDivisions,
        displayValue: _freqY.toStringAsFixed(BditchDemo._freqDisplayPrecision),
        onChanged: (v) => setState(() => _freqY = v),
      ),
    ],
  );
}

class _BditchPainter extends CustomPainter {
  final double tMin;
  final double tMax;
  final double dt;
  final double freqX;
  final double freqY;

  // Fraction of the half-dimension used for the curve amplitude.
  static const _amplitudeFraction = 0.9;

  const _BditchPainter({
    required this.tMin,
    required this.tMax,
    required this.dt,
    required this.freqX,
    required this.freqY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final amplitude = min(cx, cy) * _amplitudeFraction;

    _drawAxes(canvas, size, cx, cy);
    _drawCurve(canvas, cx, cy, amplitude);
  }

  void _drawAxes(Canvas canvas, Size size, double cx, double cy) {
    final axisPaint = Paint()
      ..color = BditchDemo._axisColor
      ..strokeWidth = BditchDemo._axisStrokeWidth
      ..style = PaintingStyle.stroke;

    final hPath = Path()
      ..moveTo(0, cy)
      ..lineTo(size.width, cy);
    final vPath = Path()
      ..moveTo(cx, 0)
      ..lineTo(cx, size.height);

    canvas.drawPath(hPath.dashed(BditchDemo._axisDashPattern), axisPaint);
    canvas.drawPath(vPath.dashed(BditchDemo._axisDashPattern), axisPaint);
  }

  void _drawCurve(Canvas canvas, double cx, double cy, double amplitude) {
    if (tMax <= tMin || dt <= 0) return;

    final path = Path();
    path.moveTo(
      cx + amplitude * sin(freqX * tMin),
      cy + amplitude * sin(freqY * tMin),
    );

    var t = tMin + dt;
    while (t < tMax) {
      path.lineTo(
        cx + amplitude * sin(freqX * t),
        cy + amplitude * sin(freqY * t),
      );
      t += dt;
    }

    // Close to the exact endpoint
    path.lineTo(
      cx + amplitude * sin(freqX * tMax),
      cy + amplitude * sin(freqY * tMax),
    );

    final curvePaint = Paint()
      ..color = BditchDemo._curveColor
      ..strokeWidth = BditchDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, curvePaint);
  }

  @override
  bool shouldRepaint(covariant _BditchPainter oldDelegate) =>
      tMin != oldDelegate.tMin ||
      tMax != oldDelegate.tMax ||
      dt != oldDelegate.dt ||
      freqX != oldDelegate.freqX ||
      freqY != oldDelegate.freqY;
}
