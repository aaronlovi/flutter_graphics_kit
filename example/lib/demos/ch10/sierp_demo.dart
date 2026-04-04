import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/Sierp.frm — draws a Sierpinski space-filling
/// curve using four mutually recursive sub-curves (A, B, C, D) that tile together
/// with diagonal and axis-aligned line segments. The user controls recursion depth.
class SierpDemo extends StatefulWidget {
  const SierpDemo({super.key});

  static const _defaultDepth = 3.0;
  static const _minDepth = 1.0;
  static const _maxDepth = 7.0;
  static const _marginFraction = 0.9;
  static const _strokeWidth = 1.5;
  static const _curveColor = Color(0xFF1565C0);

  /// The Sierpinski curve's side length formula is:
  /// totalLength / (sideMultiplier * 2^depth - 1).
  static const _sideMultiplier = 3;

  /// Branching factor per recursion level (each sub-curve doubles in segments).
  static const _branchBase = 2;

  /// Recursion terminates at this depth (base case).
  static const _baseDepth = 1;

  /// Divisor for centering the curve in the available space.
  static const _centerDivisor = 2.0;

  @override
  State<SierpDemo> createState() => _SierpDemoState();
}

class _SierpDemoState extends State<SierpDemo> {
  double _depth = SierpDemo._defaultDepth;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 10: Recursion - Sierpinski Curve'),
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
    min: SierpDemo._minDepth,
    max: SierpDemo._maxDepth,
    divisions: (SierpDemo._maxDepth - SierpDemo._minDepth).toInt(),
    displayValue: _depth.toInt().toString(),
    onChanged: (v) => setState(() => _depth = v),
  );

  Widget _buildCanvas() => CustomPaint(
    size: Size.infinite,
    painter: _SierpPainter(depth: _depth.toInt()),
  );
}

class _SierpPainter extends CustomPainter {
  final int depth;

  _SierpPainter({required this.depth});

  @override
  void paint(Canvas canvas, Size size) {
    final side = min(size.width, size.height);
    final totalLength = SierpDemo._marginFraction * side;

    // dist is the unit step: totalLength / (3 * 2^depth - 1)
    final divisor = SierpDemo._sideMultiplier * pow(SierpDemo._branchBase, depth) - 1;
    final dist = totalLength / divisor;

    final offsetX = (size.width - totalLength) / SierpDemo._centerDivisor;
    final offsetY = (size.height - totalLength) / SierpDemo._centerDivisor + dist;

    final path = Path()..moveTo(offsetX, offsetY);
    final cursor = _Cursor(offsetX, offsetY);

    _sierpinski(path, cursor, depth, dist);

    final paint = Paint()
      ..color = SierpDemo._curveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = SierpDemo._strokeWidth;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SierpPainter oldDelegate) =>
      oldDelegate.depth != depth;

  void _sierpinski(Path path, _Cursor c, int d, double dist) {
    _sierpB(path, c, d, dist);
    c.lineBy(path, dist, dist);
    _sierpC(path, c, d, dist);
    c.lineBy(path, dist, -dist);
    _sierpD(path, c, d, dist);
    c.lineBy(path, -dist, -dist);
    _sierpA(path, c, d, dist);
    c.lineBy(path, -dist, dist);
  }

  void _sierpA(Path path, _Cursor c, int d, double dist) {
    if (d == SierpDemo._baseDepth) {
      c.lineBy(path, -dist, dist);
      c.lineBy(path, -dist, 0);
      c.lineBy(path, -dist, -dist);
      return;
    }
    _sierpA(path, c, d - 1, dist);
    c.lineBy(path, -dist, dist);
    _sierpB(path, c, d - 1, dist);
    c.lineBy(path, -dist, 0);
    _sierpD(path, c, d - 1, dist);
    c.lineBy(path, -dist, -dist);
    _sierpA(path, c, d - 1, dist);
  }

  void _sierpB(Path path, _Cursor c, int d, double dist) {
    if (d == SierpDemo._baseDepth) {
      c.lineBy(path, dist, dist);
      c.lineBy(path, 0, dist);
      c.lineBy(path, -dist, dist);
      return;
    }
    _sierpB(path, c, d - 1, dist);
    c.lineBy(path, dist, dist);
    _sierpC(path, c, d - 1, dist);
    c.lineBy(path, 0, dist);
    _sierpA(path, c, d - 1, dist);
    c.lineBy(path, -dist, dist);
    _sierpB(path, c, d - 1, dist);
  }

  void _sierpC(Path path, _Cursor c, int d, double dist) {
    if (d == SierpDemo._baseDepth) {
      c.lineBy(path, dist, -dist);
      c.lineBy(path, dist, 0);
      c.lineBy(path, dist, dist);
      return;
    }
    _sierpC(path, c, d - 1, dist);
    c.lineBy(path, dist, -dist);
    _sierpD(path, c, d - 1, dist);
    c.lineBy(path, dist, 0);
    _sierpB(path, c, d - 1, dist);
    c.lineBy(path, dist, dist);
    _sierpC(path, c, d - 1, dist);
  }

  void _sierpD(Path path, _Cursor c, int d, double dist) {
    if (d == SierpDemo._baseDepth) {
      c.lineBy(path, -dist, -dist);
      c.lineBy(path, 0, -dist);
      c.lineBy(path, dist, -dist);
      return;
    }
    _sierpD(path, c, d - 1, dist);
    c.lineBy(path, -dist, -dist);
    _sierpA(path, c, d - 1, dist);
    c.lineBy(path, 0, -dist);
    _sierpC(path, c, d - 1, dist);
    c.lineBy(path, dist, -dist);
    _sierpD(path, c, d - 1, dist);
  }
}

/// Tracks the current drawing position for relative line-to operations,
/// mirroring VB6's CurrentX/CurrentY with `Line -Step(dx, dy)`.
class _Cursor {
  double x;
  double y;

  _Cursor(this.x, this.y);

  void lineBy(Path path, double dx, double dy) {
    x += dx;
    y += dy;
    path.lineTo(x, y);
  }
}
