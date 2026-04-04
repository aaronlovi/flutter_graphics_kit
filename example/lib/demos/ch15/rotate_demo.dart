import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch15/Rotate.frm -- surface of revolution with
/// hidden surface removal. Rotates a 2D profile curve around the Y axis to
/// generate a 3D solid, rendered with optional backface culling and filled
/// polygons for hidden-surface demonstration.
class Ch15RotateDemo extends StatefulWidget {
  const Ch15RotateDemo({super.key});

  static const _title = 'Chapter 15: Hidden Surfaces - Rotate';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Revolution parameters ---
  static const _revolutionSteps = 12;

  // --- Drawing constants ---
  static const _wireframeStrokeWidth = 1.0;
  static const _wireframeColor = Color(0xFF000000);
  static const _fillColor = Color(0xFFC0FFC0);
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  // --- Curve geometry ---
  static const _sineWaveAmplitude = 0.7;
  static const _towerArcRadius = 1.0;
  static const _helixRadius = 2.0;
  static const _tornadoBaseRadius = 2.0;

  /// Small tolerance added to loop bounds to avoid floating-point
  /// truncation of the final step (matches VB6 Step-loop behaviour).
  static const _loopTolerance = 0.01;

  @override
  State<Ch15RotateDemo> createState() => _Ch15RotateDemoState();
}

/// The 14 curve presets from the VB6 source.
enum _CurveType {
  rectangle('Rectangle'),
  diamond('Diamond'),
  threeQuarterRect('3/4 Rectangle'),
  circle1('Circle 1'),
  circle2('Circle 2'),
  semicircle1('Semicircle 1'),
  semicircle2('Semicircle 2'),
  sineWave('Sine Wave'),
  urn('Urn'),
  goblet('Goblet'),
  football('Football'),
  tower('Tower'),
  helix('Helix'),
  tornado('Tornado');

  const _CurveType(this.label);
  final String label;
}

class _Ch15RotateDemoState extends State<Ch15RotateDemo> {
  _CurveType _selectedCurve = _CurveType.rectangle;
  double _eyeTheta = Ch15RotateDemo._defaultEyeTheta;
  double _eyePhi = Ch15RotateDemo._defaultEyePhi;
  bool _hideSurfaces = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Ch15RotateDemo._title)),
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
    width: Ch15RotateDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompactRadioGroup<_CurveType>(
            label: 'Curve',
            value: _selectedCurve,
            items: _CurveType.values,
            nameOf: (c) => c.label,
            onChanged: (c) => setState(() => _selectedCurve = c),
          ),
          const SizedBox(height: 8),
          _buildHideSurfacesCheckbox(),
        ],
      ),
    ),
  );

  Widget _buildHideSurfacesCheckbox() => Row(
    children: [
      SizedBox(
        width: CompactRadioGroup.defaultIconSize,
        height: CompactRadioGroup.defaultIconSize,
        child: Checkbox(
          value: _hideSurfaces,
          onChanged: (v) => setState(() => _hideSurfaces = v ?? false),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        'Hide Surfaces',
        style: TextStyle(fontSize: CompactRadioGroup.defaultItemFontSize),
      ),
    ],
  );

  Widget _buildCanvas() => KeyInterceptor(
    keys: KeyInterceptor.arrowKeys,
    onKey: _onArrowKey,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _RotatePainter(
            curveType: _selectedCurve,
            eyeR: Ch15RotateDemo._defaultEyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
            hideSurfaces: _hideSurfaces,
          ),
        ),
      ),
    ),
  );

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= Ch15RotateDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += Ch15RotateDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= Ch15RotateDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += Ch15RotateDemo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * Ch15RotateDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * Ch15RotateDemo._dragSensitivity;
    });
  }

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate the view. '
      'Toggle "Hide Surfaces" for backface-culled solid rendering.',
      style: const TextStyle(
        fontSize: Ch15RotateDemo._hintFontSize,
        color: Ch15RotateDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );
}

// ---------------------------------------------------------------------------
// Profile curve generation
// ---------------------------------------------------------------------------

