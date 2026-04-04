import 'dart:math';

import 'package:flutter/material.dart';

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

  // --- Point deduplication precision ---
  static const _pointKeyPrecision = 8;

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
// 3D math helpers (ported from VB6 M3Ops.bas)
// ---------------------------------------------------------------------------

/// A 3D point with original and transformed coordinates.
class _Point3D {
  final List<double> coord; // [x, y, z, w]
  List<double> trans; // [x, y, z, w] after projection

  _Point3D(double x, double y, double z)
      : coord = [x, y, z, 1.0],
        trans = [0, 0, 0, 1.0];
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

/// Multiplies two 4x4 matrices represented as nested lists.
List<List<double>> _matMul(List<List<double>> a, List<List<double>> b) {
  final r = List.generate(4, (_) => List.filled(4, 0.0));
  for (var i = 0; i < 4; i++) {
    for (var j = 0; j < 4; j++) {
      var sum = 0.0;
      for (var k = 0; k < 4; k++) {
        sum += a[i][k] * b[k][j];
      }
      r[i][j] = sum;
    }
  }
  return r;
}

/// Applies a 4x4 matrix to a 4-element vector, with perspective divide
/// on x and y (preserving z for depth, matching VB6 m3ApplyFull).
List<double> _applyFull(List<double> v, List<List<double>> m) {
  final result = List.filled(4, 0.0);
  for (var i = 0; i < 4; i++) {
    var sum = 0.0;
    for (var j = 0; j < 4; j++) {
      sum += v[j] * m[j][i];
    }
    result[i] = sum;
  }
  final w = result[3];
  if (w != 0) {
    result[0] /= w;
    result[1] /= w;
  }
  result[3] = 1.0;
  return result;
}

/// Returns a 4x4 identity matrix.
List<List<double>> _identity() =>
    List.generate(4, (i) => List.generate(4, (j) => i == j ? 1.0 : 0.0));

/// Returns a 4x4 translation matrix.
List<List<double>> _translate(double tx, double ty, double tz) {
  final m = _identity();
  m[3][0] = tx;
  m[3][1] = ty;
  m[3][2] = tz;
  return m;
}

/// Returns a 4x4 perspective projection matrix along Z onto X-Y plane.
List<List<double>> _perspectiveXZ(double d) {
  final m = _identity();
  if (d != 0) m[2][3] = -1.0 / d;
  return m;
}

/// Applies a 4x4 matrix to a 4-element vector (standard, no perspective divide).
List<double> _apply(List<double> v, List<List<double>> m) {
  final r1 = v[0] * m[0][0] + v[1] * m[1][0] + v[2] * m[2][0] + m[3][0];
  final r2 = v[0] * m[0][1] + v[1] * m[1][1] + v[2] * m[2][1] + m[3][1];
  final r3 = v[0] * m[0][2] + v[1] * m[1][2] + v[2] * m[2][2] + m[3][2];
  return [r1, r2, r3, 1.0];
}

/// Builds a perspective projection matrix from spherical eye coordinates.
/// Matches VB6's m3PProject with m3Perspective mode.
List<List<double>> _buildProjectionMatrix(
  double eyeR,
  double eyePhi,
  double eyeTheta,
) {
  // Convert spherical to Cartesian.
  final cy = eyeR * sin(eyePhi);
  final r2 = eyeR * cos(eyePhi);
  final cx = r2 * cos(eyeTheta);
  final cz = r2 * sin(eyeTheta);

  // Focus at origin, UP = (0, 1, 0).
  const fx = 0.0;
  const fy = 0.0;
  const fz = 0.0;
  const ux = 0.0;
  const uy = 1.0;
  const uz = 0.0;

  // Step 1: Translate focus to origin.
  final m1 = _translate(-fx, -fy, -fz);

  final a = cx - fx;
  final b = cy - fy;
  final c = cz - fz;
  final d1 = sqrt(a * a + c * c);
  final d2 = sqrt(a * a + b * b + c * c);

  // Step 2: Rotate around Y to put centre of projection in Y-Z plane.
  final m2 = _identity();
  if (d1 != 0) {
    final sin1 = -a / d1;
    final cos1 = c / d1;
    m2[0][0] = cos1;
    m2[0][2] = -sin1;
    m2[2][0] = sin1;
    m2[2][2] = cos1;
  }

  // Step 3: Rotate around X to put centre of projection on Z axis.
  final m3 = _identity();
  if (d2 != 0) {
    final sin2 = b / d2;
    final cos2 = d1 / d2;
    m3[1][1] = cos2;
    m3[1][2] = sin2;
    m3[2][1] = -sin2;
    m3[2][2] = cos2;
  }

  // Step 4: Rotate around Z to put UP in Y-Z plane.
  final up1 = [ux, uy, uz, 1.0];
  final up2 = _apply(up1, m2);
  final up3 = _apply(up2, m3);
  final d3 = sqrt(up3[0] * up3[0] + up3[1] * up3[1]);
  final m4 = _identity();
  if (d3 != 0) {
    final sin3 = up3[0] / d3;
    final cos3 = up3[1] / d3;
    m4[0][0] = cos3;
    m4[0][1] = sin3;
    m4[1][0] = -sin3;
    m4[1][1] = cos3;
  }

  // Step 5: Perspective projection.
  final m5 = (d2 != 0) ? _perspectiveXZ(d2) : _identity();

  // Combine: M1 * M2 * M3 * M4 * M5.
  final m12 = _matMul(m1, m2);
  final m34 = _matMul(m3, m4);
  final m1234 = _matMul(m12, m34);
  return _matMul(m1234, m5);
}

// ---------------------------------------------------------------------------
// Platonic solid data (ported from VB6 CreateData)
// ---------------------------------------------------------------------------

/// Helper to build a group from a list of (x1,y1,z1, x2,y2,z2) segment tuples.
_SolidGroup _buildGroup(
  String name,
  Color color,
  List<List<double>> segData,
) {
  final points = <_Point3D>[];
  final segments = <_Segment3D>[];
  final pointIndex = <String, int>{};

  int getOrAddPoint(double x, double y, double z) {
    const p = PlatonicDemo._pointKeyPrecision;
    final key = '${x.toStringAsFixed(p)},${y.toStringAsFixed(p)},${z.toStringAsFixed(p)}';
    return pointIndex.putIfAbsent(key, () {
      points.add(_Point3D(x, y, z));
      return points.length - 1;
    });
  }

  for (final seg in segData) {
    final p1 = getOrAddPoint(seg[0], seg[1], seg[2]);
    final p2 = getOrAddPoint(seg[3], seg[4], seg[5]);
    segments.add(_Segment3D(p1, p2));
  }

  return _SolidGroup(name: name, segments: segments, points: points, color: color);
}

_SolidGroup _buildAxes() => _buildGroup('Axes', PlatonicDemo._axesColor, [
  [0, 0, 0, PlatonicDemo._axisHalfLength, 0, 0],
  [0, 0, 0, 0, PlatonicDemo._axisHalfLength, 0],
  [0, 0, 0, 0, 0, PlatonicDemo._axisHalfLength],
]);

_SolidGroup _buildTetrahedron() {
  final s = sqrt(6.0);
  final a = s / sqrt(3.0);
  final b = -a / 2;
  final c = a * sqrt(2.0) - 1;
  final d = s / 2;
  return _buildGroup('Tetrahedron', PlatonicDemo._tetrahedronColor, [
    [0, c, 0, a, -1, 0],
    [0, c, 0, b, -1, d],
    [0, c, 0, b, -1, -d],
    [b, -1, -d, b, -1, d],
    [b, -1, d, a, -1, 0],
    [a, -1, 0, b, -1, -d],
  ]);
}

_SolidGroup _buildCube() => _buildGroup('Cube', PlatonicDemo._cubeColor, [
  [-1, -1, -1, -1, 1, -1],
  [-1, 1, -1, 1, 1, -1],
  [1, 1, -1, 1, -1, -1],
  [1, -1, -1, -1, -1, -1],
  [-1, -1, 1, -1, 1, 1],
  [-1, 1, 1, 1, 1, 1],
  [1, 1, 1, 1, -1, 1],
  [1, -1, 1, -1, -1, 1],
  [-1, -1, -1, -1, -1, 1],
  [-1, 1, -1, -1, 1, 1],
  [1, 1, -1, 1, 1, 1],
  [1, -1, -1, 1, -1, 1],
]);

_SolidGroup _buildOctahedron() => _buildGroup('Octahedron', PlatonicDemo._octahedronColor, [
  [0, 1, 0, 1, 0, 0],
  [0, 1, 0, -1, 0, 0],
  [0, 1, 0, 0, 0, 1],
  [0, 1, 0, 0, 0, -1],
  [0, -1, 0, 1, 0, 0],
  [0, -1, 0, -1, 0, 0],
  [0, -1, 0, 0, 0, 1],
  [0, -1, 0, 0, 0, -1],
  [0, 0, 1, 1, 0, 0],
  [0, 0, 1, -1, 0, 0],
  [0, 0, -1, 1, 0, 0],
  [0, 0, -1, -1, 0, 0],
]);

_SolidGroup _buildDodecahedron() {
  const theta1 = pi * 0.4;
  const theta2 = pi * 0.8;
  final s1 = sin(theta1);
  final c1 = cos(theta1);
  final s2 = sin(theta2);
  final c2 = cos(theta2);

  final mVal = 1 - (2 - 2 * c1 - 4 * s1 * s1) / (2 * c1 - 2);
  final nVal = sqrt((2 - 2 * c1) - mVal * mVal) * (1 + (1 - c2) / (c1 - c2));
  final r = 2 / nVal;
  final a = r * s1;
  final b = r * s2;
  final c = r * c1;
  final d = r * c2;

  final x = (r * r * (2 - 2 * c1) - 4 * a * a) / (2 * c - 2 * r);
  final y = sqrt(r * sqrt(2 - 2 * c1) * r * sqrt(2 - 2 * c1) - (r - x) * (r - x));
  final y2 = y * (1 - c2) / (c1 - c2);

  return _buildGroup('Dodecahedron', PlatonicDemo._dodecahedronColor, [
    // Top pentagon
    [r, 1, 0, c, 1, a],
    [c, 1, a, d, 1, b],
    [d, 1, b, d, 1, -b],
    [d, 1, -b, c, 1, -a],
    [c, 1, -a, r, 1, 0],
    // Top downward edges
    [r, 1, 0, x, 1 - y, 0],
    [c, 1, a, x * c1, 1 - y, x * s1],
    [c, 1, -a, x * c1, 1 - y, -x * s1],
    [d, 1, b, x * c2, 1 - y, x * s2],
    [d, 1, -b, x * c2, 1 - y, -x * s2],
    // Middle
    [x, 1 - y, 0, -x * c2, 1 - y2, -x * s2],
    [x, 1 - y, 0, -x * c2, 1 - y2, x * s2],
    [x * c1, 1 - y, x * s1, -x * c2, 1 - y2, x * s2],
    [x * c1, 1 - y, x * s1, -x * c1, 1 - y2, x * s1],
    [x * c2, 1 - y, x * s2, -x * c1, 1 - y2, x * s1],
    [x * c2, 1 - y, x * s2, -x, 1 - y2, 0],
    [x * c2, 1 - y, -x * s2, -x, 1 - y2, 0],
    [x * c2, 1 - y, -x * s2, -x * c1, 1 - y2, -x * s1],
    [x * c1, 1 - y, -x * s1, -x * c1, 1 - y2, -x * s1],
    [x * c1, 1 - y, -x * s1, -x * c2, 1 - y2, -x * s2],
    // Bottom upward edges
    [-r, -1, 0, -x, 1 - y2, 0],
    [-c, -1, a, -x * c1, 1 - y2, x * s1],
    [-d, -1, b, -x * c2, 1 - y2, x * s2],
    [-d, -1, -b, -x * c2, 1 - y2, -x * s2],
    [-c, -1, -a, -x * c1, 1 - y2, -x * s1],
    // Bottom pentagon
    [-r, -1, 0, -c, -1, a],
    [-c, -1, a, -d, -1, b],
    [-d, -1, b, -d, -1, -b],
    [-d, -1, -b, -c, -1, -a],
    [-c, -1, -a, -r, -1, 0],
  ]);
}

_SolidGroup _buildIcosahedron() {
  const theta1 = pi * 0.4;
  const theta2 = pi * 0.8;
  final s1 = sin(theta1);
  final c1 = cos(theta1);
  final s2 = sin(theta2);
  final c2 = cos(theta2);

  final r = 2 / (2 * sqrt(1 - 2 * c1) + sqrt(3 / 4 * (2 - 2 * c1) - 2 * c2 - c2 * c2 - 1));
  final sLen = r * sqrt(2 - 2 * c1);
  final h = 1 - sqrt(sLen * sLen - r * r);
  final a = r * s1;
  final b = r * s2;
  final c = r * c1;
  final d = r * c2;

  return _buildGroup('Icosahedron', PlatonicDemo._icosahedronColor, [
    // Top ring
    [r, h, 0, c, h, a],
    [c, h, a, d, h, b],
    [d, h, b, d, h, -b],
    [d, h, -b, c, h, -a],
    [c, h, -a, r, h, 0],
    // Top point
    [r, h, 0, 0, 1, 0],
    [c, h, a, 0, 1, 0],
    [d, h, b, 0, 1, 0],
    [d, h, -b, 0, 1, 0],
    [c, h, -a, 0, 1, 0],
    // Bottom ring
    [-r, -h, 0, -c, -h, a],
    [-c, -h, a, -d, -h, b],
    [-d, -h, b, -d, -h, -b],
    [-d, -h, -b, -c, -h, -a],
    [-c, -h, -a, -r, -h, 0],
    // Bottom point
    [-r, -h, 0, 0, -1, 0],
    [-c, -h, a, 0, -1, 0],
    [-d, -h, b, 0, -1, 0],
    [-d, -h, -b, 0, -1, 0],
    [-c, -h, -a, 0, -1, 0],
    // Middle connections
    [r, h, 0, -d, -h, b],
    [r, h, 0, -d, -h, -b],
    [c, h, a, -d, -h, b],
    [c, h, a, -c, -h, a],
    [d, h, b, -c, -h, a],
    [d, h, b, -r, -h, 0],
    [d, h, -b, -r, -h, 0],
    [d, h, -b, -c, -h, -a],
    [c, h, -a, -c, -h, -a],
    [c, h, -a, -d, -h, -b],
  ]);
}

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

