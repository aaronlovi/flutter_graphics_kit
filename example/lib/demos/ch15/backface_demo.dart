import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Solid shape choices for the backface demo.
enum _SolidShape {
  tetrahedron('Tetrahedron'),
  cube('Cube'),
  octahedron('Octahedron'),
  dodecahedron('Dodecahedron'),
  icosahedron('Icosahedron'),
  fig154a('Figure 15.4a'),
  fig154b('Figure 15.4b'),
  eightCubes('8 Cubes'),
  stellateOctahedron('Stellate Octahedron'),
  sphere('Sphere');

  const _SolidShape(this.label);

  final String label;
}

/// Replicates vb_reference/Ch15/Backface.frm -- demonstrates backface culling
/// on 3D polygon-based solids. The user selects from 10 different solids
/// (Platonic solids, composite shapes, stellate octahedron, sphere) and can
/// toggle backface removal on/off. Arrow keys and +/- control the viewpoint.
class BackfaceDemo extends StatefulWidget {
  const BackfaceDemo({super.key});

  // --- Eye position defaults (spherical coordinates) ---
  static const _initialEyeR = 10.0;
  static const _initialEyeThetaFraction = 0.2; // multiplied by pi
  static const _initialEyePhiFraction = 0.05; // multiplied by pi

  // --- Camera step sizes ---
  static const _thetaStep = pi / 20;
  static const _phiStep = pi / 20;
  static const _rStep = 1.0;

  // --- Drag sensitivity ---
  static const _dragSensitivity = 0.005;

  // --- Drawing ---
  static const _strokeWidth = 1.5;
  static const _edgeColor = Color(0xFF000000);
  static const _backgroundColor = Color(0xFFF5F5F5);

  // --- Viewport scale applied before projection ---
  static const _worldScale = 100.0;
  static const _worldScaleNegY = -100.0;
  static const _worldScaleZ = 1.0;

  // --- View half-extent for WorldViewport fitting ---
  static const _viewHalfExtent = 2.0;

  // --- Layout ---
  static const _canvasFlex = 3;
  static const _controlsFlex = 1;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  // --- Solid generation parameters ---
  static const _tetrahedronScale = 0.75;
  static const _cubeHalfSide = 0.5;
  static const _octahedronScale = 1.0;
  static const _dodecahedronScale = 1.0;
  static const _icosahedronScale = 1.0;
  static const _fig154aScale = 0.75;
  static const _fig154bScale = 0.75;
  static const _eightCubesOffset = 0.5;
  static const _eightCubesHalfSide = 0.4;
  static const _stellateScale = 0.75;
  static const _sphereRadius = 1.0;
  static const _sphereHorizontalSlices = 10;
  static const _sphereVerticalSlices = 10;

  // --- Default selected shape ---
  static const _defaultShape = _SolidShape.fig154a;

  @override
  State<BackfaceDemo> createState() => _BackfaceDemoState();
}

/// A 3D face (polygon) defined by a list of vertex indices.
class _Face3D {
  final List<int> vertexIndices;

  const _Face3D(this.vertexIndices);
}

/// A 3D point used for solid vertex storage.
class _Point3D {
  final double x;
  final double y;
  final double z;

  const _Point3D(this.x, this.y, this.z);
}

/// A solid composed of vertices and faces.
class _Solid3D {
  final List<_Point3D> vertices;
  final List<_Face3D> faces;

  _Solid3D() : vertices = [], faces = [];

  /// Adds a face with 3 or more vertices. Vertices are deduplicated by
  /// coordinate proximity.
  void addFace(List<(double, double, double)> points) {
    final indices = <int>[];
    for (final (x, y, z) in points) {
      indices.add(_getOrAddVertex(x, y, z));
    }
    faces.add(_Face3D(indices));
  }

  static const _epsilon = 1e-8;

  int _getOrAddVertex(double x, double y, double z) {
    for (var i = 0; i < vertices.length; i++) {
      final v = vertices[i];
      if ((v.x - x).abs() < _epsilon &&
          (v.y - y).abs() < _epsilon &&
          (v.z - z).abs() < _epsilon) {
        return i;
      }
    }
    vertices.add(_Point3D(x, y, z));
    return vertices.length - 1;
  }
}