/// A 3D point used as a profile curve vertex.
class _Point3 {
  final double x, y, z;
  const _Point3(this.x, this.y, this.z);
}

/// Builds the profile curve points for the given [type].
List<_Point3> _buildCurvePoints(_CurveType type) {
  final pts = <_Point3>[];

  switch (type) {
    case _CurveType.rectangle:
      pts.addAll(const [
        _Point3(-3, -1.5, 0),
        _Point3(-1, -1.5, 0),
        _Point3(-1, 1.5, 0),
        _Point3(-3, 1.5, 0),
        _Point3(-3, -1.5, 0),
      ]);

    case _CurveType.diamond:
      pts.addAll(const [
        _Point3(-3, 0, 0),
        _Point3(-2, -1, 0),
        _Point3(-1, 0, 0),
        _Point3(-2, 1, 0),
        _Point3(-3, 0, 0),
      ]);

    case _CurveType.threeQuarterRect:
      pts.addAll(const [
        _Point3(0, -1.5, 0),
        _Point3(0, 1.5, 0),
        _Point3(-3, 1.5, 0),
        _Point3(-3, -1.5, 0),
        _Point3(0, -1.5, 0),
      ]);

    case _CurveType.circle1:
      _addCirclePoints(pts, radius: 2, offset: 2);

    case _CurveType.circle2:
      _addCirclePoints(pts, radius: 1.5, offset: 2.5);

    case _CurveType.semicircle1:
      _addSemicirclePoints(pts, radius: 4, offset: 0);

    case _CurveType.semicircle2:
      _addSemicirclePoints(pts, radius: 2, offset: 2);

    case _CurveType.sineWave:
      _addSineWavePoints(pts);

    case _CurveType.urn:
      _addUrnPoints(pts);

    case _CurveType.goblet:
      pts.addAll(const [
        _Point3(0, 3.5, 0),
        _Point3(3, 3.5, 0),
        _Point3(2.5, 3, 0),
        _Point3(3, 1.5, 0),
        _Point3(2.5, 1, 0),
        _Point3(1, 1, 0),
        _Point3(0.5, 0.5, 0),
        _Point3(0.5, -1, 0),
        _Point3(1, -1.5, 0),
        _Point3(2, -1.5, 0),
        _Point3(2.5, -2, 0),
        _Point3(0, -2, 0),
        _Point3(0, 3.5, 0),
      ]);

    case _CurveType.football:
      for (var y = 4.0; y >= -4.0 - 0.01; y -= 0.5) {
        pts.add(_Point3(16 / 5 - y * y / 5, y, 0));
      }

    case _CurveType.tower:
      _addTowerPoints(pts);

    case _CurveType.helix:
      _addHelixPoints(pts);

    case _CurveType.tornado:
      _addTornadoPoints(pts);
  }

  return pts;
}

void _addCirclePoints(
  List<_Point3> pts, {
  required double radius,
  required double offset,
}) {
  final dtheta = pi / 8;
  pts.add(_Point3(offset + radius, 0, 0));
  for (var theta = -dtheta;
      theta >= -2 * pi + dtheta - Ch15RotateDemo._loopTolerance;
      theta -= dtheta) {
    pts.add(_Point3(
      offset + radius * cos(theta),
      radius * sin(theta),
      0,
    ));
  }
  pts.add(_Point3(offset + radius, 0, 0));
}

void _addSemicirclePoints(
  List<_Point3> pts, {
  required double radius,
  required double offset,
}) {
  final dtheta = pi / 8;
  pts.add(_Point3(offset, radius, 0));
  for (var theta = pi / 2 - dtheta;
      theta >= -pi / 2 + dtheta - Ch15RotateDemo._loopTolerance;
      theta -= dtheta) {
    pts.add(_Point3(
      offset + radius * cos(theta),
      radius * sin(theta),
      0,
    ));
  }
  pts.add(_Point3(offset, -radius, 0));
}

