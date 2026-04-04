import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';


import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch13/Shapes.frm — 3D wireframe rendering of platonic
/// solids, parametric surfaces, and a sphere with perspective projection and
/// interactive camera rotation via drag gestures and arrow keys.
class ShapesDemo extends StatefulWidget {
  const ShapesDemo({super.key});

  static const _title = 'Chapter 13: 3D Graphics - Shapes';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 1500.0;
  static const _defaultEyeTheta = pi * 0.17;
  static const _defaultEyePhi = pi * 0.16;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Shape geometry constants ---
  static const _tetrahedronScale = 150.0;
  static const _cubeSize = 400.0;
  static const _octahedronScale = 300.0;
  static const _dodecahedronScale = 300.0;
  static const _icosahedronScale = 300.0;
  static const _eightCubesOffset = 150.0;
  static const _eightCubesSize = 100.0;
  static const _stellateScale = 250.0;
  static const _sphereRadius = 300.0;
  static const _sphereHSegments = 10;
  static const _sphereVSegments = 10;

  // --- Surface grid constants ---
  static const _surfaceMin = -300.0;
  static const _surfaceMax = 300.0;
  static const _surfaceGap = 25.0;

  // Surface1 (splash) constants
  static const _splashCosDiv = 25.0;
  static const _splashDampDiv = 20.0;
  static const _splashAmplitude = 200.0;

  // Surface2 (waves) constants
  static const _wavesAmplitude = 20.0;
  static const _wavesPeriod = 150.0;

  // Surface3 (dome) constants
  static const _domeHeight = 300.0;
  static const _domeDiv = 300.0;

  // Surface4 (monkey saddle) constants
  static const _monkeySaddleDiv = 40.0;
  static const _monkeySaddleCubicDiv = 3.0;

  // Surface5 (hill and hole) constants
  static const _hillHoleAmplitude = 100.0;
  static const _hillHoleNumerator = -5.0;
  static const _hillHoleDiv = 40.0;

  // --- Drawing constants ---
  static const _wireframeStrokeWidth = 1.0;
  static const _canvasScale = 400.0;
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<ShapesDemo> createState() => _ShapesDemoState();
}

enum _Shape3D {
  tetrahedron('Tetrahedron'),
  cube('Cube'),
  octahedron('Octahedron'),
  dodecahedron('Dodecahedron'),
  icosahedron('Icosahedron'),
  eightCubes('8 Cubes'),
  stellateOctahedron('Stellate Octahedron'),
  splash('Splash'),
  waves('Waves'),
  dome('Dome'),
  monkeySaddle('Monkey Saddle'),
  hillAndHole('Hill and Hole'),
  sphere('Sphere');

  const _Shape3D(this.label);
  final String label;
}

class _ShapesDemoState extends State<ShapesDemo> {
  _Shape3D _selectedShape = _Shape3D.tetrahedron;
  double _eyeTheta = ShapesDemo._defaultEyeTheta;
  double _eyePhi = ShapesDemo._defaultEyePhi;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ShapesDemo._title)),
    body: Column(
      children: [
        Expanded(
          child: Row(
            children: [
              _buildControlPanel(),
              Expanded(child: _buildCanvas()),
            ],
          ),
        ),
        _buildHint(),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: ShapesDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: CompactRadioGroup<_Shape3D>(
        label: 'Shape',
        value: _selectedShape,
        items: _Shape3D.values,
        nameOf: (s) => s.label,
        onChanged: (s) => setState(() => _selectedShape = s),
      ),
    ),
  );

  Widget _buildCanvas() => KeyInterceptor(keys: KeyInterceptor.arrowKeys,
    onKey: _onArrowKey,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _ShapesPainter(
            shape: _selectedShape,
            eyeR: ShapesDemo._defaultEyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
          ),
        ),
      ),
    ),
  );

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= ShapesDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += ShapesDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= ShapesDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += ShapesDemo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * ShapesDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * ShapesDemo._dragSensitivity;
    });
  }

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate the view.',
      style: const TextStyle(
        fontSize: ShapesDemo._hintFontSize,
        color: ShapesDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );
}

