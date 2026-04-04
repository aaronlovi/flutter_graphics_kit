import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch15/Depth2.frm — displays stellate (spiked)
/// polyhedra and a non-convex solid with optional filled-face hidden surface
/// removal. The user selects a shape and can toggle surface hiding, rotating
/// the viewpoint by dragging on the canvas.
class Depth2Demo extends StatefulWidget {
  const Depth2Demo({super.key});

  // --- Eye / projection defaults ---
  static const _initialEyeR = 10.0;
  static const _initialEyeTheta = 0.2 * pi;
  static const _initialEyePhi = 0.05 * pi;
  static const _dragSensitivity = 0.005;

  // --- Viewport scale ---
  static const _viewHalfExtent = 3.0;

  // --- Stroke widths ---
  static const _wireStrokeWidth = 1.5;

  // --- Layout ---
  static const _canvasFlex = 3;
  static const _controlsFlex = 1;
  static const _hintFontSize = 12.0;

  // --- Fill colour for hidden surface mode ---
  static const _fillColor = Color(0xFF80FFFF);

  // --- Stellate scales (from VB6 CreateData) ---
  static const _stellate8SideScale = 0.8;
  static const _stellate12SideScale = 0.4;
  static const _stellate20SideScale = 0.4;
  static const _stellateSpikeRatio = 1.5;

  // --- Figure 15.4b half-extent ---
  static const _fig154bHalf = 0.75;

  // --- Point deduplication precision ---
  static const _pointKeyPrecision = 8;

  @override
  State<Depth2Demo> createState() => _Depth2DemoState();
}

class _Depth2DemoState extends State<Depth2Demo> {
  double _eyeTheta = Depth2Demo._initialEyeTheta;
  double _eyePhi = Depth2Demo._initialEyePhi;
  int _selectedShape = 0;
  bool _hideSurfaces = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 15: Hidden Surfaces - Stellate Solids'),
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    ),
    body: _buildBody(),
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: Depth2Demo._canvasFlex, child: _buildCanvas()),
        const SizedBox(width: 16),
        Expanded(flex: Depth2Demo._controlsFlex, child: _buildControls()),
      ],
    ),
  );

  Widget _buildCanvas() => AspectRatio(
    aspectRatio: 1.0,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: Container(
        color: Colors.white,
        child: CustomPaint(
          size: Size.infinite,
          painter: _Depth2Painter(
            eyeR: Depth2Demo._initialEyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
            selectedShape: _selectedShape,
            hideSurfaces: _hideSurfaces,
          ),
        ),
      ),
    ),
  );

  Widget _buildControls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildCheckbox(
        'Hide Surfaces',
        _hideSurfaces,
        (v) => setState(() => _hideSurfaces = v),
      ),
      const SizedBox(height: 16),
      CompactRadioGroup<int>(
        label: 'Shape',
        value: _selectedShape,
        items: const [0, 1, 2, 3],
        nameOf: _shapeName,
        onChanged: (v) => setState(() => _selectedShape = v),
      ),
      const SizedBox(height: 16),
      const Text(
        'Drag on the canvas to rotate the view.',
        style: TextStyle(
          fontSize: Depth2Demo._hintFontSize,
          fontStyle: FontStyle.italic,
        ),
      ),
    ],
  );

  Widget _buildCheckbox(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
          Text(label),
        ],
      );

  static String _shapeName(int index) {
    const names = [
      'Stellate Octahedron',
      'Stellate Dodecahedron',
      'Stellate Icosahedron',
      'Figure 15.4b',
    ];
    return names[index];
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * Depth2Demo._dragSensitivity;
      _eyePhi -= details.delta.dy * Depth2Demo._dragSensitivity;
    });
  }
}

// ---------------------------------------------------------------------------
// 3D face and solid data structures
// ---------------------------------------------------------------------------

/// A polygonal face defined by vertex indices into a shared point list.
class _Face3D {
  final List<int> vertexIndices;

  const _Face3D(this.vertexIndices);
}

/// A 3D point with projected 2D coordinates.
class _Point3D {
  final double x;
  final double y;
  final double z;
  double projX = 0;
  double projY = 0;
  double projZ = 0;

  _Point3D(this.x, this.y, this.z);
}

/// A solid defined by shared vertices and polygonal faces.
class _Solid {
  final List<_Point3D> points;
  final List<_Face3D> faces;

