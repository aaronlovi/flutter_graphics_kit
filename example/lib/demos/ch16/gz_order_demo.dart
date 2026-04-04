import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Material;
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

  // --- Drawing constants ---
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _marginFraction = 0.05;

  @override
  State<GzOrderDemo> createState() => _GzOrderDemoState();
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
  SurfaceType _surface = SurfaceType.splash;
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
              CompactRadioGroup<SurfaceType>(
                label: 'Surface',
                value: _surface,
                items: SurfaceType.values,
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

class _GouraudSurfacePainter extends CustomPainter {
  final SurfaceType surface;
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

  List<LightSource> _buildLightSources() {
    final sources = <LightSource>[];
    if (enabledLights.contains(_LightName.white)) {
      sources.add(LightSource(
        position: const Vec3(GzOrderDemo._whiteLightX, GzOrderDemo._whiteLightY,
            GzOrderDemo._whiteLightZ),
        r: GzOrderDemo._whiteLightIr, g: GzOrderDemo._whiteLightIg,
        b: GzOrderDemo._whiteLightIb,
      ));
    }
    if (enabledLights.contains(_LightName.red)) {
      sources.add(LightSource(
        position: const Vec3(GzOrderDemo._redLightX, GzOrderDemo._redLightY,
            GzOrderDemo._redLightZ),
        r: GzOrderDemo._redLightIr, g: GzOrderDemo._redLightIg,
        b: GzOrderDemo._redLightIb,
      ));
    }
    if (enabledLights.contains(_LightName.green)) {
      sources.add(LightSource(
        position: const Vec3(GzOrderDemo._greenLightX, GzOrderDemo._greenLightY,
            GzOrderDemo._greenLightZ),
        r: GzOrderDemo._greenLightIr, g: GzOrderDemo._greenLightIg,
        b: GzOrderDemo._greenLightIb,
      ));
    }
    if (enabledLights.contains(_LightName.blue)) {
      sources.add(LightSource(
        position: const Vec3(GzOrderDemo._blueLightX, GzOrderDemo._blueLightY,
            GzOrderDemo._blueLightZ),
        r: GzOrderDemo._blueLightIr, g: GzOrderDemo._blueLightIg,
        b: GzOrderDemo._blueLightIb,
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

  double _yValue(double x, double z) =>
      evaluateSurface(surface, x, z, rng: rng);

  // ---------------------------------------------------------------------------
  // Normals
  // ---------------------------------------------------------------------------

  /// Builds a 2D array of unit normal vectors matching the grid.
  List<List<Vec3>> _buildNormals(
    List<List<(double, double, double)>> grid,
  ) =>
      [
        for (var i = 0; i < grid.length; i++)
          [
            for (var j = 0; j < grid[i].length; j++)
              evaluateSurfaceNormal(surface, grid[i][j].$1, grid[i][j].$3),
          ],
      ];

  // ---------------------------------------------------------------------------
  // Lighting calculation (matches VB6 CalculateSurfaceColor)
  // ---------------------------------------------------------------------------

  /// Computes per-vertex colors for the entire grid.
  List<List<Color>> _computeVertexColors(
    List<List<(double, double, double)>> grid,
    List<List<Vec3>> normals,
    List<LightSource> lights,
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
                normals[i][j],
                lights,
                eye,
              ),
          ],
      ];

  static final _material = Material(
    ambient: const Vec3(1, 1, 1),
    diffuse: const Vec3(1, 1, 1),
    specularK: GzOrderDemo._specularK,
    specularN: GzOrderDemo._specularN,
  );

  Color _vertexColor(
    double hx,
    double hy,
    double hz,
    Vec3 normal,
    List<LightSource> lights,
    (double, double, double) eye,
  ) =>
      computePhongLighting(
        point: Vec3(hx, hy, hz),
        normal: normal,
        eye: Vec3(eye.$1, eye.$2, eye.$3),
        lights: lights,
        material: _material,
        ambientIntensity: GzOrderDemo._ambientLight,
      );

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
