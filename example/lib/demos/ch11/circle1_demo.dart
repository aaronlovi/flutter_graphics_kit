import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Circle1.frm — draws a circle using parametric
/// equations x(t) = R*cos(t), y(t) = R*sin(t) with adjustable t range and
/// step size dt. Demonstrates how coarse dt values produce visible polygons
/// while fine dt values approximate a smooth circle.
class Circle1Demo extends StatefulWidget {
  const Circle1Demo({super.key});

  static const _defaultTMin = 0.0;
  static const _defaultTMax = 2 * pi;
  static const _defaultDt = 0.1;
  static const _tMinRange = 0.0;
  static const _tMaxRange = 4 * pi;
  static const _dtMin = 0.01;
  static const _dtMax = 2.0;
  static const _dtDivisions = 199;
  static const _tDivisions = 200;
  static const _radiusScale = 0.45;
  static const _strokeWidth = 2.0;
  static const _displayPrecision = 2;

  @override
  State<Circle1Demo> createState() => _Circle1DemoState();
}

class _Circle1DemoState extends State<Circle1Demo> {
  double _tMin = Circle1Demo._defaultTMin;
  double _tMax = Circle1Demo._defaultTMax;
  double _dt = Circle1Demo._defaultDt;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 11: Parametric Curves - Circle'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Column(
    children: [
      _buildControls(),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _CirclePainter(
            tMin: _tMin,
            tMax: _tMax,
            dt: _dt,
          ),
        ),
      ),
    ],
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    child: Column(
      children: [
        SliderControl(
          label: 't min',
          value: _tMin,
          min: Circle1Demo._tMinRange,
          max: Circle1Demo._tMaxRange,
          divisions: Circle1Demo._tDivisions,
          displayValue: _tMin.toStringAsFixed(Circle1Demo._displayPrecision),
          onChanged: (v) => setState(() => _tMin = v),
        ),
        SliderControl(
          label: 't max',
          value: _tMax,
          min: Circle1Demo._tMinRange,
          max: Circle1Demo._tMaxRange,
          divisions: Circle1Demo._tDivisions,
          displayValue: _tMax.toStringAsFixed(Circle1Demo._displayPrecision),
          onChanged: (v) => setState(() => _tMax = v),
        ),
        SliderControl(
          label: 'dt',
          value: _dt,
          min: Circle1Demo._dtMin,
          max: Circle1Demo._dtMax,
          divisions: Circle1Demo._dtDivisions,
          displayValue: _dt.toStringAsFixed(Circle1Demo._displayPrecision),
          onChanged: (v) => setState(() => _dt = v),
        ),
      ],
    ),
  );
}

class _CirclePainter extends CustomPainter {
  final double tMin;
  final double tMax;
  final double dt;

  _CirclePainter({
    required this.tMin,
    required this.tMax,
    required this.dt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (tMax <= tMin) return;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = min(size.width, size.height) * Circle1Demo._radiusScale;

    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = Circle1Demo._strokeWidth;

    final path = Path();
    path.moveTo(cx + radius * cos(tMin), cy + radius * sin(tMin));

    var t = tMin + dt;
    while (t < tMax) {
      path.lineTo(cx + radius * cos(t), cy + radius * sin(t));
      t += dt;
    }

    // Final segment to the exact endpoint.
    path.lineTo(cx + radius * cos(tMax), cy + radius * sin(tMax));

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CirclePainter oldDelegate) =>
      oldDelegate.tMin != tMin ||
      oldDelegate.tMax != tMax ||
      oldDelegate.dt != dt;
}