class _BackfaceDemoState extends State<BackfaceDemo> {
  double _eyeTheta =
      BackfaceDemo._initialEyeThetaFraction * pi;
  double _eyePhi =
      BackfaceDemo._initialEyePhiFraction * pi;
  double _eyeR = BackfaceDemo._initialEyeR;
  bool _removeBackfaces = false;
  _SolidShape _selectedShape = BackfaceDemo._defaultShape;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text(
              'Chapter 15: Hidden Surfaces - Backface Removal'),
        ),
        body: KeyInterceptor(
          keys: {
            ...KeyInterceptor.arrowKeys,
            LogicalKeyboardKey.equal,
            LogicalKeyboardKey.minus,
            LogicalKeyboardKey.numpadAdd,
            LogicalKeyboardKey.numpadSubtract,
          },
          onKey: _onKey,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    flex: BackfaceDemo._canvasFlex,
                    child: _buildCanvas()),
                const SizedBox(width: 16),
                Expanded(
                    flex: BackfaceDemo._controlsFlex,
                    child: _buildControls()),
              ],
            ),
          ),
        ),
      );

  // --- Private methods ---

  void _onKey(LogicalKeyboardKey key) {
    setState(() {
      if (key == LogicalKeyboardKey.arrowLeft) {
        _eyeTheta -= BackfaceDemo._thetaStep;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _eyeTheta += BackfaceDemo._thetaStep;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _eyePhi -= BackfaceDemo._phiStep;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _eyePhi += BackfaceDemo._phiStep;
      } else if (key == LogicalKeyboardKey.equal ||
          key == LogicalKeyboardKey.numpadAdd) {
        _eyeR += BackfaceDemo._rStep;
      } else if (key == LogicalKeyboardKey.minus ||
          key == LogicalKeyboardKey.numpadSubtract) {
        _eyeR -= BackfaceDemo._rStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * BackfaceDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * BackfaceDemo._dragSensitivity;
    });
  }

  Widget _buildCanvas() => AspectRatio(
        aspectRatio: 1.0,
        child: GestureDetector(
          onPanUpdate: _onPanUpdate,
          child: Container(
            color: BackfaceDemo._backgroundColor,
            child: CustomPaint(
              size: Size.infinite,
              painter: _BackfacePainter(
                solid: _buildSolid(_selectedShape),
                eyeR: _eyeR,
                eyeTheta: _eyeTheta,
                eyePhi: _eyePhi,
                removeBackfaces: _removeBackfaces,
              ),
            ),
          ),
        ),
      );

  Widget _buildControls() => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBackfaceCheckbox(),
            const SizedBox(height: 16),
            _buildShapeRadioGroup(),
            const SizedBox(height: 16),
            _buildHint(),
          ],
        ),
      );

  Widget _buildBackfaceCheckbox() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: _removeBackfaces,
            onChanged: (v) =>
                setState(() => _removeBackfaces = v ?? false),
          ),
          const Text('Remove Backfaces'),
        ],
      );

  Widget _buildShapeRadioGroup() => CompactRadioGroup<_SolidShape>(
        label: 'Shape',
        value: _selectedShape,
        items: _SolidShape.values,
        nameOf: (s) => s.label,
        onChanged: (v) => setState(() => _selectedShape = v),
      );

  Widget _buildHint() => Text(
        'Arrow keys rotate. +/- zoom. Drag to orbit.',
        style: const TextStyle(
          fontSize: BackfaceDemo._hintFontSize,
          color: BackfaceDemo._hintColor,
          fontStyle: FontStyle.italic,
        ),
      );
}

// ---------------------------------------------------------------------------
// Solid builders — using library geometry with scale/offset adaptation
// ---------------------------------------------------------------------------

/// Converts a [SolidGeometry] into a [_Solid3D], applying optional uniform
/// [scale] and offset ([cx], [cy], [cz]).
_Solid3D _solidFromGeometry(
  SolidGeometry geometry, {
  double scale = 1.0,
  double cx = 0.0,
  double cy = 0.0,
  double cz = 0.0,
}) {
  final solid = _Solid3D();
  for (final v in geometry.vertices) {
    solid.vertices.add(
      _Point3D(cx + v.x * scale, cy + v.y * scale, cz + v.z * scale),
    );
  }
  for (final face in geometry.faces) {
    solid.faces.add(_Face3D(face));
  }
  return solid;
}

