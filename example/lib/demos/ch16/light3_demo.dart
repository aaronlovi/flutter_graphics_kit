import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch16/Light3.frm — 3D solid rendering with diffuse
/// and ambient lighting from multiple colored light sources. Demonstrates
/// back-face culling, depth sorting, and per-face shading on platonic solids,
/// spheres, and a stellate octahedron.
class Light3Demo extends StatefulWidget {
  const Light3Demo({super.key});

  static const _title = 'Chapter 16: Lighting - Lit Solids';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.05;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Lighting ---
  static const _ambientIntensity = 50;
  static const _lightIntensity = 200;

  // --- Scene scale ---
  static const _pixelScale = 100.0;

  // --- Drawing ---
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<Light3Demo> createState() => _Light3DemoState();
}

/// The available 3D scenes.
enum _SceneType {
  tetrahedra('6 Tetrahedra'),
  cubes('8 Cubes'),
  octahedra('6 Octahedra'),
  dodecahedra('6 Dodecahedra'),
  icosahedra('6 Icosahedra'),
  platonic('Platonic Solids'),
  stellate('Stellate Octahedron'),
  coarseSphere('Coarse Sphere'),
  mediumSphere('Medium Sphere'),
  fineSphere('Fine Sphere');

  const _SceneType(this.label);
  final String label;
}

class _Light3DemoState extends State<Light3Demo> {
  double _eyeTheta = Light3Demo._defaultEyeTheta;
  double _eyePhi = Light3Demo._defaultEyePhi;
  _SceneType _scene = _SceneType.tetrahedra;
  bool _whiteLight = true;
  bool _redLight = false;
  bool _greenLight = false;
  bool _blueLight = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Light3Demo._title)),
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
    width: Light3Demo._controlPanelWidth,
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
      const Text(
        'Light Sources',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: CompactRadioGroup.defaultItemFontSize,
        ),
      ),
      _buildLightCheckbox('White', _whiteLight, (v) => _whiteLight = v),
      _buildLightCheckbox('Red', _redLight, (v) => _redLight = v),
      _buildLightCheckbox('Green', _greenLight, (v) => _greenLight = v),
      _buildLightCheckbox('Blue', _blueLight, (v) => _blueLight = v),
    ],
  );

  Widget _buildLightCheckbox(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) =>
      Row(
        children: [
          SizedBox(
            width: CompactRadioGroup.defaultIconSize,
            height: CompactRadioGroup.defaultIconSize,
            child: Checkbox(
              value: value,
              onChanged: (v) => setState(() => onChanged(v ?? false)),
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
      fontSize: Light3Demo._hintFontSize,
      color: Light3Demo._hintColor,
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
        painter: _LitSolidPainter(
          scene: _scene,
          eyeR: Light3Demo._defaultEyeR,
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
        _eyeTheta -= Light3Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _eyeTheta += Light3Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _eyePhi -= Light3Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _eyePhi += Light3Demo._keyRotateStep;
      }
    });
  }

  void _handleDrag(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * Light3Demo._dragSensitivity;
      _eyePhi -= d.delta.dy * Light3Demo._dragSensitivity;
    });
  }
}

// =============================================================================
// Data classes
// =============================================================================

/// A 3D point.
class _Point3 {
  double x, y, z;
  _Point3(this.x, this.y, this.z);
}

/// A polygonal face in 3D space with material properties.
class _Face3D {
  final List<_Point3> vertices;
  final double diffuseR, diffuseG, diffuseB;
  final double ambientR, ambientG, ambientB;

  _Face3D({
    required this.vertices,
    this.diffuseR = 1.0,
    this.diffuseG = 1.0,
    this.diffuseB = 1.0,
    this.ambientR = 1.0,
    this.ambientG = 1.0,
    this.ambientB = 1.0,
  });

  /// Outward-facing normal (using cross product of first two edges).
  _Point3 get normal {
    final v0 = vertices[0];
    final v1 = vertices[1];
    final v2 = vertices[2];
    final ax = v1.x - v0.x;
    final ay = v1.y - v0.y;
    final az = v1.z - v0.z;
    final bx = v2.x - v0.x;
    final by = v2.y - v0.y;
    final bz = v2.z - v0.z;
    return _Point3(
      ay * bz - az * by,
      az * bx - ax * bz,
      ax * by - ay * bx,
    );
  }

  /// Centroid of the face.
  _Point3 get centroid {
    var sx = 0.0, sy = 0.0, sz = 0.0;
    for (final v in vertices) {
      sx += v.x;
      sy += v.y;
      sz += v.z;
    }
    final n = vertices.length.toDouble();
    return _Point3(sx / n, sy / n, sz / n);
  }
}

