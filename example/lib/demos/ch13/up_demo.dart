import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(UpDemo.title)),
    body: KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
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

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    final shift = HardwareKeyboard.instance.isShiftPressed;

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
        default:
          return;
      }
    });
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
    final viewProjector = _m3PProject(
      parallel: true,
      r: _eyeR,
      phi: _eyePhi,
      theta: _eyeTheta,
      fx: UpDemo._viewFocusX,
      fy: UpDemo._viewFocusY,
      fz: UpDemo._viewFocusZ,
      ux: UpDemo._viewUpX,
      uy: UpDemo._viewUpY,
      uz: UpDemo._viewUpZ,
    );

    // Build the 6 intermediate transformation matrices.
    final matrices = _createProjectionMatrices(
      UpDemo._defaultFx, UpDemo._defaultFy, UpDemo._defaultFz, UpDemo._defaultCx, UpDemo._defaultCy, UpDemo._defaultCz, _upX, _upY, _upZ,
    );

    // Also compute the single combined projection matrix.
    final combinedMatrix = _m3Project(
      parallel: false,
      cx: UpDemo._defaultCx, cy: UpDemo._defaultCy, cz: UpDemo._defaultCz,
      fx: UpDemo._defaultFx, fy: UpDemo._defaultFy, fz: UpDemo._defaultFz,
      ux: _upX, uy: _upY, uz: _upZ,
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
      _applyMatrix(data, viewProjector, perspective: false);
      panels.add(_buildPanel(data, labels[step]));
    }

    // Final combined projection panel.
    final finalData = _createSceneData();
    _applyMatrixFull(finalData, combinedMatrix);
    panels.add(_buildPanel(finalData, labels.last));

    return panels;
  }

  /// Apply matrices[0] through matrices[step] cumulatively to the scene data.
  void _applyMatrixChain(
    List<_Segment3D> data,
    List<List<List<double>>> matrices,
    int step,
  ) {
    for (var i = 0; i <= step; i++) {
      // Steps 0-4 are standard affine; step 5 (last) is perspective.
      final perspective = i == UpDemo._stepCount - 1;
      _applyMatrix(data, matrices[i], perspective: perspective);
      if (i < step) {
        // Copy transformed coords back to source for next step.
        for (final seg in data) {
          seg.copyTransformedToSource();
        }
      }
    }
  }

  void _applyMatrix(
    List<_Segment3D> data,
    List<List<double>> m, {
    bool perspective = false,
  }) {
    for (final seg in data) {
      if (perspective) {
        seg.frTr = _m3ApplyFull(seg.frPt, m);
        seg.toTr = _m3ApplyFull(seg.toPt, m);
      } else {
        seg.frTr = _m3Apply(seg.frPt, m);
        seg.toTr = _m3Apply(seg.toPt, m);
      }
    }
  }

  void _applyMatrixFull(List<_Segment3D> data, List<List<double>> m) {
    for (final seg in data) {
      seg.frTr = _m3ApplyFull(seg.frPt, m);
      seg.toTr = _m3ApplyFull(seg.toPt, m);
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

  // -- Matrix operations ----------------------------------------------------

  /// Build the 6 step matrices for the UP-vector projection pipeline.
  List<List<List<double>>> _createProjectionMatrices(
    double fx, double fy, double fz,
    double cx, double cy, double cz,
    double ux, double uy, double uz,
  ) {
    // M0: identity.
    final m0 = _identity();

    // M1: translate focus to origin.
    final m1 = _translate(-fx, -fy, -fz);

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
    final m2 = _identity();
    if (d1 != 0) {
      m2[0][0] = cos1;
      m2[0][2] = -sin1;
      m2[2][0] = sin1;
      m2[2][2] = cos1;
    }

    // M3: rotate around X to place COP on Z axis.
    final m3 = _identity();
    if (d2 != 0) {
      m3[1][1] = cos2;
      m3[1][2] = sin2;
      m3[2][1] = -sin2;
      m3[2][2] = cos2;
    }

    // Apply M2 and M3 to the UP vector.
    var up = [ux, uy, uz, 1.0];
    up = _m3Apply(up, m2);
    up = _m3Apply(up, m3);

    // M4: rotate around Z to put UP in Y-Z plane.
    final d3 = sqrt(up[0] * up[0] + up[1] * up[1]);
    final m4 = _identity();
    if (d3 != 0) {
      final sin3 = up[0] / d3;
      final cos3 = up[1] / d3;
      m4[0][0] = cos3;
      m4[0][1] = sin3;
      m4[1][0] = -sin3;
      m4[1][1] = cos3;
    }

    // M5: perspective projection along Z.
    final m5 = _identity();
    if (d2 != 0) {
      m5[2][3] = -1.0 / d2;
    }

    return [m0, m1, m2, m3, m4, m5];
  }

  /// Compute the full combined projection matrix (perspective).
  List<List<double>> _m3Project({
    required bool parallel,
    required double cx, required double cy, required double cz,
    required double fx, required double fy, required double fz,
    required double ux, required double uy, required double uz,
  }) {
    final m1 = _translate(-fx, -fy, -fz);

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

    final m2 = _identity();
    if (d1 != 0) {
      m2[0][0] = cos1;
      m2[0][2] = -sin1;
      m2[2][0] = sin1;
      m2[2][2] = cos1;
    }

    final m3 = _identity();
    if (d2 != 0) {
      m3[1][1] = cos2;
      m3[1][2] = sin2;
      m3[2][1] = -sin2;
      m3[2][2] = cos2;
    }

    var up = [ux, uy, uz, 1.0];
    up = _m3Apply(up, m2);
    up = _m3Apply(up, m3);

    final d3 = sqrt(up[0] * up[0] + up[1] * up[1]);
    final m4 = _identity();
    if (d3 != 0) {
      final sin3 = up[0] / d3;
      final cos3 = up[1] / d3;
      m4[0][0] = cos3;
      m4[0][1] = sin3;
      m4[1][0] = -sin3;
      m4[1][1] = cos3;
    }

    final m5 = _identity();
    if (!parallel && d2 != 0) {
      m5[2][3] = -1.0 / d2;
    }

    // Chain: M1 * M2 * M3 * M4 * M5
    final m12 = _matMul(m1, m2);
    final m34 = _matMul(m3, m4);
    final m1234 = _matMul(m12, m34);
    return _matMulFull(m1234, m5);
  }

  /// Parallel projection from spherical coordinates.
  List<List<double>> _m3PProject({
    required bool parallel,
    required double r,
    required double phi,
    required double theta,
    required double fx, required double fy, required double fz,
    required double ux, required double uy, required double uz,
  }) {
    final cy = r * sin(phi);
    final r2 = r * cos(phi);
    final cx = r2 * cos(theta);
    final cz = r2 * sin(theta);
    return _m3Project(
      parallel: parallel,
      cx: cx, cy: cy, cz: cz,
      fx: fx, fy: fy, fz: fz,
      ux: ux, uy: uy, uz: uz,
    );
  }

  // -- Low-level matrix helpers ---------------------------------------------

  static List<List<double>> _identity() => [
    [1, 0, 0, 0],
    [0, 1, 0, 0],
    [0, 0, 1, 0],
    [0, 0, 0, 1],
  ];

  static List<List<double>> _translate(double tx, double ty, double tz) {
    final m = _identity();
    m[3][0] = tx;
    m[3][1] = ty;
    m[3][2] = tz;
    return m;
  }

  /// Apply an affine 4x4 matrix (last column is [0,0,0,1]) to a point.
  static List<double> _m3Apply(List<double> v, List<List<double>> m) => [
    v[0] * m[0][0] + v[1] * m[1][0] + v[2] * m[2][0] + m[3][0],
    v[0] * m[0][1] + v[1] * m[1][1] + v[2] * m[2][1] + m[3][1],
    v[0] * m[0][2] + v[1] * m[1][2] + v[2] * m[2][2] + m[3][2],
    1.0,
  ];

  /// Apply a full 4x4 matrix (perspective) to a point, with normalization.
  static List<double> _m3ApplyFull(List<double> v, List<List<double>> m) {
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
      // Preserve Z for depth info.
    } else {
      result[2] = double.maxFinite;
    }
    result[3] = 1.0;
    return result;
  }

  /// Multiply two 4x4 matrices (affine — last column assumed [0,0,0,1]).
  static List<List<double>> _matMul(
    List<List<double>> a,
    List<List<double>> b,
  ) {
    final r = List.generate(4, (_) => List.filled(4, 0.0));
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        r[i][j] = a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j];
      }
    }
    r[0][3] = 0;
    r[1][3] = 0;
    r[2][3] = 0;
    // Translation row.
    for (var j = 0; j < 3; j++) {
      r[3][j] = a[3][0] * b[0][j] + a[3][1] * b[1][j] +
          a[3][2] * b[2][j] + b[3][j];
    }
    r[3][3] = 1;
    return r;
  }

  /// Full 4x4 matrix multiply (handles perspective column).
  static List<List<double>> _matMulFull(
    List<List<double>> a,
    List<List<double>> b,
  ) {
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
