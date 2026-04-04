import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch16/Light4.frm — demonstrates Phong lighting on 3D
/// solids with multiple colored light sources, backface culling, and
/// depth-sorted (painter's algorithm) rendering. Supports ten scene presets
/// including all five Platonic solids, stellate octahedron, and spheres at
/// various tessellation levels.
class Light4Demo extends StatefulWidget {
  const Light4Demo({super.key});

  static const _title = 'Chapter 16: Lighting - Phong Shading';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.05;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Pixel-space scaling (matches VB6 100/-100 scale + centre translate) ---
  static const _pixelScale = 100.0;

  // --- Lighting constants ---
  static const _ambientLight = 50;
  static const _specK = 0.5;
  static const _specN = 50;
  static const _lightIntensity = 200;
  static const _lightFadeToHalf = 2.0; // Kdist = Rmax - 2*Rmin

  // --- Light source positions ---
  static const _whiteLightPos = (-300.0, 500.0, 1000.0);
  static const _redLightPos = (-200.0, 200.0, 1000.0);
  static const _greenLightPos = (300.0, -500.0, 300.0);
  static const _blueLightPos = (1000.0, 300.0, -300.0);

  // --- Sphere tessellation ---
  static const _coarseSubdivisions = 10;
  static const _mediumSubdivisions = 30;
  static const _fineSubdivisions = 100;

  // --- Drawing ---
  static const _controlPanelWidth = 180.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<Light4Demo> createState() => _Light4DemoState();
}

/// The ten scene presets available for display.
enum _SceneType {
  tetrahedra('6 Tetrahedra'),
  cubes('8 Cubes'),
  octahedra('6 Octahedra'),
  dodecahedra('6 Dodecahedra'),
  icosahedra('6 Icosahedra'),
  platonicSolids('Platonic Solids'),
  stellateOctahedron('Stellate Octahedron'),
  coarseSphere('Coarse Sphere'),
  mediumSphere('Medium Sphere'),
  fineSphere('Fine Sphere');

  const _SceneType(this.label);
  final String label;
}

class _Light4DemoState extends State<Light4Demo> {
  double _eyeTheta = Light4Demo._defaultEyeTheta;
  double _eyePhi = Light4Demo._defaultEyePhi;
  _SceneType _scene = _SceneType.tetrahedra;
  bool _whiteLight = true;
  bool _redLight = false;
  bool _greenLight = false;
  bool _blueLight = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Light4Demo._title)),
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
    width: Light4Demo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompactRadioGroup<_SceneType>(
            label: 'Scenes',
            value: _scene,
            items: _SceneType.values,
            nameOf: (s) => s.label,
            onChanged: (s) => setState(() => _scene = s),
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
      const Text('Light Sources', style: TextStyle(fontWeight: FontWeight.bold)),
      _buildCheckbox('White', _whiteLight, (v) => setState(() => _whiteLight = v)),
      _buildCheckbox('Red', _redLight, (v) => setState(() => _redLight = v)),
      _buildCheckbox('Green', _greenLight, (v) => setState(() => _greenLight = v)),
      _buildCheckbox('Blue', _blueLight, (v) => setState(() => _blueLight = v)),
    ],
  );

  Widget _buildCheckbox(String label, bool value, ValueChanged<bool> onChanged) =>
      Row(
        children: [
          SizedBox(
            width: CompactRadioGroup.defaultIconSize,
            height: CompactRadioGroup.defaultIconSize,
            child: Checkbox(
              value: value,
              onChanged: (v) => onChanged(v ?? false),
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(
            fontSize: CompactRadioGroup.defaultItemFontSize,
          )),
        ],
      );

  Widget _buildHint() => const Text(
    'Arrow keys rotate.\nDrag to orbit.',
    style: TextStyle(
      fontSize: Light4Demo._hintFontSize,
      color: Light4Demo._hintColor,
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
        painter: _Light4Painter(
          scene: _scene,
          eyeR: Light4Demo._defaultEyeR,
          eyeTheta: _eyeTheta,
          eyePhi: _eyePhi,
          whiteLight: _whiteLight,
          redLight: _redLight,
          greenLight: _greenLight,
          blueLight: _blueLight,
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
        _eyeTheta -= Light4Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _eyeTheta += Light4Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _eyePhi -= Light4Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _eyePhi += Light4Demo._keyRotateStep;
      }
    });
  }

  void _handleDrag(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * Light4Demo._dragSensitivity;
      _eyePhi -= d.delta.dy * Light4Demo._dragSensitivity;
    });
  }
}

