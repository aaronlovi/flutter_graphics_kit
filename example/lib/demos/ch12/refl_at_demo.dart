import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch12/ReflAt.frm — demonstrates 2D reflection of
/// line segments across an arbitrary line using matrix-style point
/// transformation. Draws axes, a reflection line, and a square with
/// diagonals, then reflects the shape across the line when enabled.
class ReflAtDemo extends StatefulWidget {
  /// Coordinate system bounds (matching VB6 ScaleLeft/ScaleTop/ScaleWidth).
  static const _coordMinX = -1.0;
  static const _coordMaxX = 6.0;
  static const _coordMinY = -1.0;
  static const _coordMaxY = 6.0;

  /// Reflection line endpoints (from VB6 constants).
  static const _lineX1 = 0.75;
  static const _lineY1 = -0.5;
  static const _lineX2 = 3.75;
  static const _lineY2 = 5.5;

  /// Axis length in coordinate units.
  static const _axisLength = 5.0;

  /// Object vertices (square from (1,3) to (2,4)).
  static const _objectLeft = 1.0;
  static const _objectBottom = 3.0;
  static const _objectRight = 2.0;
  static const _objectTop = 4.0;

  /// Drawing style constants.
  static const _axisStrokeWidth = 1.5;
  static const _reflectionLineStrokeWidth = 1.5;
  static const _objectStrokeWidth = 2.0;
  static const _reflectedStrokeWidth = 2.0;
  static const _canvasPadding = 16.0;

  /// Colors.
  static const _axisColor = Color(0xFF000000);
  static const _reflectionLineColor = Color(0xFF888888);
  static const _originalColor = Color(0xFF2196F3);
  static const _reflectedColor = Color(0xFFF44336);

  const ReflAtDemo({super.key});

  @override
  State<ReflAtDemo> createState() => _ReflAtDemoState();
}

class _ReflAtDemoState extends State<ReflAtDemo> {
  bool _reflect = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 12: Transformations - Reflect At'),
    ),
    body: Column(
      children: [
        Expanded(child: _buildCanvas()),
        _buildControls(),
      ],
    ),
  );

  Widget _buildCanvas() => Padding(
    padding: const EdgeInsets.all(ReflAtDemo._canvasPadding),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final side = min(constraints.maxWidth, constraints.maxHeight);
        return Center(
          child: SizedBox(
            width: side,
            height: side,
            child: CustomPaint(
              painter: _ReflAtPainter(reflect: _reflect),
              size: Size(side, side),
            ),
          ),
        );
      },
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Checkbox(
          value: _reflect,
          onChanged: (v) => setState(() => _reflect = v ?? false),
        ),
        const Text('Reflect'),
      ],
    ),
  );
}

/// A line segment defined by two endpoints in coordinate space.
class _Segment {
  final Offset from;
  final Offset to;

  const _Segment(this.from, this.to);

  /// Returns a new segment with both endpoints reflected across the given line.
  _Segment reflected(double slope, double intercept) => _Segment(
    reflectPointAcrossLine(from, slope, intercept),
    reflectPointAcrossLine(to, slope, intercept),
  );
}

class _ReflAtPainter extends CustomPainter {
  final bool reflect;

  _ReflAtPainter({required this.reflect});

  /// Number of axis/reflection-line segments that are not transformed.
  static const _fixedSegmentCount = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final mapX = RangeMapper(
      inputMin: ReflAtDemo._coordMinX,
      inputMax: ReflAtDemo._coordMaxX,
      outputMin: 0,
      outputMax: size.width,
    );
    final mapY = RangeMapper(
      inputMin: ReflAtDemo._coordMinY,
      inputMax: ReflAtDemo._coordMaxY,
      outputMin: size.height,
      outputMax: 0,
    );