void _addSineWavePoints(List<_Point3> pts) {
  const r = Ch15RotateDemo._sineWaveAmplitude;
  final dtheta = pi / 10;
  pts.add(const _Point3(0, pi, 0));
  for (var theta = pi;
      theta >= -pi - Ch15RotateDemo._loopTolerance;
      theta -= dtheta) {
    pts.add(_Point3(1 + r + r * sin(2 * theta), theta, 0));
  }
  pts.add(const _Point3(0, -pi, 0));
  pts.add(const _Point3(0, pi, 0));
}

void _addUrnPoints(List<_Point3> pts) {
  final dtheta = pi / 10;
  pts.add(const _Point3(0, pi, 0));
  for (var theta = pi;
      theta >= -pi - Ch15RotateDemo._loopTolerance;
      theta -= dtheta) {
    pts.add(_Point3(
      pi / 2 + (-pi + theta) / 4 * sin(2 * theta),
      theta,
      0,
    ));
  }
  const thetaEnd = -pi;
  pts.add(_Point3(
    pi / 2 + (-pi + thetaEnd) / 4 * sin(2 * thetaEnd),
    thetaEnd,
    0,
  ));
  pts.add(const _Point3(0, -pi, 0));
  pts.add(const _Point3(0, pi, 0));
}

void _addTowerPoints(List<_Point3> pts) {
  const r = Ch15RotateDemo._towerArcRadius;
  final dtheta = pi / 8;

  for (var theta = -pi;
      theta <= -pi / 2 + Ch15RotateDemo._loopTolerance;
      theta += dtheta) {
    pts.add(_Point3(r + r * cos(theta), 4 * r + r * sin(theta), 0));
  }

  for (var theta = pi / 2;
      theta >= -pi / 2 - Ch15RotateDemo._loopTolerance;
      theta -= dtheta) {
    pts.add(_Point3(r + r * cos(theta), 2 * r + r * sin(theta), 0));
  }

  pts.add(const _Point3(Ch15RotateDemo._towerArcRadius, -3, 0));
  pts.add(const _Point3(0, -3, 0));
  pts.add(const _Point3(0, 4 * Ch15RotateDemo._towerArcRadius, 0));
}

void _addHelixPoints(List<_Point3> pts) {
  const r = Ch15RotateDemo._helixRadius;
  final dtheta = pi / 4;
  pts.add(const _Point3(0, pi, 0));
  for (var theta = pi;
      theta >= -pi - Ch15RotateDemo._loopTolerance;
      theta -= dtheta) {
    pts.add(_Point3(r * cos(theta / 2), theta, r * sin(theta / 2)));
  }
  const thetaEnd = -pi;
  pts.add(_Point3(
    Ch15RotateDemo._helixRadius * cos(thetaEnd / 2),
    thetaEnd,
    Ch15RotateDemo._helixRadius * sin(thetaEnd / 2),
  ));
  pts.add(const _Point3(0, -pi, 0));
  pts.add(const _Point3(0, pi, 0));
}

void _addTornadoPoints(List<_Point3> pts) {
  final dtheta = pi / 4;
  pts.add(const _Point3(0, pi, 0));
  for (var theta = pi;
      theta >= -pi - Ch15RotateDemo._loopTolerance;
      theta -= dtheta) {
    final r = Ch15RotateDemo._tornadoBaseRadius + theta / 2;
    pts.add(_Point3(r * cos(theta / 2), theta, r * sin(theta / 2)));
  }
  const thetaEnd = -pi;
  final rEnd = Ch15RotateDemo._tornadoBaseRadius + thetaEnd / 2;
  pts.add(_Point3(
    rEnd * cos(thetaEnd / 2),
    thetaEnd,
    rEnd * sin(thetaEnd / 2),
  ));
  pts.add(const _Point3(0, -pi, 0));
  pts.add(const _Point3(0, pi, 0));
}

// ---------------------------------------------------------------------------
// Surface of revolution: build faces as quads
// ---------------------------------------------------------------------------

/// A quad face defined by four 3D corners in order.
class _Face {
  final _Point3 p0, p1, p2, p3;
  const _Face(this.p0, this.p1, this.p2, this.p3);
}

