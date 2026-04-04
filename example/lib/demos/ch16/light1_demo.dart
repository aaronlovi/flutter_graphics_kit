import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';
import '../shared/solid_scenes.dart';

/// Replicates vb_reference/Ch16/Light1.frm — 3D Platonic solids rendered with
/// diffuse lighting from multiple colored light sources. Supports backface
/// culling, depth sorting, and interactive camera rotation via arrow keys or
/// drag gestures. Scenes include tetrahedra, cubes, octahedra, dodecahedra,
/// icosahedra, the five Platonic solids together, a stellate octahedron, and
/// tessellated spheres at three resolutions.
class Light1Demo extends StatefulWidget {
  const Light1Demo({super.key});

  static const _title = 'Chapter 16: Lighting - Diffuse Light Sources';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.05;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Light sources ---
  static final _whiteLight =
      LightSource(position: const Vec3(-300, 500, 1000), r: 255, g: 255, b: 255);
  static final _redLightSrc =
      LightSource(position: const Vec3(-200, 200, 1000), r: 255, g: 0, b: 0);
  static final _greenLightSrc =
      LightSource(position: const Vec3(300, -500, 300), r: 0, g: 255, b: 0);
  static final _blueLightSrc =
      LightSource(position: const Vec3(1000, 300, -300), r: 0, g: 0, b: 255);

  // --- Diffuse coefficients per shape ---
  static const _tetraDiffuse = (1.0, 0.5, 0.5);
  static const _cubeDiffuse = (0.5, 1.0, 0.5);
  static const _octaDiffuse = (0.5, 0.5, 1.0);
  static const _dodecaDiffuse = (1.0, 1.0, 0.5);
  static const _icosaDiffuse = (0.5, 1.0, 1.0);
  static const _stellateDiffuse = (1.0, 0.5, 1.0);
  static const _sphereDiffuse = (1.0, 1.0, 1.0);

  // --- Drawing constants ---
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _pixelScaleDivisor = 4.0;
  static const _cullEpsilon = -0.0001;
  static const _minFacePoints = 3;

  @override
  State<Light1Demo> createState() => _Light1DemoState();
}

/// The 10 scene choices from the VB6 demo.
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

class _Light1DemoState extends State<Light1Demo> {
  double _eyeTheta = Light1Demo._defaultEyeTheta;
  double _eyePhi = Light1Demo._defaultEyePhi;
  _SceneType _scene = _SceneType.tetrahedra;
  bool _whiteLight = true;
  bool _redLight = false;
  bool _greenLight = false;
  bool _blueLight = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Light1Demo._title)),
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
    width: Light1Demo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLightCheckboxes(),
          const SizedBox(height: 8),
          CompactRadioGroup<_SceneType>(
            label: 'Scenes',
            value: _scene,
            items: _SceneType.values,
            nameOf: (s) => s.label,
            onChanged: (s) => setState(() => _scene = s),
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
      _buildLightCheckbox('White', _whiteLight, (v) => _whiteLight = v),
      _buildLightCheckbox('Red', _redLight, (v) => _redLight = v),
      _buildLightCheckbox('Green', _greenLight, (v) => _greenLight = v),
      _buildLightCheckbox('Blue', _blueLight, (v) => _blueLight = v),
    ],
  );

  Widget _buildLightCheckbox(
    String label,
    bool value,
    void Function(bool) setter,
  ) => Padding(
    padding: CompactRadioGroup.defaultItemPadding,
    child: Row(
      children: [
        SizedBox(
          width: CompactRadioGroup.defaultIconSize,
          height: CompactRadioGroup.defaultIconSize,
          child: Checkbox(
            value: value,
            onChanged: (v) => setState(() => setter(v ?? false)),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: CompactRadioGroup.defaultItemFontSize,
          ),
        ),
      ],
    ),
  );

  Widget _buildHint() => const Text(
    'Arrow keys rotate.\nDrag to orbit.',
    style: TextStyle(
      fontSize: Light1Demo._hintFontSize,
      color: Light1Demo._hintColor,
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
          eyeR: Light1Demo._defaultEyeR,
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
        _eyeTheta -= Light1Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _eyeTheta += Light1Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _eyePhi -= Light1Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _eyePhi += Light1Demo._keyRotateStep;
      }
    });
  }

  void _handleDrag(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * Light1Demo._dragSensitivity;
      _eyePhi -= d.delta.dy * Light1Demo._dragSensitivity;
    });
  }
}

// =============================================================================
// Data types
// =============================================================================

/// A 3D point with original and transformed coordinates.
class _Point3D {
  double x, y, z;
  double tx = 0, ty = 0, tz = 0;

  _Point3D(this.x, this.y, this.z);
}