// ---------------------------------------------------------------------------
// 3D geometry data
// ---------------------------------------------------------------------------

class _Segment {
  final int p1;
  final int p2;
  const _Segment(this.p1, this.p2);
}

class _Wireframe {
  final List<List<double>> points = [];
  final List<_Segment> segments = [];

  int _addPoint(double x, double y, double z) {
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      if (p[0] == x && p[1] == y && p[2] == z) return i;
    }
    points.add([x, y, z]);
    return points.length - 1;
  }

  void addSegment(double x1, double y1, double z1,
                  double x2, double y2, double z2) {
    final p1 = _addPoint(x1, y1, z1);
    final p2 = _addPoint(x2, y2, z2);
    segments.add(_Segment(p1, p2));
  }

  /// Stellate: build a pyramid of height [l] over a polygon base.
  void stellate(double l, List<List<double>> coords) {
    // Centre of polygon
    var cx = 0.0, cy = 0.0, cz = 0.0;
    for (final c in coords) {
      cx += c[0]; cy += c[1]; cz += c[2];
    }
    cx /= coords.length;
    cy /= coords.length;
    cz /= coords.length;

    // Normal via cross product of first two edges
    final ax = coords[1][0] - coords[0][0];
    final ay = coords[1][1] - coords[0][1];
    final az = coords[1][2] - coords[0][2];
    final bx = coords[2][0] - coords[1][0];
    final by = coords[2][1] - coords[1][1];
    final bz = coords[2][2] - coords[1][2];
    var nx = ay * bz - az * by;
    var ny = az * bx - ax * bz;
    var nz = ax * by - ay * bx;

    // Scale normal to length l
    final nLen = sqrt(nx * nx + ny * ny + nz * nz);
    if (nLen > 0) {
      nx = nx / nLen * l;
      ny = ny / nLen * l;
      nz = nz / nLen * l;
    }

    // Apex
    final px = cx + nx, py = cy + ny, pz = cz + nz;

    // Build triangular faces
    for (var i = 0; i < coords.length; i++) {
      final c1 = coords[i];
      final c2 = coords[(i + 1) % coords.length];
      addSegment(c1[0], c1[1], c1[2], c2[0], c2[1], c2[2]);
      addSegment(c1[0], c1[1], c1[2], px, py, pz);
    }
  }
}

_Wireframe _buildTetrahedron(double sideLength) {
  final w = _Wireframe();
  final s = sqrt(6) * sideLength;
  final a = s / sqrt(3);
  final b = -a / 2;
  final c = a * sqrt(2) - 1;
  final d = s / 2;
  w.addSegment(0, c, 0, a, -1, 0);
  w.addSegment(0, c, 0, b, -1, d);
  w.addSegment(0, c, 0, b, -1, -d);
  w.addSegment(b, -1, -d, b, -1, d);
  w.addSegment(b, -1, d, a, -1, 0);
  w.addSegment(a, -1, 0, b, -1, -d);
  return w;
}

