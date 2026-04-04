import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch14/Surface3.frm — renders 14 mathematical surfaces
/// as wireframe grids built from sparse random point samples using
/// nearest-neighbour interpolation, with perspective projection and interactive
/// camera rotation.
class Surface3Demo extends StatefulWidget {
  const Surface3Demo({super.key});

  static const _title = 'Chapter 14: Surfaces - Sparse Grid';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Surface domain ---
  static const _domainMin = -5.0;
  static const _domainMax = 5.0;
  static const _gridStep = 0.3;

  // --- Hemisphere sphere radius offset (grid cells from domain edge) ---
  static const _hemisphereEdgeOffset = 3;

  // --- RNG seed multiplier for deterministic sampling ---
  static const _seedMultiplier = 997;

  // --- Sparse sampling ---
  static const _defaultSampleFraction = 0.25;
  static const _minSampleFraction = 0.05;
  static const _maxSampleFraction = 1.0;

  // --- Drawing ---
  static const _pixelScaleFactor = 0.03;
  static const _wireframeStrokeWidth = 1.0;
  static const _controlPanelWidth = 220.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _dataPointRadius = 3.0;
  static const _dataPointColor = Color(0xFFFF0000);

  @override
  State<Surface3Demo> createState() => _Surface3DemoState();
}

