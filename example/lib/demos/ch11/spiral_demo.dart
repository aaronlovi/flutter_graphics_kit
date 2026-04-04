import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Spiral.frm — draws a parametric spiral curve
/// defined by x(t) = A*t^2*cos(t), y(t) = A*t^2*sin(t) with adjustable
/// parameter range and step size.
class SpiralDemo extends StatefulWidget {
  static const title = 'Chapter 11: Parametric Curves - Spiral';

  static const _defaultTMin = 0.0;
  static const _defaultTMax = 6 * pi;
  static const _defaultDt = 0.1;
  static const _tMinRange = 0.0;
  static const _tMaxRange = 30.0;
  static const _dtMin = 0.01;
  static const _dtMax = 1.0;
  static const _amplitudeFactor = 7.0;
  static const _strokeWidth = 1.5;
  static const _curveColor = Color(0xFF1565C0);
  static const _controlPanelWidth = 220.0;
  static const _canvasMarginFraction = 0.05;
  static const _decimalPlaces = 2;

  const SpiralDemo({super.key});

  @override
  State<SpiralDemo> createState() => _SpiralDemoState();
}

class _SpiralDemoState extends State<SpiralDemo> {
  double _tMin = SpiralDemo._defaultTMin;
  double _tMax = SpiralDemo._defaultTMax;
  double _dt = SpiralDemo._defaultDt;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(SpiralDemo.title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: SpiralDemo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SliderControl(
            label: 't min',
            value: _tMin,
            min: SpiralDemo._tMinRange,
            max: SpiralDemo._tMaxRange,
            displayValue: _tMin.toStringAsFixed(SpiralDemo._decimalPlaces),
            onChanged: (v) => setState(() => _tMin = v),
          ),
          const SizedBox(height: 8),
          SliderControl(
            label: 't max',
            value: _tMax,
            min: SpiralDemo._tMinRange,
            max: SpiralDemo._tMaxRange,
            displayValue: _tMax.toStringAsFixed(SpiralDemo._decimalPlaces),
            onChanged: (v) => setState(() => _tMax = v),
          ),
          const SizedBox(height: 8),
          SliderControl(
            label: 'dt',
            value: _dt,
            min: SpiralDemo._dtMin,
            max: SpiralDemo._dtMax,
            displayValue: _dt.toStringAsFixed(SpiralDemo._decimalPlaces),
            onChanged: (v) => setState(() => _dt = v),
          ),
        ],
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
      ),
    ),
  );
}

class _SpiralPainter extends CustomPainter {
  final double tMin;
  final double tMax;
  final double dt;

  _SpiralPainter({
    required this.tMin,
    required this.tMax,
    required this.dt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (tMin >= tMax || dt <= 0) return;

    final points = _computePoints();
    if (points.isEmpty) return;

    final bounds = _computeBounds(points);
    if (bounds.width == 0 && bounds.height == 0) return;

    final margin = size.shortestSide * SpiralDemo._canvasMarginFraction;
    final drawArea = Rect.fromLTWH(
      margin,
      margin,
      size.width - margin * 2,
      size.height - margin * 2,
    );

    final scale = _computeUniformScale(bounds, drawArea);
    final offsetX = drawArea.center.dx - bounds.center.dx * scale;
    final offsetY = drawArea.center.dy - bounds.center.dy * scale;

    final path = Path();
    path.moveTo(
      points[0].dx * scale + offsetX,
      points[0].dy * scale + offsetY,
    );
    for (var i = 1; i < points.length; i++) {
      path.lineTo(
        points[i].dx * scale + offsetX,
        points[i].dy * scale + offsetY,
      );
    }

    final paint = Paint()
      ..color = SpiralDemo._curveColor
      ..strokeWidth = SpiralDemo._strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeJoin = ui.StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  List<Offset> _computePoints() {
    final points = <Offset>[];
    var t = tMin;
    while (t < tMax) {
      points.add(_evaluate(t));
      t += dt;
    }
    points.add(_evaluate(tMax));
    return points;
  }

  Offset _evaluate(double t) {
    final a = SpiralDemo._amplitudeFactor;
    final x = a * t * t * cos(t);
    final y = -a * t * t * sin(t);
    return Offset(x, y);
  }

  Rect _computeBounds(List<Offset> points) {
    var minX = points[0].dx;
    var maxX = points[0].dx;
    var minY = points[0].dy;
    var maxY = points[0].dy;
    for (final p in points) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  double _computeUniformScale(Rect bounds, Rect drawArea) {
    final scaleX =
        bounds.width > 0 ? drawArea.width / bounds.width : double.infinity;
    final scaleY =
        bounds.height > 0 ? drawArea.height / bounds.height : double.infinity;
    return min(scaleX, scaleY);
  }

  @override
  bool shouldRepaint(_SpiralPainter oldDelegate) =>
      oldDelegate.tMin != tMin ||
      oldDelegate.tMax != tMax ||
      oldDelegate.dt != dt;
}
