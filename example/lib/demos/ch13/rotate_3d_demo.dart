import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch13/Rotate.frm — demonstrates 3D rotation around
/// an arbitrary line by decomposing it into seven elementary transformations:
/// translate to origin, rotate line into Y-Z plane, rotate line onto Y axis,
/// rotate by desired angle, then reverse those three steps. Eight panels show
/// the cumulative effect of each transformation on a wireframe cube and axes.
class Rotate3dDemo extends StatefulWidget {
  const Rotate3dDemo({super.key});

  // --- Line of rotation (point + direction) ---
  static const _linePointX = 0.0;
  static const _linePointY = 3.0;
  static const _linePointZ = 0.0;
  static const _lineDirX = 1.0;
  static const _lineDirY = 1.0;
  static const _lineDirZ = 1.0;

  // --- Eye position (spherical coordinates) ---
  static const _defaultEyeR = 3.0;
  static const _defaultEyeThetaFraction = 0.4; // multiplied by pi
  static const _defaultEyePhiFraction = 0.1; // multiplied by pi

  // --- Focus point ---
  static const _focusX = 0.0;
  static const _focusY = 0.0;
  static const _focusZ = 0.0;

  // --- Rotation angle ---
  static const _rotationAngleFraction = 0.1; // multiplied by pi

  // --- Camera control ---
  static const _thetaMin = -1.0;
  static const _thetaMax = 1.0;
  static const _phiMin = -0.49;
  static const _phiMax = 0.49;
  static const _sliderDivisions = 200;
  static const _keyStepFraction = 0.05; // multiplied by pi

  // --- Axis length ---
  static const _axisLength = 5.0;

  // --- Drawing ---
  static const _normalStrokeWidth = 1.5;
  static const _boldStrokeWidth = 3.0;
  static const _gridColumns = 4;
  static const _gridRows = 2;
  static const _panelPadding = 4.0;
  static const _labelFontSize = 11.0;

  // --- World coordinate bounds ---
  static const _worldHalf = 4.0;

  // --- Colors ---
  static const _axisColor = Color(0xFF757575);
  static const _directionColor = Color(0xFFE53935);
  static const _cubeColor = Color(0xFF1565C0);
  static const _backgroundColor = Color(0xFFF5F5F5);

  // --- Cube vertices ---
  static const _cubeMin = 1.0;
  static const _cubeMax = 3.0;

  // --- Direction vector scale (line segment extends from point) ---
  static const _directionScale = 1.0;

  // --- Layout ---
  static const _controlsHeight = 100.0;

  // --- Conversion ---
  static const _degreesPerPiFraction = 180.0;

  // --- Segment indices ---
  static const _firstObjectSegment = 3; // direction vector is index 3

  @override
  State<Rotate3dDemo> createState() => _Rotate3dDemoState();
}

// A 3D line segment defined by two endpoints.
class _Segment3d {
  final List<double> from;
  final List<double> to;
  List<double> fromTransformed;
  List<double> toTransformed;

  _Segment3d(this.from, this.to)
      : fromTransformed = List<double>.from(from),
        toTransformed = List<double>.from(to);
}