// =============================================================================
// Data structures
// =============================================================================

/// A 3D vertex.
class _Vertex {
  final double x, y, z;

  const _Vertex(this.x, this.y, this.z);
}

/// A polygonal face defined by vertex indices, with a precomputed outward normal.
class _Face {
  final List<int> vertexIndices;

  /// Outward-facing normal vector (unnormalized).
  late final double nx, ny, nz;

  _Face(this.vertexIndices);
}

/// A 3D solid consisting of vertices and faces, with material properties.
class _Solid {
  final List<_Vertex> vertices;
  final List<_Face> faces;

  /// Diffuse reflection coefficients per channel (0..1).
  final double diffuseR, diffuseG, diffuseB;

  /// Ambient reflection coefficients per channel (0..1).
  final double ambientR, ambientG, ambientB;

  _Solid({
    required this.vertices,
    required this.faces,
    this.diffuseR = 1.0,
    this.diffuseG = 1.0,
    this.diffuseB = 1.0,
    this.ambientR = 1.0,
    this.ambientG = 1.0,
    this.ambientB = 1.0,
  }) {
    _computeNormals();
  }

  /// Computes outward normals for each face using the cross product of its
  /// first two edges.
  void _computeNormals() {
    for (final face in faces) {
      if (face.vertexIndices.length < 3) continue;
      final v0 = vertices[face.vertexIndices[0]];
      final v1 = vertices[face.vertexIndices[1]];
      final v2 = vertices[face.vertexIndices[2]];

      final ax = v1.x - v0.x;
      final ay = v1.y - v0.y;
      final az = v1.z - v0.z;
      final bx = v2.x - v0.x;
      final by = v2.y - v0.y;
      final bz = v2.z - v0.z;

      face.nx = ay * bz - az * by;
      face.ny = az * bx - ax * bz;
      face.nz = ax * by - ay * bx;
    }
  }
}

/// A light source with position and RGB intensity.
class _LightSource {
  final double x, y, z;
  final int intensityR, intensityG, intensityB;

  /// Minimum distance from light to any solid vertex (set during rendering).
  double rMin = 0;

  /// Distance-fade factor.
  double kDist = 0;

  _LightSource({
    required this.x,
    required this.y,
    required this.z,
    required this.intensityR,
    required this.intensityG,
    required this.intensityB,
  });
}

// =============================================================================
// Painter
// =============================================================================

class _Light4Painter extends CustomPainter {
  final _SceneType scene;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool whiteLight;
  final bool redLight;
  final bool greenLight;
  final bool blueLight;

