import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/Rotate.frm -- surface of revolution demo that
/// rotates a 2D profile curve around the Y axis to generate a 3D wireframe
/// solid, rendered with interactive perspective projection.
class RotateDemo extends StatefulWidget {
  const RotateDemo({super.key});

  static const _title = 'Chapter 14: Surface Design - Rotate';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Revolution parameters ---
  static const _revolutionSteps = 16; // 2*pi / (pi/8) = 16 steps

  // --- Drawing constants ---
  static const _wireframeStrokeWidth = 1.0;
  static const _wireframeMarginFraction = 0.05;
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  // --- Curve geometry ---
  static const _sineWaveAmplitude = 0.7;
  static const _towerArcRadius = 1.0;
  static const _helixRadius = 2.0;
  static const _tornadoBaseRadius = 2.0;

  @override
  State<RotateDemo> createState() => _RotateDemoState();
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

class _RotateDemoState extends State<RotateDemo> {
  _CurveType _selectedCurve = _CurveType.rectangle;
  double _eyeTheta = RotateDemo._defaultEyeTheta;
  double _eyePhi = RotateDemo._defaultEyePhi;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(RotateDemo._title)),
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
    width: RotateDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: CompactRadioGroup<_CurveType>(
        label: 'Curve',
        value: _selectedCurve,
        items: _CurveType.values,
        nameOf: (c) => c.label,
        onChanged: (c) => setState(() => _selectedCurve = c),
      ),
    ),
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
            eyeR: RotateDemo._defaultEyeR,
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
          _eyeTheta -= RotateDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += RotateDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= RotateDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += RotateDemo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * RotateDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * RotateDemo._dragSensitivity;
    });
  }

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate the view.',
      style: const TextStyle(
        fontSize: RotateDemo._hintFontSize,
        color: RotateDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );
}

// ---------------------------------------------------------------------------
// Profile curve generation
// ---------------------------------------------------------------------------

/// A 3D point used as a profile curve vertex.
class _CurvePoint {
  final double x, y, z;
  const _CurvePoint(this.x, this.y, this.z);
}