    final segments = _buildSegments();
    final axisPaint = Paint()
      ..color = ReflAtDemo._axisColor
      ..strokeWidth = ReflAtDemo._axisStrokeWidth
      ..style = PaintingStyle.stroke;
    final reflLinePaint = Paint()
      ..color = ReflAtDemo._reflectionLineColor
      ..strokeWidth = ReflAtDemo._reflectionLineStrokeWidth
      ..style = PaintingStyle.stroke;

    // Draw axes.
    _drawSegment(canvas, segments[0], mapX, mapY, axisPaint);
    _drawSegment(canvas, segments[1], mapX, mapY, axisPaint);

    // Draw reflection line.
    _drawSegment(canvas, segments[2], mapX, mapY, reflLinePaint);

    // Draw original object.
    final objectPaint = Paint()
      ..color = ReflAtDemo._originalColor
      ..strokeWidth = ReflAtDemo._objectStrokeWidth
      ..style = PaintingStyle.stroke;
    for (var i = _fixedSegmentCount; i < segments.length; i++) {
      _drawSegment(canvas, segments[i], mapX, mapY, objectPaint);
    }

    if (!reflect) return;

    // Compute slope and intercept of the reflection line.
    final dx = ReflAtDemo._lineX2 - ReflAtDemo._lineX1;
    final dy = ReflAtDemo._lineY2 - ReflAtDemo._lineY1;
    final slope = dy / dx;
    final intercept = ReflAtDemo._lineY1 - slope * ReflAtDemo._lineX1;

    final reflectedPaint = Paint()
      ..color = ReflAtDemo._reflectedColor
      ..strokeWidth = ReflAtDemo._reflectedStrokeWidth
      ..style = PaintingStyle.stroke;

    for (var i = _fixedSegmentCount; i < segments.length; i++) {
      final rs = segments[i].reflected(slope, intercept);
      _drawSegment(canvas, rs, mapX, mapY, reflectedPaint);
    }
  }

  List<_Segment> _buildSegments() => [
    // Axes.
    const _Segment(Offset.zero, Offset(ReflAtDemo._axisLength, 0)),
    const _Segment(Offset.zero, Offset(0, ReflAtDemo._axisLength)),
    // Reflection line.
    const _Segment(
      Offset(ReflAtDemo._lineX1, ReflAtDemo._lineY1),
      Offset(ReflAtDemo._lineX2, ReflAtDemo._lineY2),
    ),
    // Square edges.
    const _Segment(
      Offset(ReflAtDemo._objectLeft, ReflAtDemo._objectBottom),
      Offset(ReflAtDemo._objectRight, ReflAtDemo._objectBottom),
    ),
    const _Segment(
      Offset(ReflAtDemo._objectRight, ReflAtDemo._objectBottom),
      Offset(ReflAtDemo._objectRight, ReflAtDemo._objectTop),
    ),
    const _Segment(
      Offset(ReflAtDemo._objectRight, ReflAtDemo._objectTop),
      Offset(ReflAtDemo._objectLeft, ReflAtDemo._objectTop),
    ),
    const _Segment(
      Offset(ReflAtDemo._objectLeft, ReflAtDemo._objectTop),
      Offset(ReflAtDemo._objectLeft, ReflAtDemo._objectBottom),
    ),
    // Diagonals.
    const _Segment(
      Offset(ReflAtDemo._objectLeft, ReflAtDemo._objectBottom),
      Offset(ReflAtDemo._objectRight, ReflAtDemo._objectTop),
    ),
    const _Segment(
      Offset(ReflAtDemo._objectRight, ReflAtDemo._objectBottom),
      Offset(ReflAtDemo._objectLeft, ReflAtDemo._objectTop),
    ),
  ];

  void _drawSegment(
    Canvas canvas,
    _Segment seg,
    RangeMapper mapX,
    RangeMapper mapY,
    Paint paint,
  ) {
    canvas.drawLine(
      Offset(mapX.map(seg.from.dx), mapY.map(seg.from.dy)),
      Offset(mapX.map(seg.to.dx), mapY.map(seg.to.dy)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ReflAtPainter oldDelegate) => reflect != oldDelegate.reflect;
}