  _Solid({required this.points, required this.faces});
}

// ---------------------------------------------------------------------------
// Solid builders
// ---------------------------------------------------------------------------

/// Helper to deduplicate points in a solid being built.
class _SolidBuilder {
  final List<_Point3D> points = [];
  final List<_Face3D> faces = [];
  final Map<String, int> _pointIndex = {};

  int _addPoint(double x, double y, double z) {
    const p = Depth2Demo._pointKeyPrecision;
    final key =
        '${x.toStringAsFixed(p)},${y.toStringAsFixed(p)},${z.toStringAsFixed(p)}';
    return _pointIndex.putIfAbsent(key, () {
      points.add(_Point3D(x, y, z));
      return points.length - 1;
    });
  }

  /// Adds a triangular stellate face: a spike raised from a triangle base.
  /// The spike point is at the centroid + outward normal * [spikeHeight].
  void addStellate(double spikeHeight, List<List<double>> baseVertices) {
    // Compute centroid of the base polygon.
    var cx = 0.0;
    var cy = 0.0;
    var cz = 0.0;
    for (final v in baseVertices) {
      cx += v[0];
      cy += v[1];
      cz += v[2];
    }
    cx /= baseVertices.length;
    cy /= baseVertices.length;
    cz /= baseVertices.length;

    // Compute outward normal from first two edges.
    final v0 = baseVertices[0];
    final v1 = baseVertices[1];
    final v2 = baseVertices[2];
    final ax = v1[0] - v0[0];
    final ay = v1[1] - v0[1];
    final az = v1[2] - v0[2];
    final bx = v2[0] - v0[0];
    final by = v2[1] - v0[1];
    final bz = v2[2] - v0[2];
    var nx = ay * bz - az * by;
    var ny = az * bx - ax * bz;
    var nz = ax * by - ay * bx;
    final len = sqrt(nx * nx + ny * ny + nz * nz);
    if (len > 0) {
      nx /= len;
      ny /= len;
      nz /= len;
    }

    // Spike point.
    final sx = cx + nx * spikeHeight;
    final sy = cy + ny * spikeHeight;
    final sz = cz + nz * spikeHeight;
    final spikeIdx = _addPoint(sx, sy, sz);

    // Create a triangular face from each base edge to the spike.
    for (var i = 0; i < baseVertices.length; i++) {
      final j = (i + 1) % baseVertices.length;
      final p0 = _addPoint(
        baseVertices[i][0],
        baseVertices[i][1],
        baseVertices[i][2],
      );
      final p1 = _addPoint(
        baseVertices[j][0],
        baseVertices[j][1],
        baseVertices[j][2],
      );
      faces.add(_Face3D([p0, p1, spikeIdx]));
    }
  }

  /// Adds a simple polygon face (no stellate spike).
  void addFace(List<List<double>> vertices) {
    final indices = <int>[];
    for (final v in vertices) {
      indices.add(_addPoint(v[0], v[1], v[2]));
    }
    faces.add(_Face3D(indices));
  }

  _Solid build() => _Solid(points: points, faces: faces);
}

/// Stellate octahedron (8 triangular spike faces).
_Solid _buildStellate8() {
  const s = Depth2Demo._stellate8SideScale;
  final builder = _SolidBuilder();

  // The 8 faces of the octahedron, each stellated outward.
  final baseFaces = <List<List<double>>>[
    [[0, s, 0], [0, 0, s], [s, 0, 0]],
    [[0, s, 0], [s, 0, 0], [0, 0, -s]],
    [[0, s, 0], [0, 0, -s], [-s, 0, 0]],
    [[0, s, 0], [-s, 0, 0], [0, 0, s]],
    [[0, -s, 0], [s, 0, 0], [0, 0, s]],
    [[0, -s, 0], [0, 0, -s], [s, 0, 0]],
    [[0, -s, 0], [-s, 0, 0], [0, 0, -s]],
    [[0, -s, 0], [0, 0, s], [-s, 0, 0]],
  ];

  for (final face in baseFaces) {
    builder.addStellate(s, face);
  }

  return builder.build();
}

