import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch16/GZOrder.frm — 3D surface plotting with Gouraud
/// shading. Computes per-vertex lighting (diffuse + specular + ambient) from
/// multiple colored light sources and interpolates colors across each
/// quadrilateral facet using Flutter's Vertices API. Supports 14 mathematical
/// surfaces with interactive camera rotation via arrow keys and drag gestures.
class GzOrderDemo extends StatefulWidget {
  const GzOrderDemo({super.key});

  static const _title = 'Chapter 16: Gouraud Shading - Z-Order Surfaces';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Grid constants ---
  static const _gridMin = -5.0;
  static const _gridStep = 0.3;
  static const _gridCount = 33;

  // --- Lighting constants ---
  static const _specularK = 0.5;
  static const _specularN = 50.0;
  static const _ambientLight = 50.0;

  // --- Light source definitions ---
  static const _whiteLightX = -30.0;
  static const _whiteLightY = 50.0;
  static const _whiteLightZ = 100.0;
  static const _whiteLightIr = 200.0;
  static const _whiteLightIg = 200.0;
  static const _whiteLightIb = 200.0;

  static const _redLightX = 50.0;
  static const _redLightY = 30.0;
  static const _redLightZ = 100.0;
  static const _redLightIr = 200.0;
  static const _redLightIg = 0.0;
  static const _redLightIb = 0.0;

  static const _greenLightX = 30.0;
  static const _greenLightY = -50.0;
  static const _greenLightZ = 100.0;
  static const _greenLightIr = 0.0;
  static const _greenLightIg = 200.0;
  static const _greenLightIb = 0.0;

  static const _blueLightX = -50.0;
  static const _blueLightY = -30.0;
  static const _blueLightZ = 100.0;
  static const _blueLightIr = 0.0;
  static const _blueLightIg = 0.0;
  static const _blueLightIb = 200.0;

  // --- Surface function constants ---
  static const _splashAmplitude = 0.25;
  static const _splashCosFreq = 3.0;

  static const _moundsPeriod = 2 * pi / 4;
  static const _moundsAmplitude = 0.25;

  static const _bowlScale = 0.2;
  static const _bowlOffset = -5.0;

  static const _ridgesAmplitude1 = 1.0;
  static const _ridgesPeriod1 = 2 * pi / 16;
  static const _ridgesAmplitude2 = 2.0;
  static const _ridgesPeriod2 = 2 * pi / 4;
  static const _ridgesDampDiv = 3.0;

  static const _randomRidgesNoiseAmp = 0.25;

  static const _holesHalfOffset = -2.5;
  static const _holesBaseAmplitude = 2.0;
  static const _holesSmoothing = 0.1;

  static const _coneAmplitude = 2.0;
  static const _coneScaleFactor = 2.0;

  static const _saddleDivisor = 10.0;

  static const _monkeySaddleInputScale = 1.5;
  static const _monkeySaddleCubicDiv = 3.0;
  static const _monkeySaddleDivisor = 50.0;

  static const _hillHoleNumerator = -5.0;

  static const _canyonXFreq = 1.5;
  static const _canyonZCubicDiv = 30.0;

  static const _pitOffset = -3.0;
  static const _pitQuadDiv = 10.0;
  static const _pitSinFreq = 2.0;
  static const _pitSinAmp = 0.5;

  static const _volcanoRadiusSquared = 9.0;
  static const _volcanoDivisor = 10.0;

  static const _sphereMarginSteps = 3;
  static const _sphereRadiusSq =
      (_gridMin + _sphereMarginSteps * _gridStep) *
      (_gridMin + _sphereMarginSteps * _gridStep);

  // --- Drawing constants ---
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _marginFraction = 0.05;

  @override
  State<GzOrderDemo> createState() => _GzOrderDemoState();
}

/// The 14 mathematical surfaces available for display.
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

/// Named light sources the user can toggle.
enum _LightName {
  white('White'),
  red('Red'),
  green('Green'),
  blue('Blue');

  const _LightName(this.label);
  final String label;
}

