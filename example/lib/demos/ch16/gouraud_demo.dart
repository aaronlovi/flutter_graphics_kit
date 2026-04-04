import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch16/Gouraud.frm — Gouraud-shaded sphere with
/// multiple coloured light sources, backface culling, and interactive camera
/// rotation. Vertex colours are computed via diffuse + specular + ambient
/// lighting, then interpolated across each facet using Canvas.drawVertices.
class GouraudDemo extends StatefulWidget {
  const GouraudDemo({super.key});

  static const _title = 'Chapter 16: Shading - Gouraud';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.05;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Sphere geometry ---
  static const _sphereRadius = 1.0;

  // --- Lighting ---
  static const _ambientLight = 50;
  static const _specularK = 0.5;
  static const _specularN = 50;
  static const _diffuseCoefficient = 1.0;
  static const _ambientCoefficient = 1.0;

  // --- Light source definitions ---
  static const _whiteLightSrc =
      _LightSource(-300, 500, 1000, 200, 200, 200);
  static const _redLightSrc =
      _LightSource(-200, 200, 1000, 200, 0, 0);
  static const _greenLightSrc =
      _LightSource(300, -500, 300, 0, 200, 0);
  static const _blueLightSrc =
      _LightSource(1000, 300, -300, 0, 0, 200);

  // --- Drawing ---
  static const _controlPanelWidth = 180.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _marginFraction = 0.05;
  static const _pixelScale = 100.0;
  static const _reflectionVectorScale = 2.0;
  static const _maxColorChannel = 255;

  @override
  State<GouraudDemo> createState() => _GouraudDemoState();
}

/// Tessellation levels for the sphere.
enum _SphereDetail {
  coarse('Coarse Sphere', 10),
  medium('Medium Sphere', 30),
  fine('Fine Sphere', 100);

  const _SphereDetail(this.label, this.divisions);
  final String label;
  final int divisions;
}

/// A point light source with position and RGB intensity.
class _LightSource {
  final double x, y, z;
  final int ir, ig, ib;
  const _LightSource(this.x, this.y, this.z, this.ir, this.ig, this.ib);
}

class _GouraudDemoState extends State<GouraudDemo> {
  double _eyeTheta = GouraudDemo._defaultEyeTheta;
  double _eyePhi = GouraudDemo._defaultEyePhi;
  _SphereDetail _detail = _SphereDetail.coarse;
  bool _whiteLightOn = true;
  bool _redLightOn = false;
  bool _greenLightOn = false;
  bool _blueLightOn = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(GouraudDemo._title)),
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
    width: GouraudDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompactRadioGroup<_SphereDetail>(
            label: 'Scenes',
            value: _detail,
            items: _SphereDetail.values,
            nameOf: (d) => d.label,
            onChanged: (d) => setState(() => _detail = d),
          ),
          const SizedBox(height: 12),
          _buildLightCheckboxes(),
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
          fontSize: CompactRadioGroup.defaultItemFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      _buildLightCheckbox('White', _whiteLightOn, (v) => _whiteLightOn = v),
      _buildLightCheckbox('Red', _redLightOn, (v) => _redLightOn = v),
      _buildLightCheckbox('Green', _greenLightOn, (v) => _greenLightOn = v),
      _buildLightCheckbox('Blue', _blueLightOn, (v) => _blueLightOn = v),
    ],
  );

  Widget _buildLightCheckbox(
    String label,
    bool value,
    ValueChanged<bool> onSet,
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
          const SizedBox(width: 6),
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
      fontSize: GouraudDemo._hintFontSize,
      color: GouraudDemo._hintColor,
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
        painter: _GouraudPainter(
          detail: _detail,
          eyeR: GouraudDemo._defaultEyeR,
          eyeTheta: _eyeTheta,
          eyePhi: _eyePhi,
          lights: _activeLights,
        ),
        size: Size.infinite,
      ),
    ),
  );

  List<_LightSource> get _activeLights => [
    if (_whiteLightOn) GouraudDemo._whiteLightSrc,
    if (_redLightOn) GouraudDemo._redLightSrc,
    if (_greenLightOn) GouraudDemo._greenLightSrc,
    if (_blueLightOn) GouraudDemo._blueLightSrc,
  ];

  // ---------------------------------------------------------------------------
  // Interaction
  // ---------------------------------------------------------------------------

  void _handleKey(LogicalKeyboardKey key) {
    setState(() {
      if (key == LogicalKeyboardKey.arrowLeft) {
        _eyeTheta -= GouraudDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _eyeTheta += GouraudDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _eyePhi -= GouraudDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _eyePhi += GouraudDemo._keyRotateStep;
      }
    });
  }

  void _handleDrag(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * GouraudDemo._dragSensitivity;
      _eyePhi -= d.delta.dy * GouraudDemo._dragSensitivity;
    });
  }
}