/// A 3D solid composed of faces.
class _Solid3D {
  final List<_Face3D> faces;

  _Solid3D({required this.faces});
}

/// A positional light source in world space.
class _LightSource {
  final double x, y, z;
  final int r, g, b;

  const _LightSource(this.x, this.y, this.z, this.r, this.g, this.b);
}

// =============================================================================
// Painter
// =============================================================================

class _LitSolidPainter extends CustomPainter {
  final _SceneType scene;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool whiteLight;
  final bool redLight;
  final bool greenLight;
  final bool blueLight;

  const _LitSolidPainter({
    required this.scene,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.whiteLight,
    required this.redLight,
    required this.greenLight,
    required this.blueLight,
  });

  // --- Light source positions and intensities (from VB6) ---
  static const _whiteLightPos = (-300.0, 500.0, 1000.0);
  static const _redLightPos = (-200.0, 200.0, 1000.0);
  static const _greenLightPos = (300.0, -500.0, 300.0);
  static const _blueLightPos = (1000.0, 300.0, -300.0);

  // --- Solid placement constants ---
  static const _axisOffset = 0.75;
  static const _tetraRadius = 0.4;
  static const _tetraYOffset = 0.5;
  static const _cubeOffset = 0.5;
  static const _cubeRadius = 0.4;
  static const _octaRadius = 0.4;
  static const _dodecaRadius = 0.3;
  static const _icosaRadius = 0.4;
  static const _platonicTetraY = 1.35; // 0.6 + 0.75
  static const _platonicCubeRadius = 0.6;
  static const _platonicOctaRadius = 0.5;
  static const _platonicDodecaRadius = 0.4;
  static const _platonicIcosaRadius = 0.5;
  static const _stellateScale = 0.75;
  static const _stellateApexScale = 2.0 / 3.0;
  static const _sphereRadius = 1.0;
  static const _coarseSphereDiv = 10;
  static const _mediumSphereDiv = 30;
  static const _fineSphereDiv = 100;

  @override
  void paint(Canvas canvas, Size size) {
    final solids = _buildScene();
    final lights = _buildLights();

    // Compute eye position in Cartesian coordinates.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    // Build projection matrix.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    // Scale and translate matrix.
    final scaleM = Matrix4x4.scale(
      Light3Demo._pixelScale,
      -Light3Demo._pixelScale,
      1,
    );
    final translateM = Matrix4x4.translate(
      size.width / 2,
      size.height / 2,
      0,
    );
    final pst = projector * scaleM * translateM;

    // Collect all visible faces with their projected vertices and colors.
    final visibleFaces = <_ProjectedFace>[];

    for (final solid in solids) {
      for (final face in solid.faces) {
        // Back-face culling: check if face normal points toward the eye.
        if (!_isFrontFacing(face, eyeX, eyeY, eyeZ)) continue;

        // Project vertices.
        final projected = <Offset>[];
        for (final v in face.vertices) {
          final (px, py) = pst.apply(v.x, v.y, v.z);
          projected.add(Offset(px, py));
        }

        // Compute face depth (average z in view space) for sorting.
        var depthSum = 0.0;
        for (final v in face.vertices) {
          final (_, _, vz) = projector.apply3d(v.x, v.y, v.z);
          depthSum += vz;
        }
        final avgDepth = depthSum / face.vertices.length;

        // Compute face color from lighting.
        final color = _computeFaceColor(face, lights);

        visibleFaces.add(_ProjectedFace(
          vertices: projected,
          color: color,
          depth: avgDepth,
        ));
      }
    }

    // Sort back-to-front (smaller depth = farther away = draw first).
    visibleFaces.sort((a, b) => a.depth.compareTo(b.depth));

    // Draw filled faces.
    for (final face in visibleFaces) {
      final path = Path();
      path.moveTo(face.vertices[0].dx, face.vertices[0].dy);
      for (var i = 1; i < face.vertices.length; i++) {
        path.lineTo(face.vertices[i].dx, face.vertices[i].dy);
      }
      path.close();

      canvas.drawPath(path, Paint()..color = face.color);
    }
  }

  @override
  bool shouldRepaint(covariant _LitSolidPainter oldDelegate) =>
      oldDelegate.scene != scene ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.whiteLight != whiteLight ||
      oldDelegate.redLight != redLight ||
      oldDelegate.greenLight != greenLight ||
      oldDelegate.blueLight != blueLight;

  // ---------------------------------------------------------------------------
  // Lighting
  // ---------------------------------------------------------------------------