/// Rotates a point around the Y axis by [theta] radians.
_Point3 _rotateAroundY(_Point3 pt, double theta) {
  final r = sqrt(pt.x * pt.x + pt.z * pt.z);
  final t = atan2(pt.z, pt.x);
  return _Point3(r * cos(t + theta), pt.y, r * sin(t + theta));
}

/// Generates quad faces by rotating [curvePoints] around the Y axis.
List<_Face> _buildRevolutionFaces(List<_Point3> curvePoints) {
  final faces = <_Face>[];
  final numSteps = Ch15RotateDemo._revolutionSteps;
  final dtheta = 2 * pi / numSteps;

  for (var step = 0; step < numSteps; step++) {
    final theta1 = step * dtheta;
    final theta2 = (step + 1) * dtheta;
    for (var i = 0; i < curvePoints.length - 1; i++) {
      final a = _rotateAroundY(curvePoints[i], theta1);
      final b = _rotateAroundY(curvePoints[i + 1], theta1);
      final c = _rotateAroundY(curvePoints[i + 1], theta2);
      final d = _rotateAroundY(curvePoints[i], theta2);
      faces.add(_Face(a, b, c, d));
    }
  }

  return faces;
}

/// Generates wireframe segments from faces (used for wireframe-only mode).
List<Segment3D> _buildWireframeFromFaces(List<_Face> faces) {
  final segments = <Segment3D>[];
  for (final f in faces) {
    segments.add(Segment3D(f.p0.x, f.p0.y, f.p0.z, f.p1.x, f.p1.y, f.p1.z));
    segments.add(Segment3D(f.p1.x, f.p1.y, f.p1.z, f.p2.x, f.p2.y, f.p2.z));
    segments.add(Segment3D(f.p2.x, f.p2.y, f.p2.z, f.p3.x, f.p3.y, f.p3.z));
    segments.add(Segment3D(f.p3.x, f.p3.y, f.p3.z, f.p0.x, f.p0.y, f.p0.z));
  }
  return segments;
}

// ---------------------------------------------------------------------------
// Backface culling and depth sorting
// ---------------------------------------------------------------------------

/// Computes the outward-facing normal of a quad face (cross product of two
/// edges). Returns (nx, ny, nz).
(double, double, double) _faceNormal(_Face f) {
  // Edge vectors: e1 = p1 - p0, e2 = p3 - p0
  final e1x = f.p1.x - f.p0.x;
  final e1y = f.p1.y - f.p0.y;
  final e1z = f.p1.z - f.p0.z;
  final e2x = f.p3.x - f.p0.x;
  final e2y = f.p3.y - f.p0.y;
  final e2z = f.p3.z - f.p0.z;

  return (
    e1y * e2z - e1z * e2y,
    e1z * e2x - e1x * e2z,
    e1x * e2y - e1y * e2x,
  );
}

/// Returns the centroid of a face.
_Point3 _faceCentroid(_Face f) => _Point3(
  (f.p0.x + f.p1.x + f.p2.x + f.p3.x) / 4,
  (f.p0.y + f.p1.y + f.p2.y + f.p3.y) / 4,
  (f.p0.z + f.p1.z + f.p2.z + f.p3.z) / 4,
);