  @override
  void paint(Canvas canvas, Size size) {
    final proj = _buildProjectionMatrix(eyeR, eyePhi, eyeTheta);

    final groups = <(_SolidGroup, bool, double)>[
      (_buildAxes(), showAxes, PlatonicDemo._axisStrokeWidth),
      (_buildTetrahedron(), showTetrahedron, PlatonicDemo._solidStrokeWidth),
      (_buildCube(), showCube, PlatonicDemo._solidStrokeWidth),
      (_buildOctahedron(), showOctahedron, PlatonicDemo._solidStrokeWidth),
      (_buildDodecahedron(), showDodecahedron, PlatonicDemo._solidStrokeWidth),
      (_buildIcosahedron(), showIcosahedron, PlatonicDemo._solidStrokeWidth),
    ];

    // Map from world [-viewHalfExtent, viewHalfExtent] to screen coordinates.
    const half = PlatonicDemo._viewHalfExtent;
    final scaleX = size.width / (2 * half);
    final scaleY = size.height / (2 * half);
    final cx = size.width / 2;
    final cy = size.height / 2;

    for (final (group, visible, strokeWidth) in groups) {
      if (!visible) continue;

      // Transform all points.
      for (final pt in group.points) {
        pt.trans = _applyFull(pt.coord, proj);
      }

      final paint = Paint()
        ..color = group.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;

      for (final seg in group.segments) {
        final p1 = group.points[seg.p1].trans;
        final p2 = group.points[seg.p2].trans;
        final sx1 = cx + p1[0] * scaleX;
        final sy1 = cy - p1[1] * scaleY;
        final sx2 = cx + p2[0] * scaleX;
        final sy2 = cy - p2[1] * scaleY;
        canvas.drawLine(Offset(sx1, sy1), Offset(sx2, sy2), paint);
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
