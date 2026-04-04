import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/Extrude.frm — sweeps a 2D cross-section curve
/// along a 3D path to create an extruded wireframe surface with interactive
/// camera rotation via drag or arrow keys.
class ExtrudeDemo extends StatefulWidget {
  const ExtrudeDemo({super.key});

  static const _title = 'Chapter 14: 3D Surfaces - Extrude';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Extrusion geometry constants ---
  static const _pathVerticalStep = 0.5;
  static const _pathVerticalMax = 4.0;
  static const _pathAngledDivisor = 2.0;
  static const _pathWavyRadius = 2.0;
  static const _pathWavyYScale = 0.7;
  static const _pathHelixRadius = 2.0;
  static const _pathHelixYScale = 0.8;
  static const _pathSemiCircleRadius = 2.0;
  static const _pathCircleRadius = 2.0;

  static const _curveSquareExtent = 2.0;
  static const _curveRectWidth = 0.5;
  static const _curveRectHeight = 2.0;
  static const _curveSemiCircleRadius = 2.0;
  static const _curveCircleRadius = 2.0;
  static const _curveSmallCircleRadius = 0.5;
  static const _curveSineAmplitude = 2.0;
  static const _curveSineTScale = 2.0;

  // --- Angular step and loop constants ---
  static const _fineAngleStep = pi / 10;
  static const _coarseAngleStep = pi / 5;
  static const _smallCircleAngleStep = pi / 4;
  static const _circleLoopEpsilon = 0.1;
  static const _pathCircleLoopEpsilon = 0.01;
  static const _sineWaveStartAngle = -pi / 2;
  static const _sineWaveEndAngle = pi / 2;

  // --- Drawing constants ---
  static const _wireframeStrokeWidth = 1.0;
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _marginFraction = 0.08;

  @override
  State<ExtrudeDemo> createState() => _ExtrudeDemoState();
}

enum _CurveShape {
  square('Square'),
  rectangle('Rectangle'),
  semicircle('Semicircle'),
  circle('Circle'),
  smallCircle('Small Circle'),
  sineWave('Sine Wave');

  const _CurveShape(this.label);
  final String label;
}

enum _PathShape {
  verticalLine('Vertical Line'),
  angledLine('Angled Line'),
  wavyLine('Wavy Line'),
  helix('Helix'),
  semicircle('Semicircle'),
  circle('Circle');

  const _PathShape(this.label);
  final String label;
}

class _ExtrudeDemoState extends State<ExtrudeDemo> {
  _CurveShape _selectedCurve = _CurveShape.square;
  _PathShape _selectedPath = _PathShape.verticalLine;
  double _eyeTheta = ExtrudeDemo._defaultEyeTheta;
  double _eyePhi = ExtrudeDemo._defaultEyePhi;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ExtrudeDemo._title)),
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
    width: ExtrudeDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          CompactRadioGroup<_CurveShape>(
            label: 'Curve',
            value: _selectedCurve,
            items: _CurveShape.values,
            nameOf: (s) => s.label,
            onChanged: (s) => setState(() => _selectedCurve = s),
          ),
          const SizedBox(height: 12),
          CompactRadioGroup<_PathShape>(
            label: 'Path',
            value: _selectedPath,
            items: _PathShape.values,
            nameOf: (s) => s.label,
            onChanged: (s) => setState(() => _selectedPath = s),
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
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _ExtrudePainter(
            curveShape: _selectedCurve,
            pathShape: _selectedPath,
            eyeR: ExtrudeDemo._defaultEyeR,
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
          _eyeTheta -= ExtrudeDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += ExtrudeDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= ExtrudeDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += ExtrudeDemo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * ExtrudeDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * ExtrudeDemo._dragSensitivity;
    });
  }

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate the view.',
      style: const TextStyle(
        fontSize: ExtrudeDemo._hintFontSize,
        color: ExtrudeDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );
}

// ---------------------------------------------------------------------------
// Extrusion geometry builder
// ---------------------------------------------------------------------------

