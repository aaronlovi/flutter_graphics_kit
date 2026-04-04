import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch16/PZOrder.frm — 3D surface plotting with Phong
/// lighting and z-order hidden surface removal. Renders quadrilateral facets
/// back-to-front with per-facet shading from multiple colored light sources
/// (white, red, green, blue). Supports 12 mathematical surfaces with
/// interactive camera rotation via arrow keys and drag gestures.
class PzOrderDemo extends StatefulWidget {
  const PzOrderDemo({super.key});

  static const _title = 'Chapter 16: Lighting - Phong Z-Order Surfaces';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Grid constants ---
  static const _gridMin = -5.0;
  static const _gridStep = 0.3;
  static const _gridCount = 33; // -2 * _gridMin / _gridStep

  // --- Surface function constants ---
  static const _splashAmplitude = 0.25;
  static const _splashCosFreq = 3.0;

  static const _moundsPeriod = 2 * pi / 4;
  static const _moundsAmplitude = 0.25;

  static const _holesHalfOffset = -2.5; // _gridMin / 2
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

  // Hemisphere sphere radius: (gridMin + 3 * gridStep)^2
  static const _sphereRadiusSq =
      (_gridMin + 3 * _gridStep) * (_gridMin + 3 * _gridStep);

  // --- Lighting constants ---
  static const _specularK = 0.5;
  static const _specularN = 50.0;
  static const _ambientLight = 50.0;
  static const _diffuseK = 1.0; // Kr = Kg = Kb = 1
  static const _ambientK = 1.0; // AmbientKr = AmbientKg = AmbientKb = 1
  static const _lightIntensity = 200.0;

  // --- Drawing constants ---
  static const _facetStrokeWidth = 0.5;
  static const _facetStrokeColor = Color(0x40000000);
  static const _controlPanelWidth = 180.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _marginFraction = 0.05;
  static const _checkboxSpacing = 6.0;
  static const _normalEpsilon = 1e-10;
  static const _quadVertexCount = 4;

  @override
  State<PzOrderDemo> createState() => _PzOrderDemoState();
}

/// The 12 mathematical surfaces available for display (matching the VB6 form's
/// option buttons; Bowl, Ridges, and RandomRidges from VB6 are omitted since
/// they are not present as radio buttons in the form).
enum _SurfaceType {
  splash('Splash'),
  mounds('Mounds'),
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

/// Represents a single colored light source at a fixed position.
class _LightSource {
  final double x;
  final double y;
  final double z;
  final double ir;
  final double ig;
  final double ib;

  const _LightSource(this.x, this.y, this.z, this.ir, this.ig, this.ib);
}

class _PzOrderDemoState extends State<PzOrderDemo> {
  final double _eyeR = PzOrderDemo._defaultEyeR;
  double _eyeTheta = PzOrderDemo._defaultEyeTheta;
  double _eyePhi = PzOrderDemo._defaultEyePhi;
  _SurfaceType _surface = _SurfaceType.splash;

  bool _lightWhite = true;
  bool _lightRed = false;
  bool _lightGreen = false;
  bool _lightBlue = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(PzOrderDemo._title)),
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
        width: PzOrderDemo._controlPanelWidth,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLightCheckboxes(),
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