/// Stellate dodecahedron (12 pentagonal spike faces).
_Solid _buildStellate12() {
  const sideScale = Depth2Demo._stellate12SideScale;
  const spikeHeight = sideScale * Depth2Demo._stellateSpikeRatio;
  final builder = _SolidBuilder();

  const theta1 = pi * 0.4;
  const theta2 = pi * 0.8;
  final s1 = sin(theta1);
  final c1 = cos(theta1);
  final s2 = sin(theta2);
  final c2 = cos(theta2);

  final mVal = 1 - (2 - 2 * c1 - 4 * s1 * s1) / (2 * c1 - 2);
  final nVal =
      sqrt((2 - 2 * c1) - mVal * mVal) * (1 + (1 - c2) / (c1 - c2));
  final r = 2 / nVal * sideScale;
  final sLen = r * sqrt(2 - 2 * c1);
  final a = r * s1;
  final b = r * s2;
  final c = r * c1;
  final d = r * c2;

  final x = (r * r * (2 - 2 * c1) - 4 * a * a) / (2 * c - 2 * r);
  final y = sqrt(sLen * sLen - (r - x) * (r - x));
  final y2 = y * (1 - c2) / (c1 - c2);

  // Top 6 pentagons (from VB6 source).
  builder.addStellate(spikeHeight, [
    [c, sideScale, -a],
    [d, sideScale, -b],
    [d, sideScale, b],
    [c, sideScale, a],
    [r, sideScale, 0],
  ]);
  builder.addStellate(spikeHeight, [
    [c, sideScale, a],
    [x * c1, sideScale - y, x * s1],
    [-x * c2, sideScale - y2, x * s2],
    [x, sideScale - y, 0],
    [r, sideScale, 0],
  ]);
  builder.addStellate(spikeHeight, [
    [c, sideScale, a],
    [d, sideScale, b],
    [x * c2, sideScale - y, x * s2],
    [-x * c1, sideScale - y2, x * s1],
    [x * c1, sideScale - y, x * s1],
  ]);
  builder.addStellate(spikeHeight, [
    [d, sideScale, b],
    [d, sideScale, -b],
    [x * c2, sideScale - y, -x * s2],
    [-x, sideScale - y2, 0],
    [x * c2, sideScale - y, x * s2],
  ]);
  builder.addStellate(spikeHeight, [
    [d, sideScale, -b],
    [c, sideScale, -a],
    [x * c1, sideScale - y, -x * s1],
    [-x * c1, sideScale - y2, -x * s1],
    [x * c2, sideScale - y, -x * s2],
  ]);
  builder.addStellate(spikeHeight, [
    [c, sideScale, -a],
    [r, sideScale, 0],
    [x, sideScale - y, 0],
    [-x * c2, sideScale - y2, -x * s2],
    [x * c1, sideScale - y, -x * s1],
  ]);

  // Bottom 6 pentagons.
  builder.addStellate(spikeHeight, [
    [-d, -sideScale, -b],
    [-x * c2, sideScale - y2, -x * s2],
    [x, sideScale - y, 0],
    [-x * c2, sideScale - y2, x * s2],
    [-d, -sideScale, b],
  ]);
  builder.addStellate(spikeHeight, [
    [-d, -sideScale, b],
    [-x * c2, sideScale - y2, x * s2],
    [x * c1, sideScale - y, x * s1],
    [-x * c1, sideScale - y2, x * s1],
    [-c, -sideScale, a],
  ]);
  builder.addStellate(spikeHeight, [
    [-c, -sideScale, a],
    [-x * c1, sideScale - y2, x * s1],
    [x * c2, sideScale - y, x * s2],
    [-x, sideScale - y2, 0],
    [-r, -sideScale, 0],
  ]);
  builder.addStellate(spikeHeight, [
    [-r, -sideScale, 0],
    [-x, sideScale - y2, 0],
    [x * c2, sideScale - y, -x * s2],
    [-x * c1, sideScale - y2, -x * s1],
    [-c, -sideScale, -a],
  ]);
  builder.addStellate(spikeHeight, [
    [-c, -sideScale, -a],
    [-x * c1, sideScale - y2, -x * s1],
    [x * c1, sideScale - y, -x * s1],
    [-x * c2, sideScale - y2, -x * s2],
    [-d, -sideScale, -b],
  ]);
  builder.addStellate(spikeHeight, [
    [-d, -sideScale, -b],
    [-d, -sideScale, b],
    [-c, -sideScale, a],
    [-r, -sideScale, 0],
    [-c, -sideScale, -a],
  ]);

  return builder.build();
}

