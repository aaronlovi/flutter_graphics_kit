import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch13/Reflect.frm — demonstrates 3D reflection
/// across an arbitrary plane by decomposing it into 7 sequential
/// transformations: translate to origin, two rotations to align the plane
/// normal with the Y axis, reflect across X-Z, then reverse the rotations
/// and translation. Shows each step in a separate panel with a parallel
/// projection that can be rotated via arrow keys.
class ReflectDemo extends StatefulWidget {
  // -- Coordinate system --
  static const _coordMin = -5.0;
  static const _coordMax = 5.0;

  // -- Reflection plane: point and normal --
  static const _planePointX = 1.0;
  static const _planePointY = 0.0;
  static const _planePointZ = 0.0;
  static const _normalX = 1.0;
  static const _normalY = 1.0;
  static const _normalZ = 1.0;

  // -- Eye position (spherical coordinates) --
  static const _initialEyeR = 3.0;
  static const _initialEyeTheta = 0.4; // multiplied by pi
  static const _initialEyePhi = 0.1; // multiplied by pi
  static const _eyeThetaStep = 1.0 / 20.0; // multiplied by pi

  // -- Focus and up vector --
  static const _focusX = 0.0;
  static const _focusY = 0.0;
  static const _focusZ = 0.0;
  static const _upX = 0.0;
  static const _upY = 1.0;
  static const _upZ = 0.0;

  // -- Axis length --
  static const _axisLength = 5.0;

  // -- Drawing style --
  static const _normalStrokeWidth = 3.0;
  static const _defaultStrokeWidth = 1.5;
  static const _panelPadding = 4.0;
  static const _labelFontSize = 11.0;
  static const _gridColumns = 4;
  static const _gridSpacing = 8.0;

  // -- Segment indices --
  /// Index of the normal vector segment (bold stroke).
  static const _normalSegmentIndex = 3;
  /// First segment index of the fixed scene (axes + plane + normal).
  static const _fixedSegmentCount = 8;

  // -- Colors --
  static const _sceneColor = Color(0xFF000000);
  static const _panelBorderColor = Color(0xFF999999);

  // -- Panel labels --
  static const _labels = [
    'Original picture',
    'Translate to origin',
    'Rotate into Y-Z plane',
    'Rotate into Y axis',
    'Reflect',
    'Reverse 2nd rotation',
    'Reverse 1st rotation',
    'Reverse translation',
  ];

  /// Total number of panels.
  static const _panelCount = 8;

  const ReflectDemo({super.key});

  @override
  State<ReflectDemo> createState() => _ReflectDemoState();
}

