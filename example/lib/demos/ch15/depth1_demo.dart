import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';
import '../shared/solid_scenes.dart';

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
// Solid creation — delegates to shared scene builders
// ---------------------------------------------------------------------------

/// Converts a [SceneSolid] into the local [_Solid3D] format.
_Solid3D _solidFromScene(SceneSolid scene) => _Solid3D(
  [for (final face in scene.faces) _Face3D(face)],
);

/// Converts a list of [SceneSolid]s to local format.
List<_Solid3D> _solidsFromScene(List<SceneSolid> scenes) =>
    [for (final s in scenes) _solidFromScene(s)];

List<_Solid3D> _createSolids(_ShapeChoice choice) => switch (choice) {
  _ShapeChoice.tetrahedra => _solidsFromScene(buildTetrahedraScene()),
  _ShapeChoice.cubes => _solidsFromScene(buildCubesScene()),
  _ShapeChoice.octahedra => _solidsFromScene(buildOctahedraScene()),
  _ShapeChoice.dodecahedra => _solidsFromScene(buildDodecahedraScene()),
  _ShapeChoice.icosahedra => _solidsFromScene(buildIcosahedraScene()),
  _ShapeChoice.platonicSolids =>
      _solidsFromScene(buildPlatonicSolidsScene()),
  _ShapeChoice.stellateOctahedron =>
      _solidsFromScene(buildStellateOctahedronScene()),
  _ShapeChoice.sphere => _solidsFromScene(buildSphereScene()),
};
