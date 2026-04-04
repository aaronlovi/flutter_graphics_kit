import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/FlakeAn1.frm — Animated Koch snowflake fractal.
///
/// Draws a Koch snowflake that animates through increasing recursion depths,
/// smoothly morphing each edge by varying an offset parameter. The initiator
/// is an equilateral triangle and the generator replaces each edge with a
/// Koch curve variant whose bump angle (theta) is configurable.
class FlakeAn1Demo extends StatefulWidget {
  /// Number of animation frames per recursion depth level.
  static const framesPerDepth = 20;

  /// Milliseconds between animation frames.
  static const msPerFrame = 50;

  /// Number of sides in the initiator triangle.
  static const numInitiatorPoints = 3;

  /// Number of generator angle segments.
  static const numGeneratorAngles = 4;

  /// Fraction of the canvas used for the snowflake.
  static const canvasFillFraction = 0.9;

  /// Factor for computing vertical unit from height.
  static const verticalDivisor = 4.0 / 3.0;

  /// Horizontal divisor for computing horizontal unit from width.
  static const horizontalDivisor = 2.0;

  /// Minimum recursion depth.
  static const minDepth = 1;

  /// Maximum recursion depth.
  static const maxDepth = 6;

  /// Default recursion depth.
  static const defaultDepth = 3;

  /// Minimum theta angle in degrees.
  static const minTheta = 10.0;

  /// Maximum theta angle in degrees.
  static const maxTheta = 85.0;

  /// Default theta angle in degrees.
  static const defaultTheta = 60.0;

  /// Line stroke width for drawing edges.
  static const strokeWidth = 1.0;

  /// One-third factor for equilateral triangle geometry.
  static const oneThird = 1.0 / 3.0;

  /// Two-thirds factor for equilateral triangle geometry.
  static const twoThirds = 2.0 / 3.0;

  /// Degrees-to-radians conversion factor.
  static const degreesToRadians = pi / 180.0;

  /// Width of the control panel in logical pixels.
  static const controlPanelWidth = 200.0;

  /// Multiplier for the side length from the computed unit.
  static const lengthMultiplier = 2.0;

  /// Divisor in the Koch scale factor formula: 1 / (scaleFactorDivisor * (1 + cos(theta))).
  static const scaleFactorDivisor = 2.0;

  /// Multiplier for the third generator angle (-reverseAngleMultiplier * theta).
  static const reverseAngleMultiplier = 2.0;

  /// Halving divisor for midpoint and half-length calculations.
  static const halfDivisor = 2.0;

  /// Square root of 3, used in equilateral triangle geometry.
  static final sqrt3 = sqrt(3.0);

  /// Color used for drawing snowflake edges.
  static const edgeColor = Color(0xFF000000);

  const FlakeAn1Demo({super.key});

  @override
  State<FlakeAn1Demo> createState() => _FlakeAn1DemoState();
}

class _FlakeAn1DemoState extends State<FlakeAn1Demo> {
  int _depth = FlakeAn1Demo.defaultDepth;
  double _thetaDegrees = FlakeAn1Demo.defaultTheta;
  bool _isAnimating = false;

  // Animation state.
  int _currentDepth = 1;
  double _currentOffset = 0.0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 10: Fractals - Snowflake Animation'),
    ),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _FlakePainter(
                depth: _isAnimating ? _currentDepth : _depth,
                thetaRadians: _thetaDegrees * FlakeAn1Demo.degreesToRadians,
                offset: _currentOffset,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: FlakeAn1Demo.controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SliderControl(
            label: 'Depth',
            value: _depth.toDouble(),
            min: FlakeAn1Demo.minDepth.toDouble(),
            max: FlakeAn1Demo.maxDepth.toDouble(),
            divisions:
                FlakeAn1Demo.maxDepth - FlakeAn1Demo.minDepth,
            displayValue: '$_depth',
            onChanged: _isAnimating
                ? null
                : (v) => setState(() => _depth = v.round()),
          ),
          const SizedBox(height: 8),
          SliderControl(
            label: 'Theta',
            value: _thetaDegrees,
            min: FlakeAn1Demo.minTheta,
            max: FlakeAn1Demo.maxTheta,
            divisions: (FlakeAn1Demo.maxTheta - FlakeAn1Demo.minTheta).round(),
            displayValue: '${_thetaDegrees.round()}°',
            onChanged: _isAnimating
                ? null
                : (v) => setState(() => _thetaDegrees = v),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _isAnimating ? null : _startAnimation,
            child: const Text('Animate'),
          ),
        ],
      ),
    ),
  );

  Future<void> _startAnimation() async {
    final theta = _thetaDegrees * FlakeAn1Demo.degreesToRadians;
    final scaleFactor =
        1.0 / (FlakeAn1Demo.scaleFactorDivisor * (1.0 + cos(theta)));

    setState(() {
      _isAnimating = true;
      _currentDepth = 1;
      _currentOffset = 0.0;
    });

    for (var d = 1; d <= _depth; d++) {
      // Compute the offset increment for this depth level.
      // In VB6: doffset = length * ScaleFactor^depth * Sin(theta) / FRAMES
      // We normalize length to 1.0 here; the painter scales to fit.
      final segmentLength = pow(scaleFactor, d) * sin(theta);
      final dOffset = segmentLength / FlakeAn1Demo.framesPerDepth;
      var offset = dOffset;

      for (var f = 1; f <= FlakeAn1Demo.framesPerDepth; f++) {
        if (!mounted) return;

        setState(() {
          _currentDepth = d;
          _currentOffset = offset;
        });

        await Future<void>.delayed(
          const Duration(milliseconds: FlakeAn1Demo.msPerFrame),
        );

        offset += dOffset;
      }
    }

    if (!mounted) return;
    setState(() => _isAnimating = false);
  }
}

