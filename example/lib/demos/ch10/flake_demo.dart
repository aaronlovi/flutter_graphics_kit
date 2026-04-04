import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/Flake.frm -- Koch snowflake fractal drawn
/// recursively with configurable recursion depth and generator angle.
///
/// Draws a Koch snowflake fractal with adjustable depth and angle parameters.
///
/// The initiator is an equilateral triangle centred in the canvas. Each edge
/// is recursively subdivided by a four-segment generator whose bump angle
/// is controlled by the theta slider. Depth 0 draws a plain triangle;
/// higher depths produce increasingly detailed fractal edges.
class FlakeDemo extends StatefulWidget {
  static const title = 'Chapter 10: Fractals - Snowflake';

  static const _defaultDepth = 3.0;
  static const _minDepth = 0.0;
  static const _maxDepth = 6.0;

  static const _defaultTheta = 60.0;
  static const _minTheta = 10.0;
  static const _maxTheta = 89.0;

  /// Number of vertices in the equilateral-triangle initiator.
  static const _initiatorPoints = 3;

  /// Number of angular turns per generator segment.
  static const _generatorSegments = 4;

  /// Fraction of canvas dimension used for sizing the triangle.
  static const _canvasFillFraction = 0.8;

  /// Equilateral triangle height factor: sqrt(3).
  static final _sqrt3 = sqrt(3);

  /// Stroke width for the fractal edges.
  static const _strokeWidth = 1.0;

  /// Degrees-to-radians conversion factor.
  static const _degreesToRadians = pi / 180;

  /// Vertical fitting divisor: sqrt(3) * 4/3 (full equilateral triangle height
  /// including the portion below centre).
  static const _verticalFitDivisor = 4.0 / 3.0;

  /// Fraction of sqrt(3) for the top portion of the triangle (1/3 of height).
  static const _topHeightFraction = 1.0 / 3.0;

  /// Fraction of sqrt(3) for the bottom portion of the triangle (2/3 of height).
  static const _bottomHeightFraction = 2.0 / 3.0;

  /// The generator delta-theta offsets are: [0, +theta, -2*theta, +theta].
  /// Index 0 is the multiplier for the first turn (always 0).
  static const _generatorMultipliers = [0.0, 1.0, -2.0, 1.0];

  const FlakeDemo({super.key});

  @override
  State<FlakeDemo> createState() => _FlakeDemoState();
}

class _FlakeDemoState extends State<FlakeDemo> {
  double _depth = FlakeDemo._defaultDepth;
  double _theta = FlakeDemo._defaultTheta;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(FlakeDemo.title)),
    body: Column(
      children: [
        _buildControls(),
        Expanded(
          child: CustomPaint(
            painter: _FlakePainter(
              depth: _depth.toInt(),
              thetaDegrees: _theta,
            ),
            size: Size.infinite,
          ),
        ),
      ],
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: SliderControl(
            label: 'Depth',
            value: _depth,
            min: FlakeDemo._minDepth,
            max: FlakeDemo._maxDepth,
            divisions: (FlakeDemo._maxDepth - FlakeDemo._minDepth).toInt(),
            displayValue: _depth.toInt().toString(),
            onChanged: (v) => setState(() => _depth = v),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: SliderControl(
            label: 'Theta',
            value: _theta,
            min: FlakeDemo._minTheta,
            max: FlakeDemo._maxTheta,
            divisions: (FlakeDemo._maxTheta - FlakeDemo._minTheta).toInt(),
            displayValue: '${_theta.toInt()}\u00B0',
            onChanged: (v) => setState(() => _theta = v),
          ),
        ),
      ],
    ),
  );
}

class _FlakePainter extends CustomPainter {
  final int depth;
  final double thetaDegrees;

  const _FlakePainter({
    required this.depth,
    required this.thetaDegrees,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final thetaRadians = thetaDegrees * FlakeDemo._degreesToRadians;
    final scaleFactor = _scaleFactor(thetaRadians);

    // Compute the largest equilateral triangle that fits.
    final vunit =
        FlakeDemo._canvasFillFraction *
        size.height /
        (FlakeDemo._sqrt3 * FlakeDemo._verticalFitDivisor);
    final hunit = FlakeDemo._canvasFillFraction * size.width / 2;
    final unit = min(vunit, hunit);
    final length = unit * 2;

    // Build the initiator triangle (equilateral, centred).
    final cx = size.width / 2;
    final cy = size.height / 2;
    final initiator = _buildInitiator(cx, cy, length);

    // Draw fractal edges between successive initiator vertices.
    final paint = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = FlakeDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path();
    for (var i = 0; i < FlakeDemo._initiatorPoints; i++) {
      final p1 = initiator[i];
      final p2 = initiator[(i + 1) % FlakeDemo._initiatorPoints];
      final dx = p2.dx - p1.dx;
      final dy = p2.dy - p1.dy;
      final baseTheta = atan2(dy, dx);

      final edgePoints = <Offset>[p1];
      _drawFlakeEdge(
        depth,
        p1.dx,
        p1.dy,
        baseTheta,
        length,
        scaleFactor,
        thetaRadians,
        edgePoints,
      );

      path.moveTo(edgePoints.first.dx, edgePoints.first.dy);
      for (var j = 1; j < edgePoints.length; j++) {
        path.lineTo(edgePoints[j].dx, edgePoints[j].dy);
      }
    }

    canvas.drawPath(path, paint);
  }

  /// Builds the three vertices of the equilateral-triangle initiator.
  List<Offset> _buildInitiator(double cx, double cy, double length) {
    final halfLen = length / 2;
    // Vertex order matches VB6: right, left, bottom — then wrap.
    final topY = cy - halfLen * FlakeDemo._sqrt3 * FlakeDemo._topHeightFraction;
    final bottomY =
        cy + halfLen * FlakeDemo._sqrt3 * FlakeDemo._bottomHeightFraction;
    return [
      Offset(cx, bottomY), // VB6 index 0 (= index 3)
      Offset(cx + halfLen, topY), // VB6 index 1
      Offset(cx - halfLen, topY), // VB6 index 2
    ];
  }

  /// Recursively subdivides an edge and appends endpoint offsets.
  void _drawFlakeEdge(
    int depth,
    double x1,
    double y1,
    double theta,
    double dist,
    double scaleFactor,
    double thetaRadians,
    List<Offset> points,
  ) {
    if (depth <= 0) {
      final x2 = x1 + dist * cos(theta);
      final y2 = y1 + dist * sin(theta);
      points.add(Offset(x2, y2));
      return;
    }

    final subDist = dist * scaleFactor;
    var currentX = x1;
    var currentY = y1;
    var currentTheta = theta;

    for (var i = 0; i < FlakeDemo._generatorSegments; i++) {
      currentTheta += FlakeDemo._generatorMultipliers[i] * thetaRadians;
      _drawFlakeEdge(
        depth - 1,
        currentX,
        currentY,
        currentTheta,
        subDist,
        scaleFactor,
        thetaRadians,
        points,
      );
      // Advance to the last appended point for the next segment.
      final last = points.last;
      currentX = last.dx;
      currentY = last.dy;
    }
  }

  /// Koch generator scale factor: each sub-edge is this fraction of the parent.
  static double _scaleFactor(double thetaRadians) =>
      1 / (2 * (1 + cos(thetaRadians)));

  @override
  bool shouldRepaint(_FlakePainter oldDelegate) =>
      depth != oldDelegate.depth || thetaDegrees != oldDelegate.thetaDegrees;
}
