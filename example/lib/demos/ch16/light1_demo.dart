import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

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
  static const _whiteLight = _LightSource(-300, 500, 1000, 255, 255, 255);
  static const _redLightSrc = _LightSource(-200, 200, 1000, 255, 0, 0);
  static const _greenLightSrc = _LightSource(300, -500, 300, 0, 255, 0);
  static const _blueLightSrc = _LightSource(1000, 300, -300, 0, 0, 255);

  // --- Geometry constants ---
  static const _tetraOffset = 0.75;
  static const _tetraSize = 0.4;
  static const _tetraYShift = 0.5;

  static const _cubeOffset = 0.5;
  static const _cubeSize = 0.4;

  static const _octaOffset = 0.75;
  static const _octaSize = 0.4;

  static const _dodecaOffset = 0.75;
  static const _dodecaSize = 0.3;

  static const _icosaOffset = 0.75;
  static const _icosaSize = 0.4;

  // Platonic solids scene
  static const _platonicTetraY = 0.6;
  static const _platonicTetraSize = 0.4;
  static const _platonicCubeSize = 0.6;
  static const _platonicOctaSize = 0.5;
  static const _platonicDodecaSize = 0.4;
  static const _platonicIcosaSize = 0.5;

  static const _stellateScale = 0.75;

  static const _sphereRadius = 1.0;
  static const _coarseSphereDiv = 10;
  static const _mediumSphereDiv = 30;
  static const _fineSphereDiv = 100;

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

/// A light source with position and RGB intensity.
class _LightSource {
  final double x, y, z;
  final double ir, ig, ib;