  Widget _buildLightCheckboxes() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Light Sources',
            style: TextStyle(
              fontSize: CompactRadioGroup.defaultLabelFontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          _buildLightCheckbox('White', _lightWhite, (v) => _lightWhite = v),
          _buildLightCheckbox('Red', _lightRed, (v) => _lightRed = v),
          _buildLightCheckbox('Green', _lightGreen, (v) => _lightGreen = v),
          _buildLightCheckbox('Blue', _lightBlue, (v) => _lightBlue = v),
        ],
      );

  Widget _buildLightCheckbox(
    String label,
    bool value,
    void Function(bool) onSet,
  ) =>
      Row(
        children: [
          SizedBox(
            width: CompactRadioGroup.defaultIconSize,
            height: CompactRadioGroup.defaultIconSize,
            child: Checkbox(
              value: value,
              onChanged: (v) => setState(() => onSet(v ?? false)),
            ),
          ),
          const SizedBox(width: PzOrderDemo._checkboxSpacing),
          Text(
            label,
            style: const TextStyle(
              fontSize: CompactRadioGroup.defaultItemFontSize,
            ),
          ),
        ],
      );

  Widget _buildHint() => const Text(
        'Arrow keys rotate.\nDrag to orbit.',
        style: TextStyle(
          fontSize: PzOrderDemo._hintFontSize,
          color: PzOrderDemo._hintColor,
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
            painter: _PzOrderPainter(
              surface: _surface,
              eyeR: _eyeR,
              eyeTheta: _eyeTheta,
              eyePhi: _eyePhi,
              lightWhite: _lightWhite,
              lightRed: _lightRed,
              lightGreen: _lightGreen,
              lightBlue: _lightBlue,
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
        _eyeTheta -= PzOrderDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _eyeTheta += PzOrderDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _eyePhi -= PzOrderDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _eyePhi += PzOrderDemo._keyRotateStep;
      }
    });
  }

  void _handleDrag(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * PzOrderDemo._dragSensitivity;
      _eyePhi -= d.delta.dy * PzOrderDemo._dragSensitivity;
    });
  }
}

// =============================================================================
// Painter
// =============================================================================

class _PzOrderPainter extends CustomPainter {
  final _SurfaceType surface;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool lightWhite;
  final bool lightRed;
  final bool lightGreen;
  final bool lightBlue;