class _FlakePainter extends CustomPainter {
  final int depth;
  final double thetaRadians;
  final double offset;
  final double _scaleFactor;
  final List<double> _generatorDTheta;

  _FlakePainter({
    required this.depth,
    required this.thetaRadians,
    required this.offset,
  })  : _scaleFactor = 1.0 /
            (FlakeAn1Demo.scaleFactorDivisor * (1.0 + cos(thetaRadians))),
        _generatorDTheta = [
          0.0,
          thetaRadians,
          -FlakeAn1Demo.reverseAngleMultiplier * thetaRadians,
          thetaRadians,
        ];

  @override
  void paint(Canvas canvas, Size size) {

    // Compute the side length to fit the snowflake in the canvas.
    final vUnit = FlakeAn1Demo.canvasFillFraction *
        size.height /
        (FlakeAn1Demo.sqrt3 * FlakeAn1Demo.verticalDivisor);
    final hUnit = FlakeAn1Demo.canvasFillFraction *
        size.width /
        FlakeAn1Demo.horizontalDivisor;
    final unit = min(vUnit, hUnit);
    final length = FlakeAn1Demo.lengthMultiplier * unit;

    // Compute the initiator triangle vertices (equilateral, centered).
    final xMid = size.width / FlakeAn1Demo.halfDivisor;
    final yMid = size.height / FlakeAn1Demo.halfDivisor;
    final halfLength = length / FlakeAn1Demo.halfDivisor;
    final initiatorX = <double>[
      0, // placeholder for index 0, will be set to match index 3
      xMid + halfLength,
      xMid - halfLength,
      xMid,
    ];
    final initiatorY = <double>[
      0,
      yMid - halfLength * FlakeAn1Demo.sqrt3 * FlakeAn1Demo.oneThird,
      yMid - halfLength * FlakeAn1Demo.sqrt3 * FlakeAn1Demo.oneThird,
      yMid + halfLength * FlakeAn1Demo.sqrt3 * FlakeAn1Demo.twoThirds,
    ];
    // Close the triangle: point 0 = point 3.
    initiatorX[0] = initiatorX[3];
    initiatorY[0] = initiatorY[3];

    // Scale the offset to match the actual length (VB6 uses length directly).
    final scaledOffset = offset * length;

    final paint = Paint()
      ..color = FlakeAn1Demo.edgeColor
      ..strokeWidth = FlakeAn1Demo.strokeWidth
      ..style = PaintingStyle.stroke;

    // Draw the snowflake edges.
    final path = Path();
    for (var i = 1; i <= FlakeAn1Demo.numInitiatorPoints; i++) {
      final x1 = initiatorX[i - 1];
      final y1 = initiatorY[i - 1];
      final x2 = initiatorX[i];
      final y2 = initiatorY[i];
      final dx = x2 - x1;
      final dy = y2 - y1;
      final theta = atan2(dy, dx);

      final cursor = _Cursor(x1, y1);
      _drawFlakeEdge(path, depth, cursor, theta, length, scaledOffset);
    }

    canvas.drawPath(path, paint);
  }

  void _drawFlakeEdge(
    Path path,
    int depth,
    _Cursor cursor,
    double theta,
    double dist,
    double offset,
  ) {
    if (depth <= 1) {
      // Draw the four segments of the generator at the base level.
      final segDist = dist * _scaleFactor;
      final adj = segDist * cos(_generatorDTheta[1]);
      final hyp = sqrt(adj * adj + offset * offset);

      // Segment 1: straight ahead.
      var x2 = cursor.x + segDist * cos(theta);
      var y2 = cursor.y + segDist * sin(theta);
      path.moveTo(cursor.x, cursor.y);
      path.lineTo(x2, y2);
      cursor.x = x2;
      cursor.y = y2;

      // Segment 2: turn by dtheta computed from offset.
      final dTheta = atan2(offset, adj);
      var newTheta = theta + dTheta;
      x2 = cursor.x + hyp * cos(newTheta);
      y2 = cursor.y + hyp * sin(newTheta);
      path.moveTo(cursor.x, cursor.y);
      path.lineTo(x2, y2);
      cursor.x = x2;
      cursor.y = y2;

      // Segment 3: mirror turn.
      newTheta = theta - dTheta;
      x2 = cursor.x + hyp * cos(newTheta);
      y2 = cursor.y + hyp * sin(newTheta);
      path.moveTo(cursor.x, cursor.y);
      path.lineTo(x2, y2);
      cursor.x = x2;
      cursor.y = y2;

      // Segment 4: straight ahead.
      x2 = cursor.x + segDist * cos(theta);
      y2 = cursor.y + segDist * sin(theta);
      path.moveTo(cursor.x, cursor.y);
      path.lineTo(x2, y2);
      cursor.x = x2;
      cursor.y = y2;

      return;
    }

    // Recursively draw four sub-edges.
    final segDist = dist * _scaleFactor;
    for (var i = 0; i < FlakeAn1Demo.numGeneratorAngles; i++) {
      final newTheta = theta + _generatorDTheta[i];
      _drawFlakeEdge(path, depth - 1, cursor, newTheta, segDist, offset);
      // Update theta for the next iteration (cumulative rotation).
      theta = newTheta;
    }
  }

  @override
  bool shouldRepaint(_FlakePainter oldDelegate) =>
      depth != oldDelegate.depth ||
      thetaRadians != oldDelegate.thetaRadians ||
      offset != oldDelegate.offset;
}

/// Mutable cursor for tracking drawing position through recursive calls.
class _Cursor {
  double x;
  double y;

  _Cursor(this.x, this.y);
}