/// Generates the extruded wireframe by sweeping curve points along path points.
/// Returns a list of [Segment3D] ready for projection.
List<Segment3D> _buildExtrusion(
  List<(double, double, double)> curvePoints,
  List<(double, double, double)> pathPoints,
) {
  final segments = <Segment3D>[];

  final (px0, py0, pz0) = pathPoints[0];

  // Draw translated copies of the curve at each path point.
  for (final (px, py, pz) in pathPoints) {
    final xoff = px - px0;
    final yoff = py - py0;
    final zoff = pz - pz0;

    for (var j = 0; j < curvePoints.length - 1; j++) {
      final (cx1, cy1, cz1) = curvePoints[j];
      final (cx2, cy2, cz2) = curvePoints[j + 1];
      segments.add(Segment3D(
        cx1 + xoff, cy1 + yoff, cz1 + zoff,
        cx2 + xoff, cy2 + yoff, cz2 + zoff,
      ));
    }
  }

  // Draw connecting segments along the path for each curve point.
  var prevXoff = 0.0;
  var prevYoff = 0.0;
  var prevZoff = 0.0;

  for (var i = 1; i < pathPoints.length; i++) {
    final (px, py, pz) = pathPoints[i];
    final xoff = px - px0;
    final yoff = py - py0;
    final zoff = pz - pz0;

    for (final (cx, cy, cz) in curvePoints) {
      segments.add(Segment3D(
        cx + prevXoff, cy + prevYoff, cz + prevZoff,
        cx + xoff, cy + yoff, cz + zoff,
      ));
    }

    prevXoff = xoff;
    prevYoff = yoff;
    prevZoff = zoff;
  }

  return segments;
}

// ---------------------------------------------------------------------------
// Curve generators
// ---------------------------------------------------------------------------

List<(double, double, double)> _buildCurvePoints(_CurveShape shape) {
  switch (shape) {
    case _CurveShape.square:
      return _buildSquareCurve();
    case _CurveShape.rectangle:
      return _buildRectangleCurve();
    case _CurveShape.semicircle:
      return _buildSemicircleCurve();
    case _CurveShape.circle:
      return _buildCircleCurve(
          ExtrudeDemo._curveCircleRadius, ExtrudeDemo._fineAngleStep);
    case _CurveShape.smallCircle:
      return _buildCircleCurve(
          ExtrudeDemo._curveSmallCircleRadius, ExtrudeDemo._smallCircleAngleStep);
    case _CurveShape.sineWave:
      return _buildSineWaveCurve();
  }
}

List<(double, double, double)> _buildSquareCurve() {
  const e = ExtrudeDemo._curveSquareExtent;
  return [(-e, 0, -e), (-e, 0, e), (e, 0, e), (e, 0, -e), (-e, 0, -e)];
}

List<(double, double, double)> _buildRectangleCurve() {
  const w = ExtrudeDemo._curveRectWidth;
  const h = ExtrudeDemo._curveRectHeight;
  return [(-w, 0, -h), (-w, 0, h), (w, 0, h), (w, 0, -h), (-w, 0, -h)];
}

List<(double, double, double)> _buildSemicircleCurve() {
  const r = ExtrudeDemo._curveSemiCircleRadius;
  const dtheta = ExtrudeDemo._fineAngleStep;
  final points = <(double, double, double)>[(r, 0, 0)];
  for (var theta = dtheta; theta <= pi; theta += dtheta) {
    points.add((r * cos(theta), 0, r * sin(theta)));
  }
  return points;
}

List<(double, double, double)> _buildCircleCurve(double r, double dtheta) {
  final points = <(double, double, double)>[(r, 0, 0)];
  for (var theta = dtheta;
      theta <= 2 * pi - dtheta + ExtrudeDemo._circleLoopEpsilon;
      theta += dtheta) {
    points.add((r * cos(theta), 0, r * sin(theta)));
  }
  points.add((r, 0, 0));
  return points;
}

List<(double, double, double)> _buildSineWaveCurve() {
  const r = ExtrudeDemo._curveSineAmplitude;
  const dtheta = ExtrudeDemo._fineAngleStep;
  final points = <(double, double, double)>[];
  for (var theta = ExtrudeDemo._sineWaveStartAngle;
      theta <= ExtrudeDemo._sineWaveEndAngle;
      theta += dtheta) {
    points.add((r * sin(theta), 0, ExtrudeDemo._curveSineTScale * theta));
  }
  return points;
}

