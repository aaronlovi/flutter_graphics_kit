/// Replicates vb_reference/Ch12/ScaleAt.frm — demonstrates scaling around an
/// arbitrary point using the translate-scale-translate_back composition.
///
/// Draws coordinate axes and a unit square with diagonal crosses, then applies
/// Big (2x), Normal (1x), or Little (0.5x) scaling centred at the square's
/// midpoint (1.5, 1.5) in data coordinates.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Scale mode options matching the VB6 optSize radio buttons.
enum _ScaleMode {
  big('Big'),
  normal('Normal'),
  little('Little');

  const _ScaleMode(this.label);
  final String label;
}

class ScaleAtDemo extends StatefulWidget {
  const ScaleAtDemo({super.key});

  /// Title for the demo registry.
  static const title = 'Chapter 12: 2-D Transforms - Scale At Point';

  // --- Data-space constants ---

  /// Length of the positive X and Y axes in data coordinates.
  static const axisLength = 5.0;

  /// Lower-left corner of the unit square in data coordinates.
  static const squareMin = 1.0;

  /// Upper-right corner of the unit square in data coordinates.
  static const squareMax = 2.0;

  /// Centre of the unit square — the fixed point for scaling.
  static const scaleOriginX = 1.5;
  static const scaleOriginY = 1.5;

  /// Scale factor applied for Big mode.
  static const bigScale = 2.0;

  /// Scale factor applied for Little mode.
  static const littleScale = 0.5;

  /// Normal mode uses identity (scale factor 1.0).
  static const normalScale = 1.0;

  // --- Drawing constants ---

  /// Stroke width for axes.
  static const axisStrokeWidth = 1.5;

  /// Stroke width for the object (square + diagonals).
  static const objectStrokeWidth = 2.0;

  /// Margin fraction kept around the data range when fitting to canvas.
  static const marginFraction = 0.08;

  /// Tick mark half-length as a fraction of the data range.
  static const tickHalfLength = 0.12;

  /// Font size for axis tick labels.
  static const tickLabelFontSize = 10.0;

  /// Offset from tick mark to label in data-space units.
  static const tickLabelOffset = 0.25;

  /// Arrowhead half-width in data-space units.
  static const arrowHalfWidth = 0.12;

  /// Arrowhead length in data-space units.
  static const arrowLength = 0.25;

  /// Tick stroke width as a fraction of the axis stroke width.
  static const tickStrokeRatio = 0.7;

  /// Radius of the red dot marking the scale origin in data-space units.
  static const markerRadius = 0.08;

  /// Data-space coordinate range minimum (matches VB6 ScaleLeft = -1).
  static const dataMin = -1.0;

  /// Data-space coordinate range maximum.
  static const dataMax = 6.0;

  /// Number of tick marks on each axis.
  static const tickCount = 5;

  @override
  State<ScaleAtDemo> createState() => _ScaleAtDemoState();
}

class _ScaleAtDemoState extends State<ScaleAtDemo> {
  _ScaleMode _mode = _ScaleMode.normal;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ScaleAtDemo.title)),
    body: Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _ScaleAtPainter(mode: _mode),
            ),
          ),
        ),
        _buildControls(),
      ],
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.all(12),
    child: CompactRadioGroup<_ScaleMode>(
      label: 'Scale',
      value: _mode,
      items: _ScaleMode.values,
      nameOf: (m) => m.label,
      onChanged: (m) => setState(() => _mode = m),
    ),
  );
}

class _ScaleAtPainter extends CustomPainter {
  _ScaleAtPainter({required this.mode});

  final _ScaleMode mode;

  // --- Segment data (axes + square + diagonals) ---
  // Axes are drawn without transform; object segments are transformed.
  static const _axisSegments = [
    (0.0, 0.0, ScaleAtDemo.axisLength, 0.0), // X axis
    (0.0, 0.0, 0.0, ScaleAtDemo.axisLength), // Y axis
  ];