class _ReflectDemoState extends State<ReflectDemo> {
  double _eyeTheta = ReflectDemo._initialEyeTheta * pi;
  double _eyePhi = ReflectDemo._initialEyePhi * pi;

  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 13: 3D Transformations - Reflect'),
    ),
    body: Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: _buildGrid(),
    ),
  );

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final step = ReflectDemo._eyeThetaStep * pi;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        setState(() => _eyeTheta -= step);
      case LogicalKeyboardKey.arrowRight:
        setState(() => _eyeTheta += step);
      case LogicalKeyboardKey.arrowUp:
        setState(() => _eyePhi -= step);
      case LogicalKeyboardKey.arrowDown:
        setState(() => _eyePhi += step);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget _buildGrid() {
    final matrices = _createReflectionMatrices();
    return Padding(
      padding: const EdgeInsets.all(ReflectDemo._gridSpacing),
      child: LayoutBuilder(
        builder: (context, constraints) => _buildGridContent(
          constraints,
          matrices,
        ),
      ),
    );
  }

  Widget _buildGridContent(
    BoxConstraints constraints,
    List<_Matrix4x4> matrices,
  ) {
    final columns = ReflectDemo._gridColumns;
    final rows = (ReflectDemo._panelCount / columns).ceil();
    final cellWidth =
        (constraints.maxWidth - (columns - 1) * ReflectDemo._gridSpacing) /
        columns;
    final cellHeight =
        (constraints.maxHeight - (rows - 1) * ReflectDemo._gridSpacing) / rows;
    final side = min(cellWidth, cellHeight);

    return Wrap(
      spacing: ReflectDemo._gridSpacing,
      runSpacing: ReflectDemo._gridSpacing,
      children: List.generate(ReflectDemo._panelCount, (i) {
        return _buildPanel(i, side, matrices);
      }),
    );
  }

  Widget _buildPanel(int index, double side, List<_Matrix4x4> matrices) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: side,
            height: side,
            decoration: BoxDecoration(
              border: Border.all(color: ReflectDemo._panelBorderColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(ReflectDemo._panelPadding),
              child: CustomPaint(
                painter: _ReflectPanelPainter(
                  stepIndex: index,
                  matrices: matrices,
                  eyeR: ReflectDemo._initialEyeR,
                  eyeTheta: _eyeTheta,
                  eyePhi: _eyePhi,
                ),
                size: Size(side, side),
              ),
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            width: side,
            child: Text(
              ReflectDemo._labels[index],
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: ReflectDemo._labelFontSize),
            ),
          ),
        ],
      );

  /// Creates the 8 transformation matrices for the reflection decomposition.
  List<_Matrix4x4> _createReflectionMatrices() {
    const px = ReflectDemo._planePointX;
    const py = ReflectDemo._planePointY;
    const pz = ReflectDemo._planePointZ;
    const nx = ReflectDemo._normalX;
    const ny = ReflectDemo._normalY;
    const nz = ReflectDemo._normalZ;

    // Step 0: Identity (original).
    final identity = _Matrix4x4.identity();

    // Step 1: Translate plane point to origin.
    final translate = _Matrix4x4.translation(-px, -py, -pz);
    final translateInv = _Matrix4x4.translation(px, py, pz);

    // Step 2: Rotate around Z-axis until normal is in Y-Z plane.
    final d = sqrt(nx * nx + ny * ny);
    final rot1 = _Matrix4x4.identity();
    rot1.set(0, 0, ny / d);
    rot1.set(0, 1, nx / d);
    rot1.set(1, 0, -nx / d);
    rot1.set(1, 1, ny / d);

    final rot1Inv = _Matrix4x4.identity();
    rot1Inv.set(0, 0, ny / d);
    rot1Inv.set(0, 1, -nx / d);
    rot1Inv.set(1, 0, nx / d);
    rot1Inv.set(1, 1, ny / d);

    // Step 3: Rotate around X-axis until normal lies along Y axis.
    final l = sqrt(nx * nx + ny * ny + nz * nz);
    final rot2 = _Matrix4x4.identity();
    rot2.set(1, 1, d / l);
    rot2.set(1, 2, -nz / l);
    rot2.set(2, 1, nz / l);
    rot2.set(2, 2, d / l);

    final rot2Inv = _Matrix4x4.identity();
    rot2Inv.set(1, 1, d / l);
    rot2Inv.set(1, 2, nz / l);
    rot2Inv.set(2, 1, -nz / l);
    rot2Inv.set(2, 2, d / l);

    // Step 4: Reflect across X-Z plane (negate Y).
    const yNegation = -1.0;
    final reflect = _Matrix4x4.identity();
    reflect.set(1, 1, yNegation);

    return [
      identity,
      translate,
      rot1,
      rot2,
      reflect,
      rot2Inv,
      rot1Inv,
      translateInv,
    ];
  }
}

// ---------------------------------------------------------------------------
// 3D segment data
// ---------------------------------------------------------------------------

/// A 3D line segment from [from] to [to].
class _Segment3D {
  double fromX, fromY, fromZ;
  double toX, toY, toZ;

  _Segment3D(
    this.fromX,
    this.fromY,
    this.fromZ,
    this.toX,
    this.toY,
    this.toZ,
  );
}

// ---------------------------------------------------------------------------
// 4x4 matrix (row-major, matching VB6 convention)
// ---------------------------------------------------------------------------

/// A simple 4x4 matrix for 3D transformations.
///
/// Uses row-major layout with 1-based VB6-style indexing internally but
/// exposed as 0-based to callers.
class _Matrix4x4 {
  static const _size = 4;
  static const _elementCount = _size * _size;

  final Float64List _m = Float64List(_elementCount);

  _Matrix4x4();

  factory _Matrix4x4.identity() {
    final m = _Matrix4x4();
    for (var i = 0; i < _size; i++) {
      m.set(i, i, 1);
    }
    return m;
  }

  factory _Matrix4x4.translation(double tx, double ty, double tz) {
    final m = _Matrix4x4.identity();
    m.set(3, 0, tx);
    m.set(3, 1, ty);
    m.set(3, 2, tz);
    return m;
  }

  double get(int row, int col) => _m[row * _size + col];
  void set(int row, int col, double v) => _m[row * _size + col] = v;

  /// Apply this transformation to a 3D point (with implicit w=1).
  /// Returns (x, y, z).
  (double, double, double) apply(double x, double y, double z) {
    final rx = x * get(0, 0) + y * get(1, 0) + z * get(2, 0) + get(3, 0);
    final ry = x * get(0, 1) + y * get(1, 1) + z * get(2, 1) + get(3, 1);
    final rz = x * get(0, 2) + y * get(1, 2) + z * get(2, 2) + get(3, 2);
    return (rx, ry, rz);
  }
}

