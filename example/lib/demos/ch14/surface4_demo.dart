import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/Surface4.frm --- 3D surface visualization using
/// scattered data interpolation. Random points are sampled from one of 14
/// mathematical surface functions, then interpolated onto a regular grid via
/// inverse-distance weighted averaging (nearest neighbor in each quadrant).
/// The resulting grid is rendered as a 3D wireframe with perspective projection
/// and interactive camera controls.
class Surface4Demo extends StatefulWidget {
  const Surface4Demo({super.key});

  static const _title = 'Chapter 14: Surfaces - Weighted Grid Interpolation';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _keyDistanceStep = 1.0;
  static const _dragSensitivity = 0.005;

  // --- Grid / data generation constants ---
  static const _gridSpacing = 0.3;
  static const _dataXMin = -5.0;
  static const _dataXMax = 5.0;
  static const _dataZMin = -5.0;
  static const _dataZMax = 5.0;
  static const _numRandomPoints = 277; // NumX * NumZ / 4 from VB6

  // --- Projection / drawing constants ---
  static const _projectionScale = 35.0;
  static const _wireframeStrokeWidth = 1.0;
  static const _wireframeMarginFraction = 0.05;
  static const _dataPointRadius = 3.0;
  static const _dataPointColor = Color(0xFFFF0000);
  static const _controlPanelWidth = 200.0;
  static const _checkboxFontSize = 11.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<Surface4Demo> createState() => _Surface4DemoState();
}

class _Surface4DemoState extends State<Surface4Demo> {
  SurfaceType _selectedSurface = SurfaceType.splash;
  double _eyeR = Surface4Demo._defaultEyeR;
  double _eyeTheta = Surface4Demo._defaultEyeTheta;
  double _eyePhi = Surface4Demo._defaultEyePhi;
  bool _showData = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Surface4Demo._title)),
    body: Column(
      children: [
        Expanded(
          child: Row(
            children: [
              _buildControlPanel(),
              Expanded(child: _buildCanvas()),
            ],
          ),
        ),
        _buildHint(),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: Surface4Demo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildShowDataCheckbox(),
          const SizedBox(height: 8),
          CompactRadioGroup<SurfaceType>(
            label: 'Surface',
            value: _selectedSurface,
            items: SurfaceType.values,
            nameOf: (s) => s.label,
            onChanged: (s) => setState(() => _selectedSurface = s),
          ),
        ],
      ),
    ),
  );

  Widget _buildShowDataCheckbox() => Row(
    children: [
      SizedBox(
        width: CompactRadioGroup.defaultIconSize,
        height: CompactRadioGroup.defaultIconSize,
        child: Checkbox(
          value: _showData,
          onChanged: (v) => setState(() => _showData = v ?? false),
        ),
      ),
      const SizedBox(width: 8),
      const Text(
        'Show Data',
        style: TextStyle(fontSize: Surface4Demo._checkboxFontSize),
      ),
    ],
  );

  Widget _buildCanvas() => KeyInterceptor(
    keys: {
      ...KeyInterceptor.arrowKeys,
      LogicalKeyboardKey.equal,
      LogicalKeyboardKey.minus,
      LogicalKeyboardKey.numpadAdd,
      LogicalKeyboardKey.numpadSubtract,
    },
    onKey: _onKey,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _SurfacePainter(
            surfaceType: _selectedSurface,
            eyeR: _eyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
            showData: _showData,
          ),
        ),
      ),
    ),
  );

  void _onKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= Surface4Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += Surface4Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= Surface4Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += Surface4Demo._keyRotateStep;
        case LogicalKeyboardKey.equal || LogicalKeyboardKey.numpadAdd:
          _eyeR += Surface4Demo._keyDistanceStep;
        case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
          _eyeR -= Surface4Demo._keyDistanceStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * Surface4Demo._dragSensitivity;
      _eyePhi -= details.delta.dy * Surface4Demo._dragSensitivity;
    });
  }

  Widget _buildHint() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate. +/- to zoom.',
      style: TextStyle(
        fontSize: Surface4Demo._hintFontSize,
        color: Surface4Demo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );
}