  static const _objectSegments = [
    (ScaleAtDemo.squareMin, ScaleAtDemo.squareMin, ScaleAtDemo.squareMax, ScaleAtDemo.squareMin),
    (ScaleAtDemo.squareMax, ScaleAtDemo.squareMin, ScaleAtDemo.squareMax, ScaleAtDemo.squareMax),
    (ScaleAtDemo.squareMax, ScaleAtDemo.squareMax, ScaleAtDemo.squareMin, ScaleAtDemo.squareMax),
    (ScaleAtDemo.squareMin, ScaleAtDemo.squareMax, ScaleAtDemo.squareMin, ScaleAtDemo.squareMin),
    (ScaleAtDemo.squareMin, ScaleAtDemo.squareMin, ScaleAtDemo.squareMax, ScaleAtDemo.squareMax),
    (ScaleAtDemo.squareMax, ScaleAtDemo.squareMin, ScaleAtDemo.squareMin, ScaleAtDemo.squareMax),
  ];

  /// Returns the uniform scale factor for the selected mode.
  double get _scaleFactor => switch (mode) {
    _ScaleMode.big => ScaleAtDemo.bigScale,
    _ScaleMode.normal => ScaleAtDemo.normalScale,
    _ScaleMode.little => ScaleAtDemo.littleScale,
  };

  @override
  void paint(Canvas canvas, Size size) {
    // The VB6 PictureBox maps data range [-1..6] x [-1..6] (with Y flipped).
    // We replicate this with a manual mapping from data coords to canvas coords.
    final margin = math.min(size.width, size.height) * ScaleAtDemo.marginFraction;
    final drawWidth = size.width - margin * 2;
    final drawHeight = size.height - margin * 2;

    const dataMin = ScaleAtDemo.dataMin;
    const dataMax = ScaleAtDemo.dataMax;
    const dataRange = dataMax - dataMin;

    // Uniform scale so the square region fits.
    final pixelsPerUnit = math.min(drawWidth, drawHeight) / dataRange;

    Offset toCanvas(double dx, double dy) => Offset(
      margin + (dx - dataMin) * pixelsPerUnit,
      margin + (dataMax - dy) * pixelsPerUnit, // flip Y
    );

    // Draw axes.
    final axisPaint = Paint()
      ..color = Colors.black
      ..strokeWidth = ScaleAtDemo.axisStrokeWidth
      ..style = PaintingStyle.stroke;

    for (final (x1, y1, x2, y2) in _axisSegments) {
      canvas.drawLine(toCanvas(x1, y1), toCanvas(x2, y2), axisPaint);
    }

    // Draw arrowheads on axes.
    _drawArrowhead(canvas, toCanvas, ScaleAtDemo.axisLength, 0, true, axisPaint);
    _drawArrowhead(canvas, toCanvas, 0, ScaleAtDemo.axisLength, false, axisPaint);

    // Draw tick marks and labels.
    _drawTicks(canvas, toCanvas);

    // Apply scale-at-point transform to object segments and draw.
    final sf = _scaleFactor;
    final objectPaint = Paint()
      ..color = Colors.blue
      ..strokeWidth = ScaleAtDemo.objectStrokeWidth
      ..style = PaintingStyle.stroke;

    for (final (x1, y1, x2, y2) in _objectSegments) {
      final p1 = _scaleAt(Offset(x1, y1), sf);
      final p2 = _scaleAt(Offset(x2, y2), sf);
      canvas.drawLine(toCanvas(p1.dx, p1.dy), toCanvas(p2.dx, p2.dy), objectPaint);
    }

    // Draw the scale origin marker.
    _drawOriginMarker(canvas, toCanvas, sf);
  }

  /// Scale point by [factor] around the fixed point.
  Offset _scaleAt(Offset point, double factor) => scalePointAround(
    point,
    const Offset(ScaleAtDemo.scaleOriginX, ScaleAtDemo.scaleOriginY),
    factor,
    factor,
  );

