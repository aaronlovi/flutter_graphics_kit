import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch13/Up.frm — demonstrates the step-by-step 3D
/// perspective projection pipeline with an UP vector, showing how the scene
/// is progressively transformed through translate, Y-rotation, X-rotation,
/// Z-rotation (UP alignment), and final projection stages.
class UpDemo extends StatefulWidget {
  static const title = 'Chapter 13: 3D Transformations - UP Vector Projection';

  // Viewing parameter defaults.
  static const _defaultEyeR = 3.0;
  static const _defaultEyeTheta = pi * 0.35;
  static const _defaultEyePhi = pi * 0.1;

  // Projection parameter defaults.
  static const _defaultUpX = -1.0;
  static const _defaultUpY = 1.5;
  static const _defaultUpZ = 0.0;
  static const _defaultCx = 2.0;
  static const _defaultCy = 2.5;
  static const _defaultCz = 3.0;
  static const _defaultFx = 1.0;
  static const _defaultFy = 1.0;
  static const _defaultFz = 1.0;

  // Focus point for the viewing matrix (always origin).
  static const _viewFocusX = 0.0;
  static const _viewFocusY = 0.0;
  static const _viewFocusZ = 0.0;

  // Standard world-up vector for the viewing projection.
  static const _viewUpX = 0.0;
  static const _viewUpY = 1.0;
  static const _viewUpZ = 0.0;

  // Keyboard step sizes.
  static const _dTheta = pi / 20;
  static const _dValue = 0.25;

  // Drawing constants.
  static const _sceneRange = 10.0;
  static const _axisLength = 4.0;
  static const _cubeMin = -1.0;
  static const _cubeMax = 3.0;
  static const _normalStrokeWidth = 1.0;
  static const _highlightStrokeWidth = 3.0;

  // Scene structure constants.
  static const _axisCount = 3;
  static const _cubeStartIndex = 3;
  static const _cubeSegmentCount = 12;
  static const _stepCount = 6;

  // Layout constants.
  static const _gridColumns = 4;
  static const _gridSpacing = 8.0;
  static const _labelFontSize = 11.0;
  static const _instructionFontSize = 12.0;
  static const _displayPrecision = 2;

  const UpDemo({super.key});

  @override
  State<UpDemo> createState() => _UpDemoState();
}

class _UpDemoState extends State<UpDemo> {
  // Viewing parameters (spherical coordinates for the observer).
  final double _eyeR = UpDemo._defaultEyeR;
  double _eyeTheta = UpDemo._defaultEyeTheta;
  double _eyePhi = UpDemo._defaultEyePhi;

