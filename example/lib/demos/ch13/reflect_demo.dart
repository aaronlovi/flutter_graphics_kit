import 'dart:math';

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

  // -- Hint text --
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 13: 3D Transformations - Reflect'),
    ),
    body: KeyInterceptor(keys: KeyInterceptor.arrowKeys,
      onKey: _onArrowKey,
      child: Column(
        children: [
          Expanded(child: _buildGrid()),
          _buildHint(),
        ],
      ),
    ),
  );

  void _onArrowKey(LogicalKeyboardKey key) {
    final step = ReflectDemo._eyeThetaStep * pi;
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= step;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += step;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= step;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += step;
      }
    });
  }

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys rotate the view.',
      style: const TextStyle(
        fontSize: ReflectDemo._hintFontSize,
        color: ReflectDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );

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
    List<Matrix4x4> matrices,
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

  Widget _buildPanel(int index, double side, List<Matrix4x4> matrices) =>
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
  List<Matrix4x4> _createReflectionMatrices() {
    const px = ReflectDemo._planePointX;
    const py = ReflectDemo._planePointY;
    const pz = ReflectDemo._planePointZ;
    const nx = ReflectDemo._normalX;
    const ny = ReflectDemo._normalY;
    const nz = ReflectDemo._normalZ;

    // Step 0: Identity (original).
    final identity = Matrix4x4.identity();

    // Step 1: Translate plane point to origin.
    final translate = Matrix4x4.translate(-px, -py, -pz);
    final translateInv = Matrix4x4.translate(px, py, pz);

    // Step 2: Rotate around Z-axis until normal is in Y-Z plane.
    final d = sqrt(nx * nx + ny * ny);
    final rot1 = Matrix4x4.identity();
    rot1.m[0][0] = ny / d;
    rot1.m[0][1] = nx / d;
    rot1.m[1][0] = -nx / d;
    rot1.m[1][1] = ny / d;

    final rot1Inv = Matrix4x4.identity();
    rot1Inv.m[0][0] = ny / d;
    rot1Inv.m[0][1] = -nx / d;
    rot1Inv.m[1][0] = nx / d;
    rot1Inv.m[1][1] = ny / d;

    // Step 3: Rotate around X-axis until normal lies along Y axis.
    final l = sqrt(nx * nx + ny * ny + nz * nz);
    final rot2 = Matrix4x4.identity();
    rot2.m[1][1] = d / l;
    rot2.m[1][2] = -nz / l;
    rot2.m[2][1] = nz / l;
    rot2.m[2][2] = d / l;

    final rot2Inv = Matrix4x4.identity();
    rot2Inv.m[1][1] = d / l;
    rot2Inv.m[1][2] = nz / l;
    rot2Inv.m[2][1] = -nz / l;
    rot2Inv.m[2][2] = d / l;

    // Step 4: Reflect across X-Z plane (negate Y).
    final reflect = Matrix4x4.scale(1, -1, 1);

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
  final List<Matrix4x4> matrices;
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
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
      focusX: ReflectDemo._focusX,
      focusY: ReflectDemo._focusY,
      focusZ: ReflectDemo._focusZ,
      upX: ReflectDemo._upX,
      upY: ReflectDemo._upY,
      upZ: ReflectDemo._upZ,
      perspective: false,
    );

    // Create fresh scene data.
    final segments = _createSceneSegments();

    // Apply cumulative transformations up to this step.
    // Only transform the object segments (index >= _fixedSegmentCount).
    for (var step = 1; step <= stepIndex; step++) {
      for (var i = ReflectDemo._fixedSegmentCount; i < segments.length; i++) {
        final seg = segments[i];
        final (fx, fy, fz) = matrices[step].apply3d(
          seg.fromX,
          seg.fromY,
          seg.fromZ,
        );
        final (tx, ty, tz) = matrices[step].apply3d(
          seg.toX,
          seg.toY,
          seg.toZ,
        );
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
      final (px1, py1) = projector.apply(seg.fromX, seg.fromY, seg.fromZ);
      final (px2, py2) = projector.apply(seg.toX, seg.toY, seg.toZ);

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