  List<_LightSource> _buildLights() {
    final lights = <_LightSource>[];
    final intensity = Light3Demo._lightIntensity;

    if (whiteLight) {
      lights.add(_LightSource(
        _whiteLightPos.$1, _whiteLightPos.$2, _whiteLightPos.$3,
        intensity, intensity, intensity,
      ));
    }
    if (redLight) {
      lights.add(_LightSource(
        _redLightPos.$1, _redLightPos.$2, _redLightPos.$3,
        intensity, 0, 0,
      ));
    }
    if (greenLight) {
      lights.add(_LightSource(
        _greenLightPos.$1, _greenLightPos.$2, _greenLightPos.$3,
        0, intensity, 0,
      ));
    }
    if (blueLight) {
      lights.add(_LightSource(
        _blueLightPos.$1, _blueLightPos.$2, _blueLightPos.$3,
        0, 0, intensity,
      ));
    }

    return lights;
  }

  /// Returns true if the face normal points toward the eye.
  bool _isFrontFacing(_Face3D face, double eyeX, double eyeY, double eyeZ) {
    final c = face.centroid;
    final n = face.normal;
    // Vector from face centroid to eye.
    final toEyeX = eyeX - c.x;
    final toEyeY = eyeY - c.y;
    final toEyeZ = eyeZ - c.z;
    // Dot product: positive means face is pointing toward eye.
    return (n.x * toEyeX + n.y * toEyeY + n.z * toEyeZ) > 0;
  }

  /// Computes the color of a face based on ambient + diffuse lighting.
  Color _computeFaceColor(_Face3D face, List<_LightSource> lights) {
    final ambient = Light3Demo._ambientIntensity;
    var totalR = ambient * face.ambientR;
    var totalG = ambient * face.ambientG;
    var totalB = ambient * face.ambientB;

    final c = face.centroid;
    final n = face.normal;
    final nLen = sqrt(n.x * n.x + n.y * n.y + n.z * n.z);
    if (nLen == 0) {
      return Color.fromARGB(
        255,
        totalR.round().clamp(0, 255),
        totalG.round().clamp(0, 255),
        totalB.round().clamp(0, 255),
      );
    }

    final nx = n.x / nLen;
    final ny = n.y / nLen;
    final nz = n.z / nLen;

    for (final light in lights) {
      // Vector from face to light.
      final lx = light.x - c.x;
      final ly = light.y - c.y;
      final lz = light.z - c.z;
      final lLen = sqrt(lx * lx + ly * ly + lz * lz);
      if (lLen == 0) continue;

      // Cosine of angle between normal and light direction.
      final cosAngle = (nx * lx + ny * ly + nz * lz) / lLen;
      if (cosAngle <= 0) continue;

      // Distance attenuation: intensity falls off as 1 / (1 + dist/Kdist).
      // Approximate Kdist from face distance to light.
      final attenuation = cosAngle;

      totalR += attenuation * light.r * face.diffuseR;
      totalG += attenuation * light.g * face.diffuseG;
      totalB += attenuation * light.b * face.diffuseB;
    }

    return Color.fromARGB(
      255,
      totalR.round().clamp(0, 255),
      totalG.round().clamp(0, 255),
      totalB.round().clamp(0, 255),
    );
  }

  // ---------------------------------------------------------------------------
  // Scene building
  // ---------------------------------------------------------------------------