  // UP vector (mutable via keyboard).
  double _upX = UpDemo._defaultUpX;
  double _upY = UpDemo._defaultUpY;
  double _upZ = UpDemo._defaultUpZ;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(UpDemo.title)),
    body: Focus(
      autofocus: true,
      onKeyEvent: (_, event) => _handleKeyEvent(event),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Expanded(child: _buildGrid()),
            const SizedBox(height: 8),
            _buildInstructions(),
          ],
        ),
      ),
    ),
  );

  Widget _buildGrid() {
    final panels = _computePanels();
    return GridView.count(
      crossAxisCount: UpDemo._gridColumns,
      mainAxisSpacing: UpDemo._gridSpacing,
      crossAxisSpacing: UpDemo._gridSpacing,
      children: panels,
    );
  }

  Widget _buildInstructions() => Text(
    'Arrow keys: rotate view  |  '
    'Shift+X/Y/Z: increase UP component  |  '
    'X/Y/Z: decrease UP component  |  '
    'UP=(${_upX.toStringAsFixed(UpDemo._displayPrecision)}, '
    '${_upY.toStringAsFixed(UpDemo._displayPrecision)}, '
    '${_upZ.toStringAsFixed(UpDemo._displayPrecision)})',
    style: const TextStyle(fontSize: UpDemo._instructionFontSize),
    textAlign: TextAlign.center,
  );

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final shift = HardwareKeyboard.instance.isShiftPressed;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
      case LogicalKeyboardKey.arrowRight:
      case LogicalKeyboardKey.arrowUp:
      case LogicalKeyboardKey.arrowDown:
      case LogicalKeyboardKey.keyX:
      case LogicalKeyboardKey.keyY:
      case LogicalKeyboardKey.keyZ:
        break;
      default:
        return KeyEventResult.ignored;
    }

    setState(() {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= UpDemo._dTheta;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += UpDemo._dTheta;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= UpDemo._dTheta;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += UpDemo._dTheta;
        case LogicalKeyboardKey.keyX:
          _upX += shift ? UpDemo._dValue : -UpDemo._dValue;
        case LogicalKeyboardKey.keyY:
          _upY += shift ? UpDemo._dValue : -UpDemo._dValue;
        case LogicalKeyboardKey.keyZ:
          _upZ += shift ? UpDemo._dValue : -UpDemo._dValue;
      }
    });
    return KeyEventResult.handled;
  }

  // -- Scene data -----------------------------------------------------------

  /// A line segment in 3D, stored as two endpoints.
  List<_Segment3D> _createSceneData() {
    final segments = <_Segment3D>[];

    // Axes.
    segments.add(_Segment3D(0, 0, 0, UpDemo._axisLength, 0, 0));
    segments.add(_Segment3D(0, 0, 0, 0, UpDemo._axisLength, 0));
    segments.add(_Segment3D(0, 0, 0, 0, 0, UpDemo._axisLength));

    // Cube edges.
    const lo = UpDemo._cubeMin;
    const hi = UpDemo._cubeMax;
    // Front face.
    segments.add(_Segment3D(lo, lo, lo, lo, lo, hi));
    segments.add(_Segment3D(lo, lo, hi, lo, hi, hi));
    segments.add(_Segment3D(lo, hi, hi, lo, hi, lo));
    segments.add(_Segment3D(lo, hi, lo, lo, lo, lo));
    // Back face.
    segments.add(_Segment3D(hi, lo, lo, hi, lo, hi));
    segments.add(_Segment3D(hi, lo, hi, hi, hi, hi));
    segments.add(_Segment3D(hi, hi, hi, hi, hi, lo));
    segments.add(_Segment3D(hi, hi, lo, hi, lo, lo));
    // Connecting edges.
    segments.add(_Segment3D(lo, lo, lo, hi, lo, lo));
    segments.add(_Segment3D(lo, lo, hi, hi, lo, hi));
    segments.add(_Segment3D(lo, hi, hi, hi, hi, hi));
    segments.add(_Segment3D(lo, hi, lo, hi, hi, lo));

    // UP vector (from focus point).
    segments.add(_Segment3D(UpDemo._defaultFx, UpDemo._defaultFy, UpDemo._defaultFz, UpDemo._defaultFx + _upX, UpDemo._defaultFy + _upY, UpDemo._defaultFz + _upZ));

    // Center of projection line (from focus to COP).
    segments.add(_Segment3D(UpDemo._defaultFx, UpDemo._defaultFy, UpDemo._defaultFz, UpDemo._defaultCx, UpDemo._defaultCy, UpDemo._defaultCz));

    return segments;
  }

  int get _upVectorIndex => UpDemo._axisCount + UpDemo._cubeSegmentCount;
  int get _copLineIndex => UpDemo._axisCount + UpDemo._cubeSegmentCount + 1;

  // -- Transformation pipeline ----------------------------------------------

  List<Widget> _computePanels() {
    // Compute the viewing projection matrix (parallel, spherical coords).
    final viewProjector = Matrix4x4.project(
      r: _eyeR,
      phi: _eyePhi,
      theta: _eyeTheta,
      focusX: UpDemo._viewFocusX,
      focusY: UpDemo._viewFocusY,
      focusZ: UpDemo._viewFocusZ,
      upX: UpDemo._viewUpX,
      upY: UpDemo._viewUpY,
      upZ: UpDemo._viewUpZ,
      perspective: false,
    );

    // Build the 6 intermediate transformation matrices.
    final matrices = _createProjectionStepMatrices(
      UpDemo._defaultFx, UpDemo._defaultFy, UpDemo._defaultFz,
      UpDemo._defaultCx, UpDemo._defaultCy, UpDemo._defaultCz,
      _upX, _upY, _upZ,
    );

    // Also compute the single combined projection matrix.
    final combinedMatrix = Matrix4x4.projectCartesian(
      cx: UpDemo._defaultCx, cy: UpDemo._defaultCy, cz: UpDemo._defaultCz,
      fx: UpDemo._defaultFx, fy: UpDemo._defaultFy, fz: UpDemo._defaultFz,
      ux: _upX, uy: _upY, uz: _upZ,
      perspective: true,
    );

    final labels = [
      'Original picture',
      'Translate focus to origin',
      'Rotate COP into Y-Z plane',
      'Rotate COP into Z axis',
      'Rotate UP into Y-Z plane',
      'Project onto X-Y plane',
      'Final projection',
    ];

    final panels = <Widget>[];

    // 6 step-by-step panels.
    for (var step = 0; step < UpDemo._stepCount; step++) {
      final data = _createSceneData();
      // Apply the cumulative transformation for this step.
      _applyMatrixChain(data, matrices, step);
      // Then apply the viewing projection so we can see it from the eye.
      _applyMatrix4x4(data, viewProjector);
      panels.add(_buildPanel(data, labels[step]));
    }

    // Final combined projection panel.
    final finalData = _createSceneData();
    _applyMatrix4x4(finalData, combinedMatrix);
    panels.add(_buildPanel(finalData, labels.last));

    return panels;
  }

  /// Apply matrices[0] through matrices[step] cumulatively to the scene data.
  void _applyMatrixChain(
    List<_Segment3D> data,
    List<Matrix4x4> matrices,
    int step,
  ) {
    for (var i = 0; i <= step; i++) {
      _applyMatrix4x4(data, matrices[i]);
      if (i < step) {
        // Copy transformed coords back to source for next step.
        for (final seg in data) {
          seg.copyTransformedToSource();
        }
      }
    }
  }

  void _applyMatrix4x4(List<_Segment3D> data, Matrix4x4 matrix) {
    for (final seg in data) {
      final (frX, frY, frZ) =
          matrix.apply3d(seg.frPt[0], seg.frPt[1], seg.frPt[2]);
      seg.frTr = [frX, frY, frZ, 1];
      final (toX, toY, toZ) =
          matrix.apply3d(seg.toPt[0], seg.toPt[1], seg.toPt[2]);
      seg.toTr = [toX, toY, toZ, 1];
    }
  }

  Widget _buildPanel(List<_Segment3D> data, String label) => Column(
    children: [
      Expanded(
        child: CustomPaint(
          painter: _ScenePainter(
            segments: data,
            cubeStartIndex: UpDemo._cubeStartIndex,
            upVectorIndex: _upVectorIndex,
            copLineIndex: _copLineIndex,
          ),
          size: Size.infinite,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        label,
        style: const TextStyle(fontSize: UpDemo._labelFontSize),
        textAlign: TextAlign.center,
      ),
    ],
  );

  // -- Step-by-step matrix pipeline ------------------------------------------

  /// Build the 6 step matrices for the UP-vector projection pipeline.
  ///
  /// This exposes the individual transformation stages that
  /// [Matrix4x4.projectCartesian] combines internally, so each step can be
  /// visualized independently.
  static List<Matrix4x4> _createProjectionStepMatrices(
    double fx, double fy, double fz,
    double cx, double cy, double cz,
    double ux, double uy, double uz,
  ) {
    // M0: identity.
    final m0 = Matrix4x4.identity();

    // M1: translate focus to origin.
    final m1 = Matrix4x4.translate(-fx, -fy, -fz);

    final a = cx - fx;
    final b = cy - fy;
    final c = cz - fz;
    final d1 = sqrt(a * a + c * c);
    final d2 = sqrt(a * a + b * b + c * c);

    double sin1 = 0, cos1 = 1;
    if (d1 != 0) {
      sin1 = -a / d1;
      cos1 = c / d1;
    }
    double sin2 = 0, cos2 = 1;
    if (d2 != 0) {
      sin2 = b / d2;
      cos2 = d1 / d2;
    }

    // M2: rotate around Y to place COP in Y-Z plane.
    final m2 = Matrix4x4.identity();
    if (d1 != 0) {
      m2.m[0][0] = cos1;
      m2.m[0][2] = -sin1;
      m2.m[2][0] = sin1;
      m2.m[2][2] = cos1;
    }

    // M3: rotate around X to place COP on Z axis.
    final m3 = Matrix4x4.identity();
    if (d2 != 0) {
      m3.m[1][1] = cos2;
      m3.m[1][2] = sin2;
      m3.m[2][1] = -sin2;
      m3.m[2][2] = cos2;
    }

    // Apply M2 and M3 to the UP vector to find its new orientation.
    final up1 = m2.apply3d(ux, uy, uz);
    final up2 = m3.apply3d(up1.$1, up1.$2, up1.$3);

    // M4: rotate around Z to put UP in Y-Z plane.
    final d3 = sqrt(up2.$1 * up2.$1 + up2.$2 * up2.$2);
    final m4 = Matrix4x4.identity();
    if (d3 != 0) {
      final sin3 = up2.$1 / d3;
      final cos3 = up2.$2 / d3;
      m4.m[0][0] = cos3;
      m4.m[0][1] = sin3;
      m4.m[1][0] = -sin3;
      m4.m[1][1] = cos3;
    }

    // M5: perspective projection along Z.
    final m5 = Matrix4x4.identity();
    if (d2 != 0) {
      m5.m[2][3] = -1.0 / d2;
    }

    return [m0, m1, m2, m3, m4, m5];
  }
}