  const _LightSource(this.x, this.y, this.z, this.ir, this.ig, this.ib);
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
  Color surfaceColor(List<_LightSource> lights) {
    final (nx, ny, nz) = _unitNormal;
    var r = 0.0;
    var g = 0.0;
    var b = 0.0;

    for (final light in lights) {
      var lx = light.x - points[0].x;
      var ly = light.y - points[0].y;
      var lz = light.z - points[0].z;
      final len = sqrt(lx * lx + ly * ly + lz * lz);
      if (len == 0) continue;
      lx /= len;
      ly /= len;
      lz /= len;

      final nDotL = nx * lx + ny * ly + nz * lz;
      if (nDotL <= 0) continue;

      r += light.ir * diffuseKr * nDotL;
      g += light.ig * diffuseKg * nDotL;
      b += light.ib * diffuseKb * nDotL;
    }

    return Color.fromARGB(
      255,
      r.round().clamp(0, 255),
      g.round().clamp(0, 255),
      b.round().clamp(0, 255),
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

  List<_LightSource> _buildLightSources() => [
    if (whiteLight) Light1Demo._whiteLight,
    if (redLight) Light1Demo._redLightSrc,
    if (greenLight) Light1Demo._greenLightSrc,
    if (blueLight) Light1Demo._blueLightSrc,
  ];

  // ---------------------------------------------------------------------------
  // Scene construction
  // ---------------------------------------------------------------------------

  List<_Solid3D> _buildScene() {
    switch (scene) {
      case _SceneType.tetrahedra:
        return _buildTetrahedra();
      case _SceneType.cubes:
        return _buildCubes();
      case _SceneType.octahedra:
        return _buildOctahedra();
      case _SceneType.dodecahedra:
        return _buildDodecahedra();
      case _SceneType.icosahedra:
        return _buildIcosahedra();
      case _SceneType.platonicSolids:
        return _buildPlatonicSolids();
      case _SceneType.stellateOctahedron:
        return _buildStellateOctahedron();
      case _SceneType.coarseSphere:
        return [_buildSphere(0, 0, 0, Light1Demo._sphereRadius,
            Light1Demo._coarseSphereDiv, Light1Demo._coarseSphereDiv)];
      case _SceneType.mediumSphere:
        return [_buildSphere(0, 0, 0, Light1Demo._sphereRadius,
            Light1Demo._mediumSphereDiv, Light1Demo._mediumSphereDiv)];
      case _SceneType.fineSphere:
        return [_buildSphere(0, 0, 0, Light1Demo._sphereRadius,
            Light1Demo._fineSphereDiv, Light1Demo._fineSphereDiv)];
    }
  }

  List<_Solid3D> _buildTetrahedra() {
    const o = Light1Demo._tetraOffset;
    const s = Light1Demo._tetraSize;
    const y = Light1Demo._tetraYShift;
    return [
      _buildTetrahedron(o, y, 0, s),
      _buildTetrahedron(0, y + o, 0, s),
      _buildTetrahedron(0, y, o, s),
      _buildTetrahedron(-o, y, 0, s),
      _buildTetrahedron(0, y - o, 0, s),
      _buildTetrahedron(0, y, -o, s),
    ];
  }

  List<_Solid3D> _buildCubes() {
    const o = Light1Demo._cubeOffset;
    const s = Light1Demo._cubeSize;
    return [
      _buildCube(o, o, o, s),
      _buildCube(o, o, -o, s),
      _buildCube(o, -o, o, s),
      _buildCube(-o, o, o, s),
      _buildCube(o, -o, -o, s),
      _buildCube(-o, o, -o, s),
      _buildCube(-o, -o, o, s),
      _buildCube(-o, -o, -o, s),
    ];
  }

  List<_Solid3D> _buildOctahedra() {
    const o = Light1Demo._octaOffset;
    const s = Light1Demo._octaSize;
    return [
      _buildOctahedron(o, 0, 0, s),
      _buildOctahedron(0, o, 0, s),
      _buildOctahedron(0, 0, o, s),
      _buildOctahedron(-o, 0, 0, s),
      _buildOctahedron(0, -o, 0, s),
      _buildOctahedron(0, 0, -o, s),
    ];
  }

  List<_Solid3D> _buildDodecahedra() {
    const o = Light1Demo._dodecaOffset;
    const s = Light1Demo._dodecaSize;
    return [
      _buildDodecahedron(o, 0, 0, s),
      _buildDodecahedron(0, o, 0, s),
      _buildDodecahedron(0, 0, o, s),
      _buildDodecahedron(-o, 0, 0, s),
      _buildDodecahedron(0, -o, 0, s),
      _buildDodecahedron(0, 0, -o, s),
    ];
  }

  List<_Solid3D> _buildIcosahedra() {
    const o = Light1Demo._icosaOffset;
    const s = Light1Demo._icosaSize;
    return [
      _buildIcosahedron(o, 0, 0, s),
      _buildIcosahedron(0, o, 0, s),
      _buildIcosahedron(0, 0, o, s),
      _buildIcosahedron(-o, 0, 0, s),
      _buildIcosahedron(0, -o, 0, s),
      _buildIcosahedron(0, 0, -o, s),
    ];
  }

  List<_Solid3D> _buildPlatonicSolids() => [
    _buildTetrahedron(
      0,
      Light1Demo._platonicTetraY + Light1Demo._tetraOffset,
      0,
      Light1Demo._platonicTetraSize,
    ),
    _buildCube(Light1Demo._tetraOffset, 0, 0, Light1Demo._platonicCubeSize),
    _buildOctahedron(
      0, 0, Light1Demo._tetraOffset, Light1Demo._platonicOctaSize,
    ),
    _buildDodecahedron(
      -Light1Demo._tetraOffset, 0, 0, Light1Demo._platonicDodecaSize,
    ),
    _buildIcosahedron(
      0, 0, -Light1Demo._tetraOffset, Light1Demo._platonicIcosaSize,
    ),
  ];

  // ---------------------------------------------------------------------------
  // Drawing
  // ---------------------------------------------------------------------------

  void _drawSolids(
    Canvas canvas,
    Size size,
    List<_Solid3D> solids,
    List<_LightSource> lights,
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

  // ---------------------------------------------------------------------------
  // Geometry builders
  // ---------------------------------------------------------------------------

  _Solid3D _buildTetrahedron(double cx, double cy, double cz, double s) {
    final solid = _Solid3D();
    final bigS = sqrt(6) * s;
    final a = bigS / sqrt(3);
    final b = -a / 2;
    final c = a * sqrt(2) - 1;
    final d = bigS / 2;

    const diff = Light1Demo._tetraDiffuse;
    solid.addFace([
      (cx, cy + c, cz),
      (cx + a, cy - 1, cz),
      (cx + b, cy - 1, cz - d),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx, cy + c, cz),
      (cx + b, cy - 1, cz - d),
      (cx + b, cy - 1, cz + d),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx, cy + c, cz),
      (cx + b, cy - 1, cz + d),
      (cx + a, cy - 1, cz),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx + a, cy - 1, cz),
      (cx + b, cy - 1, cz + d),
      (cx + b, cy - 1, cz - d),
    ], diff.$1, diff.$2, diff.$3);

    return solid;
  }

