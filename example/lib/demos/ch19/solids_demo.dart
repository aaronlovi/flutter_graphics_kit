import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch19/Solids.frm — displays all five Platonic solids
/// side by side, each in its own panel with name, point count, segment count,
/// and edge/vertex verification status. Arrow keys rotate the viewpoint.
class SolidsDemo extends StatefulWidget {
  const SolidsDemo({super.key});

  // --- Eye / projection defaults ---
  static const _initialEyeR = 5.0;
  static const _initialEyeTheta = 0.4 * pi;
  static const _initialEyePhi = 0.1 * pi;
  static const _deltaTheta = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Viewport scale (matches VB6 ScaleLeft/Top/Width/Height: -2..2) ---
  static const _viewHalfExtent = 2.0;

  // --- Stroke ---
  static const _strokeWidth = 2.0;

  // --- Verification tolerance ---
  static const _verifyTolerance = 0.0001;

  // --- Layout ---
  static const _labelFontSize = 13.0;
  static const _verifyOkColor = Color(0xFF4CAF50);
  static const _verifyErrorColor = Color(0xFFF44336);
  static const _hintFontSize = 12.0;

  // --- Solid colours ---
  static const _solidColors = [
    Color(0xFFFF0000), // tetrahedron
    Color(0xFF008000), // cube
    Color(0xFF2196F3), // octahedron
    Color(0xFFFF00FF), // dodecahedron
    Color(0xFF008080), // icosahedron
  ];

  @override
  State<SolidsDemo> createState() => _SolidsDemoState();
}

class _SolidsDemoState extends State<SolidsDemo> {
  double _eyeTheta = SolidsDemo._initialEyeTheta;
  double _eyePhi = SolidsDemo._initialEyePhi;