/// Stellate icosahedron (20 triangular spike faces).
_Solid _buildStellate20() {
  const sideScale = Depth2Demo._stellate20SideScale;
  const spikeHeight = sideScale * Depth2Demo._stellateSpikeRatio;
  final builder = _SolidBuilder();

  const theta1 = pi * 0.4;
  const theta2 = pi * 0.8;
  final s1 = sin(theta1);
  final c1 = cos(theta1);
  final s2 = sin(theta2);
  final c2 = cos(theta2);

  final r = 2 /
      (2 * sqrt(1 - 2 * c1) +
          sqrt(3 / 4 * (2 - 2 * c1) - 2 * c2 - c2 * c2 - 1)) *
      sideScale;
  final sLen = r * sqrt(2 - 2 * c1);
  final h = sideScale - sqrt(sLen * sLen - r * r);
  final a = r * s1;
  final b = r * s2;
  final c = r * c1;
  final d = r * c2;

  // Top 5 faces.
  builder.addStellate(spikeHeight, [[0, sideScale, 0], [c, h, a], [r, h, 0]]);
  builder.addStellate(spikeHeight, [[0, sideScale, 0], [r, h, 0], [c, h, -a]]);
  builder.addStellate(spikeHeight, [[0, sideScale, 0], [c, h, -a], [d, h, -b]]);
  builder.addStellate(spikeHeight, [[0, sideScale, 0], [d, h, -b], [d, h, b]]);
  builder.addStellate(spikeHeight, [[0, sideScale, 0], [d, h, b], [c, h, a]]);

  // Upper middle 5.
  builder.addStellate(spikeHeight, [[r, h, 0], [c, h, a], [-d, -h, b]]);
  builder.addStellate(spikeHeight, [[c, h, a], [d, h, b], [-c, -h, a]]);
  builder.addStellate(spikeHeight, [[d, h, b], [d, h, -b], [-r, -h, 0]]);
  builder.addStellate(spikeHeight, [[d, h, -b], [c, h, -a], [-c, -h, -a]]);
  builder.addStellate(spikeHeight, [[c, h, -a], [r, h, 0], [-d, -h, -b]]);

  // Lower middle 5.
  builder.addStellate(spikeHeight, [[r, h, 0], [-d, -h, b], [-d, -h, -b]]);
  builder.addStellate(spikeHeight, [[c, h, a], [-c, -h, a], [-d, -h, b]]);
  builder.addStellate(spikeHeight, [[d, h, b], [-r, -h, 0], [-c, -h, a]]);
  builder.addStellate(spikeHeight, [[d, h, -b], [-c, -h, -a], [-r, -h, 0]]);
  builder.addStellate(spikeHeight, [[c, h, -a], [-d, -h, -b], [-c, -h, -a]]);

  // Bottom 5.
  builder.addStellate(spikeHeight, [[0, -sideScale, 0], [-d, -h, b], [-c, -h, a]]);
  builder.addStellate(spikeHeight, [[0, -sideScale, 0], [-c, -h, a], [-r, -h, 0]]);
  builder.addStellate(spikeHeight, [[0, -sideScale, 0], [-r, -h, 0], [-c, -h, -a]]);
  builder.addStellate(spikeHeight, [[0, -sideScale, 0], [-c, -h, -a], [-d, -h, -b]]);
  builder.addStellate(spikeHeight, [[0, -sideScale, 0], [-d, -h, -b], [-d, -h, b]]);

  return builder.build();
}

