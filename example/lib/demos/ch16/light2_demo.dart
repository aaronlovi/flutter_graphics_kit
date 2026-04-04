import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch16/Light2.frm — 3D solid rendering with diffuse
/// and ambient lighting from multiple colored light sources. Demonstrates
/// backface culling, depth-sorted face painting, and the Lambertian (N dot L)
/// shading model applied to Platonic solids, spheres, and stellate octahedra.
class Light2Demo extends StatefulWidget {
  const Light2Demo({super.key});

  static const _title = 'Chapter 16: Lighting - Colored Light Sources';

  // --- Camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.05;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Lighting ---
  static const _ambientIntensity = 50;
  static const _lightIntensity = 200;

  // --- Drawing ---
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _lightCheckboxFontSize = 11.0;
  static const _sceneScaleFactor = 100.0;

  // --- Solid geometry ---
  static const _tetrahedronOffset = 0.5;
  static const _axisOffset = 0.75;
  static const _tetrahedronRadius = 0.4;
  static const _cubeRadius = 0.4;
  static const _cubeAxisOffset = 0.5;
  static const _octahedronRadius = 0.4;
  static const _dodecahedronRadius = 0.3;
  static const _icosahedronRadius = 0.4;
  static const _platonicTetraY = 0.6;
  static const _platonicCubeRadius = 0.6;
  static const _platonicOctaRadius = 0.5;
  static const _platonicDodecaRadius = 0.4;
  static const _platonicIcosaRadius = 0.5;
  static const _stellateScale = 0.75;
  static const _sphereRadius = 1.0;
  static const _coarseSphereSegments = 10;
  static const _mediumSphereSegments = 30;
  static const _fineSphereSegments = 100;

  @override
  State<Light2Demo> createState() => _Light2DemoState();
}

/// The 10 scene types available for display.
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

