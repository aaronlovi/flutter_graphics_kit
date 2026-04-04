import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch14/Valley.frm — fractal terrain valley with
/// midpoint displacement subdivision, elevation-based coloring (river, snow,
/// vegetation, cliff), hidden surface removal via painter's algorithm, and
/// interactive camera rotation.
class ValleyDemo extends StatefulWidget {
  const ValleyDemo({super.key});

  static const _title = 'Chapter 14: Surfaces - Valley';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Terrain grid bounds ---
  static const _gridMin = -5.0;
  static const _gridMax = 5.0;
  static const _gridStep = 1.0;
  static const _gridCount = 10; // (-5 to 5) / 1.0

  // --- Y-value function constants ---
  static const _terrainCosAmplitude = 2.0;
  static const _terrainCosPeriod = 10.0;
  static const _terrainSin1Amplitude = 0.25;
  static const _terrainSin1Frequency = 2.0;
  static const _terrainSin2Amplitude = 0.25;
  static const _terrainSin2Frequency = 1.0;
  static const _terrainNoiseAmplitude = 0.5;
  static const _terrainMinY = -1.0;

  // --- Flatten constants ---
  static const _flattenTargetY = -1.0;
  static const _flattenRange = 0.25;
  static const _flattenSmoothFactor = 0.25;

  // --- River constants ---
  static const _riverDepth = -1.1;
  static const _riverMinWidth = 0.125; // 1/8
  static const _riverWidthPeriodMin = 0.5;
  static const _riverWidthPeriodRange = 1.0;
  static const _riverSinDiv1 = 3.0;
  static const _riverSinDiv2 = 2.5;
  static const _riverAmplitude1 = 2.0; // denominator: nextDouble / 2
  static const _riverAmplitude2 = 3.0; // denominator: nextDouble / 3
  static const _riverAmplitude3 = 4.0; // denominator: nextDouble / 4
  static const _riverCentreDiv1 = 2.0;
  static const _riverCentreDiv2 = 4.0;
  static const _riverCentreDiv3 = 8.0;
  static const _riverMinWidthCells = 2;

  // --- Camera zoom step ---
  static const _zoomStep = 1.0;

  // --- Elevation color thresholds ---
  static const _riverThreshold = -1.09;
  static const _snowThreshold = 0.7;
  static const _cliffSlopeThreshold = 0.3;

  // --- Elevation color values ---
  static const _riverColor = Color(0xFF0080FF);
  static const _snowColor = Color(0xFFFFFFFF);
  static const _cliffColor = Color(0xFFC0C0C0);
  static const _vegetationGreenBase = 0xFF;
  static const _vegetationGreenScale = 70;
  static const _vegetationBlueBase = 0x80;
  static const _vegetationBlueScale = 100;
  static const _vegetationElevationOffset = 1.0;

  // --- Subdivision defaults ---
  static const _defaultLevel = 3;
  static const _defaultDy = 0.25;
  static const _minLevel = 0;
  static const _maxLevel = 5;
  static const _minDy = 0.0;
  static const _maxDy = 1.0;

  // --- Drawing constants ---
  static const _controlPanelWidth = 220.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _outlineStrokeWidth = 0.5;
  static const _outlineColor = Color(0xFF333333);

  @override
  State<ValleyDemo> createState() => _ValleyDemoState();
}

class _ValleyDemoState extends State<ValleyDemo> {
  double _eyeTheta = ValleyDemo._defaultEyeTheta;
  double _eyePhi = ValleyDemo._defaultEyePhi;
  double _eyeR = ValleyDemo._defaultEyeR;
  int _level = ValleyDemo._defaultLevel;
  double _dy = ValleyDemo._defaultDy;
  bool _removeHidden = true;