  List<_Solid3D> _buildScene() {
    switch (scene) {
      case _SceneType.tetrahedra:
        return [
          _tetrahedron(_axisOffset, _tetraYOffset, 0, _tetraRadius),
          _tetrahedron(0, _tetraYOffset + _axisOffset, 0, _tetraRadius),
          _tetrahedron(0, _tetraYOffset, _axisOffset, _tetraRadius),
          _tetrahedron(-_axisOffset, _tetraYOffset, 0, _tetraRadius),
          _tetrahedron(0, _tetraYOffset - _axisOffset, 0, _tetraRadius),
          _tetrahedron(0, _tetraYOffset, -_axisOffset, _tetraRadius),
        ];
      case _SceneType.cubes:
        return [
          for (final sx in [-1.0, 1.0])
            for (final sy in [-1.0, 1.0])
              for (final sz in [-1.0, 1.0])
                _cube(
                  sx * _cubeOffset,
                  sy * _cubeOffset,
                  sz * _cubeOffset,
                  _cubeRadius,
                ),
        ];
      case _SceneType.octahedra:
        return [
          _octahedron(_axisOffset, 0, 0, _octaRadius),
          _octahedron(0, _axisOffset, 0, _octaRadius),
          _octahedron(0, 0, _axisOffset, _octaRadius),
          _octahedron(-_axisOffset, 0, 0, _octaRadius),
          _octahedron(0, -_axisOffset, 0, _octaRadius),
          _octahedron(0, 0, -_axisOffset, _octaRadius),
        ];
      case _SceneType.dodecahedra:
        return [
          _dodecahedron(_axisOffset, 0, 0, _dodecaRadius),
          _dodecahedron(0, _axisOffset, 0, _dodecaRadius),
          _dodecahedron(0, 0, _axisOffset, _dodecaRadius),
          _dodecahedron(-_axisOffset, 0, 0, _dodecaRadius),
          _dodecahedron(0, -_axisOffset, 0, _dodecaRadius),
          _dodecahedron(0, 0, -_axisOffset, _dodecaRadius),
        ];
      case _SceneType.icosahedra:
        return [
          _icosahedron(_axisOffset, 0, 0, _icosaRadius),
          _icosahedron(0, _axisOffset, 0, _icosaRadius),
          _icosahedron(0, 0, _axisOffset, _icosaRadius),
          _icosahedron(-_axisOffset, 0, 0, _icosaRadius),
          _icosahedron(0, -_axisOffset, 0, _icosaRadius),
          _icosahedron(0, 0, -_axisOffset, _icosaRadius),
        ];
      case _SceneType.platonic:
        return [
          _tetrahedron(0, _platonicTetraY, 0, _tetraRadius),
          _cube(_axisOffset, 0, 0, _platonicCubeRadius),
          _octahedron(0, 0, _axisOffset, _platonicOctaRadius),
          _dodecahedron(-_axisOffset, 0, 0, _platonicDodecaRadius),
          _icosahedron(0, 0, -_axisOffset, _platonicIcosaRadius),
        ];
      case _SceneType.stellate:
        return _stellateOctahedron(_stellateScale);
      case _SceneType.coarseSphere:
        return [_sphere(0, 0, 0, _sphereRadius, _coarseSphereDiv, _coarseSphereDiv)];
      case _SceneType.mediumSphere:
        return [_sphere(0, 0, 0, _sphereRadius, _mediumSphereDiv, _mediumSphereDiv)];
      case _SceneType.fineSphere:
        return [_sphere(0, 0, 0, _sphereRadius, _fineSphereDiv, _fineSphereDiv)];
    }
  }

  // ---------------------------------------------------------------------------
  // Solid generators
  // ---------------------------------------------------------------------------

  _Solid3D _tetrahedron(double cx, double cy, double cz, double scale) {
    final s = sqrt(6.0) * scale;
    final a = s / sqrt(3.0);
    final b = -a / 2;
    final c = a * sqrt(2.0) - 1;
    final d = s / 2;

    return _Solid3D(
      faces: [
        _face3(
          cx, cy + c, cz,
          cx + a, cy - 1, cz,
          cx + b, cy - 1, cz - d,
          diffR: 1, diffG: 0.5, diffB: 0.5,
        ),
        _face3(
          cx, cy + c, cz,
          cx + b, cy - 1, cz - d,
          cx + b, cy - 1, cz + d,
          diffR: 1, diffG: 0.5, diffB: 0.5,
        ),
        _face3(
          cx, cy + c, cz,
          cx + b, cy - 1, cz + d,
          cx + a, cy - 1, cz,
          diffR: 1, diffG: 0.5, diffB: 0.5,
        ),
        _face3(
          cx + a, cy - 1, cz,
          cx + b, cy - 1, cz + d,
          cx + b, cy - 1, cz - d,
          diffR: 1, diffG: 0.5, diffB: 0.5,
        ),
      ],
    );
  }