// ---------------------------------------------------------------------------
// Path generators
// ---------------------------------------------------------------------------

List<(double, double, double)> _buildPathPoints(_PathShape shape) {
  switch (shape) {
    case _PathShape.verticalLine:
      return _buildVerticalPath();
    case _PathShape.angledLine:
      return _buildAngledPath();
    case _PathShape.wavyLine:
      return _buildWavyPath();
    case _PathShape.helix:
      return _buildHelixPath();
    case _PathShape.semicircle:
      return _buildSemicirclePath();
    case _PathShape.circle:
      return _buildCirclePath();
  }
}

List<(double, double, double)> _buildVerticalPath() {
  final points = <(double, double, double)>[];
  for (var y = 0.0; y <= ExtrudeDemo._pathVerticalMax;
      y += ExtrudeDemo._pathVerticalStep) {
    points.add((0, y, 0));
  }
  return points;
}

List<(double, double, double)> _buildAngledPath() {
  final points = <(double, double, double)>[];
  for (var y = 0.0; y <= ExtrudeDemo._pathVerticalMax;
      y += ExtrudeDemo._pathVerticalStep) {
    points.add((y / ExtrudeDemo._pathAngledDivisor, y,
        y / ExtrudeDemo._pathAngledDivisor));
  }
  return points;
}

List<(double, double, double)> _buildWavyPath() {
  const r = ExtrudeDemo._pathWavyRadius;
  const dtheta = ExtrudeDemo._coarseAngleStep;
  final points = <(double, double, double)>[(0, 0, 0)];
  for (var theta = dtheta; theta <= 2 * pi; theta += dtheta) {
    points.add((r * sin(theta), theta * ExtrudeDemo._pathWavyYScale, 0));
  }
  return points;
}

List<(double, double, double)> _buildHelixPath() {
  const r = ExtrudeDemo._pathHelixRadius;
  const dtheta = ExtrudeDemo._fineAngleStep;
  final points = <(double, double, double)>[(r, 0, 0)];
  for (var theta = dtheta; theta <= 2 * pi; theta += dtheta) {
    points.add((
      r * cos(theta),
      theta * ExtrudeDemo._pathHelixYScale,
      r * sin(theta),
    ));
  }
  return points;
}

List<(double, double, double)> _buildSemicirclePath() {
  const r = ExtrudeDemo._pathSemiCircleRadius;
  const dtheta = ExtrudeDemo._fineAngleStep;
  final points = <(double, double, double)>[(0, 0, 0)];
  for (var theta = dtheta; theta <= pi; theta += dtheta) {
    points.add((r * sin(theta), r * (1 - cos(theta)), 0));
  }
  return points;
}

List<(double, double, double)> _buildCirclePath() {
  const r = ExtrudeDemo._pathCircleRadius;
  const dtheta = ExtrudeDemo._fineAngleStep;
  final points = <(double, double, double)>[(0, 0, 0)];
  for (var theta = dtheta;
      theta <= 2 * pi - dtheta + ExtrudeDemo._pathCircleLoopEpsilon;
      theta += dtheta) {
    points.add((r * sin(theta), r * (1 - cos(theta)), 0));
  }
  points.add((0, 0, 0));
  return points;
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _ExtrudePainter extends CustomPainter {
  final _CurveShape curveShape;
  final _PathShape pathShape;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;

  const _ExtrudePainter({
    required this.curveShape,
    required this.pathShape,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final curvePoints = _buildCurvePoints(curveShape);
    final pathPoints = _buildPathPoints(pathShape);
    final segments3d = _buildExtrusion(curvePoints, pathPoints);

    final proj = Matrix4x4.project(
      r: eyeR,
      theta: eyeTheta,
      phi: eyePhi,
    );

    final projected = projectSegments(segments3d, proj);

    WireframePainter(
      projected: projected,
      color: Colors.black,
      strokeWidth: ExtrudeDemo._wireframeStrokeWidth,
      marginFraction: ExtrudeDemo._marginFraction,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_ExtrudePainter oldDelegate) =>
      curveShape != oldDelegate.curveShape ||
      pathShape != oldDelegate.pathShape ||
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi;
}