class _GzOrderDemoState extends State<GzOrderDemo> {
  final double _eyeR = GzOrderDemo._defaultEyeR;
  double _eyeTheta = GzOrderDemo._defaultEyeTheta;
  double _eyePhi = GzOrderDemo._defaultEyePhi;
  _SurfaceType _surface = _SurfaceType.splash;
  final Set<_LightName> _enabledLights = {_LightName.white};

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(GzOrderDemo._title)),
        body: Row(
          children: [
            _buildControlPanel(),
            Expanded(child: _buildCanvas()),
          ],
        ),
      );

  // ---------------------------------------------------------------------------
  // Controls
  // ---------------------------------------------------------------------------

  Widget _buildControlPanel() => SizedBox(
        width: GzOrderDemo._controlPanelWidth,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLightToggles(),
              const SizedBox(height: 8),
              CompactRadioGroup<_SurfaceType>(
                label: 'Surface',
                value: _surface,
                items: _SurfaceType.values,
                nameOf: (s) => s.label,
                onChanged: (s) => setState(() => _surface = s),
              ),
              const SizedBox(height: 12),
              _buildHint(),
            ],
          ),
        ),
      );

  Widget _buildLightToggles() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Light Sources',
            style: TextStyle(
              fontSize: CompactRadioGroup.defaultLabelFontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          for (final light in _LightName.values) _buildLightCheckbox(light),
        ],
      );

  Widget _buildLightCheckbox(_LightName light) => Row(
        children: [
          SizedBox(
            width: CompactRadioGroup.defaultIconSize,
            height: CompactRadioGroup.defaultIconSize,
            child: Checkbox(
              value: _enabledLights.contains(light),
              onChanged: (v) => setState(() {
                if (v ?? false) {
                  _enabledLights.add(light);
                } else {
                  _enabledLights.remove(light);
                }
              }),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            light.label,
            style: const TextStyle(
              fontSize: CompactRadioGroup.defaultItemFontSize,
            ),
          ),
        ],
      );

  Widget _buildHint() => const Text(
        'Arrow keys rotate.\nDrag to orbit.',
        style: TextStyle(
          fontSize: GzOrderDemo._hintFontSize,
          color: GzOrderDemo._hintColor,
        ),
      );

  // ---------------------------------------------------------------------------
  // Canvas
  // ---------------------------------------------------------------------------

  Widget _buildCanvas() => KeyInterceptor(
        keys: KeyInterceptor.arrowKeys,
        onKey: _handleKey,
        child: GestureDetector(
          onPanUpdate: _handleDrag,
          child: CustomPaint(
            painter: _GouraudSurfacePainter(
              surface: _surface,
              eyeR: _eyeR,
              eyeTheta: _eyeTheta,
              eyePhi: _eyePhi,
              enabledLights: _enabledLights,
            ),
            size: Size.infinite,
          ),
        ),
      );

  // ---------------------------------------------------------------------------
  // Interaction
  // ---------------------------------------------------------------------------

  void _handleKey(LogicalKeyboardKey key) {
    setState(() {
      if (key == LogicalKeyboardKey.arrowLeft) {
        _eyeTheta -= GzOrderDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _eyeTheta += GzOrderDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _eyePhi -= GzOrderDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _eyePhi += GzOrderDemo._keyRotateStep;
      }
    });
  }

  void _handleDrag(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * GzOrderDemo._dragSensitivity;
      _eyePhi -= d.delta.dy * GzOrderDemo._dragSensitivity;
    });
  }
}

// =============================================================================
// Painter
// =============================================================================

/// A light source defined by position and RGB intensity.
class _LightSource {
  final double x, y, z;
  final double ir, ig, ib;
  const _LightSource(this.x, this.y, this.z, this.ir, this.ig, this.ib);
}

class _GouraudSurfacePainter extends CustomPainter {
  final _SurfaceType surface;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final Set<_LightName> enabledLights;

  static const _pixelScaleX = 35.0;
  static const _pixelScaleY = -35.0;