  late final FocusNode _focusNode;
  late final List<_SolidData> _solids;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _solids = [
      _buildTetrahedron(),
      _buildCube(),
      _buildOctahedron(),
      _buildDodecahedron(),
      _buildIcosahedron(),
    ];
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 19: Solids - Platonic Solids'),
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    ),
    body: _buildBody(),
  );

  Widget _buildBody() => KeyboardListener(
    focusNode: _focusNode,
    autofocus: true,
    onKeyEvent: _onKeyEvent,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(child: _buildSolidsRow()),
            const SizedBox(height: 8),
            const Text(
              'Arrow keys or drag to rotate the view.',
              style: TextStyle(
                fontSize: SolidsDemo._hintFontSize,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildSolidsRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < _solids.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(child: _buildSolidPanel(i)),
      ],
    ],
  );

  Widget _buildSolidPanel(int index) {
    final solid = _solids[index];
    final verified = _verifySolid(solid);

    return Column(
      children: [
        Text(
          solid.name,
          style: const TextStyle(
            fontSize: SolidsDemo._labelFontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '${solid.points.length} points',
          style: const TextStyle(fontSize: SolidsDemo._labelFontSize),
        ),
        Text(
          '${solid.segments.length} segments',
          style: const TextStyle(fontSize: SolidsDemo._labelFontSize),
        ),
        Text(
          verified ? 'Verification: Ok' : 'Verification: Error',
          style: TextStyle(
            fontSize: SolidsDemo._labelFontSize,
            color: verified
                ? SolidsDemo._verifyOkColor
                : SolidsDemo._verifyErrorColor,
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: AspectRatio(
            aspectRatio: 1.0,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(),
                color: Colors.white,
              ),
              child: CustomPaint(
                size: Size.infinite,
                painter: _SolidPainter(
                  solid: solid,
                  eyeR: SolidsDemo._initialEyeR,
                  eyeTheta: _eyeTheta,
                  eyePhi: _eyePhi,
                  color: SolidsDemo._solidColors[index],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _onKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    setState(() {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= SolidsDemo._deltaTheta;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += SolidsDemo._deltaTheta;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= SolidsDemo._deltaTheta;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += SolidsDemo._deltaTheta;
        default:
          return;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * SolidsDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * SolidsDemo._dragSensitivity;
    });
  }
}

// ---------------------------------------------------------------------------
// Verification
// ---------------------------------------------------------------------------

/// Verifies all edges have the same length and all vertices are equidistant
/// from the origin (within tolerance).
bool _verifySolid(_SolidData solid) {
  if (solid.segments.isEmpty || solid.points.isEmpty) return false;

  // Check all edges same length.
  final firstSeg = solid.segments.first;
  final p1 = solid.points[firstSeg.p1];
  final p2 = solid.points[firstSeg.p2];
  final refDistSq = _distSq(p1, p2);

  for (var i = 1; i < solid.segments.length; i++) {
    final seg = solid.segments[i];
    final a = solid.points[seg.p1];
    final b = solid.points[seg.p2];
    if ((refDistSq - _distSq(a, b)).abs() > SolidsDemo._verifyTolerance) {
      return false;
    }
  }

  // Check all points same distance from origin.
  final firstPt = solid.points.first;
  final refRadiusSq = firstPt.x * firstPt.x +
      firstPt.y * firstPt.y +
      firstPt.z * firstPt.z;

  for (var i = 1; i < solid.points.length; i++) {
    final pt = solid.points[i];
    final rSq = pt.x * pt.x + pt.y * pt.y + pt.z * pt.z;
    if ((refRadiusSq - rSq).abs() > SolidsDemo._verifyTolerance) {
      return false;
    }
  }

  return true;
}

double _distSq(_Point3D a, _Point3D b) {
  final dx = a.x - b.x;
  final dy = a.y - b.y;
  final dz = a.z - b.z;
  return dx * dx + dy * dy + dz * dz;
}

// ---------------------------------------------------------------------------
// 3D data structures
// ---------------------------------------------------------------------------

class _Point3D {
  final double x;
  final double y;
  final double z;

  const _Point3D(this.x, this.y, this.z);
}

class _SegmentRef {
  final int p1;
  final int p2;

  const _SegmentRef(this.p1, this.p2);
}

class _SolidData {
  final String name;
  final List<_Point3D> points;
  final List<_SegmentRef> segments;

  const _SolidData({
    required this.name,
    required this.points,
    required this.segments,
  });
}

// ---------------------------------------------------------------------------
// Solid builders — ported from vb_reference/Ch19/Platonic.bas
// ---------------------------------------------------------------------------

/// Helper to build a solid from raw point and segment data, deduplicating
/// points by coordinate.
_SolidData _buildSolid(
  String name,
  List<(double, double, double)> rawPoints,
  List<(int, int)> rawSegments,
) {
  // VB6 uses 1-based indices; convert to 0-based.
  final points = rawPoints.map((p) => _Point3D(p.$1, p.$2, p.$3)).toList();
  final segments = rawSegments
      .map((s) => _SegmentRef(s.$1 - 1, s.$2 - 1))
      .toList();
  return _SolidData(name: name, points: points, segments: segments);
}

_SolidData _buildTetrahedron() {
  final invSqrt2_3 = 1.0 / sqrt(2.0 / 3.0);
  final twoSqrt2_3 = 2.0 * sqrt(2.0 / 3.0);
  final twoOverSqrt3 = 2.0 / sqrt(3.0);
  final oneOverSqrt3 = 1.0 / sqrt(3.0);

  final ay = invSqrt2_3;
  final by = invSqrt2_3 - twoSqrt2_3;

  return _buildSolid('Tetrahedron', [
    (0, ay, 0),                     // A (1)
    (twoOverSqrt3, by, 0),          // B (2)
    (-oneOverSqrt3, by, -1),        // C (3)
    (-oneOverSqrt3, by, 1),         // D (4)
  ], [
    (1, 2), (1, 3), (1, 4),
    (2, 3), (3, 4), (4, 2),
  ]);
}

_SolidData _buildCube() => _buildSolid('Cube', [
  (-1, 1, -1),   // A (1)
  (1, 1, -1),    // B (2)
  (1, 1, 1),     // C (3)
  (-1, 1, 1),    // D (4)
  (-1, -1, -1),  // E (5)
  (1, -1, -1),   // F (6)
  (1, -1, 1),    // G (7)
  (-1, -1, 1),   // H (8)
], [
  (1, 2), (2, 3), (3, 4), (4, 1), // top face
  (5, 6), (6, 7), (7, 8), (8, 5), // bottom face
  (1, 5), (2, 6), (3, 7), (4, 8), // verticals
]);

_SolidData _buildOctahedron() => _buildSolid('Octahedron', [
  (0, 1, 0),   // A (1)
  (1, 0, 0),   // B (2)
  (0, 0, -1),  // C (3)
  (-1, 0, 0),  // D (4)
  (0, 0, 1),   // E (5)
  (0, -1, 0),  // F (6)
], [
  (1, 2), (1, 3), (1, 4), (1, 5),
  (6, 2), (6, 3), (6, 4), (6, 5),
  (2, 3), (3, 4), (4, 5), (5, 2),
]);

_SolidData _buildDodecahedron() {
  const s = 1.0;
  const theta2 = pi / 10;
  const theta3 = 3 * pi / 10;
  const theta4 = pi / 5;

  final d1 = s / 2 / sin(theta4);
  final d2 = cos(theta4) * d1;
  final d3 = cos(theta2) * d1;
  final d4 = sin(theta2) * d1;
  final fx = (s * s - (2 * d3) * (2 * d3) -
          (d1 * d1 - d4 * d4 - d3 * d3)) /
      (2 * (d4 - d1));
  final d5 = sqrt((s * s +
          (2 * d3) * (2 * d3) -
          (d1 - fx) * (d1 - fx) -
          (d4 - fx) * (d4 - fx) -
          d3 * d3) /
      2);
  final fy = (fx * fx - d1 * d1 - d5 * d5) / (2 * d5);
  final ay = d5 + fy;

  return _buildSolid('Dodecahedron', [
    (d1, ay, 0),                                          // A (1)
    (d4, ay, d3),                                         // B (2)
    (-d2, ay, s / 2),                                     // C (3)
    (-d2, ay, -s / 2),                                    // D (4)
    (d4, ay, -d3),                                        // E (5)
    (fx, fy, 0),                                          // F (6)
    (fx * sin(theta2), fy, fx * cos(theta2)),             // G (7)
    (-fx * sin(theta3), fy, fx * cos(theta3)),            // H (8)
    (-fx * sin(theta3), fy, -fx * cos(theta3)),           // I (9)
    (fx * sin(theta2), fy, -fx * cos(theta2)),            // J (10)
    (fx * sin(theta3), -fy, fx * cos(theta3)),            // K (11)
    (-fx * sin(theta2), -fy, fx * cos(theta2)),           // L (12)
    (-fx, -fy, 0),                                        // M (13)
    (-fx * sin(theta2), -fy, -fx * cos(theta2)),          // N (14)
    (fx * sin(theta3), -fy, -fx * cos(theta3)),           // O (15)
    (d2, -ay, s / 2),                                     // P (16)
    (-d4, -ay, d3),                                       // Q (17)
    (-d1, -ay, 0),                                        // R (18)
    (-d4, -ay, -d3),                                      // S (19)
    (d2, -ay, -s / 2),                                    // T (20)
  ], [
    (1, 2), (2, 3), (3, 4), (4, 5), (5, 1),
    (1, 6), (2, 7), (3, 8), (4, 9), (5, 10),
    (6, 11), (11, 7), (7, 12), (12, 8), (8, 13),
    (13, 9), (9, 14), (14, 10), (10, 15), (15, 6),
    (16, 11), (17, 12), (18, 13), (19, 14), (20, 15),
    (16, 17), (17, 18), (18, 19), (19, 20), (20, 16),
  ]);
}

_SolidData _buildIcosahedron() {
  const s = 1.0;
  const theta4 = pi / 5;
  const theta2 = pi / 10;

  final d1 = s / 2 / sin(theta4);
  final d2 = cos(theta4) * d1;
  final d3 = cos(theta2) * d1;
  final d4 = sin(theta2) * d1;
  final d6 = sqrt(s * s - d1 * d1);
  final d7 = sqrt((d1 + d2) * (d1 + d2) - d2 * d2);
  final d8 = d7 - d6;
  final by = d8 / 2;
  final ay = by + d6;

  return _buildSolid('Icosahedron', [
    (0, ay, 0),          // A (1)
    (d1, by, 0),         // B (2)
    (d4, by, d3),        // C (3)
    (-d2, by, s / 2),    // D (4)
    (-d2, by, -s / 2),   // E (5)
    (d4, by, -d3),       // F (6)
    (d2, -by, s / 2),    // G (7)
    (-d4, -by, d3),      // H (8)
    (-d1, -by, 0),       // I (9)
    (-d4, -by, -d3),     // J (10)
    (d2, -by, -s / 2),   // K (11)
    (0, -ay, 0),         // L (12)
  ], [
    (1, 2), (1, 3), (1, 4), (1, 5), (1, 6),
    (2, 3), (3, 4), (4, 5), (5, 6), (6, 2),
    (2, 7), (7, 3), (3, 8), (8, 4), (4, 9),
    (9, 5), (5, 10), (10, 6), (6, 11), (11, 2),
    (7, 8), (8, 9), (9, 10), (10, 11), (11, 7),
    (7, 12), (8, 12), (9, 12), (10, 12), (11, 12),
  ]);
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _SolidPainter extends CustomPainter {
  final _SolidData solid;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final Color color;

  const _SolidPainter({
    required this.solid,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.color,
  });

  static final _viewport = WorldViewport(
    const Rect.fromLTRB(
      -SolidsDemo._viewHalfExtent,
      -SolidsDemo._viewHalfExtent,
      SolidsDemo._viewHalfExtent,
      SolidsDemo._viewHalfExtent,
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final proj = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = SolidsDemo._strokeWidth;

    for (final seg in solid.segments) {
      final a = solid.points[seg.p1];
      final b = solid.points[seg.p2];
      final (x1, y1) = proj.apply(a.x, a.y, a.z);
      final (x2, y2) = proj.apply(b.x, b.y, b.z);
      final s1 = _viewport.worldToScreen(Offset(x1, y1), size);
      final s2 = _viewport.worldToScreen(Offset(x2, y2), size);
      canvas.drawLine(s1, s2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SolidPainter oldDelegate) =>
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.eyeR != eyeR ||
      oldDelegate.color != color;
}