// ---------------------------------------------------------------------------
// Surface data generation
// ---------------------------------------------------------------------------

/// A 3D point used for scattered data.
class _Point3D {
  final double x;
  final double y;
  final double z;

  const _Point3D(this.x, this.y, this.z);
}

/// Generates scattered random data points evaluated on the surface.
List<_Point3D> _generateScatteredData(SurfaceType type) {
  final points = <_Point3D>[];
  for (var i = 0; i < Surface4Demo._numRandomPoints; i++) {
    final x = rng.nextDouble() *
            (Surface4Demo._dataXMax - Surface4Demo._dataXMin) +
        Surface4Demo._dataXMin;
    final z = rng.nextDouble() *
            (Surface4Demo._dataZMax - Surface4Demo._dataZMin) +
        Surface4Demo._dataZMin;
    final y = evaluateSurface(type, x, z, rng: rng);
    points.add(_Point3D(x, y, z));
  }
  return points;
}

/// Finds the index of the nearest point in the specified quadrant relative
/// to (x, z). Returns -1 if none found.
int _nearestInQuadrant(
  List<_Point3D> data,
  double x,
  double z,
  bool onLeft,
  bool onTop,
) {
  var bestIndex = -1;
  var bestDist2 = double.infinity;

  for (var i = 0; i < data.length; i++) {
    final p = data[i];
    final isLeft = x < p.x;
    final isTop = z > p.z;
    if (isLeft != onLeft || isTop != onTop) continue;

    final dx = x - p.x;
    final dz = z - p.z;
    final dist2 = dx * dx + dz * dz;
    if (dist2 >= bestDist2) continue;
    bestDist2 = dist2;
    bestIndex = i;
  }
  return bestIndex;
}

