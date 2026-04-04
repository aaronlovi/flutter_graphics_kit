import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Circle2.frm — draws a parametric circle
/// x(t) = R*cos(t), y(t) = R*sin(t) with independent x and y scale factors,
/// producing ellipses and partial arcs depending on the parameter range and
/// step size.
class Circle2Demo extends StatefulWidget {
  const Circle2Demo({super.key});

  static const _title = 'Chapter 11: Parametric Curves - Circle2';

  static const _defaultTMin = 0.0;
  static const _defaultTMax = 6.28;
  static const _defaultDt = 0.1;
  static const _defaultXScale = 2.0;
  static const _defaultYScale = 1.0;

  static const _tMinRange = 0.0;
  static const _tMaxRange = 12.57; // ~4*pi
  static const _tDivisions = 1257;
  static const _dtMin = 0.01;
  static const _dtMax = 2.0;
  static const _dtDivisions = 199;
  static const _scaleMin = 0.1;
  static const _scaleMax = 5.0;
  static const _scaleDivisions = 49;

  /// Fraction of the available half-dimension used as the base radius.
  static const _radiusFraction = 0.45;

  static const _strokeWidth = 2.0;
  static const _axisStrokeWidth = 0.5;
  static const _controlPanelWidth = 220.0;
  static const _tPrecision = 2;
  static const _scalePrecision = 1;

  @override
  State<Circle2Demo> createState() => _Circle2DemoState();
}

class _Circle2DemoState extends State<Circle2Demo> {
  double _tMin = Circle2Demo._defaultTMin;
  double _tMax = Circle2Demo._defaultTMax;
  double _dt = Circle2Demo._defaultDt;
  double _xScale = Circle2Demo._defaultXScale;
  double _yScale = Circle2Demo._defaultYScale;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(Circle2Demo._title),
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    ),
    body: _buildBody(),
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: AspectRatio(
            aspectRatio: 1.0,
            child: CustomPaint(
              size: Size.infinite,
              painter: _Circle2Painter(
                tMin: _tMin,
                tMax: _tMax,
                dt: _dt,
                xScale: _xScale,
                yScale: _yScale,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(width: Circle2Demo._controlPanelWidth, child: _buildControls()),
      ],
    ),
  );

  Widget _buildControls() => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SliderControl(
          label: 't min',
          value: _tMin,
          min: Circle2Demo._tMinRange,
          max: Circle2Demo._tMaxRange,
          divisions: Circle2Demo._tDivisions,
          displayValue: _tMin.toStringAsFixed(Circle2Demo._tPrecision),
          onChanged: (v) => setState(() => _tMin = v),
        ),
        SliderControl(
          label: 't max',
          value: _tMax,
          min: Circle2Demo._tMinRange,
          max: Circle2Demo._tMaxRange,
          divisions: Circle2Demo._tDivisions,
          displayValue: _tMax.toStringAsFixed(Circle2Demo._tPrecision),
          onChanged: (v) => setState(() => _tMax = v),
        ),
        SliderControl(
          label: 'dt',
          value: _dt,
          min: Circle2Demo._dtMin,
          max: Circle2Demo._dtMax,
          divisions: Circle2Demo._dtDivisions,
          displayValue: _dt.toStringAsFixed(Circle2Demo._tPrecision),
          onChanged: (v) => setState(() => _dt = v),
        ),
        SliderControl(
          label: 'X Scale',
          value: _xScale,
          min: Circle2Demo._scaleMin,
          max: Circle2Demo._scaleMax,
          divisions: Circle2Demo._scaleDivisions,
          displayValue: _xScale.toStringAsFixed(Circle2Demo._scalePrecision),
          onChanged: (v) => setState(() => _xScale = v),
        ),
        SliderControl(
          label: 'Y Scale',
          value: _yScale,
          min: Circle2Demo._scaleMin,
          max: Circle2Demo._scaleMax,
          divisions: Circle2Demo._scaleDivisions,
          displayValue: _yScale.toStringAsFixed(Circle2Demo._scalePrecision),
          onChanged: (v) => setState(() => _yScale = v),
        ),
      ],
    ),
  );
}

class _Circle2Painter extends CustomPainter {
  final double tMin;
  final double tMax;
  final double dt;
  final double xScale;
  final double yScale;

  _Circle2Painter({
    required this.tMin,
    required this.tMax,
    required this.dt,
    required this.xScale,
    required this.yScale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawAxes(canvas, size);
    _drawCurve(canvas, size);
  }

  void _drawAxes(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey
      ..style = PaintingStyle.stroke
      ..strokeWidth = Circle2Demo._axisStrokeWidth;

    final cx = size.width / 2;
    final cy = size.height / 2;

    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), paint);
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), paint);
  }

  void _drawCurve(Canvas canvas, Size size) {
    if (tMax <= tMin || dt <= 0) return;

    final cx = size.width / 2;
    final cy = size.height / 2;

    // Compute radius so the scaled curve fits within the canvas.
    final halfWidth = size.width / 2;
    final halfHeight = size.height / 2;
    final radius = min(
      halfWidth * Circle2Demo._radiusFraction / xScale,
      halfHeight * Circle2Demo._radiusFraction / yScale,
    );

    final path = Path();
    var t = tMin;
    var first = true;

    while (t < tMax) {
      final x = cx + xScale * radius * cos(t);
      final y = cy + yScale * radius * sin(t);
      if (first) {
        path.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
      }
      t += dt;
    }

    // Draw final point at tMax to close the range exactly.
    final xEnd = cx + xScale * radius * cos(tMax);
    final yEnd = cy + yScale * radius * sin(tMax);
    path.lineTo(xEnd, yEnd);

    final paint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = Circle2Demo._strokeWidth;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _Circle2Painter oldDelegate) =>
      tMin != oldDelegate.tMin ||
      tMax != oldDelegate.tMax ||
      dt != oldDelegate.dt ||
      xScale != oldDelegate.xScale ||
      yScale != oldDelegate.yScale;
}
