import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch15/Trans2.frm — 3D surface generation by sweeping
/// a 2D curve through a sequence of transformations, rendered as depth-sorted
/// filled faces with backface culling for hidden surface removal.
class Trans2Demo extends StatefulWidget {
  const Trans2Demo({super.key});

  static const _title =
      'Chapter 15: Hidden Surfaces - Transform Sweep (Filled)';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Geometry constants ---
  static const _lineExtent = 2.0;
  static const _squareExtent = 2.0;
  static const _offSquareMin = 1.0;
  static const _offSquareMax = 3.0;
  static const _circleRadius = 2.0;
  static const _offCircleRadius = 1.0;
  static const _offCircleOffset = 2.0;
  static const _starOuterRadius = 2.0;
  static const _starInnerRadius = 1.0;
  static const _starPoints = 5;
  static const _semicircleRadius = 2.0;
  static const _hexagonRadius = 3.0;
  static const _hexagonSides = 6;
  static const _offHexRadius = 2.0;
  static const _circleSegments = 16;

  // --- Transformation constants ---
  static const _shortSteps = 9;
  static const _longSteps = 18;
  static const _shortYDivisor = 2.0;
  static const _longYDivisor = 4.0;
  static const _twistDtheta = pi / 12;
  static const _waverAmplitude = pi / 2;
  static const _growScaleDivisor = 9.0;
  static const _shrinkGrowFrequency = 2.0;
  static const _shrinkGrowAmplitude = 0.5;

  // --- Drawing constants ---
  static const _outlineStrokeWidth = 0.5;
  static const _marginFraction = 0.05;
  static const _controlPanelWidth = 220.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _faceAlpha = 200;
  static const _faceLightColor = Color(0xFF6699CC);
  static const _faceDarkColor = Color(0xFF334466);
  static const _outlineColor = Color(0xFF222222);
  static const _depthEpsilon = 0.01;
  static const _depthClampMin = -1.0;
  static const _depthClampMax = 1.0;
  static const _vertexCount = 4;

  @override
  State<Trans2Demo> createState() => _Trans2DemoState();
}

/// Available curve shapes for the sweep profile.
enum _CurveShape {
  lineSegment('Line Segment'),
  square('Square'),
  offCenterSquare('Off Center Square'),
  circle('Circle'),
  offCenterCircle('Off Center Circle'),
  star('Star'),
  semicircle('Semicircle'),
  hexagon('Hexagon'),
  offCenterHexagon('Off Center Hexagon');

  const _CurveShape(this.label);
  final String label;
}

/// Available transformation sequences for the sweep operation.
enum _TransformType {
  upTwist('Up, Twist'),
  upShrink('Up, Shrink'),
  upShrinkTwist('Up, Shrink, Twist'),
  upShrinkGrow('Up, Shrink/Grow'),
  weird('Weird'),
  growRotate('Grow, Rotate'),
  xRotate('X Rotate'),
  yRotate('Y Rotate'),
  zRotate('Z Rotate');

  const _TransformType(this.label);
  final String label;
}

/// A quadrilateral face in 3D space with four vertices.
class _Face3D {
  final (double, double, double) p0;
  final (double, double, double) p1;
  final (double, double, double) p2;
  final (double, double, double) p3;

  const _Face3D(this.p0, this.p1, this.p2, this.p3);

  /// Computes the face normal via cross product of two edges.
  (double, double, double) get normal {
    final (x0, y0, z0) = p0;
    final (x1, y1, z1) = p1;
    final (x2, y2, z2) = p2;
    final ax = x1 - x0;
    final ay = y1 - y0;
    final az = z1 - z0;
    final bx = x2 - x1;
    final by = y2 - y1;
    final bz = z2 - z1;
    return (ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx);
  }

  /// Average Z of all four vertices (for depth sorting).
  double get averageZ {
    final (_, _, z0) = p0;
    final (_, _, z1) = p1;
    final (_, _, z2) = p2;
    final (_, _, z3) = p3;
    return (z0 + z1 + z2 + z3) / Trans2Demo._vertexCount;
  }
}

/// A projected face ready for painting, with its depth and culling state.
class _ProjectedFace {
  final List<Offset> vertices;
  final double depth;
  final bool isCulled;

