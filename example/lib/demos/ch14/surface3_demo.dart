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

  // --- Surface function constants ---
  static const _splashAmplitude = 0.25;
  static const _splashCosFreq = 3.0;
  static const _moundsAmplitude = 0.25;
  static const _moundsPeriod = 2 * pi / 4;
  static const _bowlScale = 0.2;
  static const _bowlOffset = -5.0;
  static const _ridgesAmplitude1 = 1.0;
  static const _ridgesAmplitude2 = 2.0;
  static const _ridgesPeriod = 2 * pi / 16;
  static const _ridgesDamping = 3.0;
  static const _ridgesDampingOffset = 1.0;
  static const _randomRidgesNoise = 0.25;
  static const _holesAmplitude = 2.0;
  static const _holesSingularityGuard = 0.1;
  static const _coneAmplitude = 2.0;
  static const _coneSteepness = 2.0;
  static const _saddleScale = 10.0;
  static const _monkeySaddleInputScale = 1.5;
  static const _monkeySaddleOutputScale = 50.0;
  static const _monkeySaddleCubicDiv = 3.0;
  static const _hillHoleNumerator = -5.0;
  static const _hillHoleSmoothing = 1.0;
  static const _canyonXFreq = 1.5;
  static const _canyonZCubeDiv = 30.0;
  static const _pitOffset = -3.0;
  static const _pitQuadScale = 10.0;
  static const _pitSinFreq = 2.0;
  static const _pitSinAmplitude = 0.5;
  static const _volcanoRadius = 9.0;
  static const _volcanoScale = 10.0;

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

enum _SurfaceType {
  splash('Splash'),
  mounds('Mounds'),
  bowl('Bowl'),
  ridges('Ridges'),
  randomRidges('Randomized Ridges'),
  hemisphere('Hemisphere'),
  holes('Holes'),
  cone('Cone'),
  saddle('Saddle'),
  monkeySaddle('Monkey Saddle'),
  hillAndHole('Hill and Hole'),
  canyons('Canyons'),
  pit('Pit'),
  volcano('Volcano');

  const _SurfaceType(this.label);
  final String label;
}

class _Surface3DemoState extends State<Surface3Demo> {
  _SurfaceType _selectedSurface = _SurfaceType.splash;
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
          CompactRadioGroup<_SurfaceType>(
            label: 'Surface',
            value: _selectedSurface,
            items: _SurfaceType.values,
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
  final _SurfaceType surfaceType;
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
      final y = _yValue(x, z, sphereRadiusSq, sampleRng);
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

  double _yValue(double x, double z, double sphereRadiusSq, Random r) {
    switch (surfaceType) {
      case _SurfaceType.splash:
        final d = sqrt(x * x + z * z);
        return Surface3Demo._splashAmplitude *
            cos(Surface3Demo._splashCosFreq * d);

      case _SurfaceType.mounds:
        return Surface3Demo._moundsAmplitude *
            (cos(Surface3Demo._moundsPeriod * x) +
                cos(Surface3Demo._moundsPeriod * z));

      case _SurfaceType.bowl:
        return Surface3Demo._bowlScale * (x * x + z * z) +
            Surface3Demo._bowlOffset;

      case _SurfaceType.ridges:
        return Surface3Demo._ridgesAmplitude1 *
                cos(Surface3Demo._ridgesPeriod * x) +
            Surface3Demo._ridgesAmplitude2 *
                cos(Surface3Demo._moundsPeriod * z) /
                (z.abs() / Surface3Demo._ridgesDamping + Surface3Demo._ridgesDampingOffset);

      case _SurfaceType.randomRidges:
        return Surface3Demo._ridgesAmplitude1 *
                cos(Surface3Demo._ridgesPeriod * x) +
            Surface3Demo._ridgesAmplitude2 *
                cos(Surface3Demo._moundsPeriod * z) /
                (z.abs() / Surface3Demo._ridgesDamping + Surface3Demo._ridgesDampingOffset) +
            Surface3Demo._randomRidgesNoise * r.nextDouble();

      case _SurfaceType.hemisphere:
        final d = x * x + z * z;
        if (d >= sphereRadiusSq) return 0;
        return sqrt(sphereRadiusSq - d);

      case _SurfaceType.holes:
        const halfMin = Surface3Demo._domainMin / 2;
        final x1 = x + halfMin;
        final z1 = z + halfMin;
        final x2 = x - halfMin;
        final z2 = z - halfMin;
        return Surface3Demo._holesAmplitude -
            1 / (x1 * x1 + z1 * z1 + Surface3Demo._holesSingularityGuard) -
            1 / (x2 * x2 + z1 * z1 + Surface3Demo._holesSingularityGuard) -
            1 / (x1 * x1 + z2 * z2 + Surface3Demo._holesSingularityGuard) -
            1 / (x2 * x2 + z2 * z2 + Surface3Demo._holesSingularityGuard);

      case _SurfaceType.cone:
        final d = Surface3Demo._coneSteepness *
            (Surface3Demo._coneAmplitude - sqrt(x * x + z * z));
        return max(d, -Surface3Demo._coneAmplitude);

      case _SurfaceType.saddle:
        return (x * x - z * z) / Surface3Demo._saddleScale;

      case _SurfaceType.monkeySaddle:
        final x1 = Surface3Demo._monkeySaddleInputScale * x;
        final z1 = Surface3Demo._monkeySaddleInputScale * z;
        return (x1 * x1 * x1 / Surface3Demo._monkeySaddleCubicDiv -
                x1 * z1 * z1) /
            Surface3Demo._monkeySaddleOutputScale;

      case _SurfaceType.hillAndHole:
        return Surface3Demo._hillHoleNumerator * x /
            (x * x + z * z + Surface3Demo._hillHoleSmoothing);

      case _SurfaceType.canyons:
        return sin(x * Surface3Demo._canyonXFreq) * z * z * z /
            Surface3Demo._canyonZCubeDiv;

      case _SurfaceType.pit:
        return Surface3Demo._pitOffset +
            (x * x + z * z) / Surface3Demo._pitQuadScale +
            sin(Surface3Demo._pitSinFreq * sqrt(x * x + z * z)) *
                Surface3Demo._pitSinAmplitude;

      case _SurfaceType.volcano:
        return -(x * x + z * z - Surface3Demo._volcanoRadius).abs() /
            Surface3Demo._volcanoScale;
    }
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
