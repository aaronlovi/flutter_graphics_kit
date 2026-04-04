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

}

/// Converts a [SolidGeometry] into a [_Wireframe] by extracting unique edges,
/// with optional uniform [scale] and offset ([cx], [cy], [cz]).
_Wireframe _wireframeFromGeometry(
  SolidGeometry geometry, {
  double scale = 1.0,
  double cx = 0.0,
  double cy = 0.0,
  double cz = 0.0,
}) {
  final w = _Wireframe();
  // Add all vertices as points, applying scale and offset.
  for (final v in geometry.vertices) {
    w.points.add([cx + v.x * scale, cy + v.y * scale, cz + v.z * scale]);
  }
  // Extract unique edges from faces.
  final edgeSet = <int>{};
  final vertexCount = geometry.vertices.length;
  for (final face in geometry.faces) {
    for (var i = 0; i < face.length; i++) {
      final a = face[i];
      final b = face[(i + 1) % face.length];
      final key = a < b ? a * vertexCount + b : b * vertexCount + a;
      if (edgeSet.add(key)) {
        w.segments.add(_Segment(a, b));
      }
    }
  }
  return w;
}

_Wireframe _buildTetrahedronWireframe(double scale) =>
    _wireframeFromGeometry(buildTetrahedron(), scale: scale);

_Wireframe _buildCubeWireframe(double cx, double cy, double cz, double side) =>
    _wireframeFromGeometry(buildCube(), scale: side / 2, cx: cx, cy: cy, cz: cz);

_Wireframe _buildOctahedronWireframe(double s) =>
    _wireframeFromGeometry(buildOctahedron(), scale: s);

_Wireframe _buildDodecahedronWireframe(double sideScale) =>
    _wireframeFromGeometry(buildDodecahedron(), scale: sideScale);

_Wireframe _buildIcosahedronWireframe(double sideScale) =>
    _wireframeFromGeometry(buildIcosahedron(), scale: sideScale);

_Wireframe _buildEightCubes() {
  final w = _Wireframe();
  const o = ShapesDemo._eightCubesOffset;
  const s = ShapesDemo._eightCubesSize;
  for (final sx in [-1.0, 1.0]) {
    for (final sy in [-1.0, 1.0]) {
      for (final sz in [-1.0, 1.0]) {
        final sub = _buildCubeWireframe(sx * o, sy * o, sz * o, s);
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

_Wireframe _buildStellateOctahedronWireframe(double s) {
  final base = buildOctahedron();
  final scaledVertices = [for (final v in base.vertices) v * s];
  final stellate = buildStellateSolid(scaledVertices, base.faces, s);
  return _wireframeFromGeometry(stellate);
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

_Wireframe _buildSphereWireframe(
  double cx, double cy, double cz,
  double radius,
  int numH, int numV,
) =>
    _wireframeFromGeometry(
      buildSphere(
        radius: radius,
        latDivisions: numV,
        lonDivisions: numH,
      ),
      cx: cx,
      cy: cy,
      cz: cz,
    );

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
        return _buildTetrahedronWireframe(ShapesDemo._tetrahedronScale);
      case _Shape3D.cube:
        return _buildCubeWireframe(0, 0, 0, ShapesDemo._cubeSize);
      case _Shape3D.octahedron:
        return _buildOctahedronWireframe(ShapesDemo._octahedronScale);
      case _Shape3D.dodecahedron:
        return _buildDodecahedronWireframe(ShapesDemo._dodecahedronScale);
      case _Shape3D.icosahedron:
        return _buildIcosahedronWireframe(ShapesDemo._icosahedronScale);
      case _Shape3D.eightCubes:
        return _buildEightCubes();
      case _Shape3D.stellateOctahedron:
        return _buildStellateOctahedronWireframe(ShapesDemo._stellateScale);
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
        return _buildSphereWireframe(0, 0, 0, ShapesDemo._sphereRadius,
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
