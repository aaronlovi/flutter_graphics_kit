import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/FlakeAn2.frm — animated Koch snowflake fractal
/// that morphs from a triangle to a full snowflake as the generator angle
/// increases from 0 to a target value.
///
/// The snowflake starts as an equilateral triangle and animates through
/// increasing generator angles, showing how the fractal curve evolves.
class FlakeAn2Demo extends StatefulWidget {
  const FlakeAn2Demo({super.key});

  /// Title for the demo registry.
  static const title = 'Chapter 10: Fractals - Snowflake Animation';

  // --- Configuration constants ---

  /// Default recursion depth.
  static const defaultDepth = 3;

  /// Minimum recursion depth.
  static const minDepth = 0;

  /// Maximum recursion depth.
  static const maxDepth = 6;

  /// Default target angle in degrees.
  static const defaultTargetAngle = 60.0;

  /// Minimum target angle in degrees.
  static const minTargetAngle = 5.0;

  /// Maximum target angle in degrees.
  static const maxTargetAngle = 90.0;

  /// Angle increment per animation frame in degrees.
  static const angleStepDegrees = 5.0;

  /// Duration per animation frame.
  static const frameDuration = Duration(milliseconds: 50);

  /// Fraction of the available canvas dimension to use for sizing.
  static const canvasFitFraction = 0.9;

  /// Number of sides in the initiator triangle.
  static const initiatorSides = 3;

  /// Number of generator segments per edge.
  static const generatorSegments = 4;

  /// Stroke width for the snowflake outline.
  static const strokeWidth = 1.5;

  /// Font size for the angle overlay label.
  static const overlayFontSize = 14.0;

  /// Padding offset for the angle overlay label.
  static const overlayPadding = 8.0;

  /// Color for the angle overlay label text.
  static const overlayTextColor = Color(0xFF333333);

  /// Color for the snowflake stroke.
  static const strokeColor = Color(0xFF000000);

  /// Height of an equilateral triangle relative to side length: sqrt(3).
  static const triangleHeightFactor = 1.7320508075688772; // sqrt(3)

  /// Ratio to compute triangle vertical offset: 4/3 of the height factor.
  static const triangleVerticalRatio = 4.0 / 3.0;

  /// Degrees-to-radians conversion factor.
  static const degreesToRadians = pi / 180;

  @override
  State<FlakeAn2Demo> createState() => _FlakeAn2DemoState();
}

class _FlakeAn2DemoState extends State<FlakeAn2Demo> {
  int _depth = FlakeAn2Demo.defaultDepth;
  double _targetAngle = FlakeAn2Demo.defaultTargetAngle;
  double _currentAngle = FlakeAn2Demo.defaultTargetAngle;
  bool _isAnimating = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(FlakeAn2Demo.title)),
    body: Column(
      children: [
        _buildControls(),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1.0,
              child: CustomPaint(
                painter: _SnowflakePainter(
                  depth: _depth,
                  angleDegrees: _currentAngle,
                ),
                size: Size.infinite,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      children: [
        SliderControl(
          label: 'Depth',
          value: _depth.toDouble(),
          min: FlakeAn2Demo.minDepth.toDouble(),
          max: FlakeAn2Demo.maxDepth.toDouble(),
          divisions:
              FlakeAn2Demo.maxDepth - FlakeAn2Demo.minDepth,
          displayValue: '$_depth',
          onChanged: _isAnimating
              ? null
              : (v) => setState(() {
                  _depth = v.round();
                }),
        ),
        SliderControl(
          label: 'Target Angle',
          value: _targetAngle,
          min: FlakeAn2Demo.minTargetAngle,
          max: FlakeAn2Demo.maxTargetAngle,
          divisions: (FlakeAn2Demo.maxTargetAngle -
                  FlakeAn2Demo.minTargetAngle) ~/
              FlakeAn2Demo.angleStepDegrees,
          displayValue: '${_targetAngle.round()}°',
          onChanged: _isAnimating
              ? null
              : (v) => setState(() {
                  _targetAngle = v;
                  _currentAngle = v;
                }),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _isAnimating ? null : _animate,
          child: const Text('Animate'),
        ),
      ],
    ),
  );

  Future<void> _animate() async {
    setState(() => _isAnimating = true);

    for (var angle = 0.0;
        angle <= _targetAngle;
        angle += FlakeAn2Demo.angleStepDegrees) {
      if (!mounted) return;
      setState(() => _currentAngle = angle);
      await Future.delayed(FlakeAn2Demo.frameDuration);
    }

    if (!mounted) return;
    setState(() {
      _currentAngle = _targetAngle;
      _isAnimating = false;
    });
  }
}

