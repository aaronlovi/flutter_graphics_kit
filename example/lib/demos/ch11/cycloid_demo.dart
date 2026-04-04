import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Cycloid.frm — draws an epicycloid curve
/// using parametric equations X(t) and Y(t) with adjustable t range and
/// step size.
///
/// The VB6 original uses:
///   X(t) = scale * (27*cos(t) + 15*cos(t*20/7)) / 42
///   Y(t) = scale * (27*sin(t) + 15*sin(t*20/7)) / 42
/// which traces an epicycloid (a smaller circle rolling around the outside
/// of a larger circle). The user controls t_min, t_max, and dt (step size).
class CycloidDemo extends StatefulWidget {
  static const title = 'Chapter 11: Curves - Cycloid';

  static const _defaultTMin = 0.0;
  static const _defaultTMax = 43.98; // 14 * pi
  static const _defaultDt = 0.1;
  static const _tMinRange = 0.0;
  static const _tMaxRange = 62.84; // ~20 * pi
  static const _dtMin = 0.01;
  static const _dtMax = 1.0;
  static const _dtDivisions = 99;
  static const _tDivisions = 200;
  static const _controlPanelWidth = 220.0;
  static const _strokeWidth = 1.5;
  static const _curveColor = Color(0xFF1565C0);
  static const _canvasMarginFraction = 0.9;

  // Epicycloid coefficients from the VB6 source.
  static const _outerRadius = 27.0;
  static const _innerRadius = 15.0;
  static const _frequencyRatio = 20.0 / 7.0;
  static const _normalization = 42.0;

  const CycloidDemo({super.key});

  @override
  State<CycloidDemo> createState() => _CycloidDemoState();
}

class _CycloidDemoState extends State<CycloidDemo> {
  double _tMin = CycloidDemo._defaultTMin;
  double _tMax = CycloidDemo._defaultTMax;
  double _dt = CycloidDemo._defaultDt;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(CycloidDemo.title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: CycloidDemo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SliderControl(
            label: 't min',
            value: _tMin,
            min: CycloidDemo._tMinRange,
            max: CycloidDemo._tMaxRange,
            divisions: CycloidDemo._tDivisions,
            displayValue: _tMin.toStringAsFixed(2),
            onChanged: (v) => setState(() => _tMin = v),
          ),
          const SizedBox(height: 8),
          SliderControl(
            label: 't max',
            value: _tMax,
            min: CycloidDemo._tMinRange,
            max: CycloidDemo._tMaxRange,
            divisions: CycloidDemo._tDivisions,
            displayValue: _tMax.toStringAsFixed(2),
            onChanged: (v) => setState(() => _tMax = v),
          ),
          const SizedBox(height: 8),
          SliderControl(
            label: 'dt',
            value: _dt,
            min: CycloidDemo._dtMin,
            max: CycloidDemo._dtMax,
            divisions: CycloidDemo._dtDivisions,
            displayValue: _dt.toStringAsFixed(2),
            onChanged: (v) => setState(() => _dt = v),
          ),
        ],
      ),
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => CustomPaint(
      size: Size(constraints.maxWidth, constraints.maxHeight),
      painter: _CycloidPainter(tMin: _tMin, tMax: _tMax, dt: _dt),
    ),
  );
}

class _CycloidPainter extends CustomPainter {
  final double tMin;
  final double tMax;
  final double dt;

  _CycloidPainter({
    required this.tMin,
    required this.tMax,
    required this.dt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (tMax <= tMin || dt <= 0) return;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final halfExtent = size.shortestSide / 2 * CycloidDemo._canvasMarginFraction;

    // The maximum amplitude is (outerRadius + innerRadius) / normalization = 1.0,
    // so we scale to fill the available canvas.
    final scale = halfExtent;

    final path = Path();
    path.moveTo(cx + _x(tMin) * scale, cy + _y(tMin) * scale);

    var t = tMin + dt;
    while (t < tMax) {
      path.lineTo(cx + _x(t) * scale, cy + _y(t) * scale);
      t += dt;
    }
    path.lineTo(cx + _x(tMax) * scale, cy + _y(tMax) * scale);

    final paint = Paint()
      ..color = CycloidDemo._curveColor
      ..strokeWidth = CycloidDemo._strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeJoin = ui.StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  /// Parametric X coordinate, normalized to [-1, 1].
  double _x(double t) =>
      (CycloidDemo._outerRadius * cos(t) +
          CycloidDemo._innerRadius * cos(t * CycloidDemo._frequencyRatio)) /
      CycloidDemo._normalization;

  /// Parametric Y coordinate, normalized to [-1, 1].
  double _y(double t) =>
      (CycloidDemo._outerRadius * sin(t) +
          CycloidDemo._innerRadius * sin(t * CycloidDemo._frequencyRatio)) /
      CycloidDemo._normalization;

  @override
  bool shouldRepaint(_CycloidPainter oldDelegate) =>
      oldDelegate.tMin != tMin ||
      oldDelegate.tMax != tMax ||
      oldDelegate.dt != dt;
}