  _Solid3D _buildCube(double cx, double cy, double cz, double s) {
    final solid = _Solid3D();
    final h = s / 2;
    const diff = Light1Demo._cubeDiffuse;

    // Top
    solid.addFace([
      (cx + h, cy + h, cz + h),
      (cx + h, cy + h, cz - h),
      (cx - h, cy + h, cz - h),
      (cx - h, cy + h, cz + h),
    ], diff.$1, diff.$2, diff.$3);
    // +X
    solid.addFace([
      (cx + h, cy + h, cz + h),
      (cx + h, cy - h, cz + h),
      (cx + h, cy - h, cz - h),
      (cx + h, cy + h, cz - h),
    ], diff.$1, diff.$2, diff.$3);
    // +Z
    solid.addFace([
      (cx + h, cy + h, cz + h),
      (cx - h, cy + h, cz + h),
      (cx - h, cy - h, cz + h),
      (cx + h, cy - h, cz + h),
    ], diff.$1, diff.$2, diff.$3);
    // -X
    solid.addFace([
      (cx - h, cy - h, cz - h),
      (cx - h, cy - h, cz + h),
      (cx - h, cy + h, cz + h),
      (cx - h, cy + h, cz - h),
    ], diff.$1, diff.$2, diff.$3);
    // -Z
    solid.addFace([
      (cx - h, cy - h, cz - h),
      (cx - h, cy + h, cz - h),
      (cx + h, cy + h, cz - h),
      (cx + h, cy - h, cz - h),
    ], diff.$1, diff.$2, diff.$3);
    // Bottom
    solid.addFace([
      (cx - h, cy - h, cz - h),
      (cx + h, cy - h, cz - h),
      (cx + h, cy - h, cz + h),
      (cx - h, cy - h, cz + h),
    ], diff.$1, diff.$2, diff.$3);

    return solid;
  }