  _Solid3D _cube(double cx, double cy, double cz, double scale) {
    final s2 = scale / 2;
    const dr = 0.5;
    const dg = 1.0;
    const db = 0.5;

    return _Solid3D(
      faces: [
        // Top
        _face4(
          cx + s2, cy + s2, cz + s2,
          cx + s2, cy + s2, cz - s2,
          cx - s2, cy + s2, cz - s2,
          cx - s2, cy + s2, cz + s2,
          diffR: dr, diffG: dg, diffB: db,
        ),
        // Positive X
        _face4(
          cx + s2, cy + s2, cz + s2,
          cx + s2, cy - s2, cz + s2,
          cx + s2, cy - s2, cz - s2,
          cx + s2, cy + s2, cz - s2,
          diffR: dr, diffG: dg, diffB: db,
        ),
        // Positive Z
        _face4(
          cx + s2, cy + s2, cz + s2,
          cx - s2, cy + s2, cz + s2,
          cx - s2, cy - s2, cz + s2,
          cx + s2, cy - s2, cz + s2,
          diffR: dr, diffG: dg, diffB: db,
        ),
        // Negative X
        _face4(
          cx - s2, cy - s2, cz - s2,
          cx - s2, cy - s2, cz + s2,
          cx - s2, cy + s2, cz + s2,
          cx - s2, cy + s2, cz - s2,
          diffR: dr, diffG: dg, diffB: db,
        ),
        // Negative Z
        _face4(
          cx - s2, cy - s2, cz - s2,
          cx - s2, cy + s2, cz - s2,
          cx + s2, cy + s2, cz - s2,
          cx + s2, cy - s2, cz - s2,
          diffR: dr, diffG: dg, diffB: db,
        ),
        // Bottom
        _face4(
          cx - s2, cy - s2, cz - s2,
          cx + s2, cy - s2, cz - s2,
          cx + s2, cy - s2, cz + s2,
          cx - s2, cy - s2, cz + s2,
          diffR: dr, diffG: dg, diffB: db,
        ),
      ],
    );
  }

  _Solid3D _octahedron(double cx, double cy, double cz, double s) {
    const dr = 0.5;
    const dg = 0.5;
    const db = 1.0;

    return _Solid3D(
      faces: [
        // Top 4
        _face3(cx, cy + s, cz, cx + s, cy, cz, cx, cy, cz - s,
            diffR: dr, diffG: dg, diffB: db),
        _face3(cx, cy + s, cz, cx, cy, cz - s, cx - s, cy, cz,
            diffR: dr, diffG: dg, diffB: db),
        _face3(cx, cy + s, cz, cx - s, cy, cz, cx, cy, cz + s,
            diffR: dr, diffG: dg, diffB: db),
        _face3(cx, cy + s, cz, cx, cy, cz + s, cx + s, cy, cz,
            diffR: dr, diffG: dg, diffB: db),
        // Bottom 4
        _face3(cx, cy - s, cz, cx + s, cy, cz, cx, cy, cz + s,
            diffR: dr, diffG: dg, diffB: db),
        _face3(cx, cy - s, cz, cx, cy, cz + s, cx - s, cy, cz,
            diffR: dr, diffG: dg, diffB: db),
        _face3(cx, cy - s, cz, cx - s, cy, cz, cx, cy, cz - s,
            diffR: dr, diffG: dg, diffB: db),
        _face3(cx, cy - s, cz, cx, cy, cz - s, cx + s, cy, cz,
            diffR: dr, diffG: dg, diffB: db),
      ],
    );
  }