  const _Light4Painter({
    required this.scene,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.whiteLight,
    required this.redLight,
    required this.greenLight,
    required this.blueLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Build scene solids.
    final solids = _buildScene();
    if (solids.isEmpty) return;

    // Build light sources.
    final lights = _buildLights();

    // Eye position in Cartesian coordinates.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    // Projection matrix.
    final proj = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    // Scale and translate for pixel coordinates.
    final scaleM = Matrix4x4.scale(
      Light4Demo._pixelScale,
      -Light4Demo._pixelScale,
      1,
    );
    final transM = Matrix4x4.translate(
      size.width / 2,
      size.height / 2,
      0,
    );
    final fullMatrix = proj * scaleM * transM;

    // Collect all visible faces with their depth and material info.
    final drawList = <_DrawableFace>[];

    for (final solid in solids) {
      // Compute Rmin/Kdist for each light against this solid.
      for (final light in lights) {
        _scaleIntensityForDepth(light, solid);
      }

      for (final face in solid.faces) {
        if (face.vertexIndices.length < 3) continue;

        // Backface culling: check if face normal points away from eye.
        final v0 = solid.vertices[face.vertexIndices[0]];
        final toEyeX = eyeX - v0.x;
        final toEyeY = eyeY - v0.y;
        final toEyeZ = eyeZ - v0.z;
        final dot = face.nx * toEyeX + face.ny * toEyeY + face.nz * toEyeZ;
        if (dot <= 0) continue;

        // Project vertices.
        final projected = <Offset>[];
        var zMax = double.negativeInfinity;
        for (final idx in face.vertexIndices) {
          final v = solid.vertices[idx];
          final (px, py) = fullMatrix.apply(v.x, v.y, v.z);
          projected.add(Offset(px, py));

          // Depth for sorting: use transformed Z.
          final (_, _, pz) = proj.apply3d(v.x, v.y, v.z);
          if (pz > zMax) zMax = pz;
        }

        // Compute face colour using Phong lighting.
        final colour = _computePhongColour(
          face, solid, lights, eyeX, eyeY, eyeZ,
        );

        drawList.add(_DrawableFace(
          vertices: projected,
          color: colour,
          zMax: zMax,
        ));
      }
    }

    // Sort back-to-front (smallest zMax first = farthest).
    drawList.sort((a, b) => a.zMax.compareTo(b.zMax));

    // Draw filled faces.
    for (final df in drawList) {
      final path = Path();
      path.moveTo(df.vertices[0].dx, df.vertices[0].dy);
      for (var i = 1; i < df.vertices.length; i++) {
        path.lineTo(df.vertices[i].dx, df.vertices[i].dy);
      }
      path.close();

      canvas.drawPath(path, Paint()..color = df.color);
    }
  }

  // ---------------------------------------------------------------------------
  // Phong lighting
  // ---------------------------------------------------------------------------

  Color _computePhongColour(
    _Face face,
    _Solid solid,
    List<_LightSource> lights,
    double eyeX,
    double eyeY,
    double eyeZ,
  ) {
    // Face centroid for distance calculations.
    var cx = 0.0, cy = 0.0, cz = 0.0;
    for (final idx in face.vertexIndices) {
      final v = solid.vertices[idx];
      cx += v.x;
      cy += v.y;
      cz += v.z;
    }
    final n = face.vertexIndices.length.toDouble();
    cx /= n;
    cy /= n;
    cz /= n;

    // Normalize face normal.
    final nLen = sqrt(face.nx * face.nx + face.ny * face.ny + face.nz * face.nz);
    if (nLen == 0) return const Color(0xFF000000);
    final fnx = face.nx / nLen;
    final fny = face.ny / nLen;
    final fnz = face.nz / nLen;

    // Start with ambient light.
    var totalR = Light4Demo._ambientLight * solid.ambientR;
    var totalG = Light4Demo._ambientLight * solid.ambientG;
    var totalB = Light4Demo._ambientLight * solid.ambientB;

    for (final light in lights) {
      // Vector from face centroid to light.
      final lx = light.x - cx;
      final ly = light.y - cy;
      final lz = light.z - cz;
      final lDist = sqrt(lx * lx + ly * ly + lz * lz);
      if (lDist == 0) continue;
      final lnx = lx / lDist;
      final lny = ly / lDist;
      final lnz = lz / lDist;

      // Distance attenuation.
      var attenuation = 1.0;
      if (light.kDist > 0) {
        attenuation = light.kDist / (lDist - light.rMin + light.kDist);
      }

      // Diffuse component (Lambertian).
      final cosAngle = fnx * lnx + fny * lny + fnz * lnz;
      if (cosAngle > 0) {
        final diffR = light.intensityR * cosAngle * attenuation;
        final diffG = light.intensityG * cosAngle * attenuation;
        final diffB = light.intensityB * cosAngle * attenuation;
        totalR += diffR * solid.diffuseR;
        totalG += diffG * solid.diffuseG;
        totalB += diffB * solid.diffuseB;
      }

      // Specular component (Phong reflection).
      if (cosAngle > 0) {
        // Reflection vector: R = 2(N.L)N - L
        final rx = 2 * cosAngle * fnx - lnx;
        final ry = 2 * cosAngle * fny - lny;
        final rz = 2 * cosAngle * fnz - lnz;

        // View vector (from centroid to eye).
        final vx = eyeX - cx;
        final vy = eyeY - cy;
        final vz = eyeZ - cz;
        final vLen = sqrt(vx * vx + vy * vy + vz * vz);
        if (vLen > 0) {
          final vnx = vx / vLen;
          final vny = vy / vLen;
          final vnz = vz / vLen;

          final cosSpec = rx * vnx + ry * vny + rz * vnz;
          if (cosSpec > 0) {
            final specular = Light4Demo._specK * pow(cosSpec, Light4Demo._specN) * attenuation;
            totalR += light.intensityR * specular;
            totalG += light.intensityG * specular;
            totalB += light.intensityB * specular;
          }
        }
      }
    }

    return Color.fromARGB(
      255,
      totalR.round().clamp(0, 255),
      totalG.round().clamp(0, 255),
      totalB.round().clamp(0, 255),
    );
  }

  // ---------------------------------------------------------------------------
  // Light source depth scaling
  // ---------------------------------------------------------------------------

  void _scaleIntensityForDepth(_LightSource light, _Solid solid) {
    var rMin = double.infinity;
    var rMax = double.negativeInfinity;

    for (final v in solid.vertices) {
      final dx = v.x - light.x;
      final dy = v.y - light.y;
      final dz = v.z - light.z;
      final dist = sqrt(dx * dx + dy * dy + dz * dz);
      if (dist < rMin) rMin = dist;
      if (dist > rMax) rMax = dist;
    }

    light.rMin = rMin;
    light.kDist = rMax - Light4Demo._lightFadeToHalf * rMin;
  }

  // ---------------------------------------------------------------------------
  // Light sources
  // ---------------------------------------------------------------------------

  List<_LightSource> _buildLights() {
    final lights = <_LightSource>[];
    if (whiteLight) {
      lights.add(_LightSource(
        x: Light4Demo._whiteLightPos.$1,
        y: Light4Demo._whiteLightPos.$2,
        z: Light4Demo._whiteLightPos.$3,
        intensityR: Light4Demo._lightIntensity,
        intensityG: Light4Demo._lightIntensity,
        intensityB: Light4Demo._lightIntensity,
      ));
    }
    if (redLight) {
      lights.add(_LightSource(
        x: Light4Demo._redLightPos.$1,
        y: Light4Demo._redLightPos.$2,
        z: Light4Demo._redLightPos.$3,
        intensityR: Light4Demo._lightIntensity,
        intensityG: 0,
        intensityB: 0,
      ));
    }
    if (greenLight) {
      lights.add(_LightSource(
        x: Light4Demo._greenLightPos.$1,
        y: Light4Demo._greenLightPos.$2,
        z: Light4Demo._greenLightPos.$3,
        intensityR: 0,
        intensityG: Light4Demo._lightIntensity,
        intensityB: 0,
      ));
    }
    if (blueLight) {
      lights.add(_LightSource(
        x: Light4Demo._blueLightPos.$1,
        y: Light4Demo._blueLightPos.$2,
        z: Light4Demo._blueLightPos.$3,
        intensityR: 0,
        intensityG: 0,
        intensityB: Light4Demo._lightIntensity,
      ));
    }
    return lights;
  }

  // ---------------------------------------------------------------------------
  // Scene construction
  // ---------------------------------------------------------------------------

  List<_Solid> _buildScene() {
    switch (scene) {
      case _SceneType.tetrahedra:
        return [
          _tetrahedron(0.75, 0.5, 0, 0.4),
          _tetrahedron(0, 1.25, 0, 0.4),
          _tetrahedron(0, 0.5, 0.75, 0.4),
          _tetrahedron(-0.75, 0.5, 0, 0.4),
          _tetrahedron(0, -0.25, 0, 0.4),
          _tetrahedron(0, 0.5, -0.75, 0.4),
        ];
      case _SceneType.cubes:
        return [
          _cube(0.5, 0.5, 0.5, 0.4),
          _cube(0.5, 0.5, -0.5, 0.4),
          _cube(0.5, -0.5, 0.5, 0.4),
          _cube(-0.5, 0.5, 0.5, 0.4),
          _cube(0.5, -0.5, -0.5, 0.4),
          _cube(-0.5, 0.5, -0.5, 0.4),
          _cube(-0.5, -0.5, 0.5, 0.4),
          _cube(-0.5, -0.5, -0.5, 0.4),
        ];
      case _SceneType.octahedra:
        return [
          _octahedron(0.75, 0, 0, 0.4),
          _octahedron(0, 0.75, 0, 0.4),
          _octahedron(0, 0, 0.75, 0.4),
          _octahedron(-0.75, 0, 0, 0.4),
          _octahedron(0, -0.75, 0, 0.4),
          _octahedron(0, 0, -0.75, 0.4),
        ];
      case _SceneType.dodecahedra:
        return [
          _dodecahedron(0.75, 0, 0, 0.3),
          _dodecahedron(0, 0.75, 0, 0.3),
          _dodecahedron(0, 0, 0.75, 0.3),
          _dodecahedron(-0.75, 0, 0, 0.3),
          _dodecahedron(0, -0.75, 0, 0.3),
          _dodecahedron(0, 0, -0.75, 0.3),
        ];
      case _SceneType.icosahedra:
        return [
          _icosahedron(0.75, 0, 0, 0.4),
          _icosahedron(0, 0.75, 0, 0.4),
          _icosahedron(0, 0, 0.75, 0.4),
          _icosahedron(-0.75, 0, 0, 0.4),
          _icosahedron(0, -0.75, 0, 0.4),
          _icosahedron(0, 0, -0.75, 0.4),
        ];
      case _SceneType.platonicSolids:
        return [
          _tetrahedron(0, 1.35, 0, 0.4),
          _cube(0.75, 0, 0, 0.6),
          _octahedron(0, 0, 0.75, 0.5),
          _dodecahedron(-0.75, 0, 0, 0.4),
          _icosahedron(0, 0, -0.75, 0.5),
        ];
      case _SceneType.stellateOctahedron:
        return _stellateOctahedron(0.75);
      case _SceneType.coarseSphere:
        return [_sphere(0, 0, 0, 1,
            Light4Demo._coarseSubdivisions, Light4Demo._coarseSubdivisions)];
      case _SceneType.mediumSphere:
        return [_sphere(0, 0, 0, 1,
            Light4Demo._mediumSubdivisions, Light4Demo._mediumSubdivisions)];
      case _SceneType.fineSphere:
        return [_sphere(0, 0, 0, 1,
            Light4Demo._fineSubdivisions, Light4Demo._fineSubdivisions)];
    }
  }

  // ---------------------------------------------------------------------------
  // Solid builders — using library solid geometry
  // ---------------------------------------------------------------------------

  /// Converts a [SolidGeometry] into a [_Solid], applying optional uniform
  /// [scale] and offset, with the given diffuse/ambient coefficients.
  static _Solid _fromGeometry(
    SolidGeometry geometry, {
    double scale = 1.0,
    double cx = 0.0,
    double cy = 0.0,
    double cz = 0.0,
    double diffuseR = 1,
    double diffuseG = 1,
    double diffuseB = 1,
    double ambientR = 1,
    double ambientG = 1,
    double ambientB = 1,
  }) {
    final verts = [
      for (final v in geometry.vertices)
        _Vertex(cx + v.x * scale, cy + v.y * scale, cz + v.z * scale),
    ];
    final faces = [for (final face in geometry.faces) _Face(face)];
    return _Solid(
      vertices: verts,
      faces: faces,
      diffuseR: diffuseR, diffuseG: diffuseG, diffuseB: diffuseB,
      ambientR: ambientR, ambientG: ambientG, ambientB: ambientB,
    );
  }

  static _Solid _tetrahedron(
    double cx, double cy, double cz, double scale,
  ) =>
      _fromGeometry(buildTetrahedron(),
          scale: scale, cx: cx, cy: cy, cz: cz,
          diffuseR: 1, diffuseG: 0.5, diffuseB: 0.5,
          ambientR: 1, ambientG: 0.5, ambientB: 0.5);

  static _Solid _cube(
    double cx, double cy, double cz, double scale,
  ) =>
      _fromGeometry(buildCube(),
          scale: scale / 2, cx: cx, cy: cy, cz: cz,
          diffuseR: 0.5, diffuseG: 1, diffuseB: 0.5,
          ambientR: 0.5, ambientG: 1, ambientB: 0.5);

  static _Solid _octahedron(
    double cx, double cy, double cz, double scale,
  ) =>
      _fromGeometry(buildOctahedron(),
          scale: scale, cx: cx, cy: cy, cz: cz,
          diffuseR: 0.5, diffuseG: 0.5, diffuseB: 1,
          ambientR: 0.5, ambientG: 0.5, ambientB: 1);

  static _Solid _dodecahedron(
    double cx, double cy, double cz, double scale,
  ) =>
      _fromGeometry(buildDodecahedron(),
          scale: scale, cx: cx, cy: cy, cz: cz,
          diffuseR: 1, diffuseG: 1, diffuseB: 0.5,
          ambientR: 1, ambientG: 1, ambientB: 0.5);

  static _Solid _icosahedron(
    double cx, double cy, double cz, double scale,
  ) =>
      _fromGeometry(buildIcosahedron(),
          scale: scale, cx: cx, cy: cy, cz: cz,
          diffuseR: 0.5, diffuseG: 1, diffuseB: 1,
          ambientR: 0.5, ambientG: 1, ambientB: 1);

  static _Solid _sphere(
    double cx, double cy, double cz,
    double radius, int numHorizontal, int numVertical,
  ) =>
      _fromGeometry(
        buildSphere(
          radius: radius,
          latDivisions: numVertical,
          lonDivisions: numHorizontal,
        ),
        cx: cx, cy: cy, cz: cz,
      );

  static List<_Solid> _stellateOctahedron(double scale) {
    final base = buildOctahedron();
    final scaledVertices = [for (final v in base.vertices) v * scale];
    final stellate = buildStellateSolid(scaledVertices, base.faces, scale);
    return [_fromGeometry(stellate,
        diffuseR: 1, diffuseG: 0.5, diffuseB: 1,
        ambientR: 1, ambientG: 0.5, ambientB: 1)];
  }

  @override
  bool shouldRepaint(covariant _Light4Painter oldDelegate) =>
      scene != oldDelegate.scene ||
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi ||
      whiteLight != oldDelegate.whiteLight ||
      redLight != oldDelegate.redLight ||
      greenLight != oldDelegate.greenLight ||
      blueLight != oldDelegate.blueLight;
}

/// A face ready to be drawn, with projected 2D vertices, colour, and depth.
class _DrawableFace {
  final List<Offset> vertices;
  final Color color;
  final double zMax;

  const _DrawableFace({
    required this.vertices,
    required this.color,
    required this.zMax,
  });
}