  const _GouraudSurfacePainter({
    required this.surface,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.enabledLights,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final grid = _buildGrid();
    final normals = _buildNormals(grid);
    final lights = _buildLightSources();
    final eyePos = _eyeCartesian;

    // Project grid to 2D for rendering.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );
    final scaleM = Matrix4x4.scale(_pixelScaleX, _pixelScaleY, 1);
    final combined = projector * scaleM;

    final projected = grid
        .map(
            (row) => row.map((p) => combined.apply(p.$1, p.$2, p.$3)).toList())
        .toList();

    // Compute per-vertex colors.
    final colors = _computeVertexColors(grid, normals, lights, eyePos);

    _drawGouraudFacets(canvas, size, projected, colors);
  }

  (double, double, double) get _eyeCartesian {
    final cy = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final cx = r2 * cos(eyeTheta);
    final cz = r2 * sin(eyeTheta);
    return (cx, cy, cz);
  }

  // ---------------------------------------------------------------------------
  // Light sources
  // ---------------------------------------------------------------------------

  List<_LightSource> _buildLightSources() {
    final sources = <_LightSource>[];
    if (enabledLights.contains(_LightName.white)) {
      sources.add(const _LightSource(
        GzOrderDemo._whiteLightX, GzOrderDemo._whiteLightY,
        GzOrderDemo._whiteLightZ,
        GzOrderDemo._whiteLightIr, GzOrderDemo._whiteLightIg,
        GzOrderDemo._whiteLightIb,
      ));
    }
    if (enabledLights.contains(_LightName.red)) {
      sources.add(const _LightSource(
        GzOrderDemo._redLightX, GzOrderDemo._redLightY,
        GzOrderDemo._redLightZ,
        GzOrderDemo._redLightIr, GzOrderDemo._redLightIg,
        GzOrderDemo._redLightIb,
      ));
    }
    if (enabledLights.contains(_LightName.green)) {
      sources.add(const _LightSource(
        GzOrderDemo._greenLightX, GzOrderDemo._greenLightY,
        GzOrderDemo._greenLightZ,
        GzOrderDemo._greenLightIr, GzOrderDemo._greenLightIg,
        GzOrderDemo._greenLightIb,
      ));
    }
    if (enabledLights.contains(_LightName.blue)) {
      sources.add(const _LightSource(
        GzOrderDemo._blueLightX, GzOrderDemo._blueLightY,
        GzOrderDemo._blueLightZ,
        GzOrderDemo._blueLightIr, GzOrderDemo._blueLightIg,
        GzOrderDemo._blueLightIb,
      ));
    }
    return sources;
  }

  // ---------------------------------------------------------------------------
  // Grid generation
  // ---------------------------------------------------------------------------

  List<List<(double, double, double)>> _buildGrid() {
    final grid = <List<(double, double, double)>>[];
    var x = GzOrderDemo._gridMin;
    for (var i = 0; i < GzOrderDemo._gridCount; i++) {
      final row = <(double, double, double)>[];
      var z = GzOrderDemo._gridMin;
      for (var j = 0; j < GzOrderDemo._gridCount; j++) {
        final y = _yValue(x, z);
        row.add((x, y, z));
        z += GzOrderDemo._gridStep;
      }
      grid.add(row);
      x += GzOrderDemo._gridStep;
    }
    return grid;
  }

  double _yValue(double x, double z) {
    switch (surface) {
      case _SurfaceType.splash:
        final d = sqrt(x * x + z * z);
        return GzOrderDemo._splashAmplitude *
            cos(GzOrderDemo._splashCosFreq * d);

      case _SurfaceType.mounds:
        return GzOrderDemo._moundsAmplitude *
            (cos(GzOrderDemo._moundsPeriod * x) +
                cos(GzOrderDemo._moundsPeriod * z));

      case _SurfaceType.bowl:
        return GzOrderDemo._bowlScale * (x * x + z * z) +
            GzOrderDemo._bowlOffset;

      case _SurfaceType.ridges:
        return GzOrderDemo._ridgesAmplitude1 *
                cos(GzOrderDemo._ridgesPeriod1 * x) +
            GzOrderDemo._ridgesAmplitude2 *
                cos(GzOrderDemo._ridgesPeriod2 * z) /
                (z.abs() / GzOrderDemo._ridgesDampDiv + 1);

      case _SurfaceType.randomRidges:
        return GzOrderDemo._ridgesAmplitude1 *
                cos(GzOrderDemo._ridgesPeriod1 * x) +
            GzOrderDemo._ridgesAmplitude2 *
                cos(GzOrderDemo._ridgesPeriod2 * z) /
                (z.abs() / GzOrderDemo._ridgesDampDiv + 1) +
            GzOrderDemo._randomRidgesNoiseAmp * rng.nextDouble();

      case _SurfaceType.hemisphere:
        final d = x * x + z * z;
        if (d >= GzOrderDemo._sphereRadiusSq) return 0;
        return sqrt(GzOrderDemo._sphereRadiusSq - d);

      case _SurfaceType.holes:
        final x1 = x + GzOrderDemo._holesHalfOffset;
        final z1 = z + GzOrderDemo._holesHalfOffset;
        final x2 = x - GzOrderDemo._holesHalfOffset;
        final z2 = z - GzOrderDemo._holesHalfOffset;
        return GzOrderDemo._holesBaseAmplitude -
            1 / (x1 * x1 + z1 * z1 + GzOrderDemo._holesSmoothing) -
            1 / (x2 * x2 + z1 * z1 + GzOrderDemo._holesSmoothing) -
            1 / (x1 * x1 + z2 * z2 + GzOrderDemo._holesSmoothing) -
            1 / (x2 * x2 + z2 * z2 + GzOrderDemo._holesSmoothing);

      case _SurfaceType.cone:
        final d = GzOrderDemo._coneScaleFactor *
            (GzOrderDemo._coneAmplitude - sqrt(x * x + z * z));
        return max(d, -GzOrderDemo._coneAmplitude);

      case _SurfaceType.saddle:
        return (x * x - z * z) / GzOrderDemo._saddleDivisor;

      case _SurfaceType.monkeySaddle:
        final x1 = GzOrderDemo._monkeySaddleInputScale * x;
        final z1 = GzOrderDemo._monkeySaddleInputScale * z;
        return (x1 * x1 * x1 / GzOrderDemo._monkeySaddleCubicDiv -
                x1 * z1 * z1) /
            GzOrderDemo._monkeySaddleDivisor;

      case _SurfaceType.hillAndHole:
        return GzOrderDemo._hillHoleNumerator * x / (x * x + z * z + 1);

      case _SurfaceType.canyons:
        return sin(x * GzOrderDemo._canyonXFreq) *
            z *
            z *
            z /
            GzOrderDemo._canyonZCubicDiv;

      case _SurfaceType.pit:
        return GzOrderDemo._pitOffset +
            (x * x + z * z) / GzOrderDemo._pitQuadDiv +
            sin(GzOrderDemo._pitSinFreq * sqrt(x * x + z * z)) *
                GzOrderDemo._pitSinAmp;

      case _SurfaceType.volcano:
        return -(x * x + z * z - GzOrderDemo._volcanoRadiusSquared).abs() /
            GzOrderDemo._volcanoDivisor;
    }
  }

  // ---------------------------------------------------------------------------
  // Normals (analytical)
  // ---------------------------------------------------------------------------

  /// Builds a 2D array of unit normal vectors matching the grid.
  List<List<(double, double, double)>> _buildNormals(
    List<List<(double, double, double)>> grid,
  ) =>
      [
        for (var i = 0; i < grid.length; i++)
          [
            for (var j = 0; j < grid[i].length; j++)
              _normalAt(grid[i][j].$1, grid[i][j].$3),
          ],
      ];

  /// Returns a unit normal vector at (x, z) for the current surface.
  (double, double, double) _normalAt(double x, double z) {
    var nx = 0.0;
    var ny = 1.0;
    var nz = 0.0;

    switch (surface) {
      case _SurfaceType.splash:
        final d2 = x * x + z * z;
        final d = sqrt(d2);
        if (d > 0) {
          final sinFactor =
              GzOrderDemo._splashCosFreq *
              GzOrderDemo._splashAmplitude *
              sin(GzOrderDemo._splashCosFreq * d) /
              d;
          nx = sinFactor * x;
          nz = sinFactor * z;
        }

      case _SurfaceType.mounds:
        nx = GzOrderDemo._moundsAmplitude *
            GzOrderDemo._moundsPeriod *
            sin(GzOrderDemo._moundsPeriod * x);
        nz = GzOrderDemo._moundsAmplitude *
            GzOrderDemo._moundsPeriod *
            sin(GzOrderDemo._moundsPeriod * z);

      case _SurfaceType.hemisphere:
        final d = x * x + z * z;
        if (d < GzOrderDemo._sphereRadiusSq) {
          final sq = sqrt(GzOrderDemo._sphereRadiusSq - d);
          nx = x / sq;
          nz = z / sq;
        }

      case _SurfaceType.holes:
        final x1 = x + GzOrderDemo._holesHalfOffset;
        final z1 = z + GzOrderDemo._holesHalfOffset;
        final x2 = x - GzOrderDemo._holesHalfOffset;
        final z2 = z - GzOrderDemo._holesHalfOffset;
        final s = GzOrderDemo._holesSmoothing;
        nx = _holesTerm(x1, x1, z1, s) -
            _holesTerm(x2, x2, z1, s) -
            _holesTerm(x1, x1, z2, s) -
            _holesTerm(x2, x2, z2, s);
        nz = _holesTerm(z1, x1, z1, s) -
            _holesTerm(z1, x2, z1, s) -
            _holesTerm(z2, x1, z2, s) -
            _holesTerm(z2, x2, z2, s);

      case _SurfaceType.cone:
        final d = sqrt(x * x + z * z);
        final yVal = GzOrderDemo._coneScaleFactor *
            (GzOrderDemo._coneAmplitude - d);
        if (yVal >= -GzOrderDemo._coneAmplitude && d > 0) {
          nx = GzOrderDemo._coneScaleFactor * x / d;
          nz = GzOrderDemo._coneScaleFactor * z / d;
        }

      case _SurfaceType.saddle:
        nx = -2 * x / GzOrderDemo._saddleDivisor;
        nz = 2 * z / GzOrderDemo._saddleDivisor;

      case _SurfaceType.monkeySaddle:
        final x1 = GzOrderDemo._monkeySaddleInputScale * x;
        final z1 = GzOrderDemo._monkeySaddleInputScale * z;
        nx = -(GzOrderDemo._monkeySaddleInputScale * x1 * x1 -
                GzOrderDemo._monkeySaddleInputScale * z1 * z1) /
            GzOrderDemo._monkeySaddleDivisor;
        nz = (2 * x1 * z1) / GzOrderDemo._monkeySaddleDivisor;

      case _SurfaceType.hillAndHole:
        final denom = x * x + z * z + 1;
        nx = -(GzOrderDemo._hillHoleNumerator * denom -
                GzOrderDemo._hillHoleNumerator * x * 2 * x) /
            (denom * denom);
        nz = GzOrderDemo._hillHoleNumerator * x / (denom * denom) * 2 * z;

      case _SurfaceType.canyons:
        nx = -GzOrderDemo._canyonXFreq *
            cos(x * GzOrderDemo._canyonXFreq) *
            z *
            z *
            z /
            GzOrderDemo._canyonZCubicDiv;
        nz = 3 * z * z * sin(x * GzOrderDemo._canyonXFreq) /
            GzOrderDemo._canyonZCubicDiv;

      case _SurfaceType.pit:
        final d = sqrt(x * x + z * z);
        if (d > 0) {
          final common = -2.0 / GzOrderDemo._pitQuadDiv -
              cos(GzOrderDemo._pitSinFreq * d) *
                  GzOrderDemo._pitSinFreq /
                  d *
                  GzOrderDemo._pitSinAmp;
          nx = common * x;
          nz = common * z;
        } else {
          nx = -2 * x / GzOrderDemo._pitQuadDiv;
          nz = -2 * z / GzOrderDemo._pitQuadDiv;
        }

      case _SurfaceType.volcano:
        final r2 = x * x + z * z;
        if ((r2 - GzOrderDemo._volcanoRadiusSquared) < 0) {
          nx = 2 * x / GzOrderDemo._volcanoDivisor;
          nz = 2 * z / GzOrderDemo._volcanoDivisor;
        } else {
          nx = -2 * x / GzOrderDemo._volcanoDivisor;
          nz = -2 * z / GzOrderDemo._volcanoDivisor;
        }

      case _SurfaceType.bowl:
      case _SurfaceType.ridges:
      case _SurfaceType.randomRidges:
        // Use numerical normal for surfaces without clean analytical normals
        // in the VB6 source, or where the VB6 omits them.
        return _numericalNormal(x, z);
    }

    // Normalize.
    final len = sqrt(nx * nx + ny * ny + nz * nz);
    if (len > 0) {
      return (nx / len, ny / len, nz / len);
    }
    return (0, 1, 0);
  }

  /// Helper for holes surface normal partial derivatives.
  double _holesTerm(double num, double xi, double zi, double s) =>
      2 * num / pow(xi * xi + zi * zi + s, 2);

  /// Numerical normal via central differences for surfaces lacking analytical
  /// normals in the VB6 source.
  (double, double, double) _numericalNormal(double x, double z) {
    const h = 0.01;
    final dydx = (_yValue(x + h, z) - _yValue(x - h, z)) / (2 * h);
    final dydz = (_yValue(x, z + h) - _yValue(x, z - h)) / (2 * h);
    // Normal = (-dydx, 1, -dydz) normalized.
    final nx = -dydx;
    const ny = 1.0;
    final nz = -dydz;
    final len = sqrt(nx * nx + ny * ny + nz * nz);
    return (nx / len, ny / len, nz / len);
  }

  // ---------------------------------------------------------------------------
  // Lighting calculation (matches VB6 CalculateSurfaceColor)
  // ---------------------------------------------------------------------------

  /// Computes per-vertex colors for the entire grid.
  List<List<Color>> _computeVertexColors(
    List<List<(double, double, double)>> grid,
    List<List<(double, double, double)>> normals,
    List<_LightSource> lights,
    (double, double, double) eye,
  ) =>
      [
        for (var i = 0; i < grid.length; i++)
          [
            for (var j = 0; j < grid[i].length; j++)
              _vertexColor(
                grid[i][j].$1,
                grid[i][j].$2,
                grid[i][j].$3,
                normals[i][j].$1,
                normals[i][j].$2,
                normals[i][j].$3,
                lights,
                eye,
              ),
          ],
      ];

  Color _vertexColor(
    double hx,
    double hy,
    double hz,
    double nx,
    double ny,
    double nz,
    List<_LightSource> lights,
    (double, double, double) eye,
  ) {
    var r = 0.0;
    var g = 0.0;
    var b = 0.0;

    for (final light in lights) {
      // Diffuse reflection: unit vector toward light.
      var lx = light.x - hx;
      var ly = light.y - hy;
      var lz = light.z - hz;
      final lLen = sqrt(lx * lx + ly * ly + lz * lz);
      if (lLen == 0) continue;
      lx /= lLen;
      ly /= lLen;
      lz /= lLen;

      final nDotL = nx * lx + ny * ly + nz * lz;
      if (nDotL <= 0) continue;

      // Diffuse component (material K = 1.0 for all channels).
      r += light.ir * nDotL;
      g += light.ig * nDotL;
      b += light.ib * nDotL;

      // Specular reflection.
      var vx = eye.$1 - hx;
      var vy = eye.$2 - hy;
      var vz = eye.$3 - hz;
      final vLen = sqrt(vx * vx + vy * vy + vz * vz);
      if (vLen == 0) continue;
      vx /= vLen;
      vy /= vLen;
      vz /= vLen;

      // Mirror vector R = 2*N*(N.L) - L
      final rx = 2 * nx * nDotL - lx;
      final ry = 2 * ny * nDotL - ly;
      final rz = 2 * nz * nDotL - lz;

      final rDotV = rx * vx + ry * vy + rz * vz;
      if (rDotV > 0) {
        final spec = GzOrderDemo._specularK *
            pow(rDotV, GzOrderDemo._specularN);
        r += light.ir * spec;
        g += light.ig * spec;
        b += light.ib * spec;
      }
    }

    // Ambient term.
    r += GzOrderDemo._ambientLight;
    g += GzOrderDemo._ambientLight;
    b += GzOrderDemo._ambientLight;

    return Color.fromARGB(
      255,
      r.round().clamp(0, 255),
      g.round().clamp(0, 255),
      b.round().clamp(0, 255),
    );
  }

  // ---------------------------------------------------------------------------
  // Rendering with Vertices (Gouraud interpolation)
  // ---------------------------------------------------------------------------

  void _drawGouraudFacets(
    Canvas canvas,
    Size size,
    List<List<(double, double)>> projected,
    List<List<Color>> colors,
  ) {
    final rows = projected.length;
    if (rows < 2) return;
    final cols = projected[0].length;
    if (cols < 2) return;

    // Compute bounding box for auto-fit.
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final row in projected) {
      for (final (px, py) in row) {
        if (px.isFinite && py.isFinite) {
          minX = min(minX, px);
          minY = min(minY, py);
          maxX = max(maxX, px);
          maxY = max(maxY, py);
        }
      }
    }

    final dataW = maxX - minX;
    final dataH = maxY - minY;
    if (dataW == 0 && dataH == 0) return;

    final margin =
        min(size.width, size.height) * GzOrderDemo._marginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataW == 0)
        ? availH / dataH
        : (dataH == 0)
            ? availW / dataW
            : min(availW / dataW, availH / dataH);
    final offsetX = (size.width - dataW * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataH * scale) / 2 - minY * scale;