_Solid3D _buildSolid(_SolidShape shape) => switch (shape) {
  _SolidShape.tetrahedron =>
      _solidFromGeometry(buildTetrahedron(),
          scale: BackfaceDemo._tetrahedronScale),
  _SolidShape.cube =>
      _solidFromGeometry(buildCube(),
          scale: BackfaceDemo._cubeHalfSide),
  _SolidShape.octahedron =>
      _solidFromGeometry(buildOctahedron(),
          scale: BackfaceDemo._octahedronScale),
  _SolidShape.dodecahedron =>
      _solidFromGeometry(buildDodecahedron(),
          scale: BackfaceDemo._dodecahedronScale),
  _SolidShape.icosahedron =>
      _solidFromGeometry(buildIcosahedron(),
          scale: BackfaceDemo._icosahedronScale),
  _SolidShape.fig154a => _makeFig154a(),
  _SolidShape.fig154b => _makeFig154b(),
  _SolidShape.eightCubes => _makeEightCubes(),
  _SolidShape.stellateOctahedron =>
      _makeStellateOctahedron(BackfaceDemo._stellateScale),
  _SolidShape.sphere => _solidFromGeometry(
      buildSphere(
        radius: BackfaceDemo._sphereRadius,
        latDivisions: BackfaceDemo._sphereVerticalSlices,
        lonDivisions: BackfaceDemo._sphereHorizontalSlices,
      ),
    ),
};

_Solid3D _makeFig154a() {
  final solid = _Solid3D();
  const s = BackfaceDemo._fig154aScale;

  solid.addFace([
    (s, s, 0), (s, s, -s), (-s, s, -s), (-s, s, s), (0, s, s),
  ]);
  solid.addFace([(s, s, 0), (0, s, s), (s, 0, s)]);
  solid.addFace([
    (s, s, -s), (s, s, 0), (s, 0, s), (s, -s, s), (s, -s, -s),
  ]);
  solid.addFace([
    (s, s, -s), (s, -s, -s), (-s, -s, -s), (-s, s, -s),
  ]);
  solid.addFace([
    (-s, s, -s), (-s, -s, -s), (-s, -s, 0), (-s, 0, s), (-s, s, s),
  ]);
  solid.addFace([
    (-s, s, s), (-s, 0, s), (0, -s, s), (s, -s, s), (s, 0, s), (0, s, s),
  ]);
  solid.addFace([(-s, 0, s), (-s, -s, 0), (0, -s, s)]);
  solid.addFace([
    (s, -s, s), (0, -s, s), (-s, -s, 0), (-s, -s, -s), (s, -s, -s),
  ]);
  return solid;
}

_Solid3D _makeFig154b() {
  final solid = _Solid3D();
  const s = BackfaceDemo._fig154bScale;

  solid.addFace([
    (s, s, s), (-s, s, s), (-s, -s, s), (s, -s, s),
  ]);
  solid.addFace([
    (s, s, s), (s, -s, s), (s, -s, -s), (s, s, -s),
  ]);
  solid.addFace([
    (s, s, -s), (s, -s, -s), (-s, -s, -s), (-s, s, -s),
  ]);
  solid.addFace([
    (s, s, -s), (-s, s, -s), (0, s, 0), (-s, s, s), (s, s, s),
  ]);
  solid.addFace([
    (s, -s, s), (-s, -s, s), (0, -s, 0), (-s, -s, -s), (s, -s, -s),
  ]);
  solid.addFace([
    (-s, s, -s), (-s, -s, -s), (0, -s, 0), (0, s, 0),
  ]);
  solid.addFace([
    (0, s, 0), (0, -s, 0), (-s, -s, s), (-s, s, s),
  ]);
  return solid;
}