// ---------------------------------------------------------------------------
// Parallel projection (matching VB6 m3PProject with m3Parallel)
// ---------------------------------------------------------------------------

/// Builds a parallel projection matrix from spherical eye coordinates
/// looking at the focus point with the given up vector.
_Matrix4x4 _buildProjection(
  double r,
  double phi,
  double theta,
  double fx,
  double fy,
  double fz,
  double ux,
  double uy,
  double uz,
) {
  // Convert spherical to Cartesian eye position.
  final cy = r * sin(phi);
  final r2 = r * cos(phi);
  final cx = r2 * cos(theta);
  final cz = r2 * sin(theta);

  // M1: translate focus to origin.
  final m1 = _Matrix4x4.translation(-fx, -fy, -fz);

  // Compute direction vector from focus to eye.
  final a = cx - fx;
  final b = cy - fy;
  final c = cz - fz;
  final d1 = sqrt(a * a + c * c);
  final d2 = sqrt(a * a + b * b + c * c);

  // M2: rotate around Y axis to put eye in Y-Z plane.
  final m2 = _Matrix4x4.identity();
  if (d1 != 0) {
    final cos1 = c / d1;
    final sin1 = -a / d1;
    m2.set(0, 0, cos1);
    m2.set(0, 2, -sin1);
    m2.set(2, 0, sin1);
    m2.set(2, 2, cos1);
  }

  // M3: rotate around X axis to put eye on Z axis.
  final m3 = _Matrix4x4.identity();
  if (d2 != 0) {
    final cos2 = d1 / d2;
    final sin2 = b / d2;
    m3.set(1, 1, cos2);
    m3.set(1, 2, sin2);
    m3.set(2, 1, -sin2);
    m3.set(2, 2, cos2);
  }

  // Apply M2, M3 to the up vector to find the remaining Z rotation.
  final (ux2, uy2, uz2) = m2.apply(ux, uy, uz);
  final (ux3, uy3, _) = m3.apply(ux2, uy2, uz2);
  final d3 = sqrt(ux3 * ux3 + uy3 * uy3);

  final m4 = _Matrix4x4.identity();
  if (d3 != 0) {
    final sin3 = ux3 / d3;
    final cos3 = uy3 / d3;
    m4.set(0, 0, cos3);
    m4.set(0, 1, sin3);
    m4.set(1, 0, -sin3);
    m4.set(1, 1, cos3);
  }

  // Chain: M1 * M2 * M3 * M4 (parallel projection — no perspective divide).
  return _chainMatrices([m1, m2, m3, m4]);
}

/// Multiplies a list of matrices left-to-right.
_Matrix4x4 _chainMatrices(List<_Matrix4x4> matrices) {
  var result = matrices[0];
  for (var i = 1; i < matrices.length; i++) {
    result = _multiply(result, matrices[i]);
  }
  return result;
}

/// Standard 4x4 matrix multiplication (assuming last column 0,0,0,1).
_Matrix4x4 _multiply(_Matrix4x4 a, _Matrix4x4 b) {
  final r = _Matrix4x4();
  const n = _Matrix4x4._size;
  const lastRow = n - 1;
  for (var row = 0; row < n; row++) {
    for (var col = 0; col < lastRow; col++) {
      var v = 0.0;
      for (var k = 0; k < lastRow; k++) {
        v += a.get(row, k) * b.get(k, col);
      }
      if (row == lastRow) v += b.get(lastRow, col);
      r.set(row, col, v);
    }
  }
  r.set(lastRow, lastRow, 1);
  return r;
}

// ---------------------------------------------------------------------------
// Scene data (matching VB6 CreateData)
// ---------------------------------------------------------------------------