_Wireframe _buildCube(double cx, double cy, double cz, double side) {
  final w = _Wireframe();
  final s2 = side / 2;
  // Front face
  w.addSegment(cx + s2, cy + s2, cz + s2, cx + s2, cy - s2, cz + s2);
  w.addSegment(cx + s2, cy - s2, cz + s2, cx - s2, cy - s2, cz + s2);
  w.addSegment(cx - s2, cy - s2, cz + s2, cx - s2, cy + s2, cz + s2);
  w.addSegment(cx - s2, cy + s2, cz + s2, cx + s2, cy + s2, cz + s2);
  // Back face
  w.addSegment(cx + s2, cy + s2, cz - s2, cx + s2, cy - s2, cz - s2);
  w.addSegment(cx + s2, cy - s2, cz - s2, cx - s2, cy - s2, cz - s2);
  w.addSegment(cx - s2, cy - s2, cz - s2, cx - s2, cy + s2, cz - s2);
  w.addSegment(cx - s2, cy + s2, cz - s2, cx + s2, cy + s2, cz - s2);
  // Connecting edges
  w.addSegment(cx + s2, cy + s2, cz + s2, cx + s2, cy + s2, cz - s2);
  w.addSegment(cx + s2, cy - s2, cz + s2, cx + s2, cy - s2, cz - s2);
  w.addSegment(cx - s2, cy - s2, cz + s2, cx - s2, cy - s2, cz - s2);
  w.addSegment(cx - s2, cy + s2, cz + s2, cx - s2, cy + s2, cz - s2);
  return w;
}

_Wireframe _buildOctahedron(double s) {
  final w = _Wireframe();
  w.addSegment(0, s, 0, s, 0, 0);
  w.addSegment(0, s, 0, -s, 0, 0);
  w.addSegment(0, s, 0, 0, 0, s);
  w.addSegment(0, s, 0, 0, 0, -s);
  w.addSegment(0, -s, 0, s, 0, 0);
  w.addSegment(0, -s, 0, -s, 0, 0);
  w.addSegment(0, -s, 0, 0, 0, s);
  w.addSegment(0, -s, 0, 0, 0, -s);
  w.addSegment(0, 0, s, s, 0, 0);
  w.addSegment(0, 0, s, -s, 0, 0);
  w.addSegment(0, 0, -s, s, 0, 0);
  w.addSegment(0, 0, -s, -s, 0, 0);
  return w;
}

_Wireframe _buildDodecahedron(double sideScale) {
  final w = _Wireframe();
  const theta1 = pi * 0.4;
  const theta2 = pi * 0.8;
  final s1 = sin(theta1), c1 = cos(theta1);
  final s2 = sin(theta2), c2 = cos(theta2);

  final m = 1 - (2 - 2 * c1 - 4 * s1 * s1) / (2 * c1 - 2);
  final n = sqrt((2 - 2 * c1) - m * m) * (1 + (1 - c2) / (c1 - c2));
  final r = 2 / n * sideScale;
  final s = r * sqrt(2 - 2 * c1);
  final a = r * s1, b = r * s2, c = r * c1, d = r * c2;

  final x = (r * r * (2 - 2 * c1) - 4 * a * a) / (2 * c - 2 * r);
  final y = sqrt(s * s - (r - x) * (r - x));
  final y2 = y * (1 - c2) / (c1 - c2);

  // Top face
  w.addSegment(r, sideScale, 0, c, sideScale, a);
  w.addSegment(c, sideScale, a, d, sideScale, b);
  w.addSegment(d, sideScale, b, d, sideScale, -b);
  w.addSegment(d, sideScale, -b, c, sideScale, -a);
  w.addSegment(c, sideScale, -a, r, sideScale, 0);

  // Top downward edges
  w.addSegment(r, sideScale, 0, x, sideScale - y, 0);
  w.addSegment(c, sideScale, a, x * c1, sideScale - y, x * s1);
  w.addSegment(c, sideScale, -a, x * c1, sideScale - y, -x * s1);
  w.addSegment(d, sideScale, b, x * c2, sideScale - y, x * s2);
  w.addSegment(d, sideScale, -b, x * c2, sideScale - y, -x * s2);

  // Middle edges
  w.addSegment(x, sideScale - y, 0, -x * c2, sideScale - y2, -x * s2);
  w.addSegment(x, sideScale - y, 0, -x * c2, sideScale - y2, x * s2);
  w.addSegment(x * c1, sideScale - y, x * s1, -x * c2, sideScale - y2, x * s2);
  w.addSegment(x * c1, sideScale - y, x * s1, -x * c1, sideScale - y2, x * s1);
  w.addSegment(x * c2, sideScale - y, x * s2, -x * c1, sideScale - y2, x * s1);
  w.addSegment(x * c2, sideScale - y, x * s2, -x, sideScale - y2, 0);
  w.addSegment(x * c2, sideScale - y, -x * s2, -x, sideScale - y2, 0);
  w.addSegment(x * c2, sideScale - y, -x * s2, -x * c1, sideScale - y2, -x * s1);
  w.addSegment(x * c1, sideScale - y, -x * s1, -x * c1, sideScale - y2, -x * s1);
  w.addSegment(x * c1, sideScale - y, -x * s1, -x * c2, sideScale - y2, -x * s2);

  // Bottom upward edges
  w.addSegment(-r, -sideScale, 0, -x, sideScale - y2, 0);
  w.addSegment(-c, -sideScale, a, -x * c1, sideScale - y2, x * s1);
  w.addSegment(-d, -sideScale, b, -x * c2, sideScale - y2, x * s2);
  w.addSegment(-d, -sideScale, -b, -x * c2, sideScale - y2, -x * s2);
  w.addSegment(-c, -sideScale, -a, -x * c1, sideScale - y2, -x * s1);

  // Bottom face
  w.addSegment(-r, -sideScale, 0, -c, -sideScale, a);
  w.addSegment(-c, -sideScale, a, -d, -sideScale, b);
  w.addSegment(-d, -sideScale, b, -d, -sideScale, -b);
  w.addSegment(-d, -sideScale, -b, -c, -sideScale, -a);
  w.addSegment(-c, -sideScale, -a, -r, -sideScale, 0);

  return w;
}