_Solid3D _makeEightCubes() {
  final solid = _Solid3D();
  const o = BackfaceDemo._eightCubesOffset;
  const h = BackfaceDemo._eightCubesHalfSide;

  for (final (cx, cy, cz) in [
    (o, o, o), (o, o, -o), (o, -o, o), (-o, o, o),
    (o, -o, -o), (-o, o, -o), (-o, -o, o), (-o, -o, -o),
  ]) {
    final cube = _solidFromGeometry(buildCube(), scale: h, cx: cx, cy: cy, cz: cz);
    for (final face in cube.faces) {
      final points = face.vertexIndices
          .map((i) {
            final v = cube.vertices[i];
            return (v.x, v.y, v.z);
          })
          .toList();
      solid.addFace(points);
    }
  }
  return solid;
}

_Solid3D _makeStellateOctahedron(double scale) {
  final base = buildOctahedron();
  final scaledVertices = [for (final v in base.vertices) v * scale];
  final stellate = buildStellateSolid(scaledVertices, base.faces, scale);
  return _solidFromGeometry(stellate);
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _BackfacePainter extends CustomPainter {
  final _Solid3D solid;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool removeBackfaces;

  const _BackfacePainter({
    required this.solid,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.removeBackfaces,
  });

  static final _viewport = WorldViewport(
    const Rect.fromLTRB(
      -BackfaceDemo._viewHalfExtent,
      -BackfaceDemo._viewHalfExtent,
      BackfaceDemo._viewHalfExtent,
      BackfaceDemo._viewHalfExtent,
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (solid.faces.isEmpty) return;

    // Compute eye position in Cartesian coordinates for backface culling.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    // Build the full projection matrix with scale/translate baked in.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );
    final scaleMat = Matrix4x4.scale(
      BackfaceDemo._worldScale,
      BackfaceDemo._worldScaleNegY,
      BackfaceDemo._worldScaleZ,
    );
    final combined = projector * scaleMat;

    // Project all vertices.
    final projected = <Offset>[];
    for (final v in solid.vertices) {
      final (px, py) = combined.apply(v.x, v.y, v.z);
      projected.add(Offset(px, py));
    }

    final paint = Paint()
      ..color = BackfaceDemo._edgeColor
      ..strokeWidth = BackfaceDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    // Draw edges of non-culled faces.
    // Use a set to avoid drawing shared edges twice.
    final drawnEdges = <int>{};

    for (final face in solid.faces) {
      if (removeBackfaces && _isBackFacing(face, eyeX, eyeY, eyeZ)) {
        continue;
      }

      final indices = face.vertexIndices;
      for (var i = 0; i < indices.length; i++) {
        final a = indices[i];
        final b = indices[(i + 1) % indices.length];
        final edgeKey = a < b ? a * solid.vertices.length + b : b * solid.vertices.length + a;
        if (!drawnEdges.add(edgeKey)) continue;

        final p1 = _viewport.worldToScreen(projected[a], size);
        final p2 = _viewport.worldToScreen(projected[b], size);
        canvas.drawLine(p1, p2, paint);
      }
    }
  }

  /// Returns true if the face is back-facing relative to the eye position.
  ///
  /// Computes the outward normal using the cross product of the first two
  /// edges, then checks the dot product with the vector from the first
  /// vertex to the eye. A negative dot product means back-facing.
  bool _isBackFacing(
    _Face3D face,
    double eyeX,
    double eyeY,
    double eyeZ,
  ) {
    if (face.vertexIndices.length < 3) return false;

    final v0 = solid.vertices[face.vertexIndices[0]];
    final v1 = solid.vertices[face.vertexIndices[1]];
    final v2 = solid.vertices[face.vertexIndices[2]];

    // Edge vectors
    final ax = v1.x - v0.x, ay = v1.y - v0.y, az = v1.z - v0.z;
    final bx = v2.x - v1.x, by = v2.y - v1.y, bz = v2.z - v1.z;

    // Cross product (outward normal)
    final nx = ay * bz - az * by;
    final ny = az * bx - ax * bz;
    final nz = ax * by - ay * bx;

    // Vector from vertex to eye
    final ex = eyeX - v0.x;
    final ey = eyeY - v0.y;
    final ez = eyeZ - v0.z;

    // Dot product: if negative, face points away from eye
    return (nx * ex + ny * ey + nz * ez) < 0;
  }

  @override
  bool shouldRepaint(covariant _BackfacePainter oldDelegate) =>
      oldDelegate.eyeR != eyeR ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.removeBackfaces != removeBackfaces ||
      oldDelegate.solid != solid;
}
