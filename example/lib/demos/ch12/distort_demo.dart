import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/compact_radio_group.dart';

/// The type of grid distortion to apply.
enum _DistortMode {
  none('None'),
  wave('Wave'),
  twist('Twist'),
  fishEye('Fish Eye');

  const _DistortMode(this.label);

  final String label;
}

/// Replicates vb_reference/Ch12/Distort.frm — demonstrates four 2D point
/// transformations (identity, wave, twist, fish eye) applied to a uniform grid,
/// visualising how each distortion warps space.
class DistortDemo extends StatefulWidget {
  /// Number of grid points along each axis.
  static const gridSize = 20;

  /// Margin in grid-cell units around the grid within the canvas.
  static const gridMargin = 2;

  /// Wave amplitude in pixels.
  static const waveAmplitude = 8.0;

  /// Wave period divisor — period = gridSize * this value.
  static const wavePeriodFactor = 8.0;

  /// Twist speed divisor matching VB6 TwistSpeed = 20.
  static const twistSpeed = 20.0;

  /// Additional twist divisor from VB6 formula (R / twistSpeed / 5).
  static const twistDivisor = 5.0;

  /// Minimum distance from fish-eye centre below which points are unchanged.
  static const fishEyeMinRadius = 1.0;

  /// Fish-eye formula coefficient: r / radius * this + 1.
  static const fishEyeRadiusScale = 2.0;

  /// Grid line stroke width.
  static const gridStrokeWidth = 1.0;

  /// Grid line color.
  static const gridColor = Color(0xFF000000);

  /// Canvas background color.
  static const canvasBackground = Color(0xFFFFFFFF);

  const DistortDemo({super.key});

  @override
  State<DistortDemo> createState() => _DistortDemoState();
}

class _DistortDemoState extends State<DistortDemo> {
  _DistortMode _mode = _DistortMode.none;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 12: Transformations - Distort'),
    ),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => Padding(
    padding: const EdgeInsets.all(12),
    child: CompactRadioGroup<_DistortMode>(
      label: 'Transformation',
      value: _mode,
      items: _DistortMode.values,
      nameOf: (m) => m.label,
      onChanged: (m) => setState(() => _mode = m),
    ),
  );

  Widget _buildCanvas() => Container(
    color: DistortDemo.canvasBackground,
    child: LayoutBuilder(
      builder: (context, constraints) => CustomPaint(
        size: Size(constraints.maxWidth, constraints.maxHeight),
        painter: _DistortPainter(mode: _mode),
      ),
    ),
  );
}

class _DistortPainter extends CustomPainter {
  final _DistortMode mode;

  _DistortPainter({required this.mode});

  @override
  void paint(Canvas canvas, Size size) {
    final n = DistortDemo.gridSize;
    final margin = DistortDemo.gridMargin;
    final totalCells = n + 2 * margin - 1;
    final dx = size.width / totalCells;
    final dy = size.height / totalCells;

    // Build the grid of points.
    final pointsX = List.generate(n, (_) => List.filled(n, 0.0));
    final pointsY = List.generate(n, (_) => List.filled(n, 0.0));

    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        pointsX[i][j] = dx * (margin + j);
        pointsY[i][j] = dy * (margin + i);
      }
    }

    // Apply the selected transformation.
    _applyTransform(pointsX, pointsY, size);

    // Draw.
    final paint = Paint()
      ..color = DistortDemo.gridColor
      ..strokeWidth = DistortDemo.gridStrokeWidth
      ..style = PaintingStyle.stroke;

    // Horizontal lines.
    for (var i = 0; i < n; i++) {
      final path = Path()
        ..moveTo(pointsX[i][0], pointsY[i][0]);
      for (var j = 1; j < n; j++) {
        path.lineTo(pointsX[i][j], pointsY[i][j]);
      }
      canvas.drawPath(path, paint);
    }

    // Vertical lines.
    for (var j = 0; j < n; j++) {
      final path = Path()
        ..moveTo(pointsX[0][j], pointsY[0][j]);
      for (var i = 1; i < n; i++) {
        path.lineTo(pointsX[i][j], pointsY[i][j]);
      }
      canvas.drawPath(path, paint);
    }
  }

  void _applyTransform(
    List<List<double>> px,
    List<List<double>> py,
    Size size,
  ) {
    final n = DistortDemo.gridSize;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final result = _transformPoint(px[i][j], py[i][j], size);
        px[i][j] = result.$1;
        py[i][j] = result.$2;
      }
    }
  }

  (double, double) _transformPoint(double x, double y, Size size) {
    switch (mode) {
      case _DistortMode.none:
        return (x, y);
      case _DistortMode.wave:
        return _waveTransform(x, y);
      case _DistortMode.twist:
        return _twistTransform(x, y, size);
      case _DistortMode.fishEye:
        return _fishEyeTransform(x, y, size);
    }
  }

  (double, double) _waveTransform(double x, double y) {
    final amplitude = DistortDemo.waveAmplitude;
    final period = DistortDemo.gridSize * DistortDemo.wavePeriodFactor;
    final twoPiOverPeriod = 2 * pi / period;
    final newX = x + amplitude * sin(y * twoPiOverPeriod);
    final newY = y + amplitude * sin(x * twoPiOverPeriod);
    return (newX, newY);
  }

  (double, double) _twistTransform(double x, double y, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final dxVal = x - cx;
    final dyVal = y - cy;
    final r = sqrt(dxVal * dxVal + dyVal * dyVal) /
        DistortDemo.twistSpeed /
        DistortDemo.twistDivisor;
    final sinR = sin(r);
    final cosR = cos(r);
    return (
      cx + dxVal * sinR - dyVal * cosR,
      cy + dxVal * cosR + dyVal * sinR,
    );
  }

  (double, double) _fishEyeTransform(double x, double y, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = size.width;
    final dxVal = x - cx;
    final dyVal = y - cy;
    final r = sqrt(dxVal * dxVal + dyVal * dyVal);
    if (r < DistortDemo.fishEyeMinRadius) return (x, y);
    final newR = radius *
        (1 - 1 / (r / radius * DistortDemo.fishEyeRadiusScale + 1));
    return (
      cx + dxVal / r * newR,
      cy + dyVal / r * newR,
    );
  }

  @override
  bool shouldRepaint(covariant _DistortPainter oldDelegate) =>
      mode != oldDelegate.mode;
}
