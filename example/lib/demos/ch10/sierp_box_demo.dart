import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/SierpBox.frm — draws a Sierpinski carpet
/// fractal by recursively erasing the centre ninth of each sub-square.
class SierpBoxDemo extends StatefulWidget {
  static const title = 'Chapter 10: Fractals - Sierpinski Carpet';

  static const _minDepth = 0;
  static const _maxDepth = 6;
  static const _defaultDepth = 3;
  static const _marginFraction = 0.02;
  static const _controlPanelWidth = 200.0;
  static const _oneThird = 1.0 / 3.0;
  static const _fillColor = Color(0xFF000000);
  static const _eraseColor = Color(0xFFFFFFFF);

  const SierpBoxDemo({super.key});

  @override
  State<SierpBoxDemo> createState() => _SierpBoxDemoState();
}

class _SierpBoxDemoState extends State<SierpBoxDemo> {
  int _depth = SierpBoxDemo._defaultDepth;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(SierpBoxDemo.title)),
    body: Row(
      children: [
        SizedBox(
          width: SierpBoxDemo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _SierpBoxPainter(depth: _depth),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildControlPanel() => Padding(
    padding: const EdgeInsets.all(16),
    child: SliderControl(
      label: 'Depth',
      value: _depth.toDouble(),
      min: SierpBoxDemo._minDepth.toDouble(),
      max: SierpBoxDemo._maxDepth.toDouble(),
      divisions: SierpBoxDemo._maxDepth - SierpBoxDemo._minDepth,
      displayValue: '$_depth',
      onChanged: (v) => setState(() => _depth = v.round()),
    ),
  );
}

class _SierpBoxPainter extends CustomPainter {
  final int depth;

  const _SierpBoxPainter({required this.depth});

  @override
  void paint(Canvas canvas, Size size) {
    final margin = size.shortestSide * SierpBoxDemo._marginFraction;
    final side = size.shortestSide - margin * 2;
    final left = (size.width - side) / 2;
    final top = (size.height - side) / 2;

    // Draw the filled square.
    final fillPaint = Paint()..color = SierpBoxDemo._fillColor;
    canvas.drawRect(Rect.fromLTWH(left, top, side, side), fillPaint);

    // Recursively erase centre squares.
    if (depth >= 0) {
      final erasePaint = Paint()..color = SierpBoxDemo._eraseColor;
      _sierpinskiErase(canvas, erasePaint, depth, left, top, left + side, top + side);
    }
  }

  void _sierpinskiErase(
    Canvas canvas,
    Paint erasePaint,
    int depth,
    double x1,
    double y1,
    double x4,
    double y4,
  ) {
    // Find corners of the middle third.
    final x2 = (2 * x1 + x4) * SierpBoxDemo._oneThird;
    final x3 = (x1 + 2 * x4) * SierpBoxDemo._oneThird;
    final y2 = (2 * y1 + y4) * SierpBoxDemo._oneThird;
    final y3 = (y1 + 2 * y4) * SierpBoxDemo._oneThird;

    // Erase the centre rectangle.
    canvas.drawRect(Rect.fromLTRB(x2, y2, x3, y3), erasePaint);

    // Recurse into the 8 surrounding sub-squares.
    if (depth <= 0) return;
    final next = depth - 1;
    _sierpinskiErase(canvas, erasePaint, next, x1, y1, x2, y2);
    _sierpinskiErase(canvas, erasePaint, next, x2, y1, x3, y2);
    _sierpinskiErase(canvas, erasePaint, next, x3, y1, x4, y2);
    _sierpinskiErase(canvas, erasePaint, next, x1, y2, x2, y3);
    _sierpinskiErase(canvas, erasePaint, next, x3, y2, x4, y3);
    _sierpinskiErase(canvas, erasePaint, next, x1, y3, x2, y4);
    _sierpinskiErase(canvas, erasePaint, next, x2, y3, x3, y4);
    _sierpinskiErase(canvas, erasePaint, next, x3, y3, x4, y4);
  }

  @override
  bool shouldRepaint(covariant _SierpBoxPainter oldDelegate) =>
      oldDelegate.depth != depth;
}