/// Interpolates scattered data onto a regular grid using weighted averaging,
/// then returns segments for wireframe rendering.
(List<Segment3D>, List<_Point3D>) _buildSurfaceGrid(SurfaceType type) {
  final data = _generateScatteredData(type);

  // Determine data bounds.
  var xMin = data[0].x;
  var xMax = xMin;
  var zMin = data[0].z;
  var zMax = zMin;
  for (final p in data) {
    xMin = min(xMin, p.x);
    xMax = max(xMax, p.x);
    zMin = min(zMin, p.z);
    zMax = max(zMax, p.z);
  }

  // Compute grid dimensions.
  const dx = Surface4Demo._gridSpacing;
  const dz = Surface4Demo._gridSpacing;
  final width = xMax - xMin;
  final height = zMax - zMin;
  final numX = (width / dx).floor() + 1;
  final numZ = (height / dz).floor() + 1;

  // Centre the grid.
  final xPad = (width - numX * dx) / 2;
  final zPad = (height - numZ * dz) / 2;
  final gridXMin = xMin - xPad;
  final gridZMin = zMin - zPad;

  // Build the grid Y values via weighted interpolation.
  final gridY = List.generate(numX, (_) => List.filled(numZ, 0.0));

  for (var i = 0; i < numX; i++) {
    final gx = gridXMin + i * dx;
    for (var j = 0; j < numZ; j++) {
      final gz = gridZMin + j * dz;

      // Find nearest point in each quadrant.
      final nearest = <int>[];
      for (final (left, top) in [
        (true, true),
        (true, false),
        (false, true),
        (false, false),
      ]) {
        final idx = _nearestInQuadrant(data, gx, gz, left, top);
        if (idx >= 0) nearest.add(idx);
      }

      if (nearest.isEmpty) continue;

      // Compute distances squared.
      final dist2 = <double>[];
      var exactMatch = -1;
      for (var k = 0; k < nearest.length; k++) {
        final p = data[nearest[k]];
        final ddx = gx - p.x;
        final ddz = gz - p.z;
        final d2 = ddx * ddx + ddz * ddz;
        if (d2 == 0) {
          exactMatch = k;
          break;
        }
        dist2.add(d2);
      }

      if (exactMatch >= 0) {
        gridY[i][j] = data[nearest[exactMatch]].y;
        continue;
      }

      // Inverse-distance weighted average: weight_i = product of dist2[j] for j != i.
      var totalWeight = 0.0;
      var weightedSum = 0.0;
      for (var k = 0; k < nearest.length; k++) {
        var weight = 1.0;
        for (var m = 0; m < nearest.length; m++) {
          if (m != k) weight *= dist2[m];
        }
        weightedSum += weight * data[nearest[k]].y;
        totalWeight += weight;
      }
      if (totalWeight != 0) {
        gridY[i][j] = weightedSum / totalWeight;
      }
    }
  }

  // Convert grid to 3D segments (wireframe lines).
  final segments = <Segment3D>[];

  // Lines parallel to X axis.
  for (var i = 0; i < numX; i++) {
    final x = gridXMin + i * dx;
    for (var j = 0; j < numZ - 1; j++) {
      final z1 = gridZMin + j * dz;
      final z2 = gridZMin + (j + 1) * dz;
      segments.add(Segment3D(x, gridY[i][j], z1, x, gridY[i][j + 1], z2));
    }
  }

  // Lines parallel to Z axis.
  for (var j = 0; j < numZ; j++) {
    final z = gridZMin + j * dz;
    for (var i = 0; i < numX - 1; i++) {
      final x1 = gridXMin + i * dx;
      final x2 = gridXMin + (i + 1) * dx;
      segments.add(Segment3D(x1, gridY[i][j], z, x2, gridY[i + 1][j], z));
    }
  }

  return (segments, data);
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _SurfacePainter extends CustomPainter {
  final SurfaceType surfaceType;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool showData;

  const _SurfacePainter({
    required this.surfaceType,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.showData,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final (segments, data) = _buildSurfaceGrid(surfaceType);

    // Build projection matrix: perspective + scale + translate.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );
    final scale = Matrix4x4.scale(
      Surface4Demo._projectionScale,
      -Surface4Demo._projectionScale,
      1,
    );
    final combined = projector * scale;

    // Project segments.
    final projected = projectSegments(segments, combined);

    // Draw wireframe.
    final painter = WireframePainter(
      projected: projected,
      color: Colors.black,
      strokeWidth: Surface4Demo._wireframeStrokeWidth,
      marginFraction: Surface4Demo._wireframeMarginFraction,
    );
    painter.paint(canvas, size);

    // Draw data points if requested.
    if (!showData) return;

    _drawDataPoints(canvas, size, data, combined, projected);
  }

  void _drawDataPoints(
    Canvas canvas,
    Size size,
    List<_Point3D> data,
    Matrix4x4 combined,
    List<Segment2D> projected,
  ) {
    // Compute the same bounding box and scale as WireframePainter uses.
    if (projected.isEmpty) return;

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final s in projected) {
      minX = min(minX, min(s.x1, s.x2));
      minY = min(minY, min(s.y1, s.y2));
      maxX = max(maxX, max(s.x1, s.x2));
      maxY = max(maxY, max(s.y1, s.y2));
    }

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;
    if (dataWidth == 0 && dataHeight == 0) return;

    final margin = min(size.width, size.height) *
        Surface4Demo._wireframeMarginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final drawScale = (dataWidth == 0)
        ? availH / dataHeight
        : (dataHeight == 0)
            ? availW / dataWidth
            : min(availW / dataWidth, availH / dataHeight);

    final offsetX = (size.width - dataWidth * drawScale) / 2 - minX * drawScale;
    final offsetY =
        (size.height - dataHeight * drawScale) / 2 - minY * drawScale;

    final paint = Paint()..color = Surface4Demo._dataPointColor;

    for (final p in data) {
      final (px, py) = combined.apply(p.x, p.y, p.z);
      final screenX = px * drawScale + offsetX;
      final screenY = size.height - (py * drawScale + offsetY);
      canvas.drawCircle(
        Offset(screenX, screenY),
        Surface4Demo._dataPointRadius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SurfacePainter oldDelegate) =>
      oldDelegate.surfaceType != surfaceType ||
      oldDelegate.eyeR != eyeR ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.showData != showData;
}
