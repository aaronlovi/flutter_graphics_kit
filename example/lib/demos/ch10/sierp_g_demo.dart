import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/SierpG.frm — draws a Sierpinski gasket
/// (triangle fractal) by starting with a solid triangle and recursively
/// removing the centre triangle at each depth level.
class SierpGDemo extends StatefulWidget {
  const SierpGDemo({super.key});

  static const _defaultDepth = 4.0;
  static const _minDepth = 0.0;
  static const _maxDepth = 8.0;
  static const _marginFraction = 0.05;
  static const _fillColor = Color(0xFF000000);
  static const _eraseColor = Color(0xFFFFFFFF);
  static const _strokeWidth = 1.0;

  @override
  State<SierpGDemo> createState() => _SierpGDemoState();
}

class _SierpGDemoState extends State<SierpGDemo> {
  double _depth = SierpGDemo._defaultDepth;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 10: Recursion - Sierpinski Gasket'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        _buildControls(),
        const SizedBox(height: 16),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControls() => SliderControl(
    label: 'Depth',
    value: _depth,
    min: SierpGDemo._minDepth,
    max: SierpGDemo._maxDepth,
    divisions: (SierpGDemo._maxDepth - SierpGDemo._minDepth).toInt(),
    displayValue: _depth.toInt().toString(),
    onChanged: (v) => setState(() => _depth = v),
  );

  Widget _buildCanvas() => CustomPaint(
    size: Size.infinite,
    painter: _SierpGPainter(depth: _depth.toInt()),
  );
}

class _SierpGPainter extends CustomPainter {
  final int depth;

  _SierpGPainter({required this.depth});

  @override
  void paint(Canvas canvas, Size size) {
    final margin = SierpGDemo._marginFraction;
    final x1 = size.width * margin;
    final y1 = size.height * (1 - margin);
    final x2 = size.width / 2;
    final y2 = size.height * margin;
    final x3 = size.width * (1 - margin);
    final y3 = y1;

    // Draw the filled outer triangle.
    final outerPath = Path()
      ..moveTo(x1, y1)
      ..lineTo(x2, y2)
      ..lineTo(x3, y3)
      ..close();
    canvas.drawPath(outerPath, Paint()..color = SierpGDemo._fillColor);

    // Recursively erase centre triangles with white.
    if (depth >= 0) {
      _eraseTriangles(canvas, depth, x1, y1, x2, y2, x3, y3);
    }
  }

  @override
  bool shouldRepaint(covariant _SierpGPainter oldDelegate) =>
      oldDelegate.depth != depth;

  /// Erases the centre triangle and recurses into the three remaining
  /// sub-triangles, matching the VB6 SierpinskiErase algorithm.
  ///
  /// The triangle vertices are:
  ///   (x1, y1) = bottom-left, (x2, y2) = top, (x3, y3) = bottom-right.
  ///
  /// The midpoints follow the VB6 formulas:
  ///   newY  = (y1 + y2) / 2
  ///   newX1 = (3*x1 + x3) / 4   (left quarter)
  ///   newX2 = (x1 + x3) / 2     (horizontal centre)
  ///   newX3 = (x1 + 3*x3) / 4   (right quarter)
  void _eraseTriangles(
    Canvas canvas,
    int currentDepth,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) {
    final newY = (y1 + y2) / 2;
    final newX1 = (3 * x1 + x3) / 4;
    final newX2 = (x1 + x3) / 2;
    final newX3 = (x1 + 3 * x3) / 4;

    // Erase the centre triangle by drawing it in white.
    final erasePath = Path()
      ..moveTo(newX1, newY)
      ..lineTo(newX3, newY)
      ..lineTo(newX2, y1)
      ..close();

    final erasePaint = Paint()
      ..color = SierpGDemo._eraseColor
      ..style = PaintingStyle.fill;

    // Draw a thin stroke to cover anti-aliased seam artifacts.
    final strokePaint = Paint()
      ..color = SierpGDemo._eraseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = SierpGDemo._strokeWidth;

    canvas.drawPath(erasePath, erasePaint);
    canvas.drawPath(erasePath, strokePaint);

    if (currentDepth <= 0) return;

    // Bottom-left sub-triangle.
    _eraseTriangles(canvas, currentDepth - 1, x1, y1, newX1, newY, newX2, y1);
    // Top sub-triangle.
    _eraseTriangles(
      canvas, currentDepth - 1, newX1, newY, x2, y2, newX3, newY,
    );
    // Bottom-right sub-triangle.
    _eraseTriangles(canvas, currentDepth - 1, newX2, y1, newX3, newY, x3, y3);
  }
}