class _Light2DemoState extends State<Light2Demo> {
  double _eyeTheta = Light2Demo._defaultEyeTheta;
  double _eyePhi = Light2Demo._defaultEyePhi;
  _SceneType _scene = _SceneType.tetrahedra;
  bool _whiteLight = true;
  bool _redLight = false;
  bool _greenLight = false;
  bool _blueLight = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Light2Demo._title)),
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
    width: Light2Demo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLightSources(),
          const SizedBox(height: 12),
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

  Widget _buildLightSources() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Light Sources',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: CompactRadioGroup.defaultLabelFontSize,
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
    void Function(bool) onSet,
  ) => Padding(
    padding: CompactRadioGroup.defaultItemPadding,
    child: Row(
      children: [
        SizedBox(
          width: CompactRadioGroup.defaultIconSize,
          height: CompactRadioGroup.defaultIconSize,
          child: Checkbox(
            value: value,
            onChanged: (v) => setState(() => onSet(v ?? false)),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: Light2Demo._lightCheckboxFontSize,
          ),
        ),
      ],
    ),
  );

  Widget _buildHint() => const Text(
    'Arrow keys rotate.\nDrag to orbit.',
    style: TextStyle(
      fontSize: Light2Demo._hintFontSize,
      color: Light2Demo._hintColor,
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
          eyeR: Light2Demo._defaultEyeR,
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
        _eyeTheta -= Light2Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _eyeTheta += Light2Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _eyePhi -= Light2Demo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _eyePhi += Light2Demo._keyRotateStep;
      }
    });
  }

  void _handleDrag(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * Light2Demo._dragSensitivity;
      _eyePhi -= d.delta.dy * Light2Demo._dragSensitivity;
    });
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
    final solids = _buildScene();
    final lightSources = _buildLightSources();

    // Convert spherical eye position to Cartesian for culling.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    // Cull backfaces.
    for (final solid in solids) {
      solid.cull(eyeX, eyeY, eyeZ);
    }

    // Build the projection + pixel-space transform.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );
    final scaleM = Matrix4x4.scale(
      Light2Demo._sceneScaleFactor,
      -Light2Demo._sceneScaleFactor,
      1,
    );
    final translateM = Matrix4x4.translate(
      size.width / 2,
      size.height / 2,
      0,
    );
    final viewTransform = projector * scaleM * translateM;

    // Transform all face vertices and clip behind eye.
    for (final solid in solids) {
      solid.applyTransform(viewTransform);
      solid.clipEye(eyeR);
    }

    // Depth-sort solids back-to-front.
    _sortSolids(solids);

    // Draw each solid's visible faces.
    for (final solid in solids) {
      solid.draw(canvas, lightSources, Light2Demo._ambientIntensity);
    }
  }

  @override
  bool shouldRepaint(covariant _LitSolidPainter old) =>
      old.scene != scene ||
      old.eyeTheta != eyeTheta ||
      old.eyePhi != eyePhi ||
      old.whiteLight != whiteLight ||
      old.redLight != redLight ||
      old.greenLight != greenLight ||
      old.blueLight != blueLight;

  // ---------------------------------------------------------------------------
  // Light sources
  // ---------------------------------------------------------------------------

  List<_LightSource> _buildLightSources() {
    final lights = <_LightSource>[];
    const i = Light2Demo._lightIntensity;
    if (whiteLight) lights.add(_LightSource(-300, 500, 1000, i, i, i));
    if (redLight) lights.add(_LightSource(-200, 200, 1000, i, 0, 0));
    if (greenLight) lights.add(_LightSource(300, -500, 300, 0, i, 0));
    if (blueLight) lights.add(_LightSource(1000, 300, -300, 0, 0, i));
    return lights;
  }

  // ---------------------------------------------------------------------------
  // Scene construction
  // ---------------------------------------------------------------------------

  List<_Solid> _buildScene() {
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
        return [_buildSphere(0, 0, 0, Light2Demo._sphereRadius,
            Light2Demo._coarseSphereSegments,
            Light2Demo._coarseSphereSegments)];
      case _SceneType.mediumSphere:
        return [_buildSphere(0, 0, 0, Light2Demo._sphereRadius,
            Light2Demo._mediumSphereSegments,
            Light2Demo._mediumSphereSegments)];
      case _SceneType.fineSphere:
        return [_buildSphere(0, 0, 0, Light2Demo._sphereRadius,
            Light2Demo._fineSphereSegments,
            Light2Demo._fineSphereSegments)];
    }
  }

  List<_Solid> _buildTetrahedra() {
    const r = Light2Demo._tetrahedronRadius;
    const o = Light2Demo._axisOffset;
    const y = Light2Demo._tetrahedronOffset;
    return [
      _buildTetrahedron(o, y, 0, r),
      _buildTetrahedron(0, y + o, 0, r),
      _buildTetrahedron(0, y, o, r),
      _buildTetrahedron(-o, y, 0, r),
      _buildTetrahedron(0, y - o, 0, r),
      _buildTetrahedron(0, y, -o, r),
    ];
  }

  List<_Solid> _buildCubes() {
    const r = Light2Demo._cubeRadius;
    const o = Light2Demo._cubeAxisOffset;
    return [
      _buildCube(o, o, o, r),
      _buildCube(o, o, -o, r),
      _buildCube(o, -o, o, r),
      _buildCube(-o, o, o, r),
      _buildCube(o, -o, -o, r),
      _buildCube(-o, o, -o, r),
      _buildCube(-o, -o, o, r),
      _buildCube(-o, -o, -o, r),
    ];
  }

  List<_Solid> _buildOctahedra() {
    const r = Light2Demo._octahedronRadius;
    const o = Light2Demo._axisOffset;
    return [
      _buildOctahedron(o, 0, 0, r),
      _buildOctahedron(0, o, 0, r),
      _buildOctahedron(0, 0, o, r),
      _buildOctahedron(-o, 0, 0, r),
      _buildOctahedron(0, -o, 0, r),
      _buildOctahedron(0, 0, -o, r),
    ];
  }

  List<_Solid> _buildDodecahedra() {
    const r = Light2Demo._dodecahedronRadius;
    const o = Light2Demo._axisOffset;
    return [
      _buildDodecahedron(o, 0, 0, r),
      _buildDodecahedron(0, o, 0, r),
      _buildDodecahedron(0, 0, o, r),
      _buildDodecahedron(-o, 0, 0, r),
      _buildDodecahedron(0, -o, 0, r),
      _buildDodecahedron(0, 0, -o, r),
    ];
  }

  List<_Solid> _buildIcosahedra() {
    const r = Light2Demo._icosahedronRadius;
    const o = Light2Demo._axisOffset;
    return [
      _buildIcosahedron(o, 0, 0, r),
      _buildIcosahedron(0, o, 0, r),
      _buildIcosahedron(0, 0, o, r),
      _buildIcosahedron(-o, 0, 0, r),
      _buildIcosahedron(0, -o, 0, r),
      _buildIcosahedron(0, 0, -o, r),
    ];
  }

  List<_Solid> _buildPlatonicSolids() => [
    _buildTetrahedron(
        0, Light2Demo._platonicTetraY + Light2Demo._axisOffset, 0,
        Light2Demo._tetrahedronRadius),
    _buildCube(Light2Demo._axisOffset, 0, 0, Light2Demo._platonicCubeRadius),
    _buildOctahedron(
        0, 0, Light2Demo._axisOffset, Light2Demo._platonicOctaRadius),
    _buildDodecahedron(
        -Light2Demo._axisOffset, 0, 0, Light2Demo._platonicDodecaRadius),
    _buildIcosahedron(
        0, 0, -Light2Demo._axisOffset, Light2Demo._platonicIcosaRadius),
  ];

  // ---------------------------------------------------------------------------
  // Stellate octahedron — 8 triangular pyramids
  // ---------------------------------------------------------------------------

  List<_Solid> _buildStellateOctahedron() {
    const s = Light2Demo._stellateScale;
    const diffuse = (r: 1.0, g: 0.5, b: 1.0);
    const ambient = (r: 1.0, g: 0.5, b: 1.0);

    // The 8 stellate pyramids over the 8 faces of an octahedron formed by
    // vertices at (+-s, 0, 0), (0, +-s, 0), (0, 0, +-s).
    final configs = [
      [(0.0, s, 0.0), (0.0, 0.0, s), (s, 0.0, 0.0)],
      [(0.0, s, 0.0), (s, 0.0, 0.0), (0.0, 0.0, -s)],
      [(0.0, s, 0.0), (0.0, 0.0, -s), (-s, 0.0, 0.0)],
      [(0.0, s, 0.0), (-s, 0.0, 0.0), (0.0, 0.0, s)],
      [(0.0, -s, 0.0), (s, 0.0, 0.0), (0.0, 0.0, s)],
      [(0.0, -s, 0.0), (0.0, 0.0, -s), (s, 0.0, 0.0)],
      [(0.0, -s, 0.0), (-s, 0.0, 0.0), (0.0, 0.0, -s)],
      [(0.0, -s, 0.0), (0.0, 0.0, s), (-s, 0.0, 0.0)],
    ];

    return configs.map((vertices) {
      final solid = _Solid(isConvex: false);
      _stellate(solid, s, vertices);
      solid.setDiffuseCoefficients(diffuse.r, diffuse.g, diffuse.b);
      solid.setAmbientCoefficients(ambient.r, ambient.g, ambient.b);
      return solid;
    }).toList();
  }

  /// Creates a stellate pyramid over a triangular base: computes the centroid
  /// and outward normal of the base, offsets the apex along the normal by [h],
  /// and adds 3 triangular faces.
  void _stellate(
    _Solid solid,
    double h,
    List<(double, double, double)> vertices,
  ) {
    final n = vertices.length;
    // Centroid of the polygon.
    var cx = 0.0, cy = 0.0, cz = 0.0;
    for (final (x, y, z) in vertices) {
      cx += x;
      cy += y;
      cz += z;
    }
    cx /= n;
    cy /= n;
    cz /= n;

    // Normal via cross product of first two edges.
    final (x1, y1, z1) = vertices[0];
    final (x2, y2, z2) = vertices[1];
    final (x3, y3, z3) = vertices[2];
    final ax = x2 - x1, ay = y2 - y1, az = z2 - z1;
    final bx = x3 - x2, by = y3 - y2, bz = z3 - z2;
    var nx = ay * bz - az * by;
    var ny = az * bx - ax * bz;
    var nz = ax * by - ay * bx;
    final len = sqrt(nx * nx + ny * ny + nz * nz);
    if (len > 0) {
      nx = nx / len * h;
      ny = ny / len * h;
      nz = nz / len * h;
    }

    // Apex point.
    final apexX = cx + nx, apexY = cy + ny, apexZ = cz + nz;

    // Build fan of triangular faces from the last vertex around to the first.
    var (px, py, pz) = vertices[n - 1];
    for (var i = 0; i < n; i++) {
      final (qx, qy, qz) = vertices[i];
      solid.addFace([
        (px, py, pz),
        (qx, qy, qz),
        (apexX, apexY, apexZ),
      ]);
      px = qx;
      py = qy;
      pz = qz;
    }
  }

  // ---------------------------------------------------------------------------
  // Depth sorting
  // ---------------------------------------------------------------------------

  void _sortSolids(List<_Solid> solids) {
    // Compute zMax for each solid.
    for (final solid in solids) {
      solid.computeZmax();
    }
    // Sort back-to-front (smallest zMax first).
    solids.sort((a, b) => a.zMax.compareTo(b.zMax));
  }

  // ---------------------------------------------------------------------------
  // Primitive builders
  // ---------------------------------------------------------------------------

  _Solid _buildTetrahedron(
      double cx, double cy, double cz, double s) {
    final ss = sqrt(6) * s;
    final a = ss / sqrt(3);
    final b = -a / 2;
    final c = a * sqrt(2) - 1;
    final d = ss / 2;

    final solid = _Solid(isConvex: true);
    solid.addFace([
      (cx, cy + c, cz),
      (cx + a, cy - 1, cz),
      (cx + b, cy - 1, cz - d),
    ]);
    solid.addFace([
      (cx, cy + c, cz),
      (cx + b, cy - 1, cz - d),
      (cx + b, cy - 1, cz + d),
    ]);
    solid.addFace([
      (cx, cy + c, cz),
      (cx + b, cy - 1, cz + d),
      (cx + a, cy - 1, cz),
    ]);
    solid.addFace([
      (cx + a, cy - 1, cz),
      (cx + b, cy - 1, cz + d),
      (cx + b, cy - 1, cz - d),
    ]);
    solid.setDiffuseCoefficients(1, 0.5, 0.5);
    solid.setAmbientCoefficients(1, 0.5, 0.5);
    return solid;
  }

  _Solid _buildCube(double cx, double cy, double cz, double s) {
    final h = s / 2;
    final solid = _Solid(isConvex: true);

    // Top.
    solid.addFace([
      (cx + h, cy + h, cz + h),
      (cx + h, cy + h, cz - h),
      (cx - h, cy + h, cz - h),
      (cx - h, cy + h, cz + h),
    ]);
    // +X side.
    solid.addFace([
      (cx + h, cy + h, cz + h),
      (cx + h, cy - h, cz + h),
      (cx + h, cy - h, cz - h),
      (cx + h, cy + h, cz - h),
    ]);
    // +Z side.
    solid.addFace([
      (cx + h, cy + h, cz + h),
      (cx - h, cy + h, cz + h),
      (cx - h, cy - h, cz + h),
      (cx + h, cy - h, cz + h),
    ]);
    // -X side.
    solid.addFace([
      (cx - h, cy - h, cz - h),
      (cx - h, cy - h, cz + h),
      (cx - h, cy + h, cz + h),
      (cx - h, cy + h, cz - h),
    ]);
    // -Z side.
    solid.addFace([
      (cx - h, cy - h, cz - h),
      (cx - h, cy + h, cz - h),
      (cx + h, cy + h, cz - h),
      (cx + h, cy - h, cz - h),
    ]);
    // Bottom.
    solid.addFace([
      (cx - h, cy - h, cz - h),
      (cx + h, cy - h, cz - h),
      (cx + h, cy - h, cz + h),
      (cx - h, cy - h, cz + h),
    ]);
    solid.setDiffuseCoefficients(0.5, 1, 0.5);
    solid.setAmbientCoefficients(0.5, 1, 0.5);
    return solid;
  }

  _Solid _buildOctahedron(double cx, double cy, double cz, double s) {
    final solid = _Solid(isConvex: true);

    // Top 4 faces.
    solid.addFace([(cx, cy + s, cz), (cx + s, cy, cz), (cx, cy, cz - s)]);
    solid.addFace([(cx, cy + s, cz), (cx, cy, cz - s), (cx - s, cy, cz)]);
    solid.addFace([(cx, cy + s, cz), (cx - s, cy, cz), (cx, cy, cz + s)]);
    solid.addFace([(cx, cy + s, cz), (cx, cy, cz + s), (cx + s, cy, cz)]);

    // Bottom 4 faces.
    solid.addFace([(cx, cy - s, cz), (cx + s, cy, cz), (cx, cy, cz + s)]);
    solid.addFace([(cx, cy - s, cz), (cx, cy, cz + s), (cx - s, cy, cz)]);
    solid.addFace([(cx, cy - s, cz), (cx - s, cy, cz), (cx, cy, cz - s)]);
    solid.addFace([(cx, cy - s, cz), (cx, cy, cz - s), (cx + s, cy, cz)]);

    solid.setDiffuseCoefficients(0.5, 0.5, 1);
    solid.setAmbientCoefficients(0.5, 0.5, 1);
    return solid;
  }

  _Solid _buildDodecahedron(double cx, double cy, double cz, double s) {
    final t1 = pi * 0.4;
    final t2 = pi * 0.8;
    final s1 = sin(t1), c1 = cos(t1);
    final s2 = sin(t2), c2 = cos(t2);

    final mVal = 1 - (2 - 2 * c1 - 4 * s1 * s1) / (2 * c1 - 2);
    final nVal =
        sqrt((2 - 2 * c1) - mVal * mVal) * (1 + (1 - c2) / (c1 - c2));
    final r = 2 / nVal * s;
    final sLen = r * sqrt(2 - 2 * c1);
    final a = r * s1, b = r * s2;
    final c = r * c1, d = r * c2;

    final xVal = (r * r * (2 - 2 * c1) - 4 * a * a) / (2 * c - 2 * r);
    final yVal = sqrt(sLen * sLen - (r - xVal) * (r - xVal));
    final y2 = yVal * (1 - c2) / (c1 - c2);

    final solid = _Solid(isConvex: true);

    // Top cap.
    solid.addFace([
      (cx + c, cy + s, cz - a),
      (cx + d, cy + s, cz - b),
      (cx + d, cy + s, cz + b),
      (cx + c, cy + s, cz + a),
      (cx + r, cy + s, cz),
    ]);
    // 5 upper side faces.
    solid.addFace([
      (cx + c, cy + s, cz + a),
      (cx + xVal * c1, cy + s - yVal, cz + xVal * s1),
      (cx - xVal * c2, cy + s - y2, cz + xVal * s2),
      (cx + xVal, cy + s - yVal, cz),
      (cx + r, cy + s, cz),
    ]);
    solid.addFace([
      (cx + c, cy + s, cz + a),
      (cx + d, cy + s, cz + b),
      (cx + xVal * c2, cy + s - yVal, cz + xVal * s2),
      (cx - xVal * c1, cy + s - y2, cz + xVal * s1),
      (cx + xVal * c1, cy + s - yVal, cz + xVal * s1),
    ]);
    solid.addFace([
      (cx + d, cy + s, cz + b),
      (cx + d, cy + s, cz - b),
      (cx + xVal * c2, cy + s - yVal, cz - xVal * s2),
      (cx - xVal, cy + s - y2, cz),
      (cx + xVal * c2, cy + s - yVal, cz + xVal * s2),
    ]);
    solid.addFace([
      (cx + d, cy + s, cz - b),
      (cx + c, cy + s, cz - a),
      (cx + xVal * c1, cy + s - yVal, cz - xVal * s1),
      (cx - xVal * c1, cy + s - y2, cz - xVal * s1),
      (cx + xVal * c2, cy + s - yVal, cz - xVal * s2),
    ]);
    solid.addFace([
      (cx + c, cy + s, cz - a),
      (cx + r, cy + s, cz),
      (cx + xVal, cy + s - yVal, cz),
      (cx - xVal * c2, cy + s - y2, cz - xVal * s2),
      (cx + xVal * c1, cy + s - yVal, cz - xVal * s1),
    ]);

    // 5 lower side faces.
    solid.addFace([
      (cx - d, cy - s, cz - b),
      (cx - xVal * c2, cy + s - y2, cz - xVal * s2),
      (cx + xVal, cy + s - yVal, cz),
      (cx - xVal * c2, cy + s - y2, cz + xVal * s2),
      (cx - d, cy - s, cz + b),
    ]);
    solid.addFace([
      (cx - d, cy - s, cz + b),
      (cx - xVal * c2, cy + s - y2, cz + xVal * s2),
      (cx + xVal * c1, cy + s - yVal, cz + xVal * s1),
      (cx - xVal * c1, cy + s - y2, cz + xVal * s1),
      (cx - c, cy - s, cz + a),
    ]);
    solid.addFace([
      (cx - c, cy - s, cz + a),
      (cx - xVal * c1, cy + s - y2, cz + xVal * s1),
      (cx + xVal * c2, cy + s - yVal, cz + xVal * s2),
      (cx - xVal, cy + s - y2, cz),
      (cx - r, cy - s, cz),
    ]);
    solid.addFace([
      (cx - r, cy - s, cz),
      (cx - xVal, cy + s - y2, cz),
      (cx + xVal * c2, cy + s - yVal, cz - xVal * s2),
      (cx - xVal * c1, cy + s - y2, cz - xVal * s1),
      (cx - c, cy - s, cz - a),
    ]);
    solid.addFace([
      (cx - c, cy - s, cz - a),
      (cx - xVal * c1, cy + s - y2, cz - xVal * s1),
      (cx + xVal * c1, cy + s - yVal, cz - xVal * s1),
      (cx - xVal * c2, cy + s - y2, cz - xVal * s2),
      (cx - d, cy - s, cz - b),
    ]);
    // Bottom cap.
    solid.addFace([
      (cx - d, cy - s, cz - b),
      (cx - d, cy - s, cz + b),
      (cx - c, cy - s, cz + a),
      (cx - r, cy - s, cz),
      (cx - c, cy - s, cz - a),
    ]);

    solid.setDiffuseCoefficients(1, 1, 0.5);
    solid.setAmbientCoefficients(1, 1, 0.5);
    return solid;
  }

  _Solid _buildIcosahedron(double cx, double cy, double cz, double s) {
    final t1 = pi * 0.4;
    final t2 = pi * 0.8;
    final s1 = sin(t1), c1 = cos(t1);
    final s2 = sin(t2), c2 = cos(t2);
    final r = 2 /
        (2 * sqrt(1 - 2 * c1) +
            sqrt(3 / 4 * (2 - 2 * c1) - 2 * c2 - c2 * c2 - 1)) *
        s;
    final sLen = r * sqrt(2 - 2 * c1);
    final h = s - sqrt(sLen * sLen - r * r);
    final a = r * s1, b = r * s2;
    final c = r * c1, d = r * c2;

    final solid = _Solid(isConvex: true);

    // Top 5 faces.
    solid.addFace([(cx, cy + s, cz), (cx + c, cy + h, cz + a), (cx + r, cy + h, cz)]);
    solid.addFace([(cx, cy + s, cz), (cx + r, cy + h, cz), (cx + c, cy + h, cz - a)]);
    solid.addFace([(cx, cy + s, cz), (cx + c, cy + h, cz - a), (cx + d, cy + h, cz - b)]);
    solid.addFace([(cx, cy + s, cz), (cx + d, cy + h, cz - b), (cx + d, cy + h, cz + b)]);
    solid.addFace([(cx, cy + s, cz), (cx + d, cy + h, cz + b), (cx + c, cy + h, cz + a)]);

    // Upper middle 5 faces.
    solid.addFace([(cx + r, cy + h, cz), (cx + c, cy + h, cz + a), (cx - d, cy - h, cz + b)]);
    solid.addFace([(cx + c, cy + h, cz + a), (cx + d, cy + h, cz + b), (cx - c, cy - h, cz + a)]);
    solid.addFace([(cx + d, cy + h, cz + b), (cx + d, cy + h, cz - b), (cx - r, cy - h, cz)]);
    solid.addFace([(cx + d, cy + h, cz - b), (cx + c, cy + h, cz - a), (cx - c, cy - h, cz - a)]);
    solid.addFace([(cx + c, cy + h, cz - a), (cx + r, cy + h, cz), (cx - d, cy - h, cz - b)]);

    // Lower middle 5 faces.
    solid.addFace([(cx + r, cy + h, cz), (cx - d, cy - h, cz + b), (cx - d, cy - h, cz - b)]);
    solid.addFace([(cx + c, cy + h, cz + a), (cx - c, cy - h, cz + a), (cx - d, cy - h, cz + b)]);
    solid.addFace([(cx + d, cy + h, cz + b), (cx - r, cy - h, cz), (cx - c, cy - h, cz + a)]);
    solid.addFace([(cx + d, cy + h, cz - b), (cx - c, cy - h, cz - a), (cx - r, cy - h, cz)]);
    solid.addFace([(cx + c, cy + h, cz - a), (cx - d, cy - h, cz - b), (cx - c, cy - h, cz - a)]);

    // Bottom 5 faces.
    solid.addFace([(cx, cy - s, cz), (cx - d, cy - h, cz + b), (cx - c, cy - h, cz + a)]);
    solid.addFace([(cx, cy - s, cz), (cx - c, cy - h, cz + a), (cx - r, cy - h, cz)]);
    solid.addFace([(cx, cy - s, cz), (cx - r, cy - h, cz), (cx - c, cy - h, cz - a)]);
    solid.addFace([(cx, cy - s, cz), (cx - c, cy - h, cz - a), (cx - d, cy - h, cz - b)]);
    solid.addFace([(cx, cy - s, cz), (cx - d, cy - h, cz - b), (cx - d, cy - h, cz + b)]);

    solid.setDiffuseCoefficients(0.5, 1, 1);
    solid.setAmbientCoefficients(0.5, 1, 1);
    return solid;
  }

  _Solid _buildSphere(
    double cx,
    double cy,
    double cz,
    double radius,
    int numHorizontal,
    int numVertical,
  ) {
    final solid = _Solid(isConvex: true);
    final dTheta = 2 * pi / numHorizontal;
    final dPhi = pi / numVertical;

    var theta1 = 0.0;
    for (var t = 0; t < numHorizontal; t++) {
      final theta2 = theta1 + dTheta;
      var phi1 = -pi / 2;
      var x11 = 0.0, y11 = -radius, z11 = 0.0;
      var x21 = 0.0, y21 = -radius, z21 = 0.0;

      for (var p = 0; p < numVertical; p++) {
        final phi2 = phi1 + dPhi;

        final y12 = radius * sin(phi2);
        final rr = radius * cos(phi2);
        final x12 = rr * cos(theta1);
        final z12 = rr * sin(theta1);
        final y22 = radius * sin(phi2);
        final x22 = rr * cos(theta2);
        final z22 = rr * sin(theta2);

        if (p == 0) {
          // Bottom triangle.
          solid.addFace([
            (cx + x11, cy + y11, cz + z11),
            (cx + x12, cy + y12, cz + z12),
            (cx + x22, cy + y22, cz + z22),
          ]);
        } else if (p == numVertical - 1) {
          // Top triangle.
          solid.addFace([
            (cx + x11, cy + y11, cz + z11),
            (cx + x12, cy + y12, cz + z12),
            (cx + x21, cy + y21, cz + z21),
          ]);
        } else {
          // Middle quad.
          solid.addFace([
            (cx + x11, cy + y11, cz + z11),
            (cx + x12, cy + y12, cz + z12),
            (cx + x22, cy + y22, cz + z22),
            (cx + x21, cy + y21, cz + z21),
          ]);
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

    solid.setDiffuseCoefficients(1, 1, 1);
    solid.setAmbientCoefficients(1, 1, 1);
    return solid;
  }
}

// =============================================================================
// 3D data structures for lit solid rendering
// =============================================================================

/// A point light source with position and RGB intensity.
class _LightSource {
  final double x, y, z;
  final int ir, ig, ib;

  const _LightSource(this.x, this.y, this.z, this.ir, this.ig, this.ib);
}

/// A 3D polygon face with original and transformed vertices, backface culling,
/// and Lambertian shading.
class _Face {
  static const _cullDotThreshold = -0.0001;
  static const _maxColorComponent = 255;

  final List<(double, double, double)> _original = [];
  final List<(double, double, double)> _transformed = [];

  bool isCulled = false;

  double diffuseKr = 1, diffuseKg = 1, diffuseKb = 1;
  double ambientKr = 1, ambientKg = 1, ambientKb = 1;

  void addPoint(double x, double y, double z) {
    _original.add((x, y, z));
    _transformed.add((x, y, z));
  }

  int get numPoints => _original.length;

  /// Applies a full 4x4 matrix transform to the original coordinates,
  /// storing the projected results in [_transformed].
  void applyTransform(Matrix4x4 matrix) {
    if (isCulled) return;
    for (var i = 0; i < _original.length; i++) {
      final (x, y, z) = _original[i];
      _transformed[i] = matrix.apply3d(x, y, z);
    }
  }

  /// Backface culling: marks this face as culled if its normal faces away
  /// from the eye at (ex, ey, ez).
  void cull(double ex, double ey, double ez) {
    final (nx, ny, nz) = _normalVector();
    final (ox, oy, oz) = _original[0];
    final ax = ox - ex, ay = oy - ey, az = oz - ez;
    isCulled = (ax * nx + ay * ny + az * nz > _cullDotThreshold);
  }

  /// Clips faces with any vertex behind the centre of projection.
  void clipEye(double r) {
    if (isCulled) return;
    for (final (_, _, z) in _transformed) {
      if (z >= r) {
        isCulled = true;
        return;
      }
    }
  }

  /// Returns the largest transformed Z value (for depth sorting).
  double get zMax {
    if (isCulled) return double.negativeInfinity;
    var maxZ = double.negativeInfinity;
    for (final (_, _, z) in _transformed) {
      if (z > maxZ) maxZ = z;
    }
    return maxZ;
  }

  /// Computes the face colour from diffuse (N dot L) and ambient lighting.
  Color surfaceColor(List<_LightSource> lights, int ambientIntensity) {
    final (nx, ny, nz) = _unitNormalVector();
    var r = 0.0, g = 0.0, b = 0.0;
    final (px, py, pz) = _original[0];

    for (final light in lights) {
      var lx = light.x - px, ly = light.y - py, lz = light.z - pz;
      final len = sqrt(lx * lx + ly * ly + lz * lz);
      if (len == 0) continue;
      lx /= len;
      ly /= len;
      lz /= len;

      final nDotL = nx * lx + ny * ly + nz * lz;
      if (nDotL > 0) {
        r += light.ir * diffuseKr * nDotL;
        g += light.ig * diffuseKg * nDotL;
        b += light.ib * diffuseKb * nDotL;
      }
    }

    // Add ambient term.
    r += ambientIntensity * ambientKr;
    g += ambientIntensity * ambientKg;
    b += ambientIntensity * ambientKb;

    return Color.fromARGB(
      _maxColorComponent,
      r.round().clamp(0, _maxColorComponent),
      g.round().clamp(0, _maxColorComponent),
      b.round().clamp(0, _maxColorComponent),
    );
  }

  /// Draws this face as a filled polygon on the canvas.
  void draw(Canvas canvas, List<_LightSource> lights, int ambientIntensity) {
    if (isCulled || numPoints < 3) return;

    final path = Path();
    final (x0, y0, _) = _transformed[0];
    path.moveTo(x0, y0);
    for (var i = 1; i < _transformed.length; i++) {
      final (x, y, _) = _transformed[i];
      path.lineTo(x, y);
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()..color = surfaceColor(lights, ambientIntensity),
    );
  }

  // --- Normal computation ---

  (double, double, double) _normalVector() {
    final (x1, y1, z1) = _original[0];
    final (x2, y2, z2) = _original[1];
    final (x3, y3, z3) = _original[2];
    final ax = x2 - x1, ay = y2 - y1, az = z2 - z1;
    final bx = x3 - x2, by = y3 - y2, bz = z3 - z2;
    return (ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx);
  }

  (double, double, double) _unitNormalVector() {
    final (nx, ny, nz) = _normalVector();
    final len = sqrt(nx * nx + ny * ny + nz * nz);
    if (len == 0) return (0, 0, 0);
    return (nx / len, ny / len, nz / len);
  }
}

/// A 3D solid composed of [_Face] polygons.
class _Solid {
  final List<_Face> faces = [];
  final bool isConvex;
  double zMax = double.negativeInfinity;

  _Solid({required this.isConvex});

  void addFace(List<(double, double, double)> vertices) {
    final face = _Face();
    for (final (x, y, z) in vertices) {
      face.addPoint(x, y, z);
    }
    faces.add(face);
  }

  void setDiffuseCoefficients(double kr, double kg, double kb) {
    for (final face in faces) {
      face.diffuseKr = kr;
      face.diffuseKg = kg;
      face.diffuseKb = kb;
    }
  }

  void setAmbientCoefficients(double kr, double kg, double kb) {
    for (final face in faces) {
      face.ambientKr = kr;
      face.ambientKg = kg;
      face.ambientKb = kb;
    }
  }

  void cull(double ex, double ey, double ez) {
    for (final face in faces) {
      face.isCulled = false;
      face.cull(ex, ey, ez);
    }
  }

  void applyTransform(Matrix4x4 matrix) {
    for (final face in faces) {
      face.applyTransform(matrix);
    }
  }

  void clipEye(double r) {
    for (final face in faces) {
      face.clipEye(r);
    }
  }

  void computeZmax() {
    zMax = double.negativeInfinity;
    for (final face in faces) {
      final fz = face.zMax;
      if (fz > zMax) zMax = fz;
    }
  }

  void draw(
      Canvas canvas, List<_LightSource> lights, int ambientIntensity) {
    for (final face in faces) {
      face.draw(canvas, lights, ambientIntensity);
    }
  }
}