  _Solid3D _buildOctahedron(double cx, double cy, double cz, double s) {
    final solid = _Solid3D();
    const diff = Light1Demo._octaDiffuse;

    // Top 4 faces
    solid.addFace([
      (cx, cy + s, cz), (cx + s, cy, cz), (cx, cy, cz - s),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx, cy + s, cz), (cx, cy, cz - s), (cx - s, cy, cz),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx, cy + s, cz), (cx - s, cy, cz), (cx, cy, cz + s),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx, cy + s, cz), (cx, cy, cz + s), (cx + s, cy, cz),
    ], diff.$1, diff.$2, diff.$3);

    // Bottom 4 faces
    solid.addFace([
      (cx, cy - s, cz), (cx + s, cy, cz), (cx, cy, cz + s),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx, cy - s, cz), (cx, cy, cz + s), (cx - s, cy, cz),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx, cy - s, cz), (cx - s, cy, cz), (cx, cy, cz - s),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx, cy - s, cz), (cx, cy, cz - s), (cx + s, cy, cz),
    ], diff.$1, diff.$2, diff.$3);

    return solid;
  }

  _Solid3D _buildDodecahedron(double cx, double cy, double cz, double s) {
    final solid = _Solid3D();
    const diff = Light1Demo._dodecaDiffuse;

    const theta1Frac = 0.4;
    const theta2Frac = 0.8;
    final t1 = pi * theta1Frac;
    final t2 = pi * theta2Frac;
    final s1 = sin(t1);
    final c1 = cos(t1);
    final s2 = sin(t2);
    final c2 = cos(t2);

    final mVal = 1 - (2 - 2 * c1 - 4 * s1 * s1) / (2 * c1 - 2);
    final nVal =
        sqrt((2 - 2 * c1) - mVal * mVal) * (1 + (1 - c2) / (c1 - c2));
    final r = 2 / nVal * s;
    final a = r * s1;
    final b = r * s2;
    final c = r * c1;
    final d = r * c2;

    final xVal =
        (r * r * (2 - 2 * c1) - 4 * a * a) / (2 * c - 2 * r);
    final yVal = sqrt(r * r * (2 - 2 * c1) - (r - xVal) * (r - xVal));
    final y2 = yVal * (1 - c2) / (c1 - c2);

    // Top face
    solid.addFace([
      (cx + c, cy + s, cz - a),
      (cx + d, cy + s, cz - b),
      (cx + d, cy + s, cz + b),
      (cx + c, cy + s, cz + a),
      (cx + r, cy + s, cz),
    ], diff.$1, diff.$2, diff.$3);

    // Top ring - 5 faces
    solid.addFace([
      (cx + c, cy + s, cz + a),
      (cx + xVal * c1, cy + s - yVal, cz + xVal * s1),
      (cx - xVal * c2, cy + s - y2, cz + xVal * s2),
      (cx + xVal, cy + s - yVal, cz),
      (cx + r, cy + s, cz),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx + c, cy + s, cz + a),
      (cx + d, cy + s, cz + b),
      (cx + xVal * c2, cy + s - yVal, cz + xVal * s2),
      (cx - xVal * c1, cy + s - y2, cz + xVal * s1),
      (cx + xVal * c1, cy + s - yVal, cz + xVal * s1),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx + d, cy + s, cz + b),
      (cx + d, cy + s, cz - b),
      (cx + xVal * c2, cy + s - yVal, cz - xVal * s2),
      (cx - xVal, cy + s - y2, cz),
      (cx + xVal * c2, cy + s - yVal, cz + xVal * s2),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx + d, cy + s, cz - b),
      (cx + c, cy + s, cz - a),
      (cx + xVal * c1, cy + s - yVal, cz - xVal * s1),
      (cx - xVal * c1, cy + s - y2, cz - xVal * s1),
      (cx + xVal * c2, cy + s - yVal, cz - xVal * s2),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx + c, cy + s, cz - a),
      (cx + r, cy + s, cz),
      (cx + xVal, cy + s - yVal, cz),
      (cx - xVal * c2, cy + s - y2, cz - xVal * s2),
      (cx + xVal * c1, cy + s - yVal, cz - xVal * s1),
    ], diff.$1, diff.$2, diff.$3);

    // Bottom ring - 5 faces
    solid.addFace([
      (cx - d, cy - s, cz - b),
      (cx - xVal * c2, cy + s - y2, cz - xVal * s2),
      (cx + xVal, cy + s - yVal, cz),
      (cx - xVal * c2, cy + s - y2, cz + xVal * s2),
      (cx - d, cy - s, cz + b),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx - d, cy - s, cz + b),
      (cx - xVal * c2, cy + s - y2, cz + xVal * s2),
      (cx + xVal * c1, cy + s - yVal, cz + xVal * s1),
      (cx - xVal * c1, cy + s - y2, cz + xVal * s1),
      (cx - c, cy - s, cz + a),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx - c, cy - s, cz + a),
      (cx - xVal * c1, cy + s - y2, cz + xVal * s1),
      (cx + xVal * c2, cy + s - yVal, cz + xVal * s2),
      (cx - xVal, cy + s - y2, cz),
      (cx - r, cy - s, cz),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx - r, cy - s, cz),
      (cx - xVal, cy + s - y2, cz),
      (cx + xVal * c2, cy + s - yVal, cz - xVal * s2),
      (cx - xVal * c1, cy + s - y2, cz - xVal * s1),
      (cx - c, cy - s, cz - a),
    ], diff.$1, diff.$2, diff.$3);
    solid.addFace([
      (cx - c, cy - s, cz - a),
      (cx - xVal * c1, cy + s - y2, cz - xVal * s1),
      (cx + xVal * c1, cy + s - yVal, cz - xVal * s1),
      (cx - xVal * c2, cy + s - y2, cz - xVal * s2),
      (cx - d, cy - s, cz - b),
    ], diff.$1, diff.$2, diff.$3);

    // Bottom face
    solid.addFace([
      (cx - d, cy - s, cz - b),
      (cx - d, cy - s, cz + b),
      (cx - c, cy - s, cz + a),
      (cx - r, cy - s, cz),
      (cx - c, cy - s, cz - a),
    ], diff.$1, diff.$2, diff.$3);

    return solid;
  }

  _Solid3D _buildIcosahedron(double cx, double cy, double cz, double s) {
    final solid = _Solid3D();
    const diff = Light1Demo._icosaDiffuse;

    const theta1Frac = 0.4;
    const theta2Frac = 0.8;
    final t1 = pi * theta1Frac;
    final t2 = pi * theta2Frac;
    final s1v = sin(t1);
    final c1v = cos(t1);
    final s2v = sin(t2);
    final c2v = cos(t2);
    final r = 2 /
        (2 * sqrt(1 - 2 * c1v) +
            sqrt(0.75 * (2 - 2 * c1v) - 2 * c2v - c2v * c2v - 1)) *
        s;
    final sLen = r * sqrt(2 - 2 * c1v);
    final h = s - sqrt(sLen * sLen - r * r);
    final a = r * s1v;
    final b = r * s2v;
    final c = r * c1v;
    final d = r * c2v;

    // Top 5
    solid.addFace([(cx, cy + s, cz), (cx + c, cy + h, cz + a), (cx + r, cy + h, cz)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx, cy + s, cz), (cx + r, cy + h, cz), (cx + c, cy + h, cz - a)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx, cy + s, cz), (cx + c, cy + h, cz - a), (cx + d, cy + h, cz - b)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx, cy + s, cz), (cx + d, cy + h, cz - b), (cx + d, cy + h, cz + b)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx, cy + s, cz), (cx + d, cy + h, cz + b), (cx + c, cy + h, cz + a)], diff.$1, diff.$2, diff.$3);

    // Upper middle 5
    solid.addFace([(cx + r, cy + h, cz), (cx + c, cy + h, cz + a), (cx - d, cy - h, cz + b)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx + c, cy + h, cz + a), (cx + d, cy + h, cz + b), (cx - c, cy - h, cz + a)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx + d, cy + h, cz + b), (cx + d, cy + h, cz - b), (cx - r, cy - h, cz)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx + d, cy + h, cz - b), (cx + c, cy + h, cz - a), (cx - c, cy - h, cz - a)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx + c, cy + h, cz - a), (cx + r, cy + h, cz), (cx - d, cy - h, cz - b)], diff.$1, diff.$2, diff.$3);

    // Lower middle 5
    solid.addFace([(cx + r, cy + h, cz), (cx - d, cy - h, cz + b), (cx - d, cy - h, cz - b)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx + c, cy + h, cz + a), (cx - c, cy - h, cz + a), (cx - d, cy - h, cz + b)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx + d, cy + h, cz + b), (cx - r, cy - h, cz), (cx - c, cy - h, cz + a)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx + d, cy + h, cz - b), (cx - c, cy - h, cz - a), (cx - r, cy - h, cz)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx + c, cy + h, cz - a), (cx - d, cy - h, cz - b), (cx - c, cy - h, cz - a)], diff.$1, diff.$2, diff.$3);

    // Bottom 5
    solid.addFace([(cx, cy - s, cz), (cx - d, cy - h, cz + b), (cx - c, cy - h, cz + a)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx, cy - s, cz), (cx - c, cy - h, cz + a), (cx - r, cy - h, cz)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx, cy - s, cz), (cx - r, cy - h, cz), (cx - c, cy - h, cz - a)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx, cy - s, cz), (cx - c, cy - h, cz - a), (cx - d, cy - h, cz - b)], diff.$1, diff.$2, diff.$3);
    solid.addFace([(cx, cy - s, cz), (cx - d, cy - h, cz - b), (cx - d, cy - h, cz + b)], diff.$1, diff.$2, diff.$3);

    return solid;
  }

  _Solid3D _buildSphere(
    double cx,
    double cy,
    double cz,
    double radius,
    int numH,
    int numV,
  ) {
    final solid = _Solid3D();
    const diff = Light1Demo._sphereDiffuse;
    final dTheta = 2 * pi / numH;
    final dPhi = pi / numV;

    var theta1 = 0.0;
    for (var t = 0; t < numH; t++) {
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
          solid.addFace([
            (cx + x11, cy + y11, cz + z11),
            (cx + x12, cy + y12, cz + z12),
            (cx + x22, cy + y22, cz + z22),
          ], diff.$1, diff.$2, diff.$3);
        } else if (p == numV - 1) {
          // Top triangle
          solid.addFace([
            (cx + x11, cy + y11, cz + z11),
            (cx + x12, cy + y12, cz + z12),
            (cx + x21, cy + y21, cz + z21),
          ], diff.$1, diff.$2, diff.$3);
        } else {
          // Middle quad
          solid.addFace([
            (cx + x11, cy + y11, cz + z11),
            (cx + x12, cy + y12, cz + z12),
            (cx + x22, cy + y22, cz + z22),
            (cx + x21, cy + y21, cz + z21),
          ], diff.$1, diff.$2, diff.$3);
        }

        x11 = x12;
        y11 = y12;
        z11 = z12;
        x21 = x22;
        y21 = y22;
        z21 = z22;
        phi1 = phi2;
      }
      theta1 = theta2;
    }

    return solid;
  }

  List<_Solid3D> _buildStellateOctahedron() {
    const s = Light1Demo._stellateScale;
    const diff = Light1Demo._stellateDiffuse;

    // 8 faces of the stellate octahedron, each is a tetrahedron-like pyramid
    // built from one face of an octahedron extruded outward.
    final faces = <(double, double, double, double, double, double, double, double, double)>[
      (0, s, 0, 0, 0, s, s, 0, 0),
      (0, s, 0, s, 0, 0, 0, 0, -s),
      (0, s, 0, 0, 0, -s, -s, 0, 0),
      (0, s, 0, -s, 0, 0, 0, 0, s),
      (0, -s, 0, s, 0, 0, 0, 0, s),
      (0, -s, 0, 0, 0, -s, s, 0, 0),
      (0, -s, 0, -s, 0, 0, 0, 0, -s),
      (0, -s, 0, 0, 0, s, -s, 0, 0),
    ];

    final solids = <_Solid3D>[];
    for (final f in faces) {
      final solid = _Solid3D()..isConvex = false;

      // Build stellate pyramid from the 3 base points.
      final x1 = f.$1, y1 = f.$2, z1 = f.$3;
      final x2 = f.$4, y2 = f.$5, z2 = f.$6;
      final x3 = f.$7, y3 = f.$8, z3 = f.$9;

      // Centre of the triangle
      final cx0 = (x1 + x2 + x3) / 3;
      final cy0 = (y1 + y2 + y3) / 3;
      final cz0 = (z1 + z2 + z3) / 3;

      // Normal via cross product
      final ax = x2 - x1, ay = y2 - y1, az = z2 - z1;
      final bx = x3 - x2, by = y3 - y2, bz = z3 - z2;
      var nx = ay * bz - az * by;
      var ny = az * bx - ax * bz;
      var nz = ax * by - ay * bx;
      final nLen = sqrt(nx * nx + ny * ny + nz * nz);
      if (nLen > 0) {
        nx = nx / nLen * s;
        ny = ny / nLen * s;
        nz = nz / nLen * s;
      }

      // Apex point
      final px = cx0 + nx, py = cy0 + ny, pz = cz0 + nz;

      // Three triangular faces of the pyramid
      solid.addFace([
        (x1, y1, z1), (x2, y2, z2), (px, py, pz),
      ], diff.$1, diff.$2, diff.$3);
      solid.addFace([
        (x2, y2, z2), (x3, y3, z3), (px, py, pz),
      ], diff.$1, diff.$2, diff.$3);
      solid.addFace([
        (x3, y3, z3), (x1, y1, z1), (px, py, pz),
      ], diff.$1, diff.$2, diff.$3);

      solids.add(solid);
    }

    return solids;
  }
}