class _SnowflakePainter extends CustomPainter {
  final int depth;
  final double angleDegrees;

  const _SnowflakePainter({
    required this.depth,
    required this.angleDegrees,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final thetaRad = angleDegrees * FlakeAn2Demo.degreesToRadians;

    // Compute the side length that fits the canvas.
    final vUnit = FlakeAn2Demo.canvasFitFraction *
        size.height /
        (FlakeAn2Demo.triangleHeightFactor *
            FlakeAn2Demo.triangleVerticalRatio);
    final hUnit = FlakeAn2Demo.canvasFitFraction * size.width / 2;
    final unit = min(vUnit, hUnit);
    final length = 2 * unit;

    // Compute initiator triangle vertices (equilateral, centred).
    final xMid = size.width / 2;
    final yMid = size.height / 2;
    final halfLen = length / 2;
    final sqrtThird = FlakeAn2Demo.triangleHeightFactor / 3;

    final initiator = [
      // Point 0 (= point 3, bottom) is the starting/closing point.
      Offset(xMid, yMid + halfLen * sqrtThird * 2),
      Offset(xMid + halfLen, yMid - halfLen * sqrtThird),
      Offset(xMid - halfLen, yMid - halfLen * sqrtThird),
      Offset(xMid, yMid + halfLen * sqrtThird * 2),
    ];

    // Build the generator angle deltas and scale factor.
    final scaleFactor = 1.0 / (2 * (1 + cos(thetaRad)));
    final generatorDTheta = [
      0.0,
      thetaRad,
      -2 * thetaRad,
      thetaRad,
    ];

    // Build the complete path by iterating over each initiator edge.
    final path = Path();
    var first = true;

    for (var i = 0;
        i < FlakeAn2Demo.initiatorSides;
        i++) {
      final p1 = initiator[i];
      final p2 = initiator[i + 1];
      final dx = p2.dx - p1.dx;
      final dy = p2.dy - p1.dy;
      final edgeTheta = atan2(dy, dx);

      final points = <Offset>[];
      _generateEdge(
        depth,
        p1.dx,
        p1.dy,
        edgeTheta,
        length,
        scaleFactor,
        generatorDTheta,
        points,
      );

      for (final pt in points) {
        if (first) {
          path.moveTo(pt.dx, pt.dy);
          first = false;
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
    }

    path.close();

    final paint = Paint()
      ..color = FlakeAn2Demo.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = FlakeAn2Demo.strokeWidth;

    canvas.drawPath(path, paint);

    // Draw angle label overlay.
    _drawAngleLabel(canvas, size);
  }

  /// Recursively generates points for one edge of the snowflake.
  ///
  /// At depth 0, adds the endpoint of a straight line segment.
  /// At higher depths, subdivides into [FlakeAn2Demo.generatorSegments]
  /// sub-edges using the generator angle pattern.
  void _generateEdge(
    int d,
    double x,
    double y,
    double theta,
    double dist,
    double scaleFactor,
    List<double> generatorDTheta,
    List<Offset> points,
  ) {
    if (d <= 0) {
      final x2 = x + dist * cos(theta);
      final y2 = y + dist * sin(theta);
      points.add(Offset(x2, y2));
      return;
    }

    final subDist = dist * scaleFactor;
    var cx = x;
    var cy = y;
    var subTheta = theta;

    for (var i = 0; i < FlakeAn2Demo.generatorSegments; i++) {
      subTheta += generatorDTheta[i];
      _generateEdge(
        d - 1,
        cx,
        cy,
        subTheta,
        subDist,
        scaleFactor,
        generatorDTheta,
        points,
      );
      // After recursion, the last point added is the new current position.
      final last = points.last;
      cx = last.dx;
      cy = last.dy;
    }
  }

  void _drawAngleLabel(Canvas canvas, Size size) {
    final textSpan = TextSpan(
      text: 'θ = ${angleDegrees.round()}°',
      style: const TextStyle(
        color: FlakeAn2Demo.overlayTextColor,
        fontSize: FlakeAn2Demo.overlayFontSize,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      const Offset(FlakeAn2Demo.overlayPadding, FlakeAn2Demo.overlayPadding),
    );
  }

  @override
  bool shouldRepaint(covariant _SnowflakePainter oldDelegate) =>
      oldDelegate.depth != depth ||
      oldDelegate.angleDegrees != angleDegrees;
}
