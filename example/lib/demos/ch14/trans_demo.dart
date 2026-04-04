import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';
import '../shared/sweep_presets.dart';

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
    return sweepCurve(curve: curvePoints, transforms: transforms);
  }

  /// Creates the 2D profile curve as (x, z) pairs in the XZ plane.
  List<(double, double)> _createCurve() => switch (_selectedCurve) {
    _CurveShape.lineSegment => sweepLineSegment(),
    _CurveShape.square => sweepSquare(),
    _CurveShape.offCenterSquare => sweepOffCenterSquare(),
    _CurveShape.circle => sweepCircle(),
    _CurveShape.offCenterCircle => sweepOffCenterCircle(),
    _CurveShape.star => sweepStar(),
    _CurveShape.semicircle => sweepSemicircle(),
    _CurveShape.hexagon => sweepHexagon(),
    _CurveShape.offCenterHexagon => sweepOffCenterHexagon(),
  };

  /// Creates the list of cumulative transformation matrices.
  List<Matrix4x4> _createTransformations() => switch (_selectedTransform) {
    _TransformType.upTwist => sweepUpTwist(),
    _TransformType.upShrink => sweepUpShrink(),
    _TransformType.upShrinkTwist => sweepUpShrinkTwist(),
    _TransformType.upShrinkGrow => sweepUpShrinkGrow(),
    _TransformType.weird => sweepWeird(),
    _TransformType.growRotate => sweepGrowRotate(),
    _TransformType.xRotate => sweepAxisRotate(Matrix4x4.rotateX),
    _TransformType.yRotate => sweepAxisRotate(Matrix4x4.rotateY),
    _TransformType.zRotate => sweepAxisRotate(Matrix4x4.rotateZ),
  };
}