_Wireframe _buildIcosahedron(double sideScale) {
  final w = _Wireframe();
  const theta1 = pi * 0.4;
  const theta2 = pi * 0.8;
  final s1 = sin(theta1), c1 = cos(theta1);
  final s2 = sin(theta2), c2 = cos(theta2);

  final r = 2 / (2 * sqrt(1 - 2 * c1) +
      sqrt(3 / 4 * (2 - 2 * c1) - 2 * c2 - c2 * c2 - 1)) * sideScale;
  final s = r * sqrt(2 - 2 * c1);
  final h = 1 - sqrt(s * s - r * r);
  final a = r * s1, b = r * s2, c = r * c1, d = r * c2;

  // Top pentagon
  w.addSegment(r, h, 0, c, h, a);
  w.addSegment(c, h, a, d, h, b);
  w.addSegment(d, h, b, d, h, -b);
  w.addSegment(d, h, -b, c, h, -a);
  w.addSegment(c, h, -a, r, h, 0);
  // Top to bottom point
  w.addSegment(r, h, 0, 0, -sideScale, 0);
  w.addSegment(c, h, a, 0, -sideScale, 0);
  w.addSegment(d, h, b, 0, -sideScale, 0);
  w.addSegment(d, h, -b, 0, -sideScale, 0);
  w.addSegment(c, h, -a, 0, -sideScale, 0);
  // Bottom pentagon
  w.addSegment(-r, -h, 0, -c, -h, a);
  w.addSegment(-c, -h, a, -d, -h, b);
  w.addSegment(-d, -h, b, -d, -h, -b);
  w.addSegment(-d, -h, -b, -c, -h, -a);
  w.addSegment(-c, -h, -a, -r, -h, 0);
  // Bottom to top point
  w.addSegment(-r, -h, 0, 0, sideScale, 0);
  w.addSegment(-c, -h, a, 0, sideScale, 0);
  w.addSegment(-d, -h, b, 0, sideScale, 0);
  w.addSegment(-d, -h, -b, 0, sideScale, 0);
  w.addSegment(-c, -h, -a, 0, sideScale, 0);
  // Middle edges
  w.addSegment(r, h, 0, -d, -h, b);
  w.addSegment(r, h, 0, -d, -h, -b);
  w.addSegment(c, h, a, -d, -h, b);
  w.addSegment(c, h, a, -c, -h, a);
  w.addSegment(d, h, b, -c, -h, a);
  w.addSegment(d, h, b, -r, -h, 0);
  w.addSegment(d, h, -b, -r, -h, 0);
  w.addSegment(d, h, -b, -c, -h, -a);
  w.addSegment(c, h, -a, -c, -h, -a);
  w.addSegment(c, h, -a, -d, -h, -b);

  return w;
}

