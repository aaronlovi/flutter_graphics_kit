import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/Peano.frm — draws a Peano space-filling
/// curve at adjustable recursion depth.
///
/// The Peano curve is one of the earliest space-filling curves, mapping the
/// unit interval onto the unit square. At each recursion level the curve
/// subdivides into 9 sub-curves arranged in a 3x3 grid, alternating direction
/// to maintain continuity.
class PeanoDemo extends StatefulWidget {
  static const _title = 'Chapter 10: Fractals - Peano Curve';
  static const _defaultDepth = 3;
  static const _minDepth = 1.0;
  static const _maxDepth = 6.0;
  static const _canvasPaddingFraction = 0.05;
  static const _strokeWidth = 1.0;
  static const _curveColor = Color(0xFF000000);
  static const _stepDivisor = 3.0;

  const PeanoDemo({super.key});

  @override
  State<PeanoDemo> createState() => _PeanoDemoState();
}

class _PeanoDemoState extends State<PeanoDemo> {
  int _depth = PeanoDemo._defaultDepth;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(PeanoDemo._title)),
    body: Column(
      children: [
        _buildControls(),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: CustomPaint(
                painter: _PeanoPainter(depth: _depth),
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
    child: SliderControl(
      label: 'Depth',
      value: _depth.toDouble(),
      min: PeanoDemo._minDepth,
      max: PeanoDemo._maxDepth,
      divisions: (PeanoDemo._maxDepth - PeanoDemo._minDepth).toInt(),
      displayValue: '$_depth',
      onChanged: (v) => setState(() => _depth = v.toInt()),
    ),
  );
}

class _PeanoPainter extends CustomPainter {
  final int depth;

  _PeanoPainter({required this.depth});

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final padding = side * PeanoDemo._canvasPaddingFraction;
    final totalLength = side - padding * 2;

    final startX = (size.width - totalLength) / 2;
    final startY = (size.height - totalLength) / 2;

    final points = <Offset>[Offset(startX, startY)];
    _peano(points, depth, 0, totalLength);

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final paint = Paint()
      ..color = PeanoDemo._curveColor
      ..strokeWidth = PeanoDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, paint);
  }

  /// Recursively builds the Peano curve as a list of points.
  ///
  /// At each level the step (dx, dy) is divided by 3 and 9 sub-curves are
  /// drawn, alternating the roles of dx/dy to create the space-filling
  /// pattern. At depth 0 a single line segment is appended.
  void _peano(List<Offset> points, int d, double dx, double dy) {
    if (d <= 0) {
      final last = points.last;
      points.add(Offset(last.dx + dx, last.dy + dy));
      return;
    }

    final dx3 = dx / PeanoDemo._stepDivisor;
    final dy3 = dy / PeanoDemo._stepDivisor;

    _peano(points, d - 1, dx3, dy3);
    _peano(points, d - 1, dy3, dx3);
    _peano(points, d - 1, dx3, dy3);
    _peano(points, d - 1, -dy3, -dx3);
    _peano(points, d - 1, -dx3, -dy3);
    _peano(points, d - 1, -dy3, -dx3);
    _peano(points, d - 1, dx3, dy3);
    _peano(points, d - 1, dy3, dx3);
    _peano(points, d - 1, dx3, dy3);
  }

  @override
  bool shouldRepaint(_PeanoPainter oldDelegate) => oldDelegate.depth != depth;
}