// =============================================================================
// Painter
// =============================================================================

class _GouraudPainter extends CustomPainter {
  final _SphereDetail detail;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final List<_LightSource> lights;

  const _GouraudPainter({
    required this.detail,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.lights,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final facets = _buildSphereFacets();
    _drawGouraud(canvas, size, facets);
  }

  @override
  bool shouldRepaint(covariant _GouraudPainter oldDelegate) =>
      oldDelegate.detail != detail ||
      oldDelegate.eyeR != eyeR ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      !_lightsEqual(oldDelegate.lights, lights);

  bool _lightsEqual(List<_LightSource> a, List<_LightSource> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Sphere geometry
  // ---------------------------------------------------------------------------

  List<_Facet> _buildSphereFacets() {
    final n = detail.divisions;
    const radius = GouraudDemo._sphereRadius;
    final dTheta = 2 * pi / n;
    final dPhi = pi / n;
    final facets = <_Facet>[];

    for (var t = 0; t < n; t++) {
      final theta1 = t * dTheta;
      final theta2 = theta1 + dTheta;

      for (var p = 0; p < n; p++) {
        final phi1 = -pi / 2 + p * dPhi;
        final phi2 = phi1 + dPhi;

        // Four corners of the grid cell.
        final v11 = _sphereVertex(radius, theta1, phi1);
        final v12 = _sphereVertex(radius, theta1, phi2);
        final v21 = _sphereVertex(radius, theta2, phi1);
        final v22 = _sphereVertex(radius, theta2, phi2);

        if (p == 0) {
          // Bottom triangle (degenerate at south pole).
          facets.add(_Facet(
            vertices: [v11, v12, v22],
            normals: [v11.normalized, v12.normalized, v22.normalized],
          ));
        } else if (p == n - 1) {
          // Top triangle (degenerate at north pole).
          facets.add(_Facet(
            vertices: [v11, v12, v21],
            normals: [v11.normalized, v12.normalized, v21.normalized],
          ));
        } else {
          // Middle quad — split into two triangles for drawVertices.
          facets.add(_Facet(
            vertices: [v11, v12, v22],
            normals: [v11.normalized, v12.normalized, v22.normalized],
          ));
          facets.add(_Facet(
            vertices: [v11, v22, v21],
            normals: [v11.normalized, v22.normalized, v21.normalized],
          ));
        }
      }
    }
    return facets;
  }

  _Vec3 _sphereVertex(double radius, double theta, double phi) => _Vec3(
    radius * cos(phi) * cos(theta),
    radius * sin(phi),
    radius * cos(phi) * sin(theta),
  );

  // ---------------------------------------------------------------------------
  // Rendering
  // ---------------------------------------------------------------------------

  void _drawGouraud(Canvas canvas, Size size, List<_Facet> facets) {
    // Eye position in Cartesian coordinates.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    // Projection matrix.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );
    final scaleM = Matrix4x4.scale(
      GouraudDemo._pixelScale,
      -GouraudDemo._pixelScale,
      1,
    );
    final combined = projector * scaleM;

    // Collect all visible triangle vertices and colours.
    final positions = <Offset>[];
    final colors = <Color>[];

    for (final facet in facets) {
      if (_isCulled(facet, eyeX, eyeY, eyeZ)) continue;

      // Project vertices to 2D.
      final projected = <Offset>[];
      for (final v in facet.vertices) {
        final (px, py) = combined.apply(v.x, v.y, v.z);
        projected.add(Offset(px, py));
      }

      // Compute Gouraud vertex colours.
      final vertexColors = <Color>[];
      for (var i = 0; i < facet.vertices.length; i++) {
        vertexColors.add(_calculateVertexColor(
          facet.vertices[i],
          facet.normals[i],
          eyeX,
          eyeY,
          eyeZ,
        ));
      }

      // Add triangle vertices.
      for (var i = 0; i < 3; i++) {
        positions.add(projected[i]);
        colors.add(vertexColors[i]);
      }
    }

    if (positions.isEmpty) return;

    // Auto-fit to canvas.
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;
    for (final p in positions) {
      if (p.dx.isFinite && p.dy.isFinite) {
        minX = min(minX, p.dx);
        minY = min(minY, p.dy);
        maxX = max(maxX, p.dx);
        maxY = max(maxY, p.dy);
      }
    }

    final dataW = maxX - minX;
    final dataH = maxY - minY;
    if (dataW == 0 && dataH == 0) return;

    final margin = min(size.width, size.height) * GouraudDemo._marginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataW == 0)
        ? availH / dataH
        : (dataH == 0)
            ? availW / dataW
            : min(availW / dataW, availH / dataH);
    final offsetX = (size.width - dataW * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataH * scale) / 2 - minY * scale;

    final screenPositions = positions
        .map((p) => Offset(p.dx * scale + offsetX, p.dy * scale + offsetY))
        .toList();

    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      screenPositions,
      colors: colors,
    );

    canvas.drawVertices(
      vertices,
      BlendMode.srcOver,
      Paint(),
    );
  }

