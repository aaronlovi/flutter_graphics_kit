import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch15/Depth1.frm -- demonstrates the painter's
/// algorithm (depth sorting) for hidden surface removal of 3D solids.
/// Users can select from several arrangements of Platonic solids, a stellate
/// octahedron, or a sphere, and toggle backface culling. Drag to rotate the
/// viewpoint.
class Depth1Demo extends StatefulWidget {
  const Depth1Demo({super.key});

  // --- Eye / projection defaults ---
  static const _initialEyeR = 10.0;
  static const _initialEyeTheta = 0.2 * pi;
  static const _initialEyePhi = 0.05 * pi;
  static const _dragSensitivity = 0.005;

  // --- Viewport scale (VB6 scales by 100, maps to ~2.6 range) ---
  static const _viewHalfExtent = 2.6;

  // --- Solid placement offsets ---
  static const _axisOffset = 0.75;
  static const _tetrahedronScale = 0.4;
  static const _tetrahedronYOffset = 0.5;
  static const _cubeScale = 0.4;
  static const _cubeOffset = 0.5;
  static const _octahedronScale = 0.4;
  static const _dodecahedronScale = 0.3;
  static const _icosahedronScale = 0.4;
  static const _platonicTetraY = 1.35;
  static const _platonicTetraScale = 0.4;
  static const _platonicCubeScale = 0.6;
  static const _platonicOctaScale = 0.5;
  static const _platonicDodecaScale = 0.4;
  static const _platonicIcosaScale = 0.5;
  static const _stellateScale = 0.75;
  static const _sphereRadius = 1.0;
  static const _sphereSlices = 10;
  static const _sphereStacks = 10;

  // --- Stroke width ---
  static const _strokeWidth = 1.0;

  // --- Face fill colour (VB6: RGB(0x80, 0xFF, 0xFF)) ---
  static const _fillColor = Color(0xFF80FFFF);
  static const _outlineColor = Color(0xFF000000);
  static const _wireframeColor = Color(0xFF000000);

  // --- Layout ---
  static const _canvasFlex = 3;
  static const _controlsFlex = 1;
  static const _hintFontSize = 12.0;

  @override
  State<Depth1Demo> createState() => _Depth1DemoState();
}

// ---------------------------------------------------------------------------
// Shape selection
// ---------------------------------------------------------------------------

enum _ShapeChoice {
  tetrahedra('6 Tetrahedra'),
  cubes('8 Cubes'),
  octahedra('6 Octahedra'),
  dodecahedra('6 Dodecahedra'),
  icosahedra('6 Icosahedra'),
  platonicSolids('Platonic Solids'),
  stellateOctahedron('Stellate Octahedron'),
  sphere('Sphere');

  const _ShapeChoice(this.label);
  final String label;
}

// ---------------------------------------------------------------------------
// 3D face data
// ---------------------------------------------------------------------------

/// A polygonal face in 3D, defined by an ordered list of vertices.
class _Face3D {
  final List<(double, double, double)> vertices;

  const _Face3D(this.vertices);

  /// Computes the face normal using the cross product of the first two edges.
  /// Returns a unit-length normal, or (0,0,0) for degenerate faces.
  (double, double, double) get normal {
    if (vertices.length < 3) return (0, 0, 0);
    final (x0, y0, z0) = vertices[0];
    final (x1, y1, z1) = vertices[1];
    final (x2, y2, z2) = vertices[2];
    final ax = x1 - x0;
    final ay = y1 - y0;
    final az = z1 - z0;
    final bx = x2 - x0;
    final by = y2 - y0;
    final bz = z2 - z0;
    final nx = ay * bz - az * by;
    final ny = az * bx - ax * bz;
    final nz = ax * by - ay * bx;
    final len = sqrt(nx * nx + ny * ny + nz * nz);
    if (len == 0) return (0, 0, 0);
    return (nx / len, ny / len, nz / len);
  }