/// A 3D polygon face with diffuse reflection coefficients.
class _Face3D {
  final List<_Point3D> points;
  double diffuseKr, diffuseKg, diffuseKb;
  bool isCulled = false;

  _Face3D(this.points, this.diffuseKr, this.diffuseKg, this.diffuseKb);

  /// Computes the face normal from the first three points (cross product).
  (double, double, double) get _normal {
    final ax = points[1].x - points[0].x;
    final ay = points[1].y - points[0].y;
    final az = points[1].z - points[0].z;
    final bx = points[2].x - points[1].x;
    final by = points[2].y - points[1].y;
    final bz = points[2].z - points[1].z;
    return (
      ay * bz - az * by,
      az * bx - ax * bz,
      ax * by - ay * bx,
    );
  }

  /// Computes the unit normal vector.
  (double, double, double) get _unitNormal {
    final (nx, ny, nz) = _normal;
    final len = sqrt(nx * nx + ny * ny + nz * nz);
    if (len == 0) return (0, 0, 0);
    return (nx / len, ny / len, nz / len);
  }

  /// Backface culling: cull if the face points away from the eye.
  void cull(double eyeX, double eyeY, double eyeZ) {
    final (nx, ny, nz) = _normal;
    final ax = points[0].x - eyeX;
    final ay = points[0].y - eyeY;
    final az = points[0].z - eyeZ;
    isCulled = (ax * nx + ay * ny + az * nz > Light1Demo._cullEpsilon);
  }

  /// Applies a full 4x4 transform, storing results in tx/ty/tz.
  void applyFull(Matrix4x4 mat) {
    if (isCulled) return;
    for (final p in points) {
      final (rx, ry, rz) = mat.apply3d(p.x, p.y, p.z);
      p.tx = rx;
      p.ty = ry;
      p.tz = rz;
    }
  }

  /// Clips faces with any point behind the centre of projection.
  void clipEye(double r) {
    if (isCulled) return;
    for (final p in points) {
      if (p.tz >= r) {
        isCulled = true;
        return;
      }
    }
  }

  /// Maximum transformed Z value (for depth sorting).
  double get zMax {
    if (isCulled) return double.negativeInfinity;
    var m = double.negativeInfinity;
    for (final p in points) {
      if (p.tz > m) m = p.tz;
    }
    return m;
  }

  /// Computes the diffuse surface color from all light sources.
  Color surfaceColor(List<LightSource> lights) {
    final (nx, ny, nz) = _unitNormal;
    final p = points[0];
    return computeDiffuseLighting(
      point: Vec3(p.x, p.y, p.z),
      normal: Vec3(nx, ny, nz),
      lights: lights,
      diffuseCoefficients: Vec3(diffuseKr, diffuseKg, diffuseKb),
    );
  }
}

/// A 3D solid composed of faces.
class _Solid3D {
  final List<_Face3D> faces = [];
  bool isConvex = true;

  /// Adds a polygonal face from a flat list of (x, y, z) triples.
  void addFace(
    List<(double, double, double)> vertices,
    double kr,
    double kg,
    double kb,
  ) {
    final pts = vertices.map((v) => _Point3D(v.$1, v.$2, v.$3)).toList();
    faces.add(_Face3D(pts, kr, kg, kb));
  }

  void uncull() {
    for (final f in faces) {
      f.isCulled = false;
    }
  }

  void cull(double eyeX, double eyeY, double eyeZ) {
    for (final f in faces) {
      f.cull(eyeX, eyeY, eyeZ);
    }
  }

  void applyFull(Matrix4x4 mat) {
    for (final f in faces) {
      f.applyFull(mat);
    }
  }

  void clipEye(double r) {
    for (final f in faces) {
      f.clipEye(r);
    }
  }

  double get zMax {
    var m = double.negativeInfinity;
    for (final f in faces) {
      final z = f.zMax;
      if (z > m) m = z;
    }
    return m;
  }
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

  @override
  void paint(Canvas canvas, Size size) {
    final lights = _buildLightSources();
    final solids = _buildScene();
    _drawSolids(canvas, size, solids, lights);
  }

  @override
  bool shouldRepaint(covariant _LitSolidPainter old) =>
      old.scene != scene ||
      old.eyeR != eyeR ||
      old.eyeTheta != eyeTheta ||
      old.eyePhi != eyePhi ||
      old.whiteLight != whiteLight ||
      old.redLight != redLight ||
      old.greenLight != greenLight ||
      old.blueLight != blueLight;

  // ---------------------------------------------------------------------------
  // Light sources
  // ---------------------------------------------------------------------------

  List<LightSource> _buildLightSources() => [
    if (whiteLight) Light1Demo._whiteLight,
    if (redLight) Light1Demo._redLightSrc,
    if (greenLight) Light1Demo._greenLightSrc,
    if (blueLight) Light1Demo._blueLightSrc,
  ];