class _Rotate3dDemoState extends State<Rotate3dDemo> {
  // Camera angles as fractions of pi.
  double _thetaFraction = Rotate3dDemo._defaultEyeThetaFraction;
  double _phiFraction = Rotate3dDemo._defaultEyePhiFraction;

  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Chapter 13: 3D Transforms - Rotate Around Line'),
        ),
        body: KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _handleKeyEvent,
          child: Column(
            children: [
              Expanded(child: _buildGrid()),
              SizedBox(
                height: Rotate3dDemo._controlsHeight,
                child: _buildControls(),
              ),
            ],
          ),
        ),
      );

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    const step = Rotate3dDemo._keyStepFraction;
    setState(() {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
          _thetaFraction = (_thetaFraction - step)
              .clamp(Rotate3dDemo._thetaMin, Rotate3dDemo._thetaMax);
        case LogicalKeyboardKey.arrowRight:
          _thetaFraction = (_thetaFraction + step)
              .clamp(Rotate3dDemo._thetaMin, Rotate3dDemo._thetaMax);
        case LogicalKeyboardKey.arrowUp:
          _phiFraction = (_phiFraction - step)
              .clamp(Rotate3dDemo._phiMin, Rotate3dDemo._phiMax);
        case LogicalKeyboardKey.arrowDown:
          _phiFraction = (_phiFraction + step)
              .clamp(Rotate3dDemo._phiMin, Rotate3dDemo._phiMax);
      }
    });
  }

  Widget _buildControls() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: SliderControl(
                label: 'Theta',
                value: _thetaFraction,
                min: Rotate3dDemo._thetaMin,
                max: Rotate3dDemo._thetaMax,
                divisions: Rotate3dDemo._sliderDivisions,
                displayValue:
                    '${(_thetaFraction * Rotate3dDemo._degreesPerPiFraction).toStringAsFixed(0)} deg',
                onChanged: (v) => setState(() => _thetaFraction = v),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: SliderControl(
                label: 'Phi',
                value: _phiFraction,
                min: Rotate3dDemo._phiMin,
                max: Rotate3dDemo._phiMax,
                divisions: Rotate3dDemo._sliderDivisions,
                displayValue: '${(_phiFraction * Rotate3dDemo._degreesPerPiFraction).toStringAsFixed(0)} deg',
                onChanged: (v) => setState(() => _phiFraction = v),
              ),
            ),
          ],
        ),
      );

  Widget _buildGrid() {
    final labels = [
      'Original picture',
      'Translate to origin',
      'Rotate into Y-Z plane',
      'Rotate into Y axis',
      'Rotate around line',
      'Reverse 2nd rotation',
      'Reverse 1st rotation',
      'Reverse translation',
    ];

    final matrices = _createMatrices();

    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth =
            constraints.maxWidth / Rotate3dDemo._gridColumns;
        final cellHeight =
            constraints.maxHeight / Rotate3dDemo._gridRows;

        return Wrap(
          children: List.generate(
            labels.length,
            (i) => SizedBox(
              width: cellWidth,
              height: cellHeight,
              child: _buildPanel(labels[i], matrices, i),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPanel(
    String label,
    List<List<List<double>>> matrices,
    int stepIndex,
  ) {
    // Build segments, apply cumulative transformations through stepIndex,
    // then project.
    final segments = _createSegments();
    for (var i = 0; i <= stepIndex; i++) {
      _applyTransformToObjectSegments(segments, matrices[i]);
    }
    _projectSegments(segments);

    return Padding(
      padding: const EdgeInsets.all(Rotate3dDemo._panelPadding),
      child: Column(
        children: [
          Expanded(
            child: Container(
              color: Rotate3dDemo._backgroundColor,
              child: CustomPaint(
                painter: _WireframePainter(segments: segments),
                size: Size.infinite,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: Rotate3dDemo._labelFontSize),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // --- 3D math ---

  /// Creates the 8 transformation matrices (identity + 7 steps).
  List<List<List<double>>> _createMatrices() {
    const px = Rotate3dDemo._linePointX;
    const py = Rotate3dDemo._linePointY;
    const pz = Rotate3dDemo._linePointZ;
    const dx = Rotate3dDemo._lineDirX;
    const dy = Rotate3dDemo._lineDirY;
    const dz = Rotate3dDemo._lineDirZ;
    final theta = Rotate3dDemo._rotationAngleFraction * pi;

    // Step 0: Identity (original).
    final identity = _identity();

    // Step 1: Translate line point to origin.
    final trans = _translateMatrix(-px, -py, -pz);

    // Step 2: Rotate around Z-axis until line is in Y-Z plane.
    final dxy = sqrt(dx * dx + dy * dy);
    final rot1 = _identity();
    rot1[0][0] = dy / dxy;
    rot1[0][1] = dx / dxy;
    rot1[1][0] = -rot1[0][1];
    rot1[1][1] = rot1[0][0];

    // Step 3: Rotate around X-axis until line lies along Y axis.
    final length = sqrt(dx * dx + dy * dy + dz * dz);
    final rot2 = _identity();
    rot2[1][1] = dxy / length;
    rot2[1][2] = -dz / length;
    rot2[2][1] = dz / length;
    rot2[2][2] = dxy / length;

    // Step 4: Rotate around Y axis by theta.
    final rot3 = _yRotateMatrix(theta);

    // Step 5: Reverse rot2.
    final rot2Inv = _identity();
    rot2Inv[1][1] = rot2[1][1];
    rot2Inv[1][2] = -rot2[1][2];
    rot2Inv[2][1] = -rot2[2][1];
    rot2Inv[2][2] = rot2[2][2];

    // Step 6: Reverse rot1.
    final rot1Inv = _identity();
    rot1Inv[0][0] = rot1[0][0];
    rot1Inv[0][1] = -rot1[0][1];
    rot1Inv[1][0] = -rot1[1][0];
    rot1Inv[1][1] = rot1[1][1];

    // Step 7: Reverse translation.
    final transInv = _translateMatrix(px, py, pz);

    return [identity, trans, rot1, rot2, rot3, rot2Inv, rot1Inv, transInv];
  }

  /// Creates the scene segments: 3 axes, 1 direction vector, 12 cube edges.
  List<_Segment3d> _createSegments() {
    final segments = <_Segment3d>[];
    const a = Rotate3dDemo._axisLength;

    // Axes.
    segments.add(_Segment3d([0, 0, 0, 1], [a, 0, 0, 1])); // X
    segments.add(_Segment3d([0, 0, 0, 1], [0, a, 0, 1])); // Y
    segments.add(_Segment3d([0, 0, 0, 1], [0, 0, a, 1])); // Z

    // Direction vector from line point.
    const px = Rotate3dDemo._linePointX;
    const py = Rotate3dDemo._linePointY;
    const pz = Rotate3dDemo._linePointZ;
    const vx = Rotate3dDemo._lineDirX;
    const vy = Rotate3dDemo._lineDirY;
    const vz = Rotate3dDemo._lineDirZ;
    segments.add(_Segment3d(
      [px, py, pz, 1],
      [
        px + vx * Rotate3dDemo._directionScale,
        py + vy * Rotate3dDemo._directionScale,
        pz + vz * Rotate3dDemo._directionScale,
        1,
      ],
    ));

    // Cube edges (12 edges of a rectangular box).
    const lo = Rotate3dDemo._cubeMin;
    const hi = Rotate3dDemo._cubeMax;
    // Bottom face.
    segments.add(_Segment3d([lo, lo, lo, 1], [lo, lo, hi, 1]));
    segments.add(_Segment3d([lo, lo, hi, 1], [hi, lo, hi, 1]));
    segments.add(_Segment3d([hi, lo, hi, 1], [hi, lo, lo, 1]));
    segments.add(_Segment3d([hi, lo, lo, 1], [lo, lo, lo, 1]));
    // Top face.
    segments.add(_Segment3d([lo, hi, lo, 1], [lo, hi, hi, 1]));
    segments.add(_Segment3d([lo, hi, hi, 1], [hi, hi, hi, 1]));
    segments.add(_Segment3d([hi, hi, hi, 1], [hi, hi, lo, 1]));
    segments.add(_Segment3d([hi, hi, lo, 1], [lo, hi, lo, 1]));
    // Vertical edges.
    segments.add(_Segment3d([lo, lo, lo, 1], [lo, hi, lo, 1]));
    segments.add(_Segment3d([lo, lo, hi, 1], [lo, hi, hi, 1]));
    segments.add(_Segment3d([hi, lo, hi, 1], [hi, hi, hi, 1]));
    segments.add(_Segment3d([hi, lo, lo, 1], [hi, hi, lo, 1]));

    return segments;
  }

  /// Applies a 4x4 transformation matrix only to the object segments
  /// (index >= _firstObjectSegment, i.e. the direction vector and cube),
  /// copying their transformed coordinates back into the "from"/"to" fields
  /// so the next step builds on top of it.
  void _applyTransformToObjectSegments(
    List<_Segment3d> segments,
    List<List<double>> m,
  ) {
    for (var i = Rotate3dDemo._firstObjectSegment; i < segments.length; i++) {
      final seg = segments[i];
      final newFrom = _applyMatrix(m, seg.from);
      final newTo = _applyMatrix(m, seg.to);
      // Copy back so next iteration works on updated points.
      for (var j = 0; j < 4; j++) {
        seg.from[j] = newFrom[j];
        seg.to[j] = newTo[j];
      }
    }
  }

  /// Projects all segments using a parallel projection based on the current
  /// camera spherical coordinates.
  void _projectSegments(List<_Segment3d> segments) {
    final projector = _buildProjectionMatrix();
    for (final seg in segments) {
      seg.fromTransformed = _applyMatrix(projector, seg.from);
      seg.toTransformed = _applyMatrix(projector, seg.to);
    }
  }

  /// Builds a parallel projection matrix using spherical camera coordinates.
  List<List<double>> _buildProjectionMatrix() {
    final theta = _thetaFraction * pi;
    final phi = _phiFraction * pi;
    const r = Rotate3dDemo._defaultEyeR;
    const fx = Rotate3dDemo._focusX;
    const fy = Rotate3dDemo._focusY;
    const fz = Rotate3dDemo._focusZ;

    // Convert spherical to Cartesian.
    final cy = r * sin(phi);
    final r2 = r * cos(phi);
    final cx = r2 * cos(theta);
    final cz = r2 * sin(theta);

    return _buildProjectMatrix(
      cx, cy, cz, fx, fy, fz, 0, 1, 0,
    );
  }

  /// Builds a view (parallel projection) matrix from eye, focus, and up.
  /// Replicates VB6 m3Project with m3Parallel mode.
  List<List<double>> _buildProjectMatrix(
    double cx,
    double cy,
    double cz,
    double fx,
    double fy,
    double fz,
    double ux,
    double uy,
    double uz,
  ) {
    // Step 1: Translate focus to origin.
    final m1 = _translateMatrix(-fx, -fy, -fz);

    final a = cx - fx;
    final b = cy - fy;
    final c = cz - fz;
    final d1 = sqrt(a * a + c * c);
    final d2 = sqrt(a * a + b * b + c * c);

    // Step 2: Rotate around Y axis to place eye in Y-Z plane.
    final m2 = _identity();
    if (d1 != 0) {
      final sin1 = -a / d1;
      final cos1 = c / d1;
      m2[0][0] = cos1;
      m2[0][2] = -sin1;
      m2[2][0] = sin1;
      m2[2][2] = cos1;
    }

    // Step 3: Rotate around X axis to place eye on Z axis.
    final m3 = _identity();
    if (d2 != 0) {
      final sin2 = b / d2;
      final cos2 = d1 / d2;
      m3[1][1] = cos2;
      m3[1][2] = sin2;
      m3[2][1] = -sin2;
      m3[2][2] = cos2;
    }

    // Apply rotations to UP vector.
    var up = [ux, uy, uz, 1.0];
    up = _applyMatrix(m2, up);
    up = _applyMatrix(m3, up);

    // Step 4: Rotate around Z axis to put UP in Y-Z plane.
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

    // Step 5: Identity for parallel projection (no perspective division).
    // Combine: M = M1 * M2 * M3 * M4.
    var result = _matMultiply(m1, m2);
    result = _matMultiply(result, m3);
    result = _matMultiply(result, m4);
    return result;
  }

  // --- Matrix utilities ---

  static List<List<double>> _identity() => [
        [1, 0, 0, 0],
        [0, 1, 0, 0],
        [0, 0, 1, 0],
        [0, 0, 0, 1],
      ];

  static List<List<double>> _translateMatrix(
          double tx, double ty, double tz) =>
      [
        [1, 0, 0, 0],
        [0, 1, 0, 0],
        [0, 0, 1, 0],
        [tx, ty, tz, 1],
      ];

  static List<List<double>> _yRotateMatrix(double theta) => [
        [cos(theta), 0, -sin(theta), 0],
        [0, 1, 0, 0],
        [sin(theta), 0, cos(theta), 0],
        [0, 0, 0, 1],
      ];

  /// Multiplies two 4x4 row-vector matrices (VB6 convention: point * matrix).
  static List<List<double>> _matMultiply(
    List<List<double>> a,
    List<List<double>> b,
  ) {
    final result = List.generate(4, (_) => List.filled(4, 0.0));
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 4; j++) {
        var sum = 0.0;
        for (var k = 0; k < 4; k++) {
          sum += a[i][k] * b[k][j];
        }
        result[i][j] = sum;
      }
    }
    return result;
  }

  /// Applies a 4x4 matrix to a 4-element point (row-vector convention).
  static List<double> _applyMatrix(List<List<double>> m, List<double> v) => [
        v[0] * m[0][0] + v[1] * m[1][0] + v[2] * m[2][0] + v[3] * m[3][0],
        v[0] * m[0][1] + v[1] * m[1][1] + v[2] * m[2][1] + v[3] * m[3][1],
        v[0] * m[0][2] + v[1] * m[1][2] + v[2] * m[2][2] + v[3] * m[3][2],
        1.0,
      ];
}

class _WireframePainter extends CustomPainter {
  static const _axisCount = 3;
  static const _directionIndex = 3;

  final List<_Segment3d> segments;

  const _WireframePainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final halfW = size.width / 2;
    final halfH = size.height / 2;
    final scale = min(halfW, halfH) / Rotate3dDemo._worldHalf;

    Offset toScreen(List<double> pt) =>
        Offset(halfW + pt[0] * scale, halfH - pt[1] * scale);

    // Draw axes (gray, thin).
    final axisPaint = Paint()
      ..color = Rotate3dDemo._axisColor
      ..strokeWidth = Rotate3dDemo._normalStrokeWidth
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < _axisCount; i++) {
      final seg = segments[i];
      canvas.drawLine(
        toScreen(seg.fromTransformed),
        toScreen(seg.toTransformed),
        axisPaint,
      );
    }

    // Draw direction vector (red, bold).
    final dirPaint = Paint()
      ..color = Rotate3dDemo._directionColor
      ..strokeWidth = Rotate3dDemo._boldStrokeWidth
      ..style = PaintingStyle.stroke;

    final dirSeg = segments[_directionIndex];
    canvas.drawLine(
      toScreen(dirSeg.fromTransformed),
      toScreen(dirSeg.toTransformed),
      dirPaint,
    );

    // Draw cube edges (blue).
    final cubePaint = Paint()
      ..color = Rotate3dDemo._cubeColor
      ..strokeWidth = Rotate3dDemo._normalStrokeWidth
      ..style = PaintingStyle.stroke;

    for (var i = _directionIndex + 1; i < segments.length; i++) {
      final seg = segments[i];
      canvas.drawLine(
        toScreen(seg.fromTransformed),
        toScreen(seg.toTransformed),
        cubePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_WireframePainter oldDelegate) => true;
}