  /// Returns the maximum Z value after transformation (for depth sorting).
  double zMax(Matrix4x4 transform) {
    var maxZ = double.negativeInfinity;
    for (final (x, y, z) in vertices) {
      final (_, _, tz) = transform.apply3d(x, y, z);
      if (tz > maxZ) maxZ = tz;
    }
    return maxZ;
  }

  /// Centre of the face (average of vertices).
  (double, double, double) get centre {
    var cx = 0.0;
    var cy = 0.0;
    var cz = 0.0;
    for (final (x, y, z) in vertices) {
      cx += x;
      cy += y;
      cz += z;
    }
    final n = vertices.length.toDouble();
    return (cx / n, cy / n, cz / n);
  }
}

/// A solid composed of polygonal faces.
class _Solid3D {
  final List<_Face3D> faces;

  const _Solid3D(this.faces);
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

class _Depth1DemoState extends State<Depth1Demo> {
  double _eyeTheta = Depth1Demo._initialEyeTheta;
  double _eyePhi = Depth1Demo._initialEyePhi;
  _ShapeChoice _shape = _ShapeChoice.tetrahedra;
  bool _removeBackfaces = true;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 15: Hidden Surfaces - Depth Sort'),
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    ),
    body: _buildBody(),
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: Depth1Demo._canvasFlex, child: _buildCanvas()),
        const SizedBox(width: 16),
        Expanded(flex: Depth1Demo._controlsFlex, child: _buildControls()),
      ],
    ),
  );

  Widget _buildCanvas() => AspectRatio(
    aspectRatio: 1.0,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: CustomPaint(
        size: Size.infinite,
        painter: _DepthSortPainter(
          eyeR: Depth1Demo._initialEyeR,
          eyeTheta: _eyeTheta,
          eyePhi: _eyePhi,
          shape: _shape,
          removeBackfaces: _removeBackfaces,
        ),
      ),
    ),
  );

  Widget _buildControls() => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildBackfaceCheckbox(),
        const SizedBox(height: 8),
        _buildShapeRadioGroup(),
        const SizedBox(height: 16),
        const Text(
          'Drag on the canvas to rotate the view.',
          style: TextStyle(
            fontSize: Depth1Demo._hintFontSize,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    ),
  );

  Widget _buildBackfaceCheckbox() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Checkbox(
        value: _removeBackfaces,
        onChanged: (v) => setState(() => _removeBackfaces = v ?? false),
      ),
      const Text('Remove Backfaces'),
    ],
  );

  Widget _buildShapeRadioGroup() => CompactRadioGroup<_ShapeChoice>(
    label: 'Shape',
    value: _shape,
    items: _ShapeChoice.values,
    nameOf: (c) => c.label,
    onChanged: (v) => setState(() => _shape = v),
  );

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * Depth1Demo._dragSensitivity;
      _eyePhi -= details.delta.dy * Depth1Demo._dragSensitivity;
    });
  }
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _DepthSortPainter extends CustomPainter {
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final _ShapeChoice shape;
  final bool removeBackfaces;

  _DepthSortPainter({
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.shape,
    required this.removeBackfaces,
  });

  static final _viewport = WorldViewport(
    const Rect.fromLTRB(
      -Depth1Demo._viewHalfExtent,
      -Depth1Demo._viewHalfExtent,
      Depth1Demo._viewHalfExtent,
      Depth1Demo._viewHalfExtent,
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final proj = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    final solids = _createSolids(shape);

    // Compute eye position in Cartesian coordinates for backface culling.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    // Collect all faces, optionally culling backfaces.
    final allFaces = <_Face3D>[];
    for (final solid in solids) {
      for (final face in solid.faces) {
        if (removeBackfaces) {
          if (_isFrontFacing(face, eyeX, eyeY, eyeZ)) {
            allFaces.add(face);
          }
        } else {
          allFaces.add(face);
        }
      }
    }

    if (removeBackfaces) {
      // Depth sort: farthest faces first (painter's algorithm).
      allFaces.sort((a, b) {
        final zA = a.zMax(proj);
        final zB = b.zMax(proj);
        return zA.compareTo(zB);
      });
    }

    // Draw faces.
    final fillPaint = Paint()..color = Depth1Demo._fillColor;
    final strokePaint = Paint()
      ..color = removeBackfaces
          ? Depth1Demo._outlineColor
          : Depth1Demo._wireframeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = Depth1Demo._strokeWidth;

    for (final face in allFaces) {
      final path = Path();
      var first = true;
      for (final (x, y, z) in face.vertices) {
        final (px, py) = proj.apply(x, y, z);
        final screenPt = _viewport.worldToScreen(Offset(px, py), size);
        if (first) {
          path.moveTo(screenPt.dx, screenPt.dy);
          first = false;
        } else {
          path.lineTo(screenPt.dx, screenPt.dy);
        }
      }
      path.close();

      if (removeBackfaces) {
        canvas.drawPath(path, fillPaint);
      }
      canvas.drawPath(path, strokePaint);
    }
  }

  /// Returns true if the face is front-facing relative to the eye position.
  bool _isFrontFacing(
    _Face3D face,
    double eyeX,
    double eyeY,
    double eyeZ,
  ) {
    final (nx, ny, nz) = face.normal;
    final (cx, cy, cz) = face.centre;
    // Vector from face centre to eye.
    final dx = eyeX - cx;
    final dy = eyeY - cy;
    final dz = eyeZ - cz;
    // Dot product > 0 means front-facing.
    return nx * dx + ny * dy + nz * dz > 0;
  }

  @override
  bool shouldRepaint(covariant _DepthSortPainter oldDelegate) =>
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi ||
      shape != oldDelegate.shape ||
      removeBackfaces != oldDelegate.removeBackfaces;
}

// ---------------------------------------------------------------------------
// Solid creation
// ---------------------------------------------------------------------------

List<_Solid3D> _createSolids(_ShapeChoice choice) {
  switch (choice) {
    case _ShapeChoice.tetrahedra:
      return _createTetrahedra();
    case _ShapeChoice.cubes:
      return _createCubes();
    case _ShapeChoice.octahedra:
      return _createOctahedra();
    case _ShapeChoice.dodecahedra:
      return _createDodecahedra();
    case _ShapeChoice.icosahedra:
      return _createIcosahedra();
    case _ShapeChoice.platonicSolids:
      return _createPlatonicSolids();
    case _ShapeChoice.stellateOctahedron:
      return _createStellateOctahedron();
    case _ShapeChoice.sphere:
      return _createSphere();
  }
}

// ---------------------------------------------------------------------------
// Tetrahedron
// ---------------------------------------------------------------------------

_Solid3D _makeTetrahedron(double cx, double cy, double cz, double scale) {
  final s = sqrt(6.0) * scale;
  final a = s / sqrt(3.0);
  final b = -a / 2;
  final c = a * sqrt(2.0) - 1;
  final d = s / 2;

  final v0 = (cx, cy + c, cz);
  final v1 = (cx + a, cy - 1, cz);
  final v2 = (cx + b, cy - 1, cz - d);
  final v3 = (cx + b, cy - 1, cz + d);

  return _Solid3D([
    _Face3D([v0, v1, v2]),
    _Face3D([v0, v2, v3]),
    _Face3D([v0, v3, v1]),
    _Face3D([v1, v3, v2]),
  ]);
}

List<_Solid3D> _createTetrahedra() {
  const s = Depth1Demo._tetrahedronScale;
  const o = Depth1Demo._axisOffset;
  const y = Depth1Demo._tetrahedronYOffset;
  return [
    _makeTetrahedron(o, y, 0, s),
    _makeTetrahedron(0, y + o, 0, s),
    _makeTetrahedron(0, y, o, s),
    _makeTetrahedron(-o, y, 0, s),
    _makeTetrahedron(0, y - o, 0, s),
    _makeTetrahedron(0, y, -o, s),
  ];
}

// ---------------------------------------------------------------------------
// Cube
// ---------------------------------------------------------------------------

_Solid3D _makeCube(double cx, double cy, double cz, double scale) {
  final h = scale / 2;
  // 8 vertices of the cube.
  final v = [
    (cx - h, cy - h, cz - h), // 0
    (cx + h, cy - h, cz - h), // 1
    (cx + h, cy + h, cz - h), // 2
    (cx - h, cy + h, cz - h), // 3
    (cx - h, cy - h, cz + h), // 4
    (cx + h, cy - h, cz + h), // 5
    (cx + h, cy + h, cz + h), // 6
    (cx - h, cy + h, cz + h), // 7
  ];

  return _Solid3D([
    // Top (y+)
    _Face3D([v[6], v[2], v[3], v[7]]),
    // Bottom (y-)
    _Face3D([v[0], v[1], v[5], v[4]]),
    // Front (z+)
    _Face3D([v[7], v[4], v[5], v[6]]),
    // Back (z-)
    _Face3D([v[2], v[1], v[0], v[3]]),
    // Right (x+)
    _Face3D([v[6], v[5], v[1], v[2]]),
    // Left (x-)
    _Face3D([v[3], v[0], v[4], v[7]]),
  ]);
}

List<_Solid3D> _createCubes() {
  const s = Depth1Demo._cubeScale;
  const o = Depth1Demo._cubeOffset;
  return [
    _makeCube(o, o, o, s),
    _makeCube(o, o, -o, s),
    _makeCube(o, -o, o, s),
    _makeCube(-o, o, o, s),
    _makeCube(o, -o, -o, s),
    _makeCube(-o, o, -o, s),
    _makeCube(-o, -o, o, s),
    _makeCube(-o, -o, -o, s),
  ];
}

// ---------------------------------------------------------------------------
// Octahedron
// ---------------------------------------------------------------------------

_Solid3D _makeOctahedron(double cx, double cy, double cz, double scale) {
  final top = (cx, cy + scale, cz);
  final bot = (cx, cy - scale, cz);
  final pX = (cx + scale, cy, cz);
  final nX = (cx - scale, cy, cz);
  final pZ = (cx, cy, cz + scale);
  final nZ = (cx, cy, cz - scale);

  return _Solid3D([
    // Top faces (winding outward).
    _Face3D([top, pX, nZ]),
    _Face3D([top, nZ, nX]),
    _Face3D([top, nX, pZ]),
    _Face3D([top, pZ, pX]),
    // Bottom faces.
    _Face3D([bot, pX, pZ]),
    _Face3D([bot, pZ, nX]),
    _Face3D([bot, nX, nZ]),
    _Face3D([bot, nZ, pX]),
  ]);
}

List<_Solid3D> _createOctahedra() {
  const s = Depth1Demo._octahedronScale;
  const o = Depth1Demo._axisOffset;
  return [
    _makeOctahedron(o, 0, 0, s),
    _makeOctahedron(0, o, 0, s),
    _makeOctahedron(0, 0, o, s),
    _makeOctahedron(-o, 0, 0, s),
    _makeOctahedron(0, -o, 0, s),
    _makeOctahedron(0, 0, -o, s),
  ];
}

// ---------------------------------------------------------------------------
// Dodecahedron
// ---------------------------------------------------------------------------

_Solid3D _makeDodecahedron(double cx, double cy, double cz, double scale) {
  const theta1 = pi * 0.4;
  const theta2 = pi * 0.8;
  final s1 = sin(theta1);
  final c1 = cos(theta1);
  final s2 = sin(theta2);
  final c2 = cos(theta2);

  final mVal = 1 - (2 - 2 * c1 - 4 * s1 * s1) / (2 * c1 - 2);
  final nVal =
      sqrt((2 - 2 * c1) - mVal * mVal) * (1 + (1 - c2) / (c1 - c2));
  final r = 2 / nVal * scale;
  final a = r * s1;
  final b = r * s2;
  final c = r * c1;
  final d = r * c2;

  final x = (r * r * (2 - 2 * c1) - 4 * a * a) / (2 * c - 2 * r);
  final sLen = r * sqrt(2 - 2 * c1);
  final y = sqrt(sLen * sLen - (r - x) * (r - x));
  final y2 = y * (1 - c2) / (c1 - c2);

  // Top pentagon.
  final topPent = [
    (cx + r, cy + scale, cz),
    (cx + c, cy + scale, cz + a),
    (cx + d, cy + scale, cz + b),
    (cx + d, cy + scale, cz - b),
    (cx + c, cy + scale, cz - a),
  ];

  // Upper ring.
  final upperRing = [
    (cx + x, cy + scale - y, cz),
    (cx + x * c1, cy + scale - y, cz + x * s1),
    (cx + x * c2, cy + scale - y, cz + x * s2),
    (cx + x * c2, cy + scale - y, cz - x * s2),
    (cx + x * c1, cy + scale - y, cz - x * s1),
  ];

  // Lower ring.
  final lowerRing = [
    (cx - x, cy + scale - y2, cz),
    (cx - x * c1, cy + scale - y2, cz + x * s1),
    (cx - x * c2, cy + scale - y2, cz + x * s2),
    (cx - x * c2, cy + scale - y2, cz - x * s2),
    (cx - x * c1, cy + scale - y2, cz - x * s1),
  ];

  // Bottom pentagon.
  final botPent = [
    (cx - r, cy - scale, cz),
    (cx - c, cy - scale, cz + a),
    (cx - d, cy - scale, cz + b),
    (cx - d, cy - scale, cz - b),
    (cx - c, cy - scale, cz - a),
  ];

  return _Solid3D([
    // Top face.
    _Face3D([topPent[0], topPent[4], topPent[3], topPent[2], topPent[1]]),
    // 5 upper side faces.
    _Face3D([topPent[0], topPent[1], upperRing[1], lowerRing[2], upperRing[0]]),
    _Face3D([topPent[1], topPent[2], upperRing[2], lowerRing[1], upperRing[1]]),
    _Face3D([topPent[2], topPent[3], upperRing[3], lowerRing[0], upperRing[2]]),
    _Face3D([topPent[3], topPent[4], upperRing[4], lowerRing[4], upperRing[3]]),
    _Face3D([topPent[4], topPent[0], upperRing[0], lowerRing[3], upperRing[4]]),
    // 5 lower side faces.
    _Face3D([botPent[2], lowerRing[2], upperRing[0], lowerRing[3], botPent[3]]),
    _Face3D([botPent[1], lowerRing[1], upperRing[1], lowerRing[2], botPent[2]]),
    _Face3D([botPent[0], lowerRing[0], upperRing[2], lowerRing[1], botPent[1]]),
    _Face3D([botPent[4], lowerRing[4], upperRing[3], lowerRing[0], botPent[0]]),
    _Face3D([botPent[3], lowerRing[3], upperRing[4], lowerRing[4], botPent[4]]),
    // Bottom face.
    _Face3D([botPent[0], botPent[1], botPent[2], botPent[3], botPent[4]]),
  ]);
}

List<_Solid3D> _createDodecahedra() {
  const s = Depth1Demo._dodecahedronScale;
  const o = Depth1Demo._axisOffset;
  return [
    _makeDodecahedron(o, 0, 0, s),
    _makeDodecahedron(0, o, 0, s),
    _makeDodecahedron(0, 0, o, s),
    _makeDodecahedron(-o, 0, 0, s),
    _makeDodecahedron(0, -o, 0, s),
    _makeDodecahedron(0, 0, -o, s),
  ];
}

// ---------------------------------------------------------------------------
// Icosahedron
// ---------------------------------------------------------------------------

_Solid3D _makeIcosahedron(double cx, double cy, double cz, double scale) {
  const theta1 = pi * 0.4;
  const theta2 = pi * 0.8;
  final s1 = sin(theta1);
  final c1 = cos(theta1);
  final s2 = sin(theta2);
  final c2 = cos(theta2);

  final r = 2 /
      (2 * sqrt(1 - 2 * c1) +
          sqrt(3 / 4 * (2 - 2 * c1) - 2 * c2 - c2 * c2 - 1)) *
      scale;
  final sLen = r * sqrt(2 - 2 * c1);
  final h = scale - sqrt(sLen * sLen - r * r);
  final a = r * s1;
  final b = r * s2;
  final c = r * c1;
  final d = r * c2;

  final top = (cx, cy + scale, cz);
  final bot = (cx, cy - scale, cz);

  // Upper ring (5 vertices).
  final u = [
    (cx + r, cy + h, cz),
    (cx + c, cy + h, cz + a),
    (cx + d, cy + h, cz + b),
    (cx + d, cy + h, cz - b),
    (cx + c, cy + h, cz - a),
  ];

  // Lower ring (5 vertices, rotated).
  final l = [
    (cx - r, cy - h, cz),
    (cx - c, cy - h, cz + a),
    (cx - d, cy - h, cz + b),
    (cx - d, cy - h, cz - b),
    (cx - c, cy - h, cz - a),
  ];

  return _Solid3D([
    // Top cap (5 triangles).
    _Face3D([top, u[1], u[0]]),
    _Face3D([top, u[0], u[4]]),
    _Face3D([top, u[4], u[3]]),
    _Face3D([top, u[3], u[2]]),
    _Face3D([top, u[2], u[1]]),
    // Upper middle band (5 triangles).
    _Face3D([u[0], u[1], l[2]]),
    _Face3D([u[1], u[2], l[1]]),
    _Face3D([u[2], u[3], l[0]]),
    _Face3D([u[3], u[4], l[4]]),
    _Face3D([u[4], u[0], l[3]]),
    // Lower middle band (5 triangles).
    _Face3D([u[0], l[2], l[3]]),
    _Face3D([u[1], l[1], l[2]]),
    _Face3D([u[2], l[0], l[1]]),
    _Face3D([u[3], l[4], l[0]]),
    _Face3D([u[4], l[3], l[4]]),
    // Bottom cap (5 triangles).
    _Face3D([bot, l[2], l[1]]),
    _Face3D([bot, l[1], l[0]]),
    _Face3D([bot, l[0], l[4]]),
    _Face3D([bot, l[4], l[3]]),
    _Face3D([bot, l[3], l[2]]),
  ]);
}

List<_Solid3D> _createIcosahedra() {
  const s = Depth1Demo._icosahedronScale;
  const o = Depth1Demo._axisOffset;
  return [
    _makeIcosahedron(o, 0, 0, s),
    _makeIcosahedron(0, o, 0, s),
    _makeIcosahedron(0, 0, o, s),
    _makeIcosahedron(-o, 0, 0, s),
    _makeIcosahedron(0, -o, 0, s),
    _makeIcosahedron(0, 0, -o, s),
  ];
}

// ---------------------------------------------------------------------------
// Platonic solids (one of each)
// ---------------------------------------------------------------------------

List<_Solid3D> _createPlatonicSolids() => [
  _makeTetrahedron(0, Depth1Demo._platonicTetraY, 0, Depth1Demo._platonicTetraScale),
  _makeCube(Depth1Demo._axisOffset, 0, 0, Depth1Demo._platonicCubeScale),
  _makeOctahedron(0, 0, Depth1Demo._axisOffset, Depth1Demo._platonicOctaScale),
  _makeDodecahedron(-Depth1Demo._axisOffset, 0, 0, Depth1Demo._platonicDodecaScale),
  _makeIcosahedron(0, 0, -Depth1Demo._axisOffset, Depth1Demo._platonicIcosaScale),
];

// ---------------------------------------------------------------------------
// Stellate octahedron
// ---------------------------------------------------------------------------

_Solid3D _makeStellateTetra(
  double scale,
  (double, double, double) v0,
  (double, double, double) v1,
  (double, double, double) v2,
) {
  // Build a tetrahedron with apex at scale above the triangle's centre.
  final (x0, y0, z0) = v0;
  final (x1, y1, z1) = v1;
  final (x2, y2, z2) = v2;

  // The fourth vertex is the apex at distance `scale` along the face normal.
  final ax = x1 - x0;
  final ay = y1 - y0;
  final az = z1 - z0;
  final bx = x2 - x0;
  final by = y2 - y0;
  final bz = z2 - z0;
  final nx = ay * bz - az * by;
  final ny = az * bx - ax * bz;
  final nz = ax * by - ay * bx;
  final len = sqrt(nx * nx + ny * ny + nz * nz);

  final cx = (x0 + x1 + x2) / 3;
  final cy = (y0 + y1 + y2) / 3;
  final cz = (z0 + z1 + z2) / 3;

  final apex = len > 0
      ? (cx + nx / len * scale, cy + ny / len * scale, cz + nz / len * scale)
      : (cx, cy + scale, cz);

  return _Solid3D([
    _Face3D([v0, v1, v2]),
    _Face3D([v0, v1, apex]),
    _Face3D([v1, v2, apex]),
    _Face3D([v2, v0, apex]),
  ]);
}

List<_Solid3D> _createStellateOctahedron() {
  const s = Depth1Demo._stellateScale;

  // The octahedron has 8 faces. For each face, we create a tetrahedron
  // by pushing a new vertex outward along the face normal.
  final top = (0.0, s, 0.0);
  final bot = (0.0, -s, 0.0);
  final pX = (s, 0.0, 0.0);
  final nX = (-s, 0.0, 0.0);
  final pZ = (0.0, 0.0, s);
  final nZ = (0.0, 0.0, -s);

  // Top 4 faces.
  return [
    _makeStellateTetra(s, top, pZ, pX),
    _makeStellateTetra(s, top, pX, nZ),
    _makeStellateTetra(s, top, nZ, nX),
    _makeStellateTetra(s, top, nX, pZ),
    // Bottom 4 faces.
    _makeStellateTetra(s, bot, pX, pZ),
    _makeStellateTetra(s, bot, nZ, pX),
    _makeStellateTetra(s, bot, nX, nZ),
    _makeStellateTetra(s, bot, pZ, nX),
  ];
}

// ---------------------------------------------------------------------------
// Sphere
// ---------------------------------------------------------------------------

List<_Solid3D> _createSphere() {
  const radius = Depth1Demo._sphereRadius;
  const slices = Depth1Demo._sphereSlices;
  const stacks = Depth1Demo._sphereStacks;

  final faces = <_Face3D>[];
  final dTheta = 2 * pi / slices;
  final dPhi = pi / stacks;

  for (var t = 0; t < slices; t++) {
    final theta1 = t * dTheta;
    final theta2 = theta1 + dTheta;

    var phi1 = -pi / 2;

    var x11 = 0.0;
    var y11 = -radius;
    var z11 = 0.0;
    var x21 = 0.0;
    var y21 = -radius;
    var z21 = 0.0;

    for (var p = 0; p < stacks; p++) {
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
        faces.add(_Face3D([(x11, y11, z11), (x12, y12, z12), (x22, y22, z22)]));
      } else if (p == stacks - 1) {
        // Top triangle.
        faces.add(_Face3D([(x11, y11, z11), (x12, y12, z12), (x21, y21, z21)]));
      } else {
        // Middle quad.
        faces.add(_Face3D([
          (x11, y11, z11),
          (x12, y12, z12),
          (x22, y22, z22),
          (x21, y21, z21),
        ]));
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

  return [_Solid3D(faces)];
}