    Offset toScreen(double px, double py) =>
        Offset(px * scale + offsetX, py * scale + offsetY);

    // Build triangle list: each quad → 2 triangles.
    final positions = <Offset>[];
    final vertexColors = <Color>[];

    for (var i = 0; i < rows - 1; i++) {
      for (var j = 0; j < cols - 1; j++) {
        final p0 = toScreen(projected[i][j].$1, projected[i][j].$2);
        final p1 =
            toScreen(projected[i + 1][j].$1, projected[i + 1][j].$2);
        final p2 = toScreen(
            projected[i + 1][j + 1].$1, projected[i + 1][j + 1].$2);
        final p3 =
            toScreen(projected[i][j + 1].$1, projected[i][j + 1].$2);

        final c0 = colors[i][j];
        final c1 = colors[i + 1][j];
        final c2 = colors[i + 1][j + 1];
        final c3 = colors[i][j + 1];

        // Triangle 1: p0, p1, p2
        positions.addAll([p0, p1, p2]);
        vertexColors.addAll([c0, c1, c2]);

        // Triangle 2: p0, p2, p3
        positions.addAll([p0, p2, p3]);
        vertexColors.addAll([c0, c2, c3]);
      }
    }

    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      positions,
      colors: vertexColors,
    );

    canvas.drawVertices(
      vertices,
      BlendMode.srcOver,
      Paint(),
    );
  }

  @override
  bool shouldRepaint(covariant _GouraudSurfacePainter oldDelegate) =>
      oldDelegate.surface != surface ||
      oldDelegate.eyeR != eyeR ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      !_setEquals(oldDelegate.enabledLights, enabledLights);

  static bool _setEquals<T>(Set<T> a, Set<T> b) =>
      a.length == b.length && a.containsAll(b);
}
