import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch13/Platonic.frm and frmPlatonic.frm --
/// displays wireframe renderings of the five Platonic solids (tetrahedron,
/// cube, octahedron, dodecahedron, icosahedron) using 3D perspective
/// projection. The user can toggle each solid and the coordinate axes
/// via checkboxes, and rotate the viewpoint by dragging on the canvas.
class PlatonicDemo extends StatefulWidget {
  const PlatonicDemo({super.key});

  // --- Eye / projection defaults ---
  static const _initialEyeR = 5.0;
  static const _initialEyeTheta = 0.4 * pi;
  static const _initialEyePhi = 0.1 * pi;
  static const _dragSensitivity = 0.005;

  // --- Viewport scale (matches VB6 ScaleLeft/Top/Width/Height) ---
  static const _viewHalfExtent = 2.0;

  // --- Axis half-length ---
  static const _axisHalfLength = 0.5;

  // --- Stroke widths ---
  static const _axisStrokeWidth = 1.5;
  static const _solidStrokeWidth = 2.0;

  // --- Layout ---
  static const _canvasFlex = 3;
  static const _controlsFlex = 1;
  static const _hintFontSize = 12.0;

  // --- Solid colours ---
  static const _axesColor = Color(0xFF000000);
  static const _tetrahedronColor = Color(0xFFFF0000);
  static const _cubeColor = Color(0xFF008000);
  static const _octahedronColor = Color(0xFF2196F3);
  static const _dodecahedronColor = Color(0xFFFF00FF);
  static const _icosahedronColor = Color(0xFF008080);

  @override
  State<PlatonicDemo> createState() => _PlatonicDemoState();
}

class _PlatonicDemoState extends State<PlatonicDemo> {
  double _eyeTheta = PlatonicDemo._initialEyeTheta;
  double _eyePhi = PlatonicDemo._initialEyePhi;

  bool _showAxes = true;
  bool _showTetrahedron = false;
  bool _showCube = true;
  bool _showOctahedron = false;
  bool _showDodecahedron = false;
  bool _showIcosahedron = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 13: 3D Transforms - Platonic Solids'),
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    ),
    body: _buildBody(),
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: PlatonicDemo._canvasFlex, child: _buildCanvas()),
        const SizedBox(width: 16),
        Expanded(flex: PlatonicDemo._controlsFlex, child: _buildControls()),
      ],
    ),
  );

  Widget _buildCanvas() => AspectRatio(
    aspectRatio: 1.0,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: CustomPaint(
        size: Size.infinite,
        painter: _PlatonicPainter(
          eyeR: PlatonicDemo._initialEyeR,
          eyeTheta: _eyeTheta,
          eyePhi: _eyePhi,
          showAxes: _showAxes,
          showTetrahedron: _showTetrahedron,
          showCube: _showCube,
          showOctahedron: _showOctahedron,
          showDodecahedron: _showDodecahedron,
          showIcosahedron: _showIcosahedron,
        ),
      ),
    ),
  );

  Widget _buildControls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildCheckbox('Axes', _showAxes, (v) => setState(() => _showAxes = v)),
      _buildCheckbox('Tetrahedron', _showTetrahedron, (v) => setState(() => _showTetrahedron = v)),
      _buildCheckbox('Cube', _showCube, (v) => setState(() => _showCube = v)),
      _buildCheckbox('Octahedron', _showOctahedron, (v) => setState(() => _showOctahedron = v)),
      _buildCheckbox('Dodecahedron', _showDodecahedron, (v) => setState(() => _showDodecahedron = v)),
      _buildCheckbox('Icosahedron', _showIcosahedron, (v) => setState(() => _showIcosahedron = v)),
      const SizedBox(height: 16),
      const Text(
        'Drag on the canvas to rotate the view.',
        style: TextStyle(fontSize: PlatonicDemo._hintFontSize, fontStyle: FontStyle.italic),
      ),
    ],
  );

  Widget _buildCheckbox(String label, bool value, ValueChanged<bool> onChanged) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
          Text(label),
        ],
      );

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * PlatonicDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * PlatonicDemo._dragSensitivity;
    });
  }
}

// ---------------------------------------------------------------------------
// 3D point and segment helpers
// ---------------------------------------------------------------------------

/// A 3D point with original coordinates.
class _Point3D {
  final double x;
  final double y;
  final double z;

  /// Projected 2D coordinates, set during painting.
  double projX = 0;
  double projY = 0;

  _Point3D(this.x, this.y, this.z);
}

/// A 3D line segment referencing two points by index.
class _Segment3D {
  final int p1;
  final int p2;

  const _Segment3D(this.p1, this.p2);
}

/// A named group of segments sharing a colour.
class _SolidGroup {
  final String name;
  final List<_Segment3D> segments;
  final List<_Point3D> points;
  final Color color;

  _SolidGroup({
    required this.name,
    required this.segments,
    required this.points,
    required this.color,
  });
}

// ---------------------------------------------------------------------------
// Platonic solid data — built via library functions
// ---------------------------------------------------------------------------

