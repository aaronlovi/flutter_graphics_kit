import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch12/RotAt.frm -- demonstrates 2D rotation around
/// an arbitrary point using homogeneous transformation matrices. A square with
/// diagonals is rotated around its centre while the coordinate axes remain
/// fixed, showing how translate-rotate-translate composes to produce rotation
/// about a point other than the origin.
class RotAtDemo extends StatefulWidget {
  const RotAtDemo({super.key});

  static const _defaultAngleDegrees = 0.0;
  static const _angleMin = -360.0;
  static const _angleMax = 360.0;
  static const _angleDivisions = 720;

  /// World-coordinate bounds (matching VB6 ScaleLeft/ScaleTop/ScaleWidth/ScaleHeight).
  static const _worldMinX = -1.0;
  static const _worldMaxX = 6.0;
  static const _worldMinY = -1.0;
  static const _worldMaxY = 6.0;

  /// Centre of rotation (centre of the square).
  static const _pivotX = 2.0;
  static const _pivotY = 2.0;

  /// Axis length in world coordinates.
  static const _axisLength = 5.0;

  static const _axisStrokeWidth = 1.0;
  static const _shapeStrokeWidth = 2.0;
  static const _pivotRadius = 4.0;

  static const _axisColor = Color(0xFFBDBDBD);
  static const _shapeColor = Color(0xFF1565C0);
  static const _pivotColor = Color(0xFFE53935);

  static const _canvasFlex = 3;
  static const _controlsFlex = 1;

  @override
  State<RotAtDemo> createState() => _RotAtDemoState();
}

class _RotAtDemoState extends State<RotAtDemo> {
  double _angleDegrees = RotAtDemo._defaultAngleDegrees;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 12: 2D Transforms - Rotate Around Point'),
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    ),
    body: _buildBody(),
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: RotAtDemo._canvasFlex, child: _buildCanvas()),
        const SizedBox(width: 16),
        Expanded(flex: RotAtDemo._controlsFlex, child: _buildControls()),
      ],
    ),
  );

  Widget _buildCanvas() => AspectRatio(
    aspectRatio: 1.0,
    child: CustomPaint(
      size: Size.infinite,
      painter: _RotAtPainter(angleDegrees: _angleDegrees),
    ),
  );

  Widget _buildControls() => SliderControl(
    label: 'Angle',
    value: _angleDegrees,
    min: RotAtDemo._angleMin,
    max: RotAtDemo._angleMax,
    divisions: RotAtDemo._angleDivisions,
    displayValue: '${_angleDegrees.toStringAsFixed(1)}${"\u00B0"}',
    onChanged: (v) => setState(() => _angleDegrees = v),
  );
}

class _RotAtPainter extends CustomPainter {
  static const _degreesToRadians = pi / 180.0;

  final double angleDegrees;

  _RotAtPainter({required this.angleDegrees});

  @override
  void paint(Canvas canvas, Size size) {
    final worldWidth = RotAtDemo._worldMaxX - RotAtDemo._worldMinX;
    final worldHeight = RotAtDemo._worldMaxY - RotAtDemo._worldMinY;

    // Map world coordinates to pixel coordinates (Y flipped).
    double toPixelX(double wx) =>
        (wx - RotAtDemo._worldMinX) / worldWidth * size.width;
    double toPixelY(double wy) =>
        (1.0 - (wy - RotAtDemo._worldMinY) / worldHeight) * size.height;

    _drawAxes(canvas, toPixelX, toPixelY);
    _drawShape(canvas, toPixelX, toPixelY);
    _drawPivot(canvas, toPixelX, toPixelY);
  }

  void _drawAxes(
    Canvas canvas,
    double Function(double) toPixelX,
    double Function(double) toPixelY,
  ) {
    final axisPaint = Paint()
      ..color = RotAtDemo._axisColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = RotAtDemo._axisStrokeWidth;

    // X axis.
    canvas.drawLine(
      Offset(toPixelX(0), toPixelY(0)),
      Offset(toPixelX(RotAtDemo._axisLength), toPixelY(0)),
      axisPaint,
    );
    // Y axis.
    canvas.drawLine(
      Offset(toPixelX(0), toPixelY(0)),
      Offset(toPixelX(0), toPixelY(RotAtDemo._axisLength)),
      axisPaint,
    );
  }

  void _drawShape(
    Canvas canvas,
    double Function(double) toPixelX,
    double Function(double) toPixelY,
  ) {
    final theta = angleDegrees * _degreesToRadians;
    const pivot = Offset(RotAtDemo._pivotX, RotAtDemo._pivotY);

    // Rotate a world-coordinate point around the pivot.
    Offset rotateAndProject(double wx, double wy) {
      final rotated = rotatePointAround(Offset(wx, wy), pivot, theta);
      return Offset(toPixelX(rotated.dx), toPixelY(rotated.dy));
    }

    final shapePaint = Paint()
      ..color = RotAtDemo._shapeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = RotAtDemo._shapeStrokeWidth;

    // Square vertices (from VB6 data: 1,1 -> 3,1 -> 3,3 -> 1,3).
    final p11 = rotateAndProject(1, 1);
    final p31 = rotateAndProject(3, 1);
    final p33 = rotateAndProject(3, 3);
    final p13 = rotateAndProject(1, 3);

    // Square edges.
    canvas.drawLine(p11, p31, shapePaint);
    canvas.drawLine(p31, p33, shapePaint);
    canvas.drawLine(p33, p13, shapePaint);
    canvas.drawLine(p13, p11, shapePaint);

    // Diagonals.
    canvas.drawLine(p11, p33, shapePaint);
    canvas.drawLine(p31, p13, shapePaint);
  }

  void _drawPivot(
    Canvas canvas,
    double Function(double) toPixelX,
    double Function(double) toPixelY,
  ) {
    final pivotPaint = Paint()
      ..color = RotAtDemo._pivotColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(toPixelX(RotAtDemo._pivotX), toPixelY(RotAtDemo._pivotY)),
      RotAtDemo._pivotRadius,
      pivotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RotAtPainter oldDelegate) =>
      angleDegrees != oldDelegate.angleDegrees;
}