_Wireframe _buildEightCubes() {
  final w = _Wireframe();
  const o = ShapesDemo._eightCubesOffset;
  const s = ShapesDemo._eightCubesSize;
  for (final sx in [-1.0, 1.0]) {
    for (final sy in [-1.0, 1.0]) {
      for (final sz in [-1.0, 1.0]) {
        final sub = _buildCube(sx * o, sy * o, sz * o, s);
        for (final seg in sub.segments) {
          final p1 = sub.points[seg.p1];
          final p2 = sub.points[seg.p2];
          w.addSegment(p1[0], p1[1], p1[2], p2[0], p2[1], p2[2]);
        }
      }
    }
  }
  return w;
}

_Wireframe _buildStellateOctahedron(double s) {
  final w = _Wireframe();
  // 8 triangular faces of an octahedron, each stellated outward
  w.stellate(s, [[0, s, 0], [0, 0, s], [s, 0, 0]]);
  w.stellate(s, [[0, s, 0], [s, 0, 0], [0, 0, -s]]);
  w.stellate(s, [[0, s, 0], [0, 0, -s], [-s, 0, 0]]);
  w.stellate(s, [[0, s, 0], [-s, 0, 0], [0, 0, s]]);
  w.stellate(s, [[0, -s, 0], [s, 0, 0], [0, 0, s]]);
  w.stellate(s, [[0, -s, 0], [0, 0, -s], [s, 0, 0]]);
  w.stellate(s, [[0, -s, 0], [-s, 0, 0], [0, 0, -s]]);
  w.stellate(s, [[0, -s, 0], [0, 0, s], [-s, 0, 0]]);
  return w;
}

_Wireframe _buildSurfaceSplash() {
  final w = _Wireframe();
  const sMin = ShapesDemo._surfaceMin;
  const sMax = ShapesDemo._surfaceMax;
  const gap = ShapesDemo._surfaceGap;

  for (var i = sMin; i <= sMax; i += gap) {
    for (var j = sMin; j <= sMax - gap; j += gap) {
      final r1 = sqrt(i * i + j * j);
      final r2 = sqrt(i * i + (j + gap) * (j + gap));
      final z1 = ShapesDemo._splashAmplitude *
          cos(r1 / ShapesDemo._splashCosDiv) /
          (1 + r1 / ShapesDemo._splashDampDiv);
      final z2 = ShapesDemo._splashAmplitude *
          cos(r2 / ShapesDemo._splashCosDiv) /
          (1 + r2 / ShapesDemo._splashDampDiv);
      w.addSegment(i, z1, j, i, z2, j + gap);
      w.addSegment(j, z1, i, j + gap, z2, i);
    }
  }
  return w;
}

_Wireframe _buildSurfaceWaves() {
  final w = _Wireframe();
  const sMin = ShapesDemo._surfaceMin;
  const sMax = ShapesDemo._surfaceMax;
  const gap = ShapesDemo._surfaceGap;

  for (var i = sMin; i <= sMax; i += gap) {
    for (var j = sMin; j <= sMax - gap; j += gap) {
      final z1 = ShapesDemo._wavesAmplitude *
          (cos(i * pi / ShapesDemo._wavesPeriod) +
              cos(j * pi / ShapesDemo._wavesPeriod));
      final z2 = ShapesDemo._wavesAmplitude *
          (cos(i * pi / ShapesDemo._wavesPeriod) +
              cos((j + gap) * pi / ShapesDemo._wavesPeriod));
      w.addSegment(i, z1, j, i, z2, j + gap);
      w.addSegment(j, z1, i, j + gap, z2, i);
    }
  }
  return w;
}