/// Figure 15.4b — a non-convex solid with notched top/bottom faces.
_Solid _buildFig154b() {
  const s = Depth2Demo._fig154bHalf;
  final builder = _SolidBuilder();

  builder.addFace([[s, s, s], [-s, s, s], [-s, -s, s], [s, -s, s]]);
  builder.addFace([[s, s, s], [s, -s, s], [s, -s, -s], [s, s, -s]]);
  builder.addFace([[s, s, -s], [s, -s, -s], [-s, -s, -s], [-s, s, -s]]);
  builder.addFace([
    [s, s, -s], [-s, s, -s], [0, s, 0], [-s, s, s], [s, s, s],
  ]);
  builder.addFace([
    [s, -s, s], [-s, -s, s], [0, -s, 0], [-s, -s, -s], [s, -s, -s],
  ]);
  builder.addFace([[-s, s, -s], [-s, -s, -s], [0, -s, 0], [0, s, 0]]);
  builder.addFace([[0, s, 0], [0, -s, 0], [-s, -s, s], [-s, s, s]]);

  return builder.build();
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _Depth2Painter extends CustomPainter {
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final int selectedShape;
  final bool hideSurfaces;

  _Depth2Painter({
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.selectedShape,
    required this.hideSurfaces,
  });

  static final _viewport = WorldViewport(
    const Rect.fromLTRB(
      -Depth2Demo._viewHalfExtent,
      -Depth2Demo._viewHalfExtent,
      Depth2Demo._viewHalfExtent,
      Depth2Demo._viewHalfExtent,
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final proj = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    final solid = _buildSolid();

    // Project all points.
    for (final pt in solid.points) {
      final (px, py) = proj.apply(pt.x, pt.y, pt.z);
      final (_, _, pz) = proj.apply3d(pt.x, pt.y, pt.z);
      pt.projX = px;
      pt.projY = py;
      pt.projZ = pz;
    }

    // Sort faces by average Z (painter's algorithm) if hiding surfaces.
    final sortedFaces = List<_Face3D>.from(solid.faces);
    if (hideSurfaces) {
      sortedFaces.sort((a, b) {
        final zA = _averageZ(a, solid.points);
        final zB = _averageZ(b, solid.points);
        return zA.compareTo(zB);
      });
    }

    // Compute eye position in Cartesian for backface culling.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    final wirePaint = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = Depth2Demo._wireStrokeWidth;

    final fillPaint = Paint()
      ..color = Depth2Demo._fillColor
      ..style = PaintingStyle.fill;

    for (final face in sortedFaces) {
      if (face.vertexIndices.length < 3) continue;

      // Backface culling if hiding surfaces.
      if (hideSurfaces && _isBackface(face, solid.points, eyeX, eyeY, eyeZ)) {
        continue;
      }

      final path = Path();
      for (var i = 0; i < face.vertexIndices.length; i++) {
        final pt = solid.points[face.vertexIndices[i]];
        final screenPt = _viewport.worldToScreen(
          Offset(pt.projX, pt.projY),
          size,
        );
        if (i == 0) {
          path.moveTo(screenPt.dx, screenPt.dy);
        } else {
          path.lineTo(screenPt.dx, screenPt.dy);
        }
      }
      path.close();

      if (hideSurfaces) {
        canvas.drawPath(path, fillPaint);
      }
      canvas.drawPath(path, wirePaint);
    }
  }

  _Solid _buildSolid() {
    switch (selectedShape) {
      case 0:
        return _buildStellate8();
      case 1:
        return _buildStellate12();
      case 2:
        return _buildStellate20();
      case 3:
        return _buildFig154b();
      default:
        return _buildStellate8();
    }
  }

  static double _averageZ(_Face3D face, List<_Point3D> points) {
    var sum = 0.0;
    for (final idx in face.vertexIndices) {
      sum += points[idx].projZ;
    }
    return sum / face.vertexIndices.length;
  }

  static bool _isBackface(
    _Face3D face,
    List<_Point3D> points,
    double eyeX,
    double eyeY,
    double eyeZ,
  ) {
    if (face.vertexIndices.length < 3) return false;

    final p0 = points[face.vertexIndices[0]];
    final p1 = points[face.vertexIndices[1]];
    final p2 = points[face.vertexIndices[2]];

    // Face normal via cross product.
    final ax = p1.x - p0.x;
    final ay = p1.y - p0.y;
    final az = p1.z - p0.z;
    final bx = p2.x - p0.x;
    final by = p2.y - p0.y;
    final bz = p2.z - p0.z;
    final nx = ay * bz - az * by;
    final ny = az * bx - ax * bz;
    final nz = ax * by - ay * bx;

    // Vector from face to eye.
    final vx = eyeX - p0.x;
    final vy = eyeY - p0.y;
    final vz = eyeZ - p0.z;

    // Dot product: if negative, face points away from eye.
    return (nx * vx + ny * vy + nz * vz) < 0;
  }

  @override
  bool shouldRepaint(covariant _Depth2Painter oldDelegate) =>
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi ||
      selectedShape != oldDelegate.selectedShape ||
      hideSurfaces != oldDelegate.hideSurfaces;
}
