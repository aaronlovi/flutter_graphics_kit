import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/Hilbert.frm — draws a Hilbert space-filling
/// curve at adjustable recursion depth.
///
/// The Hilbert curve is a continuous fractal space-filling curve that visits
/// every point in a square grid. Each increase in depth quadruples the number
/// of line segments, filling more of the available space.
class HilbertDemo extends StatefulWidget {
  static const title = 'Chapter 10: Fractals - Hilbert Curve';

  static const _defaultDepth = 4;
  static const _minDepth = 1;
  static const _maxDepth = 8;
  static const _canvasFraction = 0.9;
  static const _strokeWidth = 1.5;
  static const _curveColor = Color(0xFF1565C0);
  static const _controlPanelWidth = 200.0;

  const HilbertDemo({super.key});

  @override
  State<HilbertDemo> createState() => _HilbertDemoState();
}

class _HilbertDemoState extends State<HilbertDemo> {
  int _depth = HilbertDemo._defaultDepth;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(HilbertDemo.title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: HilbertDemo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SliderControl(
            label: 'Depth',
            value: _depth.toDouble(),
            min: HilbertDemo._minDepth.toDouble(),
            max: HilbertDemo._maxDepth.toDouble(),
            divisions: HilbertDemo._maxDepth - HilbertDemo._minDepth,
            displayValue: '$_depth',
            onChanged: (v) => setState(() => _depth = v.round()),
          ),
          const SizedBox(height: 8),
          Text(
            '$_segmentCount segments',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => CustomPaint(
      size: Size(constraints.maxWidth, constraints.maxHeight),
      painter: _HilbertPainter(depth: _depth),
    ),
  );

  /// The total number of line segments in a Hilbert curve of the current depth.
  int get _segmentCount => (1 << (2 * _depth)) - 1;
}

class _HilbertPainter extends CustomPainter {
  final int depth;

  _HilbertPainter({required this.depth});

  @override
  void paint(Canvas canvas, Size size) {
    final minDim = size.shortestSide;
    final totalLength = HilbertDemo._canvasFraction * minDim;
    final divisor = (1 << depth) - 1; // 2^depth - 1
    final segmentLength = totalLength / divisor;

    final startX = (size.width - totalLength) / 2;
    final startY = (size.height - totalLength) / 2;

    final path = Path();
    path.moveTo(startX, startY);

    _hilbert(path, depth, segmentLength, 0);

    final paint = Paint()
      ..color = HilbertDemo._curveColor
      ..strokeWidth = HilbertDemo._strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeJoin = ui.StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  /// Recursively appends Hilbert curve segments to [path].
  ///
  /// [dx] and [dy] define the primary direction for this recursion level.
  /// At the top level, dx = segmentLength and dy = 0 to draw left-to-right.
  void _hilbert(Path path, int depth, double dx, double dy) {
    if (depth <= 0) return;
    if (depth > 1) _hilbert(path, depth - 1, dy, dx);
    path.relativeLineTo(dx, dy);
    if (depth > 1) _hilbert(path, depth - 1, dx, dy);
    path.relativeLineTo(dy, dx);
    if (depth > 1) _hilbert(path, depth - 1, dx, dy);
    path.relativeLineTo(-dx, -dy);
    if (depth > 1) _hilbert(path, depth - 1, -dy, -dx);
  }

  @override
  bool shouldRepaint(_HilbertPainter oldDelegate) => oldDelegate.depth != depth;
}