  _Solid3D _dodecahedron(double cx, double cy, double cz, double s) {
    final theta1 = pi * 0.4;
    final theta2 = pi * 0.8;
    final s1 = sin(theta1);
    final c1 = cos(theta1);
    final s2 = sin(theta2);
    final c2 = cos(theta2);

    final mVal = 1 - (2 - 2 * c1 - 4 * s1 * s1) / (2 * c1 - 2);
    final nVal = sqrt((2 - 2 * c1) - mVal * mVal) *
        (1 + (1 - c2) / (c1 - c2));
    final r = 2 / nVal * s;
    final a = r * s1;
    final b = r * s2;
    final c = r * c1;
    final d = r * c2;

    final x = (r * r * (2 - 2 * c1) - 4 * a * a) / (2 * c - 2 * r);
    final sLen = r * sqrt(2 - 2 * c1);
    final y = sqrt(sLen * sLen - (r - x) * (r - x));
    final y2 = y * (1 - c2) / (c1 - c2);

    const dr = 1.0;
    const dg = 1.0;
    const db = 0.5;

    final faces = <_Face3D>[];

    // Top pentagon
    faces.add(_faceN([
      _Point3(cx + c, cy + s, cz - a),
      _Point3(cx + d, cy + s, cz - b),
      _Point3(cx + d, cy + s, cz + b),
      _Point3(cx + c, cy + s, cz + a),
      _Point3(cx + r, cy + s, cz),
    ], diffR: dr, diffG: dg, diffB: db));

    // Top ring (5 pentagons)
    faces.add(_faceN([
      _Point3(cx + c, cy + s, cz + a),
      _Point3(cx + x * c1, cy + s - y, cz + x * s1),
      _Point3(cx - x * c2, cy + s - y2, cz + x * s2),
      _Point3(cx + x, cy + s - y, cz),
      _Point3(cx + r, cy + s, cz),
    ], diffR: dr, diffG: dg, diffB: db));

    faces.add(_faceN([
      _Point3(cx + c, cy + s, cz + a),
      _Point3(cx + d, cy + s, cz + b),
      _Point3(cx + x * c2, cy + s - y, cz + x * s2),
      _Point3(cx - x * c1, cy + s - y2, cz + x * s1),
      _Point3(cx + x * c1, cy + s - y, cz + x * s1),
    ], diffR: dr, diffG: dg, diffB: db));

    faces.add(_faceN([
      _Point3(cx + d, cy + s, cz + b),
      _Point3(cx + d, cy + s, cz - b),
      _Point3(cx + x * c2, cy + s - y, cz - x * s2),
      _Point3(cx - x, cy + s - y2, cz),
      _Point3(cx + x * c2, cy + s - y, cz + x * s2),
    ], diffR: dr, diffG: dg, diffB: db));

    faces.add(_faceN([
      _Point3(cx + d, cy + s, cz - b),
      _Point3(cx + c, cy + s, cz - a),
      _Point3(cx + x * c1, cy + s - y, cz - x * s1),
      _Point3(cx - x * c1, cy + s - y2, cz - x * s1),
      _Point3(cx + x * c2, cy + s - y, cz - x * s2),
    ], diffR: dr, diffG: dg, diffB: db));

    faces.add(_faceN([
      _Point3(cx + c, cy + s, cz - a),
      _Point3(cx + r, cy + s, cz),
      _Point3(cx + x, cy + s - y, cz),
      _Point3(cx - x * c2, cy + s - y2, cz - x * s2),
      _Point3(cx + x * c1, cy + s - y, cz - x * s1),
    ], diffR: dr, diffG: dg, diffB: db));

    // Bottom ring (5 pentagons)
    faces.add(_faceN([
      _Point3(cx - d, cy - s, cz - b),
      _Point3(cx - x * c2, cy + s - y2, cz - x * s2),
      _Point3(cx + x, cy + s - y, cz),
      _Point3(cx - x * c2, cy + s - y2, cz + x * s2),
      _Point3(cx - d, cy - s, cz + b),
    ], diffR: dr, diffG: dg, diffB: db));

    faces.add(_faceN([
      _Point3(cx - d, cy - s, cz + b),
      _Point3(cx - x * c2, cy + s - y2, cz + x * s2),
      _Point3(cx + x * c1, cy + s - y, cz + x * s1),
      _Point3(cx - x * c1, cy + s - y2, cz + x * s1),
      _Point3(cx - c, cy - s, cz + a),
    ], diffR: dr, diffG: dg, diffB: db));

    faces.add(_faceN([
      _Point3(cx - c, cy - s, cz + a),
      _Point3(cx - x * c1, cy + s - y2, cz + x * s1),
      _Point3(cx + x * c2, cy + s - y, cz + x * s2),
      _Point3(cx - x, cy + s - y2, cz),
      _Point3(cx - r, cy - s, cz),
    ], diffR: dr, diffG: dg, diffB: db));

    faces.add(_faceN([
      _Point3(cx - r, cy - s, cz),
      _Point3(cx - x, cy + s - y2, cz),
      _Point3(cx + x * c2, cy + s - y, cz - x * s2),
      _Point3(cx - x * c1, cy + s - y2, cz - x * s1),
      _Point3(cx - c, cy - s, cz - a),
    ], diffR: dr, diffG: dg, diffB: db));

    faces.add(_faceN([
      _Point3(cx - c, cy - s, cz - a),
      _Point3(cx - x * c1, cy + s - y2, cz - x * s1),
      _Point3(cx + x * c1, cy + s - y, cz - x * s1),
      _Point3(cx - x * c2, cy + s - y2, cz - x * s2),
      _Point3(cx - d, cy - s, cz - b),
    ], diffR: dr, diffG: dg, diffB: db));

    // Bottom pentagon
    faces.add(_faceN([
      _Point3(cx - d, cy - s, cz - b),
      _Point3(cx - d, cy - s, cz + b),
      _Point3(cx - c, cy - s, cz + a),
      _Point3(cx - r, cy - s, cz),
      _Point3(cx - c, cy - s, cz - a),
    ], diffR: dr, diffG: dg, diffB: db));

    return _Solid3D(faces: faces);
  }

