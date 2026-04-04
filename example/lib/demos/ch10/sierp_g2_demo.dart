// Replicates vb_reference/Ch10/SierpG2.frm — draws a Sierpinski gasket curve
// at adjustable recursion depth. The curve approximates the Sierpinski triangle
// using a recursive subdivision that splits into three sub-curves with
// alternating turn directions.
import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Draws a Sierpinski gasket curve at adjustable depth.
///
/// At each recursion level the curve splits into three sub-curves, each at half
/// the distance and with alternating turn angles of +/- PI/3. At depth 0, a
/// single line segment is drawn. The resulting shape traces the outline of a
/// Sierpinski triangle fractal.
class SierpG2Demo extends StatefulWidget {
  static const _title = 'Chapter 10: Fractals - Sierpinski Gasket Curve';
  static const _defaultDepth = 5;
  static const _minDepth = 1.0;
  static const _maxDepth = 9.0;
  static const _canvasPaddingFraction = 0.05;
  static const _usableFraction = 0.9;
  static const _strokeWidth = 1.0;
  static const _curveColor = Color(0xFF000000);
  static const _turnAngle = pi / 3;
  static const _initialTheta = 0.0;
  static const _heightToWidthRatio = 2.0;
  static const _subdivisionFactor = 2;
  static final _equilateralHeightFactor = sqrt(3);

  const SierpG2Demo({super.key});

  @override
  State<SierpG2Demo> createState() => _SierpG2DemoState();
}

class _SierpG2DemoState extends State<SierpG2Demo> {
  int _depth = SierpG2Demo._defaultDepth;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(SierpG2Demo._title)),
    body: Column(
      children: [
        _buildControls(),
        Expanded(
          child: Center(
            child: CustomPaint(
              painter: _SierpGasketPainter(depth: _depth),
              size: Size.infinite,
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
      min: SierpG2Demo._minDepth,
      max: SierpG2Demo._maxDepth,
      divisions: (SierpG2Demo._maxDepth - SierpG2Demo._minDepth).toInt(),
      displayValue: '$_depth',
      onChanged: (v) => setState(() => _depth = v.toInt()),
    ),
  );
}

class _SierpGasketPainter extends CustomPainter {
  final int depth;

  _SierpGasketPainter({required this.depth});

  @override
  void paint(Canvas canvas, Size size) {
    // Fit the curve to the canvas, matching the VB6 sizing logic.
    final usableWidth = size.width * SierpG2Demo._usableFraction;
    final usableHeight = size.height * SierpG2Demo._usableFraction *
        SierpG2Demo._heightToWidthRatio / SierpG2Demo._equilateralHeightFactor;
    final totalLength = min(usableWidth, usableHeight);

    final startX = size.width * SierpG2Demo._canvasPaddingFraction;
    final startY = size.height * (1 - SierpG2Demo._canvasPaddingFraction);

    final pen = [startX, startY];
    final path = Path()..moveTo(startX, startY);
    _sierpinskiGasket(path, pen, depth, SierpG2Demo._initialTheta, totalLength,
        -SierpG2Demo._turnAngle);

    final paint = Paint()
      ..color = SierpG2Demo._curveColor
      ..strokeWidth = SierpG2Demo._strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, paint);
  }

  /// Recursively builds the Sierpinski gasket curve path.
  ///
  /// [pen] is a two-element list `[x, y]` tracking the current drawing
  /// position, updated in place as line segments are added. This mirrors the
  /// VB6 implicit `CurrentX`/`CurrentY` pen position that advances with each
  /// `Line -Step` call.
  ///
  /// At depth > 0, three sub-curves are drawn at half the distance with
  /// alternating turn direction. At depth 0, a single line segment is drawn.
  void _sierpinskiGasket(
    Path path,
    List<double> pen,
    int d,
    double theta,
    double dist,
    double turn,
  ) {
    if (d <= 0) {
      final nx = pen[0] + dist * cos(theta);
      final ny = pen[1] + dist * sin(theta);
      path.lineTo(nx, ny);
      pen[0] = nx;
      pen[1] = ny;
      return;
    }

    final halfDist = dist / SierpG2Demo._subdivisionFactor;
    _sierpinskiGasket(path, pen, d - 1, theta + turn, halfDist, -turn);
    _sierpinskiGasket(path, pen, d - 1, theta, halfDist, turn);
    _sierpinskiGasket(path, pen, d - 1, theta - turn, halfDist, -turn);
  }

  @override
  bool shouldRepaint(_SierpGasketPainter oldDelegate) =>
      oldDelegate.depth != depth;
}