  void _drawArrowhead(
    Canvas canvas,
    Offset Function(double, double) toCanvas,
    double tipX,
    double tipY,
    bool isXAxis,
    Paint paint,
  ) {
    final path = Path();
    if (isXAxis) {
      path.moveTo(toCanvas(tipX, 0).dx, toCanvas(tipX, 0).dy);
      path.lineTo(
        toCanvas(tipX - ScaleAtDemo.arrowLength, ScaleAtDemo.arrowHalfWidth).dx,
        toCanvas(tipX - ScaleAtDemo.arrowLength, ScaleAtDemo.arrowHalfWidth).dy,
      );
      path.lineTo(
        toCanvas(tipX - ScaleAtDemo.arrowLength, -ScaleAtDemo.arrowHalfWidth).dx,
        toCanvas(tipX - ScaleAtDemo.arrowLength, -ScaleAtDemo.arrowHalfWidth).dy,
      );
    } else {
      path.moveTo(toCanvas(0, tipY).dx, toCanvas(0, tipY).dy);
      path.lineTo(
        toCanvas(ScaleAtDemo.arrowHalfWidth, tipY - ScaleAtDemo.arrowLength).dx,
        toCanvas(ScaleAtDemo.arrowHalfWidth, tipY - ScaleAtDemo.arrowLength).dy,
      );
      path.lineTo(
        toCanvas(-ScaleAtDemo.arrowHalfWidth, tipY - ScaleAtDemo.arrowLength).dx,
        toCanvas(-ScaleAtDemo.arrowHalfWidth, tipY - ScaleAtDemo.arrowLength).dy,
      );
    }
    path.close();
    canvas.drawPath(path, paint..style = PaintingStyle.fill);
    paint.style = PaintingStyle.stroke; // restore
  }

  void _drawTicks(Canvas canvas, Offset Function(double, double) toCanvas) {
    final tickPaint = Paint()
      ..color = Colors.black
      ..strokeWidth = ScaleAtDemo.axisStrokeWidth * ScaleAtDemo.tickStrokeRatio
      ..style = PaintingStyle.stroke;

    for (var i = 1; i <= ScaleAtDemo.tickCount; i++) {
      final v = i.toDouble();
      // X-axis tick.
      canvas.drawLine(
        toCanvas(v, -ScaleAtDemo.tickHalfLength),
        toCanvas(v, ScaleAtDemo.tickHalfLength),
        tickPaint,
      );
      // Y-axis tick.
      canvas.drawLine(
        toCanvas(-ScaleAtDemo.tickHalfLength, v),
        toCanvas(ScaleAtDemo.tickHalfLength, v),
        tickPaint,
      );

      // Labels.
      _drawTickLabel(canvas, toCanvas, v, true);
      _drawTickLabel(canvas, toCanvas, v, false);
    }
  }

  void _drawTickLabel(
    Canvas canvas,
    Offset Function(double, double) toCanvas,
    double value,
    bool isXAxis,
  ) {
    final text = value.toInt().toString();
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.black,
          fontSize: ScaleAtDemo.tickLabelFontSize,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    if (isXAxis) {
      final pos = toCanvas(value, -ScaleAtDemo.tickLabelOffset);
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy));
    } else {
      final pos = toCanvas(-ScaleAtDemo.tickLabelOffset, value);
      tp.paint(canvas, Offset(pos.dx - tp.width, pos.dy - tp.height / 2));
    }
  }

  void _drawOriginMarker(
    Canvas canvas,
    Offset Function(double, double) toCanvas,
    double factor,
  ) {
    if (factor == ScaleAtDemo.normalScale) return;

    const markerRadius = ScaleAtDemo.markerRadius;
    final center = toCanvas(ScaleAtDemo.scaleOriginX, ScaleAtDemo.scaleOriginY);
    final edgePoint = toCanvas(
      ScaleAtDemo.scaleOriginX + markerRadius,
      ScaleAtDemo.scaleOriginY,
    );
    final pixelRadius = (edgePoint.dx - center.dx).abs();

    final markerPaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, pixelRadius, markerPaint);
  }

  @override
  bool shouldRepaint(_ScaleAtPainter oldDelegate) => oldDelegate.mode != mode;
}