_Wireframe _buildSurfaceDome() {
  final w = _Wireframe();
  const sMin = ShapesDemo._surfaceMin;
  const sMax = ShapesDemo._surfaceMax;
  const gap = ShapesDemo._surfaceGap;

  for (var i = sMin; i <= sMax; i += gap) {
    for (var j = sMin; j <= sMax - gap; j += gap) {
      final z1 = ShapesDemo._domeHeight -
          (i * i + j * j) / ShapesDemo._domeDiv;
      final z2 = ShapesDemo._domeHeight -
          (i * i + (j + gap) * (j + gap)) / ShapesDemo._domeDiv;
      w.addSegment(i, z1, j, i, z2, j + gap);
      w.addSegment(j, z1, i, j + gap, z2, i);
    }
  }
  return w;
}

_Wireframe _buildSurfaceMonkeySaddle() {
  final w = _Wireframe();
  const sMin = ShapesDemo._surfaceMin;
  const sMax = ShapesDemo._surfaceMax;
  const gap = ShapesDemo._surfaceGap;
  const div = ShapesDemo._monkeySaddleDiv;
  const cubicDiv = ShapesDemo._monkeySaddleCubicDiv;

  for (var i = sMin; i <= sMax; i += gap) {
    for (var j = sMin; j <= sMax - gap; j += gap) {
      var x = i / div;
      var y = j / div;
      final z1 = x * x * x / cubicDiv - x * y * y;
      y = (j + gap) / div;
      final z2 = x * x * x / cubicDiv - x * y * y;

      w.addSegment(i, z1, j, i, z2, j + gap);

      x = j / div;
      y = i / div;
      final z3 = x * x * x / cubicDiv - x * y * y;
      x = (j + gap) / div;
      final z4 = x * x * x / cubicDiv - x * y * y;
      w.addSegment(j, z3, i, j + gap, z4, i);
    }
  }
  return w;
}

_Wireframe _buildSurfaceHillAndHole() {
  final w = _Wireframe();
  const sMin = ShapesDemo._surfaceMin;
  const sMax = ShapesDemo._surfaceMax;
  const gap = ShapesDemo._surfaceGap;
  const amp = ShapesDemo._hillHoleAmplitude;
  const num = ShapesDemo._hillHoleNumerator;
  const div = ShapesDemo._hillHoleDiv;

  for (var i = sMin; i <= sMax; i += gap) {
    for (var j = sMin; j <= sMax - gap; j += gap) {
      var x = i / div;
      var y = j / div;
      final z1 = amp * (num * x / (x * x + y * y + 1));
      y = (j + gap) / div;
      final z2 = amp * (num * x / (x * x + y * y + 1));

      w.addSegment(i, z1, j, i, z2, j + gap);

      x = j / div;
      y = i / div;
      final z3 = amp * (num * x / (x * x + y * y + 1));
      x = (j + gap) / div;
      final z4 = amp * (num * x / (x * x + y * y + 1));
      w.addSegment(j, z3, i, j + gap, z4, i);
    }
  }
  return w;
}