  _Solid3D _icosahedron(double cx, double cy, double cz, double s) {
    final theta1 = pi * 0.4;
    final theta2 = pi * 0.8;
    final s1 = sin(theta1);
    final c1 = cos(theta1);
    final s2 = sin(theta2);
    final c2 = cos(theta2);
    final r = 2 /
        (2 * sqrt(1 - 2 * c1) +
            sqrt(3 / 4 * (2 - 2 * c1) - 2 * c2 - c2 * c2 - 1)) *
        s;
    final sLen = r * sqrt(2 - 2 * c1);
    final h = s - sqrt(sLen * sLen - r * r);
    final a = r * s1;
    final b = r * s2;
    final c = r * c1;
    final d = r * c2;

    const dr = 0.5;
    const dg = 1.0;
    const db = 1.0;

    final faces = <_Face3D>[];

    // Top 5 triangles
    faces.add(_face3(cx, cy + s, cz, cx + c, cy + h, cz + a,
        cx + r, cy + h, cz, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx, cy + s, cz, cx + r, cy + h, cz,
        cx + c, cy + h, cz - a, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx, cy + s, cz, cx + c, cy + h, cz - a,
        cx + d, cy + h, cz - b, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx, cy + s, cz, cx + d, cy + h, cz - b,
        cx + d, cy + h, cz + b, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx, cy + s, cz, cx + d, cy + h, cz + b,
        cx + c, cy + h, cz + a, diffR: dr, diffG: dg, diffB: db));

    // Upper middle 5
    faces.add(_face3(cx + r, cy + h, cz, cx + c, cy + h, cz + a,
        cx - d, cy - h, cz + b, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx + c, cy + h, cz + a, cx + d, cy + h, cz + b,
        cx - c, cy - h, cz + a, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx + d, cy + h, cz + b, cx + d, cy + h, cz - b,
        cx - r, cy - h, cz, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx + d, cy + h, cz - b, cx + c, cy + h, cz - a,
        cx - c, cy - h, cz - a, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx + c, cy + h, cz - a, cx + r, cy + h, cz,
        cx - d, cy - h, cz - b, diffR: dr, diffG: dg, diffB: db));

    // Lower middle 5
    faces.add(_face3(cx + r, cy + h, cz, cx - d, cy - h, cz + b,
        cx - d, cy - h, cz - b, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx + c, cy + h, cz + a, cx - c, cy - h, cz + a,
        cx - d, cy - h, cz + b, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx + d, cy + h, cz + b, cx - r, cy - h, cz,
        cx - c, cy - h, cz + a, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx + d, cy + h, cz - b, cx - c, cy - h, cz - a,
        cx - r, cy - h, cz, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx + c, cy + h, cz - a, cx - d, cy - h, cz - b,
        cx - c, cy - h, cz - a, diffR: dr, diffG: dg, diffB: db));

    // Bottom 5
    faces.add(_face3(cx, cy - s, cz, cx - d, cy - h, cz + b,
        cx - c, cy - h, cz + a, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx, cy - s, cz, cx - c, cy - h, cz + a,
        cx - r, cy - h, cz, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx, cy - s, cz, cx - r, cy - h, cz,
        cx - c, cy - h, cz - a, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx, cy - s, cz, cx - c, cy - h, cz - a,
        cx - d, cy - h, cz - b, diffR: dr, diffG: dg, diffB: db));
    faces.add(_face3(cx, cy - s, cz, cx - d, cy - h, cz - b,
        cx - d, cy - h, cz + b, diffR: dr, diffG: dg, diffB: db));

    return _Solid3D(faces: faces);
  }

  _Solid3D _sphere(
    double cx, double cy, double cz,
    double radius, int numH, int numV,
  ) {
    final faces = <_Face3D>[];
    final dTheta = 2 * pi / numH;
    final dPhi = pi / numV;

    for (var t = 0; t < numH; t++) {
      final theta1 = t * dTheta;
      final theta2 = theta1 + dTheta;
      var phi1 = -pi / 2;

      var x11 = 0.0, y11 = -radius, z11 = 0.0;
      var x21 = 0.0, y21 = -radius, z21 = 0.0;

      for (var p = 0; p < numV; p++) {
        final phi2 = phi1 + dPhi;

        final y12 = radius * sin(phi2);
        final r12 = radius * cos(phi2);
        final x12 = r12 * cos(theta1);
        final z12 = r12 * sin(theta1);

        final y22 = radius * sin(phi2);
        final r22 = radius * cos(phi2);
        final x22 = r22 * cos(theta2);
        final z22 = r22 * sin(theta2);

        if (p == 0) {
          // Bottom triangle
          faces.add(_face3(
            cx + x11, cy + y11, cz + z11,
            cx + x12, cy + y12, cz + z12,
            cx + x22, cy + y22, cz + z22,
          ));
        } else if (p == numV - 1) {
          // Top triangle
          faces.add(_face3(
            cx + x11, cy + y11, cz + z11,
            cx + x12, cy + y12, cz + z12,
            cx + x21, cy + y21, cz + z21,
          ));
        } else {
          // Middle quad
          faces.add(_face4(
            cx + x11, cy + y11, cz + z11,
            cx + x12, cy + y12, cz + z12,
            cx + x22, cy + y22, cz + z22,
            cx + x21, cy + y21, cz + z21,
          ));
        }

        x11 = x12;
        y11 = y12;
        z11 = z12;
        x21 = x22;
        y21 = y22;
        z21 = z22;
        phi1 = phi2;
      }
    }

    return _Solid3D(faces: faces);
  }