class _Surface3DemoState extends State<Surface3Demo> {
  SurfaceType _selectedSurface = SurfaceType.splash;
  double _eyeTheta = Surface3Demo._defaultEyeTheta;
  double _eyePhi = Surface3Demo._defaultEyePhi;
  bool _showData = false;
  double _sampleFraction = Surface3Demo._defaultSampleFraction;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Surface3Demo._title)),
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
    width: Surface3Demo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildShowDataCheckbox(),
          const SizedBox(height: 4),
          SliderControl(
            label: 'Sample density',
            value: _sampleFraction,
            min: Surface3Demo._minSampleFraction,
            max: Surface3Demo._maxSampleFraction,
            displayValue: '${(_sampleFraction * 100).round()}%',
            onChanged: (v) => setState(() => _sampleFraction = v),
          ),
          const SizedBox(height: 4),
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
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
      ),
      const SizedBox(width: 4),
      Text(
        'Show Data',
        style: TextStyle(fontSize: CompactRadioGroup.defaultItemFontSize),
      ),
    ],
  );

  Widget _buildCanvas() => KeyInterceptor(
    keys: KeyInterceptor.arrowKeys,
    onKey: _onArrowKey,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _SurfacePainter(
            surfaceType: _selectedSurface,
            eyeR: Surface3Demo._defaultEyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
            showData: _showData,
            sampleFraction: _sampleFraction,
          ),
        ),
      ),
    ),
  );

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= Surface3Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += Surface3Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= Surface3Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += Surface3Demo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * Surface3Demo._dragSensitivity;
      _eyePhi -= details.delta.dy * Surface3Demo._dragSensitivity;
    });
  }

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate the view. '
      'Adjust sample density to control how many random points approximate the surface.',
      style: const TextStyle(
        fontSize: Surface3Demo._hintFontSize,
        color: Surface3Demo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );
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
  final double sampleFraction;

  const _SurfacePainter({
    required this.surfaceType,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.showData,
    required this.sampleFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Build projection matrix.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    // Scale and translate for pixel coordinates.
    final scaleVal = min(size.width, size.height) * Surface3Demo._pixelScaleFactor;
    final s = Matrix4x4.scale(scaleVal, -scaleVal, 1);
    final t = Matrix4x4.translate(size.width / 2, size.height / 2, 0);
    final combined = projector * s * t;

    // Compute sphere radius for hemisphere surface (matches VB6 formula).
    final sphereRadiusSq = _computeSphereRadiusSq();

    // Generate sparse random data points.
    final dataPoints = _generateSparseData(sphereRadiusSq);

    // Build regular grid by nearest-neighbour interpolation.
    final (gridPoints, numX, numZ) = _buildGrid(dataPoints);

    // Transform all grid points.
    final projectedGrid = <List<(double, double)>>[];
    for (var i = 0; i < numX; i++) {
      final row = <(double, double)>[];
      for (var j = 0; j < numZ; j++) {
        final pt = gridPoints[i][j];
        row.add(combined.apply(pt.$1, pt.$2, pt.$3));
      }
      projectedGrid.add(row);
    }

    // Draw grid lines.
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = Surface3Demo._wireframeStrokeWidth
      ..style = PaintingStyle.stroke;

    // Lines parallel to Z axis.
    for (var i = 0; i < numX; i++) {
      for (var j = 1; j < numZ; j++) {
        final (x1, y1) = projectedGrid[i][j - 1];
        final (x2, y2) = projectedGrid[i][j];
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
      }
    }

    // Lines parallel to X axis.
    for (var j = 0; j < numZ; j++) {
      for (var i = 1; i < numX; i++) {
        final (x1, y1) = projectedGrid[i - 1][j];
        final (x2, y2) = projectedGrid[i][j];
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
      }
    }

    // Draw original data points if requested.
    if (showData) {
      final dotPaint = Paint()
        ..color = Surface3Demo._dataPointColor
        ..style = PaintingStyle.fill;
      for (final pt in dataPoints) {
        final (px, py) = combined.apply(pt.$1, pt.$2, pt.$3);
        canvas.drawCircle(
          Offset(px, py),
          Surface3Demo._dataPointRadius,
          dotPaint,
        );
      }
    }
  }

  double _computeSphereRadiusSq() {
    const xMin = Surface3Demo._domainMin;
    const dx = Surface3Demo._gridStep;
    final edge = xMin + Surface3Demo._hemisphereEdgeOffset * dx;
    return edge * edge;
  }

  List<(double, double, double)> _generateSparseData(double sphereRadiusSq) {
    const xMin = Surface3Demo._domainMin;
    const xMax = Surface3Demo._domainMax;
    const dx = Surface3Demo._gridStep;
    final numX = ((xMax - xMin) / dx).round();
    final numZ = numX;
    final totalGridPoints = numX * numZ;
    final numSamples = (totalGridPoints * sampleFraction).round().clamp(1, totalGridPoints);

    // Use a fixed seed per surface type so the result is deterministic for the
    // same parameters, avoiding flicker during rotation.
    final sampleRng = Random(surfaceType.index * Surface3Demo._seedMultiplier + numSamples);

    final points = <(double, double, double)>[];
    for (var i = 0; i < numSamples; i++) {
      final x = sampleRng.nextDouble() * (xMax - xMin) + xMin;
      final z = sampleRng.nextDouble() * (xMax - xMin) + xMin;
      final y = evaluateSurface(surfaceType, x, z,
          rng: sampleRng, sphereRadiusSquared: sphereRadiusSq);
      points.add((x, y, z));
    }
    return points;
  }

  (List<List<(double, double, double)>>, int, int) _buildGrid(
    List<(double, double, double)> dataPoints,
  ) {
    if (dataPoints.isEmpty) return (<List<(double, double, double)>>[], 0, 0);

    // Find X/Z bounds.
    var xMin = dataPoints[0].$1;
    var xMax = xMin;
    var zMin = dataPoints[0].$3;
    var zMax = zMin;
    for (final pt in dataPoints) {
      if (pt.$1 < xMin) xMin = pt.$1;
      if (pt.$1 > xMax) xMax = pt.$1;
      if (pt.$3 < zMin) zMin = pt.$3;
      if (pt.$3 > zMax) zMax = pt.$3;
    }

    const dx = Surface3Demo._gridStep;
    const dz = Surface3Demo._gridStep;
    final numX = ((xMax - xMin) / dx).round() + 1;
    final numZ = ((zMax - zMin) / dz).round() + 1;

    // Centre the grid.
    final xPad = ((numX * dx) - (xMax - xMin)) / 2;
    final zPad = ((numZ * dz) - (zMax - zMin)) / 2;
    final gridXMin = xMin - xPad;
    final gridZMin = zMin - zPad;

    // Build grid using nearest-neighbour from sparse data.
    final grid = List.generate(numX, (i) {
      final gx = gridXMin + i * dx;
      return List.generate(numZ, (j) {
        final gz = gridZMin + j * dz;

        // Find nearest data point.
        var bestDist = double.infinity;
        var bestY = 0.0;
        for (final pt in dataPoints) {
          final ddx = gx - pt.$1;
          final ddz = gz - pt.$3;
          final dist2 = ddx * ddx + ddz * ddz;
          if (dist2 < bestDist) {
            bestDist = dist2;
            bestY = pt.$2;
          }
        }
        return (gx, bestY, gz);
      });
    });

    return (grid, numX, numZ);
  }

  @override
  bool shouldRepaint(covariant _SurfacePainter oldDelegate) =>
      oldDelegate.surfaceType != surfaceType ||
      oldDelegate.eyeR != eyeR ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.showData != showData ||
      oldDelegate.sampleFraction != sampleFraction;
}
