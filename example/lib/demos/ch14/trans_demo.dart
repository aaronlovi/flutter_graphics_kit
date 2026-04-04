import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/Trans.frm — 3D surface generation by sweeping
/// a 2D curve through a sequence of transformations (translate, scale, rotate,
/// twist), rendered as a wireframe with interactive perspective camera.
class TransDemo extends StatefulWidget {
  const TransDemo({super.key});

  static const _title = 'Chapter 14: 3D Surface Generation - Transform Sweep';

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
  static const _circleSegments = 16; // pi / 8 step => 16 segments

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
  static const _wireframeStrokeWidth = 1.0;
  static const _marginFraction = 0.05;
  static const _controlPanelWidth = 220.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<TransDemo> createState() => _TransDemoState();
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

class _TransDemoState extends State<TransDemo> {
  _CurveShape _selectedCurve = _CurveShape.lineSegment;
  _TransformType _selectedTransform = _TransformType.upTwist;
  double _eyeTheta = TransDemo._defaultEyeTheta;
  double _eyePhi = TransDemo._defaultEyePhi;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(TransDemo._title)),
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
    width: TransDemo._controlPanelWidth,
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
          final segments = _buildSurface();
          final projector = Matrix4x4.project(
            r: TransDemo._defaultEyeR,
            phi: _eyePhi,
            theta: _eyeTheta,
          );
          final projected = projectSegments(segments, projector);
          return CustomPaint(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: WireframePainter(
              projected: projected,
              color: Theme.of(context).colorScheme.primary,
              strokeWidth: TransDemo._wireframeStrokeWidth,
              marginFraction: TransDemo._marginFraction,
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
        fontSize: TransDemo._hintFontSize,
        color: TransDemo._hintColor,
      ),
    ),
  );

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= TransDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += TransDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= TransDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += TransDemo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * TransDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * TransDemo._dragSensitivity;
    });
  }

  // ---------------------------------------------------------------------------
  // Surface generation
  // ---------------------------------------------------------------------------

  /// Builds the complete wireframe by sweeping the curve through transformations.
  List<Segment3D> _buildSurface() {
    final curvePoints = _createCurve();
    final transforms = _createTransformations();
    return _sweepCurve(curvePoints, transforms);
  }

  /// Creates the 2D profile curve as a list of 3D points (in the XZ plane).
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
    (-TransDemo._lineExtent, 0, 0),
    (TransDemo._lineExtent, 0, 0),
  ];

  List<(double, double, double)> _curveSquare() {
    const e = TransDemo._squareExtent;
    return [(-e, 0, -e), (-e, 0, e), (e, 0, e), (e, 0, -e), (-e, 0, -e)];
  }

  List<(double, double, double)> _curveOffCenterSquare() {
    const lo = TransDemo._offSquareMin;
    const hi = TransDemo._offSquareMax;
    return [(lo, 0, lo), (lo, 0, hi), (hi, 0, hi), (hi, 0, lo), (lo, 0, lo)];
  }

  List<(double, double, double)> _curveCircle() {
    final points = <(double, double, double)>[];
    const r = TransDemo._circleRadius;
    const steps = TransDemo._circleSegments;
    final dTheta = 2 * pi / steps;
    for (var i = 0; i < steps; i++) {
      final theta = i * dTheta;
      points.add((r * cos(theta), 0.0, r * sin(theta)));
    }
    points.add((r, 0.0, 0.0)); // close
    return points;
  }

  List<(double, double, double)> _curveOffCenterCircle() {
    final points = <(double, double, double)>[];
    const r = TransDemo._offCircleRadius;
    const offset = TransDemo._offCircleOffset;
    const steps = TransDemo._circleSegments;
    final dTheta = 2 * pi / steps;
    for (var i = 0; i < steps; i++) {
      final theta = i * dTheta;
      points.add((offset + r * cos(theta), 0.0, offset + r * sin(theta)));
    }
    points.add((offset + r, 0.0, offset)); // close
    return points;
  }

  List<(double, double, double)> _curveStar() {
    final points = <(double, double, double)>[];
    const rOuter = TransDemo._starOuterRadius;
    const rInner = TransDemo._starInnerRadius;
    const n = TransDemo._starPoints;
    final dTheta = 2 * pi / n / 2;
    var theta = pi;
    for (var i = 0; i < n; i++) {
      points.add((rOuter * cos(theta), 0.0, rOuter * sin(theta)));
      theta += dTheta;
      points.add((rInner * cos(theta), 0.0, rInner * sin(theta)));
      theta += dTheta;
    }
    points.add((rOuter * cos(pi), 0.0, rOuter * sin(pi))); // close
    return points;
  }

  List<(double, double, double)> _curveSemicircle() {
    final points = <(double, double, double)>[];
    const r = TransDemo._semicircleRadius;
    const steps = TransDemo._circleSegments ~/ 2; // half circle
    final dTheta = pi / steps;
    for (var i = 0; i <= steps; i++) {
      final theta = i * dTheta;
      points.add((r * cos(theta), 0.0, r * sin(theta)));
    }
    return points;
  }

  List<(double, double, double)> _curveHexagon() {
    final points = <(double, double, double)>[];
    const r = TransDemo._hexagonRadius;
    const sides = TransDemo._hexagonSides;
    final dTheta = 2 * pi / sides;
    for (var i = 0; i <= sides; i++) {
      final theta = i * dTheta;
      points.add((r * cos(theta), 0.0, r * sin(theta)));
    }
    return points;
  }

  List<(double, double, double)> _curveOffCenterHexagon() {
    final points = <(double, double, double)>[];
    const r = TransDemo._offHexRadius;
    const sides = TransDemo._hexagonSides;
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

  /// Creates the list of cumulative transformation matrices.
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
    for (var i = 1; i <= TransDemo._shortSteps; i++) {
      final y = i / TransDemo._shortYDivisor;
      final theta = i * TransDemo._twistDtheta;
      final a = Matrix4x4.translate(0, y, 0);
      final b = Matrix4x4.rotateY(theta);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transUpShrink() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= TransDemo._shortSteps; i++) {
      final y = i / TransDemo._shortYDivisor;
      final s = (TransDemo._shortSteps - i) / TransDemo._shortSteps;
      final a = Matrix4x4.scale(s, 1, s);
      final b = Matrix4x4.translate(0, y, 0);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transUpShrinkTwist() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= TransDemo._shortSteps; i++) {
      final y = i / TransDemo._shortYDivisor;
      final s = (TransDemo._shortSteps - i) / TransDemo._shortSteps;
      final theta = i * TransDemo._twistDtheta;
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
    for (var i = 1; i <= TransDemo._longSteps; i++) {
      final y = i / TransDemo._longYDivisor;
      final theta = i * TransDemo._twistDtheta;
      final s = 1 + sin(TransDemo._shrinkGrowFrequency * theta) *
          TransDemo._shrinkGrowAmplitude;
      final a = Matrix4x4.scale(s, 1, s);
      final b = Matrix4x4.translate(0, y, 0);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transWeird() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= TransDemo._longSteps; i++) {
      final y = i / TransDemo._longYDivisor;
      final theta = i * TransDemo._twistDtheta;
      final a = Matrix4x4.rotateZ(TransDemo._waverAmplitude * sin(theta));
      final b = Matrix4x4.translate(0, y, 0);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transGrowRotate() {
    final result = <Matrix4x4>[];
    for (var i = 1; i <= TransDemo._longSteps; i++) {
      final theta = i * TransDemo._twistDtheta;
      final s = i / TransDemo._growScaleDivisor;
      final a = Matrix4x4.rotateZ(TransDemo._waverAmplitude * sin(theta));
      final b = Matrix4x4.scale(s, s, s);
      result.add(a * b);
    }
    return result;
  }

  List<Matrix4x4> _transAxisRotate(Matrix4x4 Function(double) rotateFactory) {
    final result = <Matrix4x4>[];
    final dTheta = 2 * pi / TransDemo._longSteps;
    for (var i = 1; i <= TransDemo._longSteps; i++) {
      final theta = i * dTheta;
      result.add(rotateFactory(theta));
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Sweep algorithm
  // ---------------------------------------------------------------------------

  /// Sweeps the curve through the transformations, connecting successive copies
  /// with lateral segments to form a wireframe surface.
  ///
  /// This replicates the VB6 Transformed3d.Transform method:
  /// 1. Draw the original curve.
  /// 2. For each transformation, apply it cumulatively to the curve points.
  /// 3. Draw the transformed curve and connect it to the previous copy.
  List<Segment3D> _sweepCurve(
    List<(double, double, double)> curvePoints,
    List<Matrix4x4> transforms,
  ) {
    if (curvePoints.length < 2) return [];

    final segments = <Segment3D>[];

    // Draw the original curve.
    for (var j = 0; j < curvePoints.length - 1; j++) {
      final (x1, y1, z1) = curvePoints[j];
      final (x2, y2, z2) = curvePoints[j + 1];
      segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
    }

    // Working copy of current (cumulatively transformed) points.
    // VB6 applies each transformation to the *original* coords cumulatively:
    // trans[i].M is applied to coord, storing into trans. Then the next
    // transformation is applied to coord again (not trans). So each transform
    // is independent, not cumulative. The curve at step i = transform_i(original).
    var prevPoints = List<(double, double, double)>.from(curvePoints);

    for (final mat in transforms) {
      final newPoints = <(double, double, double)>[];
      for (final (ox, oy, oz) in curvePoints) {
        newPoints.add(mat.apply3d(ox, oy, oz));
      }

      // Connect previous curve to new curve (lateral segments) and draw
      // the new curve segments.
      for (var j = 0; j < curvePoints.length; j++) {
        final (px, py, pz) = prevPoints[j];
        final (nx, ny, nz) = newPoints[j];
        // Lateral connector from previous to new.
        segments.add(Segment3D(px, py, pz, nx, ny, nz));
      }

      // Draw the new curve.
      for (var j = 0; j < newPoints.length - 1; j++) {
        final (x1, y1, z1) = newPoints[j];
        final (x2, y2, z2) = newPoints[j + 1];
        segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
      }

      prevPoints = newPoints;
    }

    return segments;
  }
}