  // The generated grid data: list of (x, y, z) for each grid point.
  // Stored as a 2D array [numX][numZ].
  List<List<(double, double, double)>>? _grid;

  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _generateTerrain();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ValleyDemo._title)),
    body: Row(
      children: [
        SizedBox(
          width: ValleyDemo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  // ---------------------------------------------------------------------------
  // Control panel
  // ---------------------------------------------------------------------------

  Widget _buildControlPanel() => Padding(
    padding: const EdgeInsets.all(8.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          title: const Text('Remove Hidden'),
          value: _removeHidden,
          onChanged: (v) => setState(() => _removeHidden = v ?? true),
          dense: true,
          contentPadding: EdgeInsets.zero,
        ),
        SliderControl(
          label: 'Level',
          value: _level.toDouble(),
          min: ValleyDemo._minLevel.toDouble(),
          max: ValleyDemo._maxLevel.toDouble(),
          divisions: ValleyDemo._maxLevel - ValleyDemo._minLevel,
          displayValue: _level.toString(),
          onChanged: (v) => setState(() => _level = v.round()),
        ),
        SliderControl(
          label: 'Dy',
          value: _dy,
          min: ValleyDemo._minDy,
          max: ValleyDemo._maxDy,
          displayValue: _dy.toStringAsFixed(2),
          onChanged: (v) => setState(() => _dy = v),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _generateTerrain,
          child: const Text('Draw'),
        ),
        const Spacer(),
        Text(
          'Arrow keys: rotate camera\n+/-: zoom in/out\nDrag: rotate camera',
          style: TextStyle(
            fontSize: ValleyDemo._hintFontSize,
            color: ValleyDemo._hintColor,
          ),
        ),
      ],
    ),
  );

  // ---------------------------------------------------------------------------
  // Canvas
  // ---------------------------------------------------------------------------

  Widget _buildCanvas() => KeyboardListener(
    focusNode: _focusNode,
    autofocus: true,
    onKeyEvent: _handleKeyEvent,
    child: GestureDetector(
      onPanUpdate: _handleDrag,
      child: ClipRect(
        child: CustomPaint(
          painter: _ValleyPainter(
            grid: _grid,
            eyeR: _eyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
            removeHidden: _removeHidden,
          ),
          size: Size.infinite,
        ),
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Terrain generation
  // ---------------------------------------------------------------------------

  void _generateTerrain() {
    const numX = ValleyDemo._gridCount;
    const numZ = ValleyDemo._gridCount;
    const xMin = ValleyDemo._gridMin;
    const zMin = ValleyDemo._gridMin;
    const dx = ValleyDemo._gridStep;
    const dz = ValleyDemo._gridStep;

    // Create initial coarse grid.
    final coarse = List.generate(
      numX,
      (i) => List.generate(numZ, (j) {
        final x = xMin + i * dx;
        final z = zMin + j * dz;
        return (x, _yValue(x, z), z);
      }),
    );

    // Subdivide.
    var grid = _subdivide(coarse, _level, _dy, dx, dz, xMin, zMin);

    // Flatten the valley bottom.
    _flatten(
      grid,
      ValleyDemo._flattenTargetY,
      ValleyDemo._flattenRange,
      ValleyDemo._flattenSmoothFactor,
    );

    // Carve a river bed.
    _carveRiver(grid, _level, dx, dz, xMin, zMin, numX, numZ);

    setState(() => _grid = grid);
  }

  /// Terrain Y-value function matching the VB6 YValue.
  static double _yValue(double x, double z) {
    final zAbs = z.abs();
    var y = -ValleyDemo._terrainCosAmplitude *
            cos(2 * pi / ValleyDemo._terrainCosPeriod * z) *
            (ValleyDemo._gridMax - zAbs) /
            ValleyDemo._gridMax +
        ValleyDemo._terrainSin1Amplitude *
            sin(ValleyDemo._terrainSin1Frequency * x) +
        ValleyDemo._terrainSin2Amplitude *
            sin(ValleyDemo._terrainSin2Frequency * x) +
        ValleyDemo._terrainNoiseAmplitude * rng.nextDouble();
    if (y < ValleyDemo._terrainMinY) y = ValleyDemo._terrainMinY;
    return y;
  }

  /// Midpoint displacement subdivision.
  static List<List<(double, double, double)>> _subdivide(
    List<List<(double, double, double)>> coarse,
    int levels,
    double dy,
    double dx,
    double dz,
    double xMin,
    double zMin,
  ) {
    if (levels <= 0) return coarse;

    final oldNumX = coarse.length;
    final oldNumZ = coarse[0].length;
    final factor = 1 << levels;
    final newNumX = (oldNumX - 1) * factor + 1;
    final newNumZ = (oldNumZ - 1) * factor + 1;
    final newDx = dx / factor;
    final newDz = dz / factor;

    // Initialize new grid with coordinates.
    final grid = List.generate(
      newNumX,
      (i) => List.generate(newNumZ, (j) {
        final x = xMin + i * newDx;
        final z = zMin + j * newDz;
        return (x, 0.0, z);
      }),
    );

    // Place old data at strided positions.
    for (var i = 0; i < oldNumX; i++) {
      for (var j = 0; j < oldNumZ; j++) {
        final (x, y, z) = coarse[i][j];
        grid[i * factor][j * factor] = (x, y, z);
      }
    }

    // Subdivide each cell recursively.
    for (var i = 0; i < oldNumX - 1; i++) {
      for (var j = 0; j < oldNumZ - 1; j++) {
        _subdivideRect(
          grid,
          i * factor,
          (i + 1) * factor,
          j * factor,
          (j + 1) * factor,
          dy,
        );
      }
    }

    return grid;
  }

  /// Recursive midpoint displacement for one rectangle.
  static void _subdivideRect(
    List<List<(double, double, double)>> grid,
    int i1,
    int i2,
    int j1,
    int j2,
    double dy,
  ) {
    if (i2 - i1 <= 1 || j2 - j1 <= 1) return;

    final y11 = grid[i1][j1].$2;
    final y12 = grid[i1][j2].$2;
    final y21 = grid[i2][j1].$2;
    final y22 = grid[i2][j2].$2;

    final iMid = (i1 + i2) ~/ 2;
    final jMid = (j1 + j2) ~/ 2;

    // Edge midpoints.
    grid[i1][jMid] = (
      grid[i1][jMid].$1,
      (y11 + y12) / 2 + 2 * dy * rng.nextDouble() - dy,
      grid[i1][jMid].$3,
    );
    grid[i2][jMid] = (
      grid[i2][jMid].$1,
      (y21 + y22) / 2 + 2 * dy * rng.nextDouble() - dy,
      grid[i2][jMid].$3,
    );
    grid[iMid][j1] = (
      grid[iMid][j1].$1,
      (y11 + y21) / 2 + 2 * dy * rng.nextDouble() - dy,
      grid[iMid][j1].$3,
    );
    grid[iMid][j2] = (
      grid[iMid][j2].$1,
      (y12 + y22) / 2 + 2 * dy * rng.nextDouble() - dy,
      grid[iMid][j2].$3,
    );

    // Centre point.
    grid[iMid][jMid] = (
      grid[iMid][jMid].$1,
      (y11 + y12 + y21 + y22) / 4 + 2 * dy * rng.nextDouble() - dy,
      grid[iMid][jMid].$3,
    );

    // Recurse into four quadrants with halved displacement.
    final halfDy = dy / 2;
    _subdivideRect(grid, i1, iMid, j1, jMid, halfDy);
    _subdivideRect(grid, iMid, i2, j1, jMid, halfDy);
    _subdivideRect(grid, i1, iMid, jMid, j2, halfDy);
    _subdivideRect(grid, iMid, i2, jMid, j2, halfDy);
  }

  /// Flatten points near a target Y value.
  static void _flatten(
    List<List<(double, double, double)>> grid,
    double targetY,
    double range,
    double smoothFactor,
  ) {
    for (var i = 0; i < grid.length; i++) {
      for (var j = 0; j < grid[i].length; j++) {
        final (x, y, z) = grid[i][j];
        final diff = y - targetY;
        if (diff.abs() < range) {
          grid[i][j] = (x, targetY + smoothFactor * diff, z);
        }
      }
    }
  }

  /// Carve a sinusoidal river bed into the terrain.
  static void _carveRiver(
    List<List<(double, double, double)>> grid,
    int level,
    double dx,
    double dz,
    double xMin,
    double zMin,
    int coarseNumX,
    int coarseNumZ,
  ) {
    final factor = 1 << level;
    final smallDx = dx / factor;
    final smallDz = dz / factor;
    final totalI = coarseNumX * factor - (factor - 1);

    final period1 = ValleyDemo._riverWidthPeriodMin +
        rng.nextDouble() * ValleyDemo._riverWidthPeriodRange;
    final period2 = ValleyDemo._riverWidthPeriodMin +
        rng.nextDouble() * ValleyDemo._riverWidthPeriodRange;
    final period3 = ValleyDemo._riverWidthPeriodMin +
        rng.nextDouble() * ValleyDemo._riverWidthPeriodRange;

    for (var i = 0; i < totalI; i++) {
      final x = xMin + i * smallDx;

      // Compute river width with random variation.
      var riverWidth =
          (sin(x / ValleyDemo._riverSinDiv1) *
                      rng.nextDouble() /
                      ValleyDemo._riverAmplitude1 +
                  sin(x / ValleyDemo._riverSinDiv2) *
                      rng.nextDouble() /
                      ValleyDemo._riverAmplitude2 -
                  sin(x) *
                      rng.nextDouble() /
                      ValleyDemo._riverAmplitude3)
              .abs() +
          ValleyDemo._riverMinWidth;
      final minRiverWidth = ValleyDemo._riverMinWidthCells * smallDx;
      if (riverWidth < minRiverWidth) riverWidth = minRiverWidth;

      // River centre line (sinusoidal).
      final minZ = sin(x / period1) / ValleyDemo._riverCentreDiv1 +
          sin(x / period2) / ValleyDemo._riverCentreDiv2 -
          sin(x / period3) / ValleyDemo._riverCentreDiv3;
      final maxZ = minZ + riverWidth;

      // Set river bed points.
      var z = minZ;
      while (z <= maxZ) {
        _setGridValue(grid, x, ValleyDemo._riverDepth, z, xMin, zMin, smallDx,
            smallDz);
        z += smallDz;
      }
    }
  }

  /// Set a Y value at the grid position nearest to (x, z).
  static void _setGridValue(
    List<List<(double, double, double)>> grid,
    double x,
    double y,
    double z,
    double xMin,
    double zMin,
    double dx,
    double dz,
  ) {
    final i = ((x - xMin) / dx).round();
    final j = ((z - zMin) / dz).round();
    if (i < 0 || i >= grid.length) return;
    if (j < 0 || j >= grid[i].length) return;
    grid[i][j] = (grid[i][j].$1, y, grid[i][j].$3);
  }

  // ---------------------------------------------------------------------------
  // Input handling
  // ---------------------------------------------------------------------------

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        setState(() => _eyeTheta -= ValleyDemo._keyRotateStep);
      case LogicalKeyboardKey.arrowRight:
        setState(() => _eyeTheta += ValleyDemo._keyRotateStep);
      case LogicalKeyboardKey.arrowUp:
        setState(() => _eyePhi -= ValleyDemo._keyRotateStep);
      case LogicalKeyboardKey.arrowDown:
        setState(() => _eyePhi += ValleyDemo._keyRotateStep);
      case LogicalKeyboardKey.equal || LogicalKeyboardKey.add:
        setState(() => _eyeR += ValleyDemo._zoomStep);
      case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
        setState(() => _eyeR -= ValleyDemo._zoomStep);
      default:
        return;
    }
  }

  void _handleDrag(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * ValleyDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * ValleyDemo._dragSensitivity;
    });
  }
}