// -- Data model -------------------------------------------------------------

class _Segment3D {
  List<double> frPt;
  List<double> toPt;
  List<double> frTr;
  List<double> toTr;

  _Segment3D(
    double x1, double y1, double z1,
    double x2, double y2, double z2,
  )   : frPt = [x1, y1, z1, 1],
        toPt = [x2, y2, z2, 1],
        frTr = [x1, y1, z1, 1],
        toTr = [x2, y2, z2, 1];

  void copyTransformedToSource() {
    frPt = [frTr[0], frTr[1], frTr[2], 1];
    toPt = [toTr[0], toTr[1], toTr[2], 1];
  }
}

// -- Painter ----------------------------------------------------------------

class _ScenePainter extends CustomPainter {
  static const _axisColor = Color(0xFF000000);
  static const _cubeColor = Color(0xFF000000);
  static const _upColor = Color(0xFFFF0000);
  static const _copColor = Color(0xFF00FF00);
  static const _borderColor = Color(0xFFCCCCCC);
  static const _borderStrokeWidth = 1.0;

  final List<_Segment3D> segments;
  final int cubeStartIndex;
  final int upVectorIndex;
  final int copLineIndex;

  const _ScenePainter({
    required this.segments,
    required this.cubeStartIndex,
    required this.upVectorIndex,
    required this.copLineIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw a border.
    final borderPaint = Paint()
      ..color = _borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _borderStrokeWidth;
    canvas.drawRect(Offset.zero & size, borderPaint);

    // Map from scene coordinates [-5, 5] to canvas pixels.
    final s = min(size.width, size.height);
    final ox = size.width / 2;
    final oy = size.height / 2;

    double mapX(double v) => ox + v * s / UpDemo._sceneRange;
    double mapY(double v) => oy - v * s / UpDemo._sceneRange;

    void drawSegment(_Segment3D seg, Paint paint) {
      canvas.drawLine(
        Offset(mapX(seg.frTr[0]), mapY(seg.frTr[1])),
        Offset(mapX(seg.toTr[0]), mapY(seg.toTr[1])),
        paint,
      );
    }

    // Axes + cube in black.
    final normalPaint = Paint()
      ..color = _axisColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = UpDemo._normalStrokeWidth;

    for (var i = 0; i < cubeStartIndex; i++) {
      drawSegment(segments[i], normalPaint);
    }

    final cubePaint = Paint()
      ..color = _cubeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = UpDemo._normalStrokeWidth;

    for (var i = cubeStartIndex; i < upVectorIndex; i++) {
      drawSegment(segments[i], cubePaint);
    }

    // UP vector in red, thick.
    final upPaint = Paint()
      ..color = _upColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = UpDemo._highlightStrokeWidth;
    drawSegment(segments[upVectorIndex], upPaint);

    // COP line in green, thick.
    final copPaint = Paint()
      ..color = _copColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = UpDemo._highlightStrokeWidth;
    drawSegment(segments[copLineIndex], copPaint);
  }

  @override
  bool shouldRepaint(covariant _ScenePainter oldDelegate) => true;
}