  /// Returns true if the facet faces away from the eye.
  bool _isCulled(_Facet facet, double eyeX, double eyeY, double eyeZ) {
    final n = facet.normals[0];
    final v = facet.vertices[0];
    final ax = v.x - eyeX;
    final ay = v.y - eyeY;
    final az = v.z - eyeZ;
    return (ax * n.x + ay * n.y + az * n.z) > 0;
  }

  /// Computes the Gouraud colour at a vertex using diffuse + specular +
  /// ambient lighting, matching the VB6 CalculateSurfaceColor function.
  Color _calculateVertexColor(
    _Vec3 point,
    _Vec3 normal,
    double eyeX,
    double eyeY,
    double eyeZ,
  ) {
    var r = 0.0;
    var g = 0.0;
    var b = 0.0;

    for (final light in lights) {
      // Unit vector towards the light.
      var lx = light.x - point.x;
      var ly = light.y - point.y;
      var lz = light.z - point.z;
      final lLen = sqrt(lx * lx + ly * ly + lz * lz);
      lx /= lLen;
      ly /= lLen;
      lz /= lLen;

      final nDotL = normal.x * lx + normal.y * ly + normal.z * lz;
      if (nDotL <= 0) continue;

      // Diffuse component.
      r += light.ir * GouraudDemo._diffuseCoefficient * nDotL;
      g += light.ig * GouraudDemo._diffuseCoefficient * nDotL;
      b += light.ib * GouraudDemo._diffuseCoefficient * nDotL;

      // Specular component (Phong reflection model).
      var vx = eyeX - point.x;
      var vy = eyeY - point.y;
      var vz = eyeZ - point.z;
      final vLen = sqrt(vx * vx + vy * vy + vz * vz);
      vx /= vLen;
      vy /= vLen;
      vz /= vLen;

      // Mirror vector R = 2 * N * (N . L) - L.
      final rx = GouraudDemo._reflectionVectorScale * normal.x * nDotL - lx;
      final ry = GouraudDemo._reflectionVectorScale * normal.y * nDotL - ly;
      final rz = GouraudDemo._reflectionVectorScale * normal.z * nDotL - lz;

      final rDotV = rx * vx + ry * vy + rz * vz;
      if (rDotV > 0) {
        final specular =
            GouraudDemo._specularK * pow(rDotV, GouraudDemo._specularN);
        r += light.ir * specular;
        g += light.ig * specular;
        b += light.ib * specular;
      }
    }

    // Add ambient.
    r += GouraudDemo._ambientLight * GouraudDemo._ambientCoefficient;
    g += GouraudDemo._ambientLight * GouraudDemo._ambientCoefficient;
    b += GouraudDemo._ambientLight * GouraudDemo._ambientCoefficient;

    return Color.fromARGB(
      GouraudDemo._maxColorChannel,
      r.round().clamp(0, GouraudDemo._maxColorChannel),
      g.round().clamp(0, GouraudDemo._maxColorChannel),
      b.round().clamp(0, GouraudDemo._maxColorChannel),
    );
  }
}

// =============================================================================
// Data classes
// =============================================================================

/// Simple 3D vector.
class _Vec3 {
  final double x, y, z;
  const _Vec3(this.x, this.y, this.z);

  /// Returns a unit-length version of this vector.
  _Vec3 get normalized {
    final len = sqrt(x * x + y * y + z * z);
    if (len == 0) return this;
    return _Vec3(x / len, y / len, z / len);
  }
}

/// A triangular facet with world-space vertices and unit normals.
class _Facet {
  final List<_Vec3> vertices;
  final List<_Vec3> normals;
  const _Facet({required this.vertices, required this.normals});
}