// =============================================================================
// Painter
// =============================================================================

class _ValleyPainter extends CustomPainter {
  final List<List<(double, double, double)>>? grid;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool removeHidden;

  const _ValleyPainter({
    required this.grid,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.removeHidden,
  });

  static const _scaleX = 35.0;
  static const _scaleY = -35.0;

  @override
  void paint(Canvas canvas, Size size) {
    final g = grid;
    if (g == null || g.isEmpty) return;

    // Build projection matrix matching VB6 pipeline.
    final projection = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
      perspective: true,
    );

    // Scale and translate to fit canvas.
    final scaleM = Matrix4x4.scale(_scaleX, _scaleY, 1);
    final translateM = Matrix4x4.translate(
      size.width / 2,
      size.height / 2,
      0,
    );
    final combined = projection * scaleM * translateM;

    final numX = g.length;
    final numZ = g[0].length;

    if (removeHidden) {
      _drawFilledQuads(canvas, g, combined, numX, numZ);
    } else {
      _drawWireframe(canvas, g, combined, numX, numZ);
    }
  }

  /// Draw filled quads with elevation-based coloring (painter's algorithm).
  void _drawFilledQuads(
    Canvas canvas,
    List<List<(double, double, double)>> g,
    Matrix4x4 mat,
    int numX,
    int numZ,
  ) {
    final outlinePaint = Paint()
      ..color = ValleyDemo._outlineColor
      ..strokeWidth = ValleyDemo._outlineStrokeWidth
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < numX - 1; i++) {
      for (var j = 0; j < numZ - 1; j++) {
        final (x1, y1, z1) = g[i][j];
        final (x2, y2, z2) = g[i + 1][j];
        final (x3, y3, z3) = g[i + 1][j + 1];
        final (x4, y4, z4) = g[i][j + 1];

        // Project the four corners.
        final (px1, py1) = mat.apply(x1, y1, z1);
        final (px2, py2) = mat.apply(x2, y2, z2);
        final (px3, py3) = mat.apply(x3, y3, z3);
        final (px4, py4) = mat.apply(x4, y4, z4);

        // Pick color based on elevation.
        final fillColor = _pickColor(y1, y2, y3, y4);

        final path = Path()
          ..moveTo(px1, py1)
          ..lineTo(px2, py2)
          ..lineTo(px3, py3)
          ..lineTo(px4, py4)
          ..close();

        canvas.drawPath(path, Paint()..color = fillColor);
        canvas.drawPath(path, outlinePaint);
      }
    }
  }

  /// Draw wireframe grid lines without fill.
  void _drawWireframe(
    Canvas canvas,
    List<List<(double, double, double)>> g,
    Matrix4x4 mat,
    int numX,
    int numZ,
  ) {
    final paint = Paint()
      ..color = ValleyDemo._outlineColor
      ..strokeWidth = ValleyDemo._outlineStrokeWidth
      ..style = PaintingStyle.stroke;

    // Lines parallel to X axis.
    for (var i = 0; i < numX; i++) {
      final path = Path();
      final (px0, py0) = mat.apply(g[i][0].$1, g[i][0].$2, g[i][0].$3);
      path.moveTo(px0, py0);
      for (var j = 1; j < numZ; j++) {
        final (px, py) = mat.apply(g[i][j].$1, g[i][j].$2, g[i][j].$3);
        path.lineTo(px, py);
      }
      canvas.drawPath(path, paint);
    }

    // Lines parallel to Z axis.
    for (var j = 0; j < numZ; j++) {
      final path = Path();
      final (px0, py0) = mat.apply(g[0][j].$1, g[0][j].$2, g[0][j].$3);
      path.moveTo(px0, py0);
      for (var i = 1; i < numX; i++) {
        final (px, py) = mat.apply(g[i][j].$1, g[i][j].$2, g[i][j].$3);
        path.lineTo(px, py);
      }
      canvas.drawPath(path, paint);
    }
  }

  /// Pick a color based on the elevation of the four quad corners.
  static Color _pickColor(double y1, double y2, double y3, double y4) {
    final minY = [y1, y2, y3, y4].reduce(min);
    final maxY = [y1, y2, y3, y4].reduce(max);

    if (maxY < ValleyDemo._riverThreshold) {
      return ValleyDemo._riverColor;
    }
    if (maxY > ValleyDemo._snowThreshold) {
      return ValleyDemo._snowColor;
    }
    if ((minY - maxY).abs() < ValleyDemo._cliffSlopeThreshold) {
      // Vegetation: green varies with elevation.
      final g = (ValleyDemo._vegetationGreenBase -
              (minY + ValleyDemo._vegetationElevationOffset) *
                  ValleyDemo._vegetationGreenScale)
          .round()
          .clamp(0, 255);
      final b = (ValleyDemo._vegetationBlueBase -
              (minY + ValleyDemo._vegetationElevationOffset) *
                  ValleyDemo._vegetationBlueScale)
          .round()
          .clamp(0, 255);
      return Color.fromARGB(255, 0, g, b);
    }
    // Cliff.
    return ValleyDemo._cliffColor;
  }

  @override
  bool shouldRepaint(covariant _ValleyPainter oldDelegate) =>
      oldDelegate.grid != grid ||
      oldDelegate.eyeR != eyeR ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.removeHidden != removeHidden;
}