  const _PzOrderPainter({
    required this.surface,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.lightWhite,
    required this.lightRed,
    required this.lightGreen,
    required this.lightBlue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final lights = _buildLightSources();
    if (lights.isEmpty) return;

    final grid = _buildGrid();
    final normals = _buildNormals();
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );
    final projected = _projectGrid(grid, projector);

    // Compute eye position in Cartesian for specular calculations.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    _drawFacets(canvas, size, grid, normals, projected, lights, eyeX, eyeY,
        eyeZ);
  }

  // ---------------------------------------------------------------------------
  // Light sources
  // ---------------------------------------------------------------------------

  List<_LightSource> _buildLightSources() {
    final lights = <_LightSource>[];
    if (lightWhite) {
      lights.add(const _LightSource(-30, 50, 100,
          PzOrderDemo._lightIntensity, PzOrderDemo._lightIntensity,
          PzOrderDemo._lightIntensity));
    }
    if (lightRed) {
      lights.add(const _LightSource(50, 30, 100,
          PzOrderDemo._lightIntensity, 0, 0));
    }
    if (lightGreen) {
      lights.add(const _LightSource(30, -50, 100,
          0, PzOrderDemo._lightIntensity, 0));
    }
    if (lightBlue) {
      lights.add(const _LightSource(-50, -30, 100,
          0, 0, PzOrderDemo._lightIntensity));
    }
    return lights;
  }

  // ---------------------------------------------------------------------------
  // Grid generation
  // ---------------------------------------------------------------------------

  List<List<(double, double, double)>> _buildGrid() {
    final grid = <List<(double, double, double)>>[];
    var x = PzOrderDemo._gridMin;
    for (var i = 0; i < PzOrderDemo._gridCount; i++) {
      final row = <(double, double, double)>[];
      var z = PzOrderDemo._gridMin;
      for (var j = 0; j < PzOrderDemo._gridCount; j++) {
        final y = _yValue(x, z);
        row.add((x, y, z));
        z += PzOrderDemo._gridStep;
      }
      grid.add(row);
      x += PzOrderDemo._gridStep;
    }
    return grid;
  }

  /// Computes the analytical surface normal at each grid point.
  List<List<(double, double, double)>> _buildNormals() {
    final normals = <List<(double, double, double)>>[];
    var x = PzOrderDemo._gridMin;
    for (var i = 0; i < PzOrderDemo._gridCount; i++) {
      final row = <(double, double, double)>[];
      var z = PzOrderDemo._gridMin;
      for (var j = 0; j < PzOrderDemo._gridCount; j++) {
        final (nx, ny, nz) = _getNormal(x, z);
        final len = sqrt(nx * nx + ny * ny + nz * nz);
        if (len > 0) {
          row.add((nx / len, ny / len, nz / len));
        } else {
          row.add((0, 1, 0));
        }
        z += PzOrderDemo._gridStep;
      }
      normals.add(row);
      x += PzOrderDemo._gridStep;
    }
    return normals;
  }

  double _yValue(double x, double z) {
    switch (surface) {
      case _SurfaceType.splash:
        final d = sqrt(x * x + z * z);
        return PzOrderDemo._splashAmplitude *
            cos(PzOrderDemo._splashCosFreq * d);

      case _SurfaceType.mounds:
        return PzOrderDemo._moundsAmplitude *
            (cos(PzOrderDemo._moundsPeriod * x) +
                cos(PzOrderDemo._moundsPeriod * z));

      case _SurfaceType.hemisphere:
        final d = x * x + z * z;
        if (d >= PzOrderDemo._sphereRadiusSq) return 0;
        return sqrt(PzOrderDemo._sphereRadiusSq - d);

      case _SurfaceType.holes:
        final x1 = x + PzOrderDemo._holesHalfOffset;
        final z1 = z + PzOrderDemo._holesHalfOffset;
        final x2 = x - PzOrderDemo._holesHalfOffset;
        final z2 = z - PzOrderDemo._holesHalfOffset;
        return PzOrderDemo._holesBaseAmplitude -
            1 / (x1 * x1 + z1 * z1 + PzOrderDemo._holesSmoothing) -
            1 / (x2 * x2 + z1 * z1 + PzOrderDemo._holesSmoothing) -
            1 / (x1 * x1 + z2 * z2 + PzOrderDemo._holesSmoothing) -
            1 / (x2 * x2 + z2 * z2 + PzOrderDemo._holesSmoothing);

      case _SurfaceType.cone:
        final d = PzOrderDemo._coneScaleFactor *
            (PzOrderDemo._coneAmplitude - sqrt(x * x + z * z));
        return max(d, -PzOrderDemo._coneAmplitude);

      case _SurfaceType.saddle:
        return (x * x - z * z) / PzOrderDemo._saddleDivisor;

      case _SurfaceType.monkeySaddle:
        final x1 = PzOrderDemo._monkeySaddleInputScale * x;
        final z1 = PzOrderDemo._monkeySaddleInputScale * z;
        return (x1 * x1 * x1 / PzOrderDemo._monkeySaddleCubicDiv -
                x1 * z1 * z1) /
            PzOrderDemo._monkeySaddleDivisor;

      case _SurfaceType.hillAndHole:
        return PzOrderDemo._hillHoleNumerator * x / (x * x + z * z + 1);

      case _SurfaceType.canyons:
        return sin(x * PzOrderDemo._canyonXFreq) *
            z *
            z *
            z /
            PzOrderDemo._canyonZCubicDiv;

      case _SurfaceType.pit:
        return PzOrderDemo._pitOffset +
            (x * x + z * z) / PzOrderDemo._pitQuadDiv +
            sin(PzOrderDemo._pitSinFreq * sqrt(x * x + z * z)) *
                PzOrderDemo._pitSinAmp;

      case _SurfaceType.volcano:
        return -(x * x + z * z - PzOrderDemo._volcanoRadiusSquared).abs() /
            PzOrderDemo._volcanoDivisor;
    }
  }

  /// Computes the un-normalised surface normal at (x, z).
  /// Ported from the VB6 GetNormal subroutine.
  (double, double, double) _getNormal(double x, double z) {
    switch (surface) {
      case _SurfaceType.splash:
        final d2 = x * x + z * z;
        final d = sqrt(d2);
        if (d < PzOrderDemo._normalEpsilon) return (0, 1, 0);
        final sinTerm =
            PzOrderDemo._splashCosFreq *
            PzOrderDemo._splashAmplitude *
            sin(PzOrderDemo._splashCosFreq * d) /
            d;
        return (sinTerm * 2 * x, 1, sinTerm * 2 * z);

      case _SurfaceType.mounds:
        return (
          PzOrderDemo._moundsAmplitude *
              PzOrderDemo._moundsPeriod *
              sin(PzOrderDemo._moundsPeriod * x),
          1.0,
          PzOrderDemo._moundsAmplitude *
              PzOrderDemo._moundsPeriod *
              sin(PzOrderDemo._moundsPeriod * z),
        );

      case _SurfaceType.hemisphere:
        final d = x * x + z * z;
        if (d >= PzOrderDemo._sphereRadiusSq) return (0, 1, 0);
        final sq = sqrt(PzOrderDemo._sphereRadiusSq - d);
        return (x / sq, 1, z / sq);

      case _SurfaceType.holes:
        final x1 = x + PzOrderDemo._holesHalfOffset;
        final z1 = z + PzOrderDemo._holesHalfOffset;
        final x2 = x - PzOrderDemo._holesHalfOffset;
        final z2 = z - PzOrderDemo._holesHalfOffset;
        final s = PzOrderDemo._holesSmoothing;
        double inv2(double a, double b) => 1 / ((a * a + b * b + s) * (a * a + b * b + s));
        final nx = 2 * x1 * inv2(x1, z1) -
            2 * x2 * inv2(x2, z1) -
            2 * x1 * inv2(x1, z2) -
            2 * x2 * inv2(x2, z2);
        final nz = 2 * z1 * inv2(x1, z1) -
            2 * z1 * inv2(x2, z1) -
            2 * z2 * inv2(x1, z2) -
            2 * z2 * inv2(x2, z2);
        return (nx, 1.0, nz);

      case _SurfaceType.cone:
        final d = sqrt(x * x + z * z);
        if (d < PzOrderDemo._normalEpsilon) return (0, 1, 0);
        return (2 * x / d, 1, 2 * z / d);

      case _SurfaceType.saddle:
        return (-2 * x / PzOrderDemo._saddleDivisor, 1.0,
            2 * z / PzOrderDemo._saddleDivisor);

      case _SurfaceType.monkeySaddle:
        final x1 = PzOrderDemo._monkeySaddleInputScale * x;
        final z1 = PzOrderDemo._monkeySaddleInputScale * z;
        final nx = -(PzOrderDemo._monkeySaddleInputScale * 3 * x1 * x1 /
                    PzOrderDemo._monkeySaddleCubicDiv -
                PzOrderDemo._monkeySaddleInputScale * z1 * z1) /
            PzOrderDemo._monkeySaddleDivisor;
        final nz = (2 * x1 * z1) / PzOrderDemo._monkeySaddleDivisor;
        return (nx, 1.0, nz);

      case _SurfaceType.hillAndHole:
        final denom = (x * x + z * z + 1);
        final denom2 = denom * denom;
        final nx = -(PzOrderDemo._hillHoleNumerator * denom -
                PzOrderDemo._hillHoleNumerator * x * 2 * x) /
            denom2;
        final nz = PzOrderDemo._hillHoleNumerator * x / denom2 * 2 * z;
        return (nx, 1.0, nz);

      case _SurfaceType.canyons:
        final nx =
            -PzOrderDemo._canyonXFreq *
            cos(x * PzOrderDemo._canyonXFreq) *
            z *
            z *
            z /
            PzOrderDemo._canyonZCubicDiv;
        final nz = 3 * z * z * sin(x * PzOrderDemo._canyonXFreq) /
            PzOrderDemo._canyonZCubicDiv;
        return (nx, 1.0, nz);

      case _SurfaceType.pit:
        final r = sqrt(x * x + z * z);
        if (r < PzOrderDemo._normalEpsilon) return (0, 1, 0);
        final nx = -2 * x / PzOrderDemo._pitQuadDiv -
            cos(PzOrderDemo._pitSinFreq * r) *
                PzOrderDemo._pitSinFreq /
                r *
                x;
        final nz = -2 * z / PzOrderDemo._pitQuadDiv -
            cos(PzOrderDemo._pitSinFreq * r) *
                PzOrderDemo._pitSinFreq /
                r *
                z;
        return (nx, 1.0, nz);

      case _SurfaceType.volcano:
        final v = x * x + z * z - PzOrderDemo._volcanoRadiusSquared;
        if (v < 0) {
          return (
            2 * x / PzOrderDemo._volcanoDivisor,
            1.0,
            2 * z / PzOrderDemo._volcanoDivisor,
          );
        } else {
          return (
            -2 * x / PzOrderDemo._volcanoDivisor,
            1.0,
            -2 * z / PzOrderDemo._volcanoDivisor,
          );
        }
    }
  }

  // ---------------------------------------------------------------------------
  // Projection
  // ---------------------------------------------------------------------------

  List<List<(double, double)>> _projectGrid(
    List<List<(double, double, double)>> grid,
    Matrix4x4 projector,
  ) =>
      grid
          .map((row) =>
              row.map((p) => projector.apply(p.$1, p.$2, p.$3)).toList())
          .toList();

  // ---------------------------------------------------------------------------
  // Lighting calculation
  // ---------------------------------------------------------------------------

  /// Computes the Phong-lit colour for a surface point with given normal.
  Color _calculateColor(
    double hitX,
    double hitY,
    double hitZ,
    double nx,
    double ny,
    double nz,
    List<_LightSource> lights,
    double eyeX,
    double eyeY,
    double eyeZ,
  ) {
    var r = 0.0;
    var g = 0.0;
    var b = 0.0;

    for (final light in lights) {
      // Direction from surface to light.
      var lx = light.x - hitX;
      var ly = light.y - hitY;
      var lz = light.z - hitZ;
      final lLen = sqrt(lx * lx + ly * ly + lz * lz);
      if (lLen == 0) continue;
      lx /= lLen;
      ly /= lLen;
      lz /= lLen;

      final nDotL = nx * lx + ny * ly + nz * lz;
      if (nDotL <= 0) continue;

      // Diffuse component.
      final diffuseFactor = nDotL;
      r += light.ir * PzOrderDemo._diffuseK * diffuseFactor;
      g += light.ig * PzOrderDemo._diffuseK * diffuseFactor;
      b += light.ib * PzOrderDemo._diffuseK * diffuseFactor;

      // Specular component (Phong reflection model).
      var vx = eyeX - hitX;
      var vy = eyeY - hitY;
      var vz = eyeZ - hitZ;
      final vLen = sqrt(vx * vx + vy * vy + vz * vz);
      if (vLen == 0) continue;
      vx /= vLen;
      vy /= vLen;
      vz /= vLen;

      // Mirror reflection vector R = 2*N*(N.L) - L.
      final rx = 2 * nx * nDotL - lx;
      final ry = 2 * ny * nDotL - ly;
      final rz = 2 * nz * nDotL - lz;

      final rDotV = rx * vx + ry * vy + rz * vz;
      if (rDotV > 0) {
        final specularFactor =
            PzOrderDemo._specularK * pow(rDotV, PzOrderDemo._specularN);
        r += light.ir * specularFactor;
        g += light.ig * specularFactor;
        b += light.ib * specularFactor;
      }
    }

    // Ambient term.
    r += PzOrderDemo._ambientLight * PzOrderDemo._ambientK;
    g += PzOrderDemo._ambientLight * PzOrderDemo._ambientK;
    b += PzOrderDemo._ambientLight * PzOrderDemo._ambientK;

    return Color.fromARGB(
      255,
      r.round().clamp(0, 255),
      g.round().clamp(0, 255),
      b.round().clamp(0, 255),
    );
  }

  // ---------------------------------------------------------------------------
  // Rendering
  // ---------------------------------------------------------------------------

  void _drawFacets(
    Canvas canvas,
    Size size,
    List<List<(double, double, double)>> grid,
    List<List<(double, double, double)>> normals,
    List<List<(double, double)>> projected,
    List<_LightSource> lights,
    double eyeX,
    double eyeY,
    double eyeZ,
  ) {
    if (projected.length < 2 || projected[0].length < 2) return;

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

    final margin = min(size.width, size.height) * PzOrderDemo._marginFraction;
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

    final strokePaint = Paint()
      ..color = PzOrderDemo._facetStrokeColor
      ..strokeWidth = PzOrderDemo._facetStrokeWidth
      ..style = PaintingStyle.stroke;

    final rows = projected.length;
    final cols = projected[0].length;

    for (var i = 0; i < rows - 1; i++) {
      for (var j = 0; j < cols - 1; j++) {
        final p0 = toScreen(projected[i][j].$1, projected[i][j].$2);
        final p1 = toScreen(projected[i + 1][j].$1, projected[i + 1][j].$2);
        final p2 =
            toScreen(projected[i + 1][j + 1].$1, projected[i + 1][j + 1].$2);
        final p3 = toScreen(projected[i][j + 1].$1, projected[i][j + 1].$2);

        // Compute facet centroid in world space for lighting.
        final cx = (grid[i][j].$1 +
                grid[i + 1][j].$1 +
                grid[i + 1][j + 1].$1 +
                grid[i][j + 1].$1) /
            PzOrderDemo._quadVertexCount;
        final cy = (grid[i][j].$2 +
                grid[i + 1][j].$2 +
                grid[i + 1][j + 1].$2 +
                grid[i][j + 1].$2) /
            PzOrderDemo._quadVertexCount;
        final cz = (grid[i][j].$3 +
                grid[i + 1][j].$3 +
                grid[i + 1][j + 1].$3 +
                grid[i][j + 1].$3) /
            PzOrderDemo._quadVertexCount;

        // Average the four vertex normals for per-facet shading.
        var nx = (normals[i][j].$1 +
                normals[i + 1][j].$1 +
                normals[i + 1][j + 1].$1 +
                normals[i][j + 1].$1) /
            PzOrderDemo._quadVertexCount;
        var ny = (normals[i][j].$2 +
                normals[i + 1][j].$2 +
                normals[i + 1][j + 1].$2 +
                normals[i][j + 1].$2) /
            PzOrderDemo._quadVertexCount;
        var nz = (normals[i][j].$3 +
                normals[i + 1][j].$3 +
                normals[i + 1][j + 1].$3 +
                normals[i][j + 1].$3) /
            PzOrderDemo._quadVertexCount;

        // Re-normalise.
        final nLen = sqrt(nx * nx + ny * ny + nz * nz);
        if (nLen > 0) {
          nx /= nLen;
          ny /= nLen;
          nz /= nLen;
        }

        final color = _calculateColor(
          cx, cy, cz, nx, ny, nz, lights, eyeX, eyeY, eyeZ,
        );

        final path = Path()
          ..moveTo(p0.dx, p0.dy)
          ..lineTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy)
          ..close();

        final fillPaint = Paint()
          ..color = color
          ..style = PaintingStyle.fill;

        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PzOrderPainter oldDelegate) =>
      oldDelegate.surface != surface ||
      oldDelegate.eyeR != eyeR ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.lightWhite != lightWhite ||
      oldDelegate.lightRed != lightRed ||
      oldDelegate.lightGreen != lightGreen ||
      oldDelegate.lightBlue != lightBlue;
}
