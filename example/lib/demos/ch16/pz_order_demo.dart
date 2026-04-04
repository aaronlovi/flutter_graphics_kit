import 'dart:math';

import 'package:flutter/material.dart' hide Material;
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

  // --- Available surfaces (VB6 form omits Bowl, Ridges, RandomRidges) ---
  static const _availableSurfaces = [
    SurfaceType.splash,
    SurfaceType.mounds,
    SurfaceType.hemisphere,
    SurfaceType.holes,
    SurfaceType.cone,
    SurfaceType.saddle,
    SurfaceType.monkeySaddle,
    SurfaceType.hillAndHole,
    SurfaceType.canyons,
    SurfaceType.pit,
    SurfaceType.volcano,
  ];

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
  static const _quadVertexCount = 4;

  @override
  State<PzOrderDemo> createState() => _PzOrderDemoState();
}


class _PzOrderDemoState extends State<PzOrderDemo> {
  final double _eyeR = PzOrderDemo._defaultEyeR;
  double _eyeTheta = PzOrderDemo._defaultEyeTheta;
  double _eyePhi = PzOrderDemo._defaultEyePhi;
  SurfaceType _surface = SurfaceType.splash;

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
              CompactRadioGroup<SurfaceType>(
                label: 'Surface',
                value: _surface,
                items: PzOrderDemo._availableSurfaces,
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
  final SurfaceType surface;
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

  List<LightSource> _buildLightSources() {
    final lights = <LightSource>[];
    if (lightWhite) {
      lights.add(LightSource(
        position: const Vec3(-30, 50, 100),
        r: PzOrderDemo._lightIntensity, g: PzOrderDemo._lightIntensity,
        b: PzOrderDemo._lightIntensity,
      ));
    }
    if (lightRed) {
      lights.add(LightSource(
        position: const Vec3(50, 30, 100),
        r: PzOrderDemo._lightIntensity, g: 0, b: 0,
      ));
    }
    if (lightGreen) {
      lights.add(LightSource(
        position: const Vec3(30, -50, 100),
        r: 0, g: PzOrderDemo._lightIntensity, b: 0,
      ));
    }
    if (lightBlue) {
      lights.add(LightSource(
        position: const Vec3(-50, -30, 100),
        r: 0, g: 0, b: PzOrderDemo._lightIntensity,
      ));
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
        final y = evaluateSurface(surface, x, z);
        row.add((x, y, z));
        z += PzOrderDemo._gridStep;
      }
      grid.add(row);
      x += PzOrderDemo._gridStep;
    }
    return grid;
  }

  /// Computes the surface normal at each grid point.
  List<List<Vec3>> _buildNormals() {
    final normals = <List<Vec3>>[];
    var x = PzOrderDemo._gridMin;
    for (var i = 0; i < PzOrderDemo._gridCount; i++) {
      final row = <Vec3>[];
      var z = PzOrderDemo._gridMin;
      for (var j = 0; j < PzOrderDemo._gridCount; j++) {
        row.add(evaluateSurfaceNormal(surface, x, z));
        z += PzOrderDemo._gridStep;
      }
      normals.add(row);
      x += PzOrderDemo._gridStep;
    }
    return normals;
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

  static final _material = Material(
    ambient: const Vec3(PzOrderDemo._ambientK, PzOrderDemo._ambientK,
        PzOrderDemo._ambientK),
    diffuse: const Vec3(PzOrderDemo._diffuseK, PzOrderDemo._diffuseK,
        PzOrderDemo._diffuseK),
    specularK: PzOrderDemo._specularK,
    specularN: PzOrderDemo._specularN,
  );

  /// Computes the Phong-lit colour for a surface point with given normal.
  Color _calculateColor(
    double hitX,
    double hitY,
    double hitZ,
    Vec3 normal,
    List<LightSource> lights,
    double eyeX,
    double eyeY,
    double eyeZ,
  ) =>
      computePhongLighting(
        point: Vec3(hitX, hitY, hitZ),
        normal: normal,
        eye: Vec3(eyeX, eyeY, eyeZ),
        lights: lights,
        material: _material,
        ambientIntensity: PzOrderDemo._ambientLight,
      );

  // ---------------------------------------------------------------------------
  // Rendering
  // ---------------------------------------------------------------------------

  void _drawFacets(
    Canvas canvas,
    Size size,
    List<List<(double, double, double)>> grid,
    List<List<Vec3>> normals,
    List<List<(double, double)>> projected,
    List<LightSource> lights,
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
        final avgNormal = (normals[i][j] +
                normals[i + 1][j] +
                normals[i + 1][j + 1] +
                normals[i][j + 1]) *
            (1.0 / PzOrderDemo._quadVertexCount);
        final facetNormal = avgNormal.normalized;

        final color = _calculateColor(
          cx, cy, cz, facetNormal, lights, eyeX, eyeY, eyeZ,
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