  const _ProjectedFace({
    required this.vertices,
    required this.depth,
    required this.isCulled,
  });
}

class _Trans2DemoState extends State<Trans2Demo> {
  _CurveShape _selectedCurve = _CurveShape.lineSegment;
  _TransformType _selectedTransform = _TransformType.upTwist;
  double _eyeTheta = Trans2Demo._defaultEyeTheta;
  double _eyePhi = Trans2Demo._defaultEyePhi;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Trans2Demo._title)),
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
    width: Trans2Demo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompactRadioGroup<_CurveShape>(
            label: 'Curve',
            value: _selectedCurve,
            items: _CurveShape.values,
            nameOf: (c) => c.label,
            onChanged: (c) => setState(() => _selectedCurve = c),
          ),
          const SizedBox(height: 12),
          CompactRadioGroup<_TransformType>(
            label: 'Transformation',
            value: _selectedTransform,
            items: _TransformType.values,
            nameOf: (t) => t.label,
            onChanged: (t) => setState(() => _selectedTransform = t),
          ),
        ],
      ),
    ),
  );

  Widget _buildCanvas() => KeyInterceptor(
    keys: KeyInterceptor.arrowKeys,
    onKey: _onArrowKey,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final faces = _buildFaces();
          final projector = Matrix4x4.project(
            r: Trans2Demo._defaultEyeR,
            phi: _eyePhi,
            theta: _eyeTheta,
          );
          final projected = _projectFaces(faces, projector);
          return CustomPaint(
            size: size,
            painter: _FilledFacePainter(
              faces: projected,
              marginFraction: Trans2Demo._marginFraction,
            ),
          );
        },
      ),
    ),
  );

  Widget _buildHint() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate the view.',
      style: TextStyle(
        fontSize: Trans2Demo._hintFontSize,
        color: Trans2Demo._hintColor,
      ),
    ),
  );

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= Trans2Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += Trans2Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= Trans2Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += Trans2Demo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * Trans2Demo._dragSensitivity;
      _eyePhi -= details.delta.dy * Trans2Demo._dragSensitivity;
    });
  }

  // ---------------------------------------------------------------------------
  // Face generation
  // ---------------------------------------------------------------------------

  /// Builds the complete set of 3D quadrilateral faces by sweeping the curve
  /// through transformations.
  List<_Face3D> _buildFaces() {
    final curvePoints = _createCurve();
    final transforms = _createTransformations();
    return _sweepCurveAsFaces(curvePoints, transforms);
  }

  /// Projects 3D faces through the camera matrix, performing backface culling.
  List<_ProjectedFace> _projectFaces(
    List<_Face3D> faces,
    Matrix4x4 projector,
  ) {
    // Compute camera position for backface culling.
    final cosP = cos(_eyePhi);
    final sinP = sin(_eyePhi);
    final cosT = cos(_eyeTheta);
    final sinT = sin(_eyeTheta);
    final eyeX = Trans2Demo._defaultEyeR * cosP * cosT;
    final eyeY = Trans2Demo._defaultEyeR * sinP;
    final eyeZ = Trans2Demo._defaultEyeR * cosP * sinT;

    final projected = <_ProjectedFace>[];
    for (final face in faces) {
      // Backface culling: compute dot product of face normal with
      // vector from face to eye.
      final (nx, ny, nz) = face.normal;
      final (fx, fy, fz) = face.p0;
      final toEyeX = eyeX - fx;
      final toEyeY = eyeY - fy;
      final toEyeZ = eyeZ - fz;
      final dot = nx * toEyeX + ny * toEyeY + nz * toEyeZ;
      final isCulled = dot < Trans2Demo._depthEpsilon;

      // Project all four vertices.
      final verts = [face.p0, face.p1, face.p2, face.p3].map((p) {
        final (x, y) = projector.apply(p.$1, p.$2, p.$3);
        return Offset(x, y);
      }).toList();

      // Depth is the average transformed Z for sorting.
      final (_, _, tz0) = projector.apply3d(
        face.p0.$1, face.p0.$2, face.p0.$3,
      );
      final (_, _, tz1) = projector.apply3d(
        face.p1.$1, face.p1.$2, face.p1.$3,
      );
      final (_, _, tz2) = projector.apply3d(
        face.p2.$1, face.p2.$2, face.p2.$3,
      );
      final (_, _, tz3) = projector.apply3d(
        face.p3.$1, face.p3.$2, face.p3.$3,
      );
      final depth =
          (tz0 + tz1 + tz2 + tz3) / Trans2Demo._vertexCount;

      projected.add(_ProjectedFace(
        vertices: verts,
        depth: depth,
        isCulled: isCulled,
      ));
    }

    // Sort by depth: farthest (largest Z) first (painter's algorithm).
    projected.sort((a, b) => b.depth.compareTo(a.depth));
    return projected;
  }

  // ---------------------------------------------------------------------------
  // Curve generation (identical shapes to Ch14 Trans)
  // ---------------------------------------------------------------------------

  List<(double, double, double)> _createCurve() {
    switch (_selectedCurve) {
      case _CurveShape.lineSegment:
        return _curveLineSegment();
      case _CurveShape.square:
        return _curveSquare();
      case _CurveShape.offCenterSquare:
        return _curveOffCenterSquare();
      case _CurveShape.circle:
        return _curveCircle();
      case _CurveShape.offCenterCircle:
        return _curveOffCenterCircle();
      case _CurveShape.star:
        return _curveStar();
      case _CurveShape.semicircle:
        return _curveSemicircle();
      case _CurveShape.hexagon:
        return _curveHexagon();
      case _CurveShape.offCenterHexagon:
        return _curveOffCenterHexagon();
    }
  }

  List<(double, double, double)> _curveLineSegment() => [
    (-Trans2Demo._lineExtent, 0, 0),
    (Trans2Demo._lineExtent, 0, 0),
  ];

  List<(double, double, double)> _curveSquare() {
    const e = Trans2Demo._squareExtent;
    return [(-e, 0, -e), (-e, 0, e), (e, 0, e), (e, 0, -e), (-e, 0, -e)];
  }

  List<(double, double, double)> _curveOffCenterSquare() {
    const lo = Trans2Demo._offSquareMin;
    const hi = Trans2Demo._offSquareMax;
    return [(lo, 0, lo), (lo, 0, hi), (hi, 0, hi), (hi, 0, lo), (lo, 0, lo)];
  }

  List<(double, double, double)> _curveCircle() {
    final points = <(double, double, double)>[];
    const r = Trans2Demo._circleRadius;
    const steps = Trans2Demo._circleSegments;
    final dTheta = 2 * pi / steps;
    for (var i = 0; i < steps; i++) {
      final theta = i * dTheta;
      points.add((r * cos(theta), 0.0, r * sin(theta)));
    }
    points.add((r, 0.0, 0.0));
    return points;
  }

  List<(double, double, double)> _curveOffCenterCircle() {
    final points = <(double, double, double)>[];
    const r = Trans2Demo._offCircleRadius;
    const offset = Trans2Demo._offCircleOffset;
    const steps = Trans2Demo._circleSegments;
    final dTheta = 2 * pi / steps;
    for (var i = 0; i < steps; i++) {
      final theta = i * dTheta;
      points.add((offset + r * cos(theta), 0.0, offset + r * sin(theta)));
    }
    points.add((offset + r, 0.0, offset));
    return points;
  }

  List<(double, double, double)> _curveStar() {
    final points = <(double, double, double)>[];
    const rOuter = Trans2Demo._starOuterRadius;
    const rInner = Trans2Demo._starInnerRadius;
    const n = Trans2Demo._starPoints;
    final dTheta = 2 * pi / n / 2;
    var theta = pi;
    for (var i = 0; i < n; i++) {
      points.add((rOuter * cos(theta), 0.0, rOuter * sin(theta)));
      theta += dTheta;
      points.add((rInner * cos(theta), 0.0, rInner * sin(theta)));
      theta += dTheta;
    }
    points.add((rOuter * cos(pi), 0.0, rOuter * sin(pi)));
    return points;
  }

  List<(double, double, double)> _curveSemicircle() {
    final points = <(double, double, double)>[];
    const r = Trans2Demo._semicircleRadius;
    const steps = Trans2Demo._circleSegments ~/ 2;
    final dTheta = pi / steps;
    for (var i = 0; i <= steps; i++) {
      final theta = i * dTheta;
      points.add((r * cos(theta), 0.0, r * sin(theta)));
    }
    return points;
  }

  List<(double, double, double)> _curveHexagon() {
    final points = <(double, double, double)>[];
    const r = Trans2Demo._hexagonRadius;
    const sides = Trans2Demo._hexagonSides;
    final dTheta = 2 * pi / sides;
    for (var i = 0; i <= sides; i++) {
      final theta = i * dTheta;
      points.add((r * cos(theta), 0.0, r * sin(theta)));
    }
    return points;
  }

  List<(double, double, double)> _curveOffCenterHexagon() {
    final points = <(double, double, double)>[];
    const r = Trans2Demo._offHexRadius;
    const sides = Trans2Demo._hexagonSides;
    final dTheta = 2 * pi / sides;
    for (var i = 0; i <= sides; i++) {
      final theta = i * dTheta;
      points.add((r * cos(theta), 0.0, r + r * sin(theta)));
    }
    return points;
  }

  // ---------------------------------------------------------------------------
  // Transformation sequences
  // ---------------------------------------------------------------------------

  List<Matrix4x4> _createTransformations() {
    switch (_selectedTransform) {
      case _TransformType.upTwist:
        return _transUpTwist();
      case _TransformType.upShrink:
        return _transUpShrink();
      case _TransformType.upShrinkTwist:
        return _transUpShrinkTwist();
      case _TransformType.upShrinkGrow:
        return _transUpShrinkGrow();
      case _TransformType.weird:
        return _transWeird();
      case _TransformType.growRotate:
        return _transGrowRotate();
      case _TransformType.xRotate:
        return _transAxisRotate(Matrix4x4.rotateX);
      case _TransformType.yRotate:
        return _transAxisRotate(Matrix4x4.rotateY);
      case _TransformType.zRotate:
        return _transAxisRotate(Matrix4x4.rotateZ);
    }
  }

  List<Matrix4x4> _transUpTwist() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= Trans2Demo._shortSteps; i++) {
      final y = i / Trans2Demo._shortYDivisor;
      final theta = i * Trans2Demo._twistDtheta;
      final a = Matrix4x4.translate(0, y, 0);
      final b = Matrix4x4.rotateY(theta);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transUpShrink() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= Trans2Demo._shortSteps; i++) {
      final y = i / Trans2Demo._shortYDivisor;
      final s = (Trans2Demo._shortSteps - i) / Trans2Demo._shortSteps;
      final a = Matrix4x4.scale(s, 1, s);
      final b = Matrix4x4.translate(0, y, 0);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transUpShrinkTwist() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= Trans2Demo._shortSteps; i++) {
      final y = i / Trans2Demo._shortYDivisor;
      final s = (Trans2Demo._shortSteps - i) / Trans2Demo._shortSteps;
      final theta = i * Trans2Demo._twistDtheta;
      final a = Matrix4x4.scale(s, 1, s);
      final b = Matrix4x4.translate(0, y, 0);
      final ab = a * b;
      final c = Matrix4x4.rotateY(theta);
      result.add(ab * c);
    }
    return result;
  }

  List<Matrix4x4> _transUpShrinkGrow() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= Trans2Demo._longSteps; i++) {
      final y = i / Trans2Demo._longYDivisor;
      final theta = i * Trans2Demo._twistDtheta;
      final s = 1 +
          sin(Trans2Demo._shrinkGrowFrequency * theta) *
              Trans2Demo._shrinkGrowAmplitude;
      final a = Matrix4x4.scale(s, 1, s);
      final b = Matrix4x4.translate(0, y, 0);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transWeird() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= Trans2Demo._longSteps; i++) {
      final y = i / Trans2Demo._longYDivisor;
      final theta = i * Trans2Demo._twistDtheta;
      final a = Matrix4x4.rotateZ(Trans2Demo._waverAmplitude * sin(theta));
      final b = Matrix4x4.translate(0, y, 0);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transGrowRotate() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= Trans2Demo._longSteps; i++) {
      final theta = i * Trans2Demo._twistDtheta;
      final s = i / Trans2Demo._growScaleDivisor;
      final a = Matrix4x4.rotateZ(Trans2Demo._waverAmplitude * sin(theta));
      final b = Matrix4x4.scale(s, s, s);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transAxisRotate(
    Matrix4x4 Function(double) rotateFactory,
  ) {
    final result = <Matrix4x4>[];
    final dTheta = 2 * pi / Trans2Demo._longSteps;
    for (var i = 1; i <= Trans2Demo._longSteps; i++) {
      final theta = i * dTheta;
      result.add(rotateFactory(theta));
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Sweep algorithm producing faces
  // ---------------------------------------------------------------------------

  /// Sweeps the curve through the transformations, producing quadrilateral
  /// faces between successive transformed copies of the curve.
  List<_Face3D> _sweepCurveAsFaces(
    List<(double, double, double)> curvePoints,
    List<Matrix4x4> transforms,
  ) {
    if (curvePoints.length < 2) return [];

    final faces = <_Face3D>[];
    var prevPoints = List<(double, double, double)>.from(curvePoints);

    for (final mat in transforms) {
      final newPoints = <(double, double, double)>[];
      for (final (ox, oy, oz) in curvePoints) {
        newPoints.add(mat.apply3d(ox, oy, oz));
      }

      // Create a quad face for each pair of adjacent curve points between
      // the previous and new transformed copies.
      for (var j = 0; j < curvePoints.length - 1; j++) {
        faces.add(_Face3D(
          prevPoints[j],
          prevPoints[j + 1],
          newPoints[j + 1],
          newPoints[j],
        ));
      }

      prevPoints = newPoints;
    }

    return faces;
  }
}

// -----------------------------------------------------------------------------
// Painter
// -----------------------------------------------------------------------------

/// Paints depth-sorted, backface-culled filled faces with outlines.
class _FilledFacePainter extends CustomPainter {
  final List<_ProjectedFace> faces;
  final double marginFraction;

  const _FilledFacePainter({
    required this.faces,
    required this.marginFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (faces.isEmpty) return;

    // Compute bounding box of all projected vertices.
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final face in faces) {
      if (face.isCulled) continue;
      for (final v in face.vertices) {
        minX = min(minX, v.dx);
        minY = min(minY, v.dy);
        maxX = max(maxX, v.dx);
        maxY = max(maxY, v.dy);
      }
    }

    if (minX == double.infinity) return;

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;
    if (dataWidth == 0 && dataHeight == 0) return;

    // Uniform scale to fit with margin.
    final margin = min(size.width, size.height) * marginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataWidth == 0)
        ? availH / dataHeight
        : (dataHeight == 0)
            ? availW / dataWidth
            : min(availW / dataWidth, availH / dataHeight);

    final offsetX = (size.width - dataWidth * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataHeight * scale) / 2 - minY * scale;

    Offset transform(Offset v) => Offset(
      v.dx * scale + offsetX,
      size.height - (v.dy * scale + offsetY),
    );

    final outlinePaint = Paint()
      ..color = Trans2Demo._outlineColor
      ..strokeWidth = Trans2Demo._outlineStrokeWidth
      ..style = PaintingStyle.stroke;

    for (final face in faces) {
      if (face.isCulled) continue;

      final transformed = face.vertices.map(transform).toList();
      final path = Path()..addPolygon(transformed, true);

      // Shade based on depth — closer faces are lighter.
      final fillPaint = Paint()
        ..color = Color.lerp(
          Trans2Demo._faceLightColor,
          Trans2Demo._faceDarkColor,
          (face.depth.clamp(Trans2Demo._depthClampMin, Trans2Demo._depthClampMax) -
                  Trans2Demo._depthClampMin) /
              (Trans2Demo._depthClampMax - Trans2Demo._depthClampMin),
        )!
            .withAlpha(Trans2Demo._faceAlpha)
        ..style = PaintingStyle.fill;

      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, outlinePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FilledFacePainter oldDelegate) =>
      oldDelegate.faces != faces;
}