_Wireframe _buildSphere(double cx, double cy, double cz, double radius,
    int numH, int numV) {
  final w = _Wireframe();
  final dtheta = 2 * pi / numH;
  final dphi = pi / numV;

  var theta1 = 0.0;
  for (var t = 0; t < numH; t++) {
    final theta2 = theta1 + dtheta;
    var phi1 = -pi / 2;
    var x11 = 0.0, y11 = -radius, z11 = 0.0;
    var x21 = 0.0, y21 = -radius, z21 = 0.0;

    for (var p = 1; p <= numV; p++) {
      final phi2 = phi1 + dphi;
      final y12 = radius * sin(phi2);
      final rr = radius * cos(phi2);
      final x12 = rr * cos(theta1);
      final z12 = rr * sin(theta1);
      final y22 = radius * sin(phi2);
      final x22 = rr * cos(theta2);
      final z22 = rr * sin(theta2);

      // Vertical edge (theta1 direction)
      w.addSegment(cx + x11, cy + y11, cz + z11,
                   cx + x12, cy + y12, cz + z12);
      // Horizontal edge: bottom triangle connects to theta2,
      // all other rows connect to the previous theta2 point.
      if (p == 1) {
        w.addSegment(cx + x11, cy + y11, cz + z11,
                     cx + x22, cy + y22, cz + z22);
      } else {
        w.addSegment(cx + x11, cy + y11, cz + z11,
                     cx + x21, cy + y21, cz + z21);
      }

      x11 = x12; y11 = y12; z11 = z12;
      x21 = x22; y21 = y22; z21 = z22;
      phi1 = phi2;
    }
    theta1 = theta2;
  }
  return w;
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _ShapesPainter extends CustomPainter {
  final _Shape3D shape;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;

  const _ShapesPainter({
    required this.shape,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final wireframe = _buildWireframe();
    final proj = Matrix4x4.project(
      r: eyeR, theta: eyeTheta, phi: eyePhi,
    );

    // Transform all points via the library projection.
    final transformed = wireframe.points
        .map((p) => proj.apply3d(p[0], p[1], p[2]))
        .toList();

    // Map from VB6 coordinate system (ScaleLeft=-400, ScaleWidth=800,
    // ScaleTop=400, ScaleHeight=-800) to canvas pixels.
    final cx = size.width / 2;
    final cy = size.height / 2;
    final scale = min(size.width, size.height) /
        (ShapesDemo._canvasScale * 2);

    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = ShapesDemo._wireframeStrokeWidth
      ..style = PaintingStyle.stroke;

    for (final seg in wireframe.segments) {
      final p1 = transformed[seg.p1];
      final p2 = transformed[seg.p2];
      // Skip segments with points behind the camera.
      if (!p1.$3.isFinite || !p2.$3.isFinite) continue;
      if (p1.$3 >= eyeR || p2.$3 >= eyeR) continue;

      final x1 = cx + p1.$1 * scale;
      final y1 = cy - p1.$2 * scale; // VB6 Y axis inverted
      final x2 = cx + p2.$1 * scale;
      final y2 = cy - p2.$2 * scale;
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
    }
  }

  _Wireframe _buildWireframe() {
    switch (shape) {
      case _Shape3D.tetrahedron:
        return _buildTetrahedron(ShapesDemo._tetrahedronScale);
      case _Shape3D.cube:
        return _buildCube(0, 0, 0, ShapesDemo._cubeSize);
      case _Shape3D.octahedron:
        return _buildOctahedron(ShapesDemo._octahedronScale);
      case _Shape3D.dodecahedron:
        return _buildDodecahedron(ShapesDemo._dodecahedronScale);
      case _Shape3D.icosahedron:
        return _buildIcosahedron(ShapesDemo._icosahedronScale);
      case _Shape3D.eightCubes:
        return _buildEightCubes();
      case _Shape3D.stellateOctahedron:
        return _buildStellateOctahedron(ShapesDemo._stellateScale);
      case _Shape3D.splash:
        return _buildSurfaceSplash();
      case _Shape3D.waves:
        return _buildSurfaceWaves();
      case _Shape3D.dome:
        return _buildSurfaceDome();
      case _Shape3D.monkeySaddle:
        return _buildSurfaceMonkeySaddle();
      case _Shape3D.hillAndHole:
        return _buildSurfaceHillAndHole();
      case _Shape3D.sphere:
        return _buildSphere(0, 0, 0, ShapesDemo._sphereRadius,
            ShapesDemo._sphereHSegments, ShapesDemo._sphereVSegments);
    }
  }

  @override
  bool shouldRepaint(_ShapesPainter oldDelegate) =>
      shape != oldDelegate.shape ||
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi;
}