/// Creates the 3D scene: axes, plane normal, plane edges, and L-shaped object.
List<_Segment3D> _createSceneSegments() => [
  // Axes.
  _Segment3D(0, 0, 0, ReflectDemo._axisLength, 0, 0), // X
  _Segment3D(0, 0, 0, 0, ReflectDemo._axisLength, 0), // Y
  _Segment3D(0, 0, 0, 0, 0, ReflectDemo._axisLength), // Z

  // Normal vector of reflection plane.
  _Segment3D(
    ReflectDemo._planePointX,
    ReflectDemo._planePointY,
    ReflectDemo._planePointZ,
    ReflectDemo._planePointX + ReflectDemo._normalX,
    ReflectDemo._planePointY + ReflectDemo._normalY,
    ReflectDemo._planePointZ + ReflectDemo._normalZ,
  ),

  // Plane edges (from VB6 data).
  _Segment3D(0.5, -2, 2.5, 3.5, -2, -0.5),
  _Segment3D(3.5, -2, -0.5, 1.5, 2, -2.5),
  _Segment3D(1.5, 2, -2.5, -1.5, 2, 0.5),
  _Segment3D(-1.5, 2, 0.5, 0.5, -2, 2.5),

  // L-shaped object — front face (z=2).
  _Segment3D(3, 1, 2, 3, 3, 2),
  _Segment3D(3, 3, 2, 4, 3, 2),
  _Segment3D(4, 3, 2, 4, 2, 2),
  _Segment3D(4, 2, 2, 5, 2, 2),
  _Segment3D(5, 2, 2, 5, 1, 2),
  _Segment3D(5, 1, 2, 3, 1, 2),

  // L-shaped object — back face (z=1).
  _Segment3D(3, 1, 1, 3, 3, 1),
  _Segment3D(3, 3, 1, 4, 3, 1),
  _Segment3D(4, 3, 1, 4, 2, 1),
  _Segment3D(4, 2, 1, 5, 2, 1),
  _Segment3D(5, 2, 1, 5, 1, 1),
  _Segment3D(5, 1, 1, 3, 1, 1),

  // L-shaped object — connecting edges.
  _Segment3D(3, 1, 1, 3, 1, 2),
  _Segment3D(3, 3, 1, 3, 3, 2),
  _Segment3D(4, 3, 1, 4, 3, 2),
  _Segment3D(4, 2, 1, 4, 2, 2),
  _Segment3D(5, 2, 1, 5, 2, 2),
  _Segment3D(5, 1, 1, 5, 1, 2),
];

// ---------------------------------------------------------------------------
// Panel painter
// ---------------------------------------------------------------------------

class _ReflectPanelPainter extends CustomPainter {
  final int stepIndex;
  final List<_Matrix4x4> matrices;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;

  _ReflectPanelPainter({
    required this.stepIndex,
    required this.matrices,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final projector = _buildProjection(
      eyeR,
      eyePhi,
      eyeTheta,
      ReflectDemo._focusX,
      ReflectDemo._focusY,
      ReflectDemo._focusZ,
      ReflectDemo._upX,
      ReflectDemo._upY,
      ReflectDemo._upZ,
    );

    // Create fresh scene data.
    final segments = _createSceneSegments();

    // Apply cumulative transformations up to this step.
    // Only transform the object segments (index >= _fixedSegmentCount).
    for (var step = 1; step <= stepIndex; step++) {
      for (var i = ReflectDemo._fixedSegmentCount; i < segments.length; i++) {
        final seg = segments[i];
        final (fx, fy, fz) = matrices[step].apply(seg.fromX, seg.fromY, seg.fromZ);
        final (tx, ty, tz) = matrices[step].apply(seg.toX, seg.toY, seg.toZ);
        seg.fromX = fx;
        seg.fromY = fy;
        seg.fromZ = fz;
        seg.toX = tx;
        seg.toY = ty;
        seg.toZ = tz;
      }
    }

    // Project all segments to 2D.
    final mapX = RangeMapper(
      inputMin: ReflectDemo._coordMin,
      inputMax: ReflectDemo._coordMax,
      outputMin: 0,
      outputMax: size.width,
    );
    final mapY = RangeMapper(
      inputMin: ReflectDemo._coordMin,
      inputMax: ReflectDemo._coordMax,
      outputMin: size.height,
      outputMax: 0,
    );

    final paint = Paint()
      ..color = ReflectDemo._sceneColor
      ..strokeWidth = ReflectDemo._defaultStrokeWidth
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final (px1, py1, _) = projector.apply(seg.fromX, seg.fromY, seg.fromZ);
      final (px2, py2, _) = projector.apply(seg.toX, seg.toY, seg.toZ);

      // Draw normal vector in bold.
      if (i == ReflectDemo._normalSegmentIndex) {
        paint.strokeWidth = ReflectDemo._normalStrokeWidth;
      }

      canvas.drawLine(
        Offset(mapX.map(px1), mapY.map(py1)),
        Offset(mapX.map(px2), mapY.map(py2)),
        paint,
      );

      if (i == ReflectDemo._normalSegmentIndex) {
        paint.strokeWidth = ReflectDemo._defaultStrokeWidth;
      }
    }
  }

  @override
  bool shouldRepaint(_ReflectPanelPainter oldDelegate) =>
      stepIndex != oldDelegate.stepIndex ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi;
}