  // ---------------------------------------------------------------------------
  // Scene construction — delegates to shared scene builders
  // ---------------------------------------------------------------------------

  /// Converts a [SceneSolid] into the local [_Solid3D] with the given diffuse
  /// coefficients and convexity flag.
  static _Solid3D _fromScene(
    SceneSolid scene, (double, double, double) diffuse, {bool convex = true}
  ) {
    final solid = _Solid3D()..isConvex = convex;
    for (final face in scene.faces) {
      solid.addFace(face, diffuse.$1, diffuse.$2, diffuse.$3);
    }
    return solid;
  }

  /// Converts a list of [SceneSolid]s to local format with uniform diffuse.
  static List<_Solid3D> _fromScenes(
    List<SceneSolid> scenes, (double, double, double) diffuse,
  ) =>
      [for (final s in scenes) _fromScene(s, diffuse)];

  List<_Solid3D> _buildScene() {
    switch (scene) {
      case _SceneType.tetrahedra:
        return _fromScenes(
            buildTetrahedraScene(), Light1Demo._tetraDiffuse);
      case _SceneType.cubes:
        return _fromScenes(
            buildCubesScene(), Light1Demo._cubeDiffuse);
      case _SceneType.octahedra:
        return _fromScenes(
            buildOctahedraScene(), Light1Demo._octaDiffuse);
      case _SceneType.dodecahedra:
        return _fromScenes(
            buildDodecahedraScene(), Light1Demo._dodecaDiffuse);
      case _SceneType.icosahedra:
        return _fromScenes(
            buildIcosahedraScene(), Light1Demo._icosaDiffuse);
      case _SceneType.platonicSolids:
        return _buildPlatonicSolids();
      case _SceneType.stellateOctahedron:
        return [_fromScene(
          buildStellateOctahedronScene().first,
          Light1Demo._stellateDiffuse,
          convex: false,
        )];
      case _SceneType.coarseSphere:
        return _fromScenes(
            buildSphereScene(divisions: sceneCoarseSphereDiv),
            Light1Demo._sphereDiffuse);
      case _SceneType.mediumSphere:
        return _fromScenes(
            buildSphereScene(divisions: sceneMediumSphereDiv),
            Light1Demo._sphereDiffuse);
      case _SceneType.fineSphere:
        return _fromScenes(
            buildSphereScene(divisions: sceneFineSphereDiv),
            Light1Demo._sphereDiffuse);
    }
  }

  List<_Solid3D> _buildPlatonicSolids() {
    final scenes = buildPlatonicSolidsScene();
    final diffuses = [
      Light1Demo._tetraDiffuse,
      Light1Demo._cubeDiffuse,
      Light1Demo._octaDiffuse,
      Light1Demo._dodecaDiffuse,
      Light1Demo._icosaDiffuse,
    ];
    return [
      for (var i = 0; i < scenes.length; i++)
        _fromScene(scenes[i], diffuses[i]),
    ];
  }

  // ---------------------------------------------------------------------------
  // Drawing
  // ---------------------------------------------------------------------------

  void _drawSolids(
    Canvas canvas,
    Size size,
    List<_Solid3D> solids,
    List<LightSource> lights,
  ) {
    // Compute eye position in Cartesian.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    // Compute projection matrix.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    // Scale and translate to pixel coordinates.
    final scaleM = Matrix4x4.scale(
      size.width / Light1Demo._pixelScaleDivisor,
      -size.height / Light1Demo._pixelScaleDivisor,
      1,
    );
    final transM = Matrix4x4.translate(
      size.width / 2, size.height / 2, 0,
    );
    final pst = projector * scaleM * transM;

    // Uncull, then cull backfaces.
    for (final solid in solids) {
      solid.uncull();
      solid.cull(eyeX, eyeY, eyeZ);
    }

    // Transform and clip.
    for (final solid in solids) {
      solid.applyFull(pst);
      solid.clipEye(eyeR);
    }

    // Sort solids back-to-front (smallest zMax first).
    solids.sort((a, b) => a.zMax.compareTo(b.zMax));

    // Draw each solid's faces.
    for (final solid in solids) {
      // Sort faces within non-convex solids.
      if (!solid.isConvex) {
        solid.faces.sort((a, b) => a.zMax.compareTo(b.zMax));
      }

      for (final face in solid.faces) {
        if (face.isCulled) continue;
        if (face.points.length < Light1Demo._minFacePoints) continue;

        final color = face.surfaceColor(lights);
        final path = Path();
        path.moveTo(face.points[0].tx, face.points[0].ty);
        for (var i = 1; i < face.points.length; i++) {
          path.lineTo(face.points[i].tx, face.points[i].ty);
        }
        path.close();

        canvas.drawPath(path, Paint()..color = color);
      }
    }
  }

}