/// Tests if a face is front-facing relative to the eye position.
bool _isFrontFacing(_Face face, double eyeX, double eyeY, double eyeZ) {
  final (nx, ny, nz) = _faceNormal(face);
  final c = _faceCentroid(face);

  // Vector from face centroid to eye
  final vx = eyeX - c.x;
  final vy = eyeY - c.y;
  final vz = eyeZ - c.z;

  // Dot product: if positive, the face is towards the eye
  return nx * vx + ny * vy + nz * vz > 0;
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _RotatePainter extends CustomPainter {
  final _CurveType curveType;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool hideSurfaces;

  const _RotatePainter({
    required this.curveType,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.hideSurfaces,
  });

  static const _marginFraction = 0.05;

  @override
  void paint(Canvas canvas, Size size) {
    final curvePoints = _buildCurvePoints(curveType);
    final faces = _buildRevolutionFaces(curvePoints);

    final proj = Matrix4x4.project(
      r: eyeR,
      theta: eyeTheta,
      phi: eyePhi,
    );

    if (!hideSurfaces) {
      _drawWireframe(canvas, size, faces, proj);
      return;
    }

    _drawSolidFaces(canvas, size, faces, proj);
  }

  void _drawWireframe(
    Canvas canvas,
    Size size,
    List<_Face> faces,
    Matrix4x4 proj,
  ) {
    final segments = _buildWireframeFromFaces(faces);
    final projected = projectSegments(segments, proj);

    WireframePainter(
      projected: projected,
      color: Ch15RotateDemo._wireframeColor,
      strokeWidth: Ch15RotateDemo._wireframeStrokeWidth,
      marginFraction: _marginFraction,
    ).paint(canvas, size);
  }

  void _drawSolidFaces(
    Canvas canvas,
    Size size,
    List<_Face> faces,
    Matrix4x4 proj,
  ) {
    // Compute eye position in Cartesian coordinates for culling.
    final eyeY = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final eyeX = r2 * cos(eyeTheta);
    final eyeZ = r2 * sin(eyeTheta);

    // Cull back faces.
    final frontFaces =
        faces.where((f) => _isFrontFacing(f, eyeX, eyeY, eyeZ)).toList();

    // Sort by distance from eye (painter's algorithm: farthest first).
    frontFaces.sort((a, b) {
      final ca = _faceCentroid(a);
      final cb = _faceCentroid(b);
      final da = _distSq(ca, eyeX, eyeY, eyeZ);
      final db = _distSq(cb, eyeX, eyeY, eyeZ);
      return db.compareTo(da);
    });

    // Compute bounding box for all projected face corners.
    final allProjected = <(double, double)>[];
    for (final f in frontFaces) {
      allProjected.add(proj.apply(f.p0.x, f.p0.y, f.p0.z));
      allProjected.add(proj.apply(f.p1.x, f.p1.y, f.p1.z));
      allProjected.add(proj.apply(f.p2.x, f.p2.y, f.p2.z));
      allProjected.add(proj.apply(f.p3.x, f.p3.y, f.p3.z));
    }

    if (allProjected.isEmpty) return;

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final (px, py) in allProjected) {
      minX = min(minX, px);
      minY = min(minY, py);
      maxX = max(maxX, px);
      maxY = max(maxY, py);
    }

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;
    if (dataWidth == 0 && dataHeight == 0) return;

    final margin = min(size.width, size.height) * _marginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataWidth == 0)
        ? availH / dataHeight
        : (dataHeight == 0)
            ? availW / dataWidth
            : min(availW / dataWidth, availH / dataHeight);

    final offsetX = (size.width - dataWidth * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataHeight * scale) / 2 - minY * scale;

    final fillPaint = Paint()
      ..color = Ch15RotateDemo._fillColor
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = Ch15RotateDemo._wireframeColor
      ..strokeWidth = Ch15RotateDemo._wireframeStrokeWidth
      ..style = PaintingStyle.stroke;

    for (final f in frontFaces) {
      final corners = [
        proj.apply(f.p0.x, f.p0.y, f.p0.z),
        proj.apply(f.p1.x, f.p1.y, f.p1.z),
        proj.apply(f.p2.x, f.p2.y, f.p2.z),
        proj.apply(f.p3.x, f.p3.y, f.p3.z),
      ];

      final path = Path();
      final (x0, y0) = corners[0];
      path.moveTo(
        x0 * scale + offsetX,
        size.height - (y0 * scale + offsetY),
      );
      for (var i = 1; i < corners.length; i++) {
        final (xi, yi) = corners[i];
        path.lineTo(
          xi * scale + offsetX,
          size.height - (yi * scale + offsetY),
        );
      }
      path.close();

      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
    }
  }

  double _distSq(_Point3 p, double ex, double ey, double ez) {
    final dx = p.x - ex;
    final dy = p.y - ey;
    final dz = p.z - ez;
    return dx * dx + dy * dy + dz * dz;
  }

  @override
  bool shouldRepaint(_RotatePainter oldDelegate) =>
      curveType != oldDelegate.curveType ||
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi ||
      hideSurfaces != oldDelegate.hideSurfaces;
}