/// Converts a [SolidGeometry] from the library into a [_SolidGroup] by
/// extracting unique edges from its faces.
_SolidGroup _solidGroupFromGeometry(
  String name,
  Color color,
  SolidGeometry geometry,
) {
  final points = [
    for (final v in geometry.vertices) _Point3D(v.x, v.y, v.z),
  ];
  final edgeSet = <int>{};
  final segments = <_Segment3D>[];
  final vertexCount = geometry.vertices.length;

  for (final face in geometry.faces) {
    for (var i = 0; i < face.length; i++) {
      final a = face[i];
      final b = face[(i + 1) % face.length];
      // Canonical edge key so each edge is added only once.
      final key = a < b ? a * vertexCount + b : b * vertexCount + a;
      if (edgeSet.add(key)) {
        segments.add(_Segment3D(a, b));
      }
    }
  }

  return _SolidGroup(
    name: name,
    segments: segments,
    points: points,
    color: color,
  );
}

_SolidGroup _buildAxes() {
  final points = <_Point3D>[_Point3D(0, 0, 0)];
  final segments = <_Segment3D>[];
  const h = PlatonicDemo._axisHalfLength;

  for (final (x, y, z) in [(h, 0.0, 0.0), (0.0, h, 0.0), (0.0, 0.0, h)]) {
    final idx = points.length;
    points.add(_Point3D(x, y, z));
    segments.add(_Segment3D(0, idx));
  }

  return _SolidGroup(
    name: 'Axes',
    segments: segments,
    points: points,
    color: PlatonicDemo._axesColor,
  );
}

_SolidGroup _buildTetrahedronGroup() => _solidGroupFromGeometry(
  'Tetrahedron',
  PlatonicDemo._tetrahedronColor,
  buildTetrahedron(),
);

_SolidGroup _buildCubeGroup() => _solidGroupFromGeometry(
  'Cube',
  PlatonicDemo._cubeColor,
  buildCube(),
);

_SolidGroup _buildOctahedronGroup() => _solidGroupFromGeometry(
  'Octahedron',
  PlatonicDemo._octahedronColor,
  buildOctahedron(),
);

_SolidGroup _buildDodecahedronGroup() => _solidGroupFromGeometry(
  'Dodecahedron',
  PlatonicDemo._dodecahedronColor,
  buildDodecahedron(),
);

_SolidGroup _buildIcosahedronGroup() => _solidGroupFromGeometry(
  'Icosahedron',
  PlatonicDemo._icosahedronColor,
  buildIcosahedron(),
);

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _PlatonicPainter extends CustomPainter {
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool showAxes;
  final bool showTetrahedron;
  final bool showCube;
  final bool showOctahedron;
  final bool showDodecahedron;
  final bool showIcosahedron;

  _PlatonicPainter({
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.showAxes,
    required this.showTetrahedron,
    required this.showCube,
    required this.showOctahedron,
    required this.showDodecahedron,
    required this.showIcosahedron,
  });

  static final _viewport = WorldViewport(
    const Rect.fromLTRB(
      -PlatonicDemo._viewHalfExtent,
      -PlatonicDemo._viewHalfExtent,
      PlatonicDemo._viewHalfExtent,
      PlatonicDemo._viewHalfExtent,
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final proj = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    final groups = <(_SolidGroup, bool, double)>[
      (_buildAxes(), showAxes, PlatonicDemo._axisStrokeWidth),
      (_buildTetrahedronGroup(), showTetrahedron, PlatonicDemo._solidStrokeWidth),
      (_buildCubeGroup(), showCube, PlatonicDemo._solidStrokeWidth),
      (_buildOctahedronGroup(), showOctahedron, PlatonicDemo._solidStrokeWidth),
      (_buildDodecahedronGroup(), showDodecahedron, PlatonicDemo._solidStrokeWidth),
      (_buildIcosahedronGroup(), showIcosahedron, PlatonicDemo._solidStrokeWidth),
    ];

    for (final (group, visible, strokeWidth) in groups) {
      if (!visible) continue;

      // Transform all points using the library projection matrix.
      for (final pt in group.points) {
        final (px, py) = proj.apply(pt.x, pt.y, pt.z);
        pt.projX = px;
        pt.projY = py;
      }

      final paint = Paint()
        ..color = group.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;

      for (final seg in group.segments) {
        final p1 = group.points[seg.p1];
        final p2 = group.points[seg.p2];
        final s1 = _viewport.worldToScreen(Offset(p1.projX, p1.projY), size);
        final s2 = _viewport.worldToScreen(Offset(p2.projX, p2.projY), size);
        canvas.drawLine(s1, s2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PlatonicPainter oldDelegate) =>
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi ||
      showAxes != oldDelegate.showAxes ||
      showTetrahedron != oldDelegate.showTetrahedron ||
      showCube != oldDelegate.showCube ||
      showOctahedron != oldDelegate.showOctahedron ||
      showDodecahedron != oldDelegate.showDodecahedron ||
      showIcosahedron != oldDelegate.showIcosahedron;
}