/// Builds the profile curve points for the given [type].
List<_CurvePoint> _buildCurvePoints(_CurveType type) {
  final pts = <_CurvePoint>[];

  switch (type) {
    case _CurveType.rectangle:
      pts.addAll(const [
        _CurvePoint(-3, -1.5, 0),
        _CurvePoint(-3, 1.5, 0),
        _CurvePoint(-1, 1.5, 0),
        _CurvePoint(-1, -1.5, 0),
        _CurvePoint(-3, -1.5, 0),
      ]);

    case _CurveType.diamond:
      pts.addAll(const [
        _CurvePoint(-3, 0, 0),
        _CurvePoint(-2, -1, 0),
        _CurvePoint(-1, 0, 0),
        _CurvePoint(-2, 1, 0),
        _CurvePoint(-3, 0, 0),
      ]);

    case _CurveType.threeQuarterRect:
      pts.addAll(const [
        _CurvePoint(0, -1.5, 0),
        _CurvePoint(-3, -1.5, 0),
        _CurvePoint(-3, 1.5, 0),
        _CurvePoint(0, 1.5, 0),
        _CurvePoint(0, -1.5, 0),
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
      final dtheta = pi / 10;
      for (var theta = -pi; theta <= pi + 0.01; theta += dtheta) {
        final r = RotateDemo._sineWaveAmplitude;
        pts.add(_CurvePoint(
          1 + r + r * sin(2 * theta),
          theta,
          0,
        ));
      }

    case _CurveType.urn:
      final dtheta = pi / 10;
      for (var theta = -pi; theta <= pi + 0.01; theta += dtheta) {
        pts.add(_CurvePoint(
          pi / 2 + (-pi + theta) / 4 * sin(2 * theta),
          theta,
          0,
        ));
      }

    case _CurveType.goblet:
      pts.addAll(const [
        _CurvePoint(3, 3.5, 0),
        _CurvePoint(2.5, 3, 0),
        _CurvePoint(3, 1.5, 0),
        _CurvePoint(2.5, 1, 0),
        _CurvePoint(1, 1, 0),
        _CurvePoint(0.5, 0.5, 0),
        _CurvePoint(0.5, -1, 0),
        _CurvePoint(1, -1.5, 0),
        _CurvePoint(2, -1.5, 0),
        _CurvePoint(2.5, -2, 0),
      ]);

    case _CurveType.football:
      for (var y = -4.0; y <= 4.01; y += 0.5) {
        pts.add(_CurvePoint(16 / 5 - y * y / 5, y, 0));
      }

    case _CurveType.tower:
      _addTowerPoints(pts);

    case _CurveType.helix:
      final r = RotateDemo._helixRadius;
      final dtheta = pi / 4;
      for (var theta = -pi; theta <= pi + 0.01; theta += dtheta) {
        pts.add(_CurvePoint(
          r * cos(theta / 2),
          theta,
          r * sin(theta / 2),
        ));
      }

    case _CurveType.tornado:
      final dtheta = pi / 4;
      for (var theta = -pi; theta <= pi + 0.01; theta += dtheta) {
        final r = RotateDemo._tornadoBaseRadius + theta / 2;
        pts.add(_CurvePoint(
          r * cos(theta / 2),
          theta,
          r * sin(theta / 2),
        ));
      }
  }

  return pts;
}

void _addCirclePoints(List<_CurvePoint> pts, {
  required double radius,
  required double offset,
}) {
  final dtheta = pi / 8;
  pts.add(_CurvePoint(offset + radius, 0, 0));
  for (var theta = dtheta; theta <= 2 * pi - dtheta + 0.1; theta += dtheta) {
    pts.add(_CurvePoint(
      offset + radius * cos(theta),
      radius * sin(theta),
      0,
    ));
  }
  pts.add(_CurvePoint(offset + radius, 0, 0));
}

void _addSemicirclePoints(List<_CurvePoint> pts, {
  required double radius,
  required double offset,
}) {
  final dtheta = pi / 8;
  pts.add(_CurvePoint(offset, -radius, 0));
  for (var theta = -pi / 2 + dtheta;
      theta <= pi / 2 - dtheta + 0.1;
      theta += dtheta) {
    pts.add(_CurvePoint(
      offset + radius * cos(theta),
      radius * sin(theta),
      0,
    ));
  }
  pts.add(_CurvePoint(offset, radius, 0));
}

void _addTowerPoints(List<_CurvePoint> pts) {
  const r = RotateDemo._towerArcRadius;
  final dtheta = pi / 8;

  // Top dome: theta from -pi to -pi/2
  for (var theta = -pi; theta <= -pi / 2 + 0.01; theta += dtheta) {
    pts.add(_CurvePoint(
      r + r * cos(theta),
      4 * r + r * sin(theta),
      0,
    ));
  }

  // Middle bulge: theta from pi/2 down to -pi/2
  for (var theta = pi / 2; theta >= -pi / 2 - 0.01; theta -= dtheta) {
    pts.add(_CurvePoint(
      r + r * cos(theta),
      2 * r + r * sin(theta),
      0,
    ));
  }

  // Bottom stem
  pts.add(_CurvePoint(r, -3, 0));
}

// ---------------------------------------------------------------------------
// Surface of revolution: rotate curve around Y axis
// ---------------------------------------------------------------------------

/// Generates 3D line segments by rotating [curvePoints] around the Y axis.
List<Segment3D> _buildRevolutionSegments(List<_CurvePoint> curvePoints) {
  final segments = <Segment3D>[];
  final numSteps = RotateDemo._revolutionSteps;
  final dtheta = 2 * pi / numSteps;

  // For each rotation step, draw the profile curve rotated by theta.
  for (var step = 0; step < numSteps; step++) {
    final theta = step * dtheta;
    for (var i = 0; i < curvePoints.length - 1; i++) {
      final p1 = _rotateAroundY(curvePoints[i], theta);
      final p2 = _rotateAroundY(curvePoints[i + 1], theta);
      segments.add(Segment3D(p1.x, p1.y, p1.z, p2.x, p2.y, p2.z));
    }
  }

  // For each curve point, draw the circle of rotation around Y.
  for (var i = 0; i < curvePoints.length; i++) {
    for (var step = 0; step < numSteps; step++) {
      final theta1 = step * dtheta;
      final theta2 = (step + 1) * dtheta;
      final p1 = _rotateAroundY(curvePoints[i], theta1);
      final p2 = _rotateAroundY(curvePoints[i], theta2);
      segments.add(Segment3D(p1.x, p1.y, p1.z, p2.x, p2.y, p2.z));
    }
  }

  return segments;
}

/// Rotates a point around the Y axis by [theta] radians.
_CurvePoint _rotateAroundY(_CurvePoint pt, double theta) {
  final r = sqrt(pt.x * pt.x + pt.z * pt.z);
  final t = atan2(pt.z, pt.x);
  return _CurvePoint(
    r * cos(t + theta),
    pt.y,
    r * sin(t + theta),
  );
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _RotatePainter extends CustomPainter {
  final _CurveType curveType;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;

  const _RotatePainter({
    required this.curveType,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final curvePoints = _buildCurvePoints(curveType);
    final segments3d = _buildRevolutionSegments(curvePoints);

    final proj = Matrix4x4.project(
      r: eyeR,
      theta: eyeTheta,
      phi: eyePhi,
    );

    final projected = projectSegments(segments3d, proj);

    WireframePainter(
      projected: projected,
      color: Colors.black,
      strokeWidth: RotateDemo._wireframeStrokeWidth,
      marginFraction: RotateDemo._wireframeMarginFraction,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_RotatePainter oldDelegate) =>
      curveType != oldDelegate.curveType ||
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi;
}