  List<_Solid3D> _stellateOctahedron(double s) {
    const dr = 1.0;
    const dg = 0.5;
    const db = 1.0;

    // 8 stellated tetrahedra from octahedron face centres.
    final configs = [
      (0.0, s, 0.0, 0.0, 0.0, s, s, 0.0, 0.0),
      (0.0, s, 0.0, s, 0.0, 0.0, 0.0, 0.0, -s),
      (0.0, s, 0.0, 0.0, 0.0, -s, -s, 0.0, 0.0),
      (0.0, s, 0.0, -s, 0.0, 0.0, 0.0, 0.0, s),
      (0.0, -s, 0.0, s, 0.0, 0.0, 0.0, 0.0, s),
      (0.0, -s, 0.0, 0.0, 0.0, -s, s, 0.0, 0.0),
      (0.0, -s, 0.0, -s, 0.0, 0.0, 0.0, 0.0, -s),
      (0.0, -s, 0.0, 0.0, 0.0, s, -s, 0.0, 0.0),
    ];

    final solids = <_Solid3D>[];
    for (final (ax, ay, az, bx, by, bz, cx, cy, cz) in configs) {
      // Stellate: build a tetrahedron from the 3 base vertices + apex.
      // Apex is the sum of the 3 vertices (outward point).
      final apexX = (ax + bx + cx) * _stellateApexScale;
      final apexY = (ay + by + cy) * _stellateApexScale;
      final apexZ = (az + bz + cz) * _stellateApexScale;

      solids.add(_Solid3D(
        faces: [
          _face3(ax, ay, az, bx, by, bz, apexX, apexY, apexZ,
              diffR: dr, diffG: dg, diffB: db),
          _face3(bx, by, bz, cx, cy, cz, apexX, apexY, apexZ,
              diffR: dr, diffG: dg, diffB: db),
          _face3(cx, cy, cz, ax, ay, az, apexX, apexY, apexZ,
              diffR: dr, diffG: dg, diffB: db),
          _face3(ax, ay, az, cx, cy, cz, bx, by, bz,
              diffR: dr, diffG: dg, diffB: db),
        ],
      ));
    }

    return solids;
  }

  // ---------------------------------------------------------------------------
  // Face helpers
  // ---------------------------------------------------------------------------

  _Face3D _face3(
    double x0, double y0, double z0,
    double x1, double y1, double z1,
    double x2, double y2, double z2, {
    double diffR = 1,
    double diffG = 1,
    double diffB = 1,
  }) =>
      _Face3D(
        vertices: [_Point3(x0, y0, z0), _Point3(x1, y1, z1), _Point3(x2, y2, z2)],
        diffuseR: diffR,
        diffuseG: diffG,
        diffuseB: diffB,
        ambientR: diffR,
        ambientG: diffG,
        ambientB: diffB,
      );

  _Face3D _face4(
    double x0, double y0, double z0,
    double x1, double y1, double z1,
    double x2, double y2, double z2,
    double x3, double y3, double z3, {
    double diffR = 1,
    double diffG = 1,
    double diffB = 1,
  }) =>
      _Face3D(
        vertices: [
          _Point3(x0, y0, z0),
          _Point3(x1, y1, z1),
          _Point3(x2, y2, z2),
          _Point3(x3, y3, z3),
        ],
        diffuseR: diffR,
        diffuseG: diffG,
        diffuseB: diffB,
        ambientR: diffR,
        ambientG: diffG,
        ambientB: diffB,
      );

  _Face3D _faceN(
    List<_Point3> vertices, {
    double diffR = 1,
    double diffG = 1,
    double diffB = 1,
  }) =>
      _Face3D(
        vertices: vertices,
        diffuseR: diffR,
        diffuseG: diffG,
        diffuseB: diffB,
        ambientR: diffR,
        ambientG: diffG,
        ambientB: diffB,
      );
}

/// A projected face ready for rendering.
class _ProjectedFace {
  final List<Offset> vertices;
  final Color color;
  final double depth;

  const _ProjectedFace({
    required this.vertices,
    required this.color,
    required this.depth,
  });
}
