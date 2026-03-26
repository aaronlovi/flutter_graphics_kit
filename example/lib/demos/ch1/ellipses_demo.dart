import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch1/Ellipses.frm — compares three approaches to
/// drawing ellipses inside bounding rectangles.
///
/// - Circle: VB's Circle method draws a screen-round circle using the radius
///   in X logical units — it ignores the Y scale, so the circle may overflow
///   the bounding box vertically.
/// - Line Segments: parametric ellipse that fits the bounding box.
/// - Scaled Circle: Flutter's drawOval, which also fits the bounding box.
class EllipsesDemo extends StatelessWidget {
  const EllipsesDemo({super.key});

  // VB original's logical coordinate system.
  static const _logicalWidth = 200.0;
  static const _logicalHeight = 100.0;

  // Bounding boxes in logical coordinates.
  static const _boundingBoxes = [
    Rect.fromLTRB(10, 10, 90, 50),
    Rect.fromLTRB(100, 10, 190, 70),
    Rect.fromLTRB(10, 75, 190, 90),
  ];

  // VB Circle calls: center (x, y) and radius in logical X units.
  static const _circleDefs = [
    (cx: 50.0, cy: 30.0, radius: 40.0),
    (cx: 145.0, cy: 40.0, radius: 45.0),
    (cx: 100.0, cy: 82.5, radius: 15.0),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Ellipses'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      children: [
        _buildPanel('Circle', _EllipseMode.circle),
        const SizedBox(width: 16),
        _buildPanel('Line Segments', _EllipseMode.segments),
        const SizedBox(width: 16),
        _buildPanel('Scaled Circle', _EllipseMode.oval),
      ],
    ),
  );

  Widget _buildPanel(String label, _EllipseMode mode) => Expanded(
    child: Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 1.0,
          child: CustomPaint(
            size: Size.infinite,
            painter: _EllipsePainter(
              mode: mode,
              boxes: _boundingBoxes,
              circleDefs: _circleDefs,
            ),
          ),
        ),
      ],
    ),
  );
}

enum _EllipseMode { circle, segments, oval }

typedef _CircleDef = ({double cx, double cy, double radius});

class _EllipsePainter extends CustomPainter {
  static const _segmentCount = 20;

  final _EllipseMode mode;
  final List<Rect> boxes;
  final List<_CircleDef> circleDefs;

  _EllipsePainter({
    required this.mode,
    required this.boxes,
    required this.circleDefs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final xMapper = RangeMapper(
      inputMin: 0,
      inputMax: EllipsesDemo._logicalWidth,
      outputMin: 0,
      outputMax: size.width,
    );
    final yMapper = RangeMapper(
      inputMin: 0,
      inputMax: EllipsesDemo._logicalHeight,
      outputMin: 0,
      outputMax: size.height,
    );

    final boxPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke;

    final ellipsePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (var i = 0; i < boxes.length; i++) {
      final box = boxes[i];
      final scaledBox = Rect.fromLTRB(
        xMapper.map(box.left),
        yMapper.map(box.top),
        xMapper.map(box.right),
        yMapper.map(box.bottom),
      );

      canvas.drawRect(scaledBox, boxPaint);

      switch (mode) {
        case _EllipseMode.circle:
          final def = circleDefs[i];
          final center = Offset(xMapper.map(def.cx), yMapper.map(def.cy));
          // VB Circle uses the radius in X logical units and draws a
          // screen-round circle — the pixel radius is the same in both axes.
          final pixelRadius = xMapper.map(def.radius) - xMapper.map(0);
          canvas.drawCircle(center, pixelRadius, ellipsePaint);
        case _EllipseMode.segments:
          _drawEllipseWithSegments(canvas, scaledBox, ellipsePaint);
        case _EllipseMode.oval:
          canvas.drawOval(scaledBox, ellipsePaint);
      }
    }
  }

  void _drawEllipseWithSegments(Canvas canvas, Rect rect, Paint paint) {
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final rx = rect.width / 2;
    final ry = rect.height / 2;

    final path = Path();
    for (var i = 0; i <= _segmentCount; i++) {
      final theta = 2 * pi * i / _segmentCount;
      final x = cx + rx * cos(theta);
      final y = cy + ry * sin(theta);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _EllipsePainter oldDelegate) => false;
}
