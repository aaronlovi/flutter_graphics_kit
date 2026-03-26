import 'dart:math';

import 'package:flutter/material.dart';

/// Replicates vb_reference/Ch1/Pie.frm — compares arc drawing vs pie slice
/// drawing with user-configurable start and end angles.
class PieSliceDemo extends StatefulWidget {
  const PieSliceDemo({super.key});

  @override
  State<PieSliceDemo> createState() => _PieSliceDemoState();
}

class _PieSliceDemoState extends State<PieSliceDemo> {
  double _startAngle = 0.0;
  double _endAngle = 0.5;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Pie Slice'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        _buildAngleControls(),
        const SizedBox(height: 16),
        Expanded(child: _buildPieDisplays()),
      ],
    ),
  );

  Widget _buildAngleControls() => Row(
    children: [
      Expanded(child: _buildAngleSlider('Start Angle', _startAngle, (v) {
        setState(() => _startAngle = v);
      })),
      const SizedBox(width: 16),
      Expanded(child: _buildAngleSlider('End Angle', _endAngle, (v) {
        setState(() => _endAngle = v);
      })),
    ],
  );

  Widget _buildAngleSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$label: ${value.toStringAsFixed(2)} rad'),
      Slider(
        value: value,
        min: 0,
        max: 2 * pi,
        onChanged: onChanged,
      ),
    ],
  );

  Widget _buildPieDisplays() => Row(
    children: [
      Expanded(child: _buildPiePanel('Arc (no center)', false)),
      const SizedBox(width: 16),
      Expanded(child: _buildPiePanel('Pie Slice (with center)', true)),
    ],
  );

  Widget _buildPiePanel(String label, bool useCenter) => Column(
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _PieSlicePainter(
            startAngle: _startAngle,
            endAngle: _endAngle,
            useCenter: useCenter,
          ),
        ),
      ),
    ],
  );
}

class _PieSlicePainter extends CustomPainter {
  final double startAngle;
  final double endAngle;
  final bool useCenter;

  _PieSlicePainter({
    required this.startAngle,
    required this.endAngle,
    required this.useCenter,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final side = min(size.width, size.height);
    final radius = side * 0.45;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweepAngle = endAngle - startAngle;

    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawArc(rect, startAngle, sweepAngle, useCenter, fillPaint);
    canvas.drawArc(rect, startAngle, sweepAngle, useCenter, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _PieSlicePainter oldDelegate) =>
      oldDelegate.startAngle != startAngle ||
      oldDelegate.endAngle != endAngle ||
      oldDelegate.useCenter != useCenter;
}
