import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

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
      Offset(xMid, yMid + halfLen * sqrtThird * 2),
      Offset(xMid + halfLen, yMid - halfLen * sqrtThird),
      Offset(xMid - halfLen, yMid - halfLen * sqrtThird),
    ];

    // Use the library function to generate the snowflake points.
    final points = kochSnowflake(
      depth: depth,
      theta: thetaRad,
      initiator: initiator,
    );

    if (points.isEmpty) return;

    // Build path from the generated points.
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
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
