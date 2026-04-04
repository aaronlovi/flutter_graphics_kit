import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch13/RotOrder.frm -- demonstrates three methods of
/// rotating a 3D point onto the Z axis using successive plane rotations vs
/// direct rotation around an arbitrary line. Shows intermediate steps in a 2x3
/// grid with parallel projection and keyboard-controlled viewpoint.
class RotOrderDemo extends StatefulWidget {
  const RotOrderDemo({super.key});

  // --- 3D object data (from VB6 constants) ---
  /// Point being rotated onto the Z axis.
  static const _px = 2.0;
  static const _py = 2.0;
  static const _pz = 1.0;

  /// Direction vector for the arbitrary rotation line.
  static const _vx = 1.0;
  static const _vy = 1.0;
  static const _vz = 2.0;

  /// Focus point (origin).
  static const _focusX = 0.0;
  static const _focusY = 0.0;
  static const _focusZ = 0.0;

  // --- Initial eye position in spherical coordinates ---
  static const _initialEyeR = 3.0;
  static const _initialEyeTheta = 0.4 * pi;
  static const _initialEyePhi = 0.1 * pi;

  /// Step size for arrow key rotation (pi/20).
  static const _eyeStep = pi / 20;

  // --- World-to-screen coordinate mapping ---
  static const _worldMin = -2.0;
  static const _worldMax = 3.0;

  /// World-coordinate rectangle for the viewport.
  static final _worldRect = ui.Rect.fromLTRB(
    _worldMin,
    _worldMin,
    _worldMax,
    _worldMax,
  );

  /// Axis length in world coordinates.
  static const _axisLength = 5.0;

  /// Line extension factor for the arbitrary rotation line.
  static const _lineExtend = 2.0;

  /// Number of columns in the comparison grid.
  static const _columnCount = 3;

  /// Offset for the triangle vertices relative to (Px, Py, Pz).
  static const _triangleOffset = 1.0;

  /// Rotation angle for the "directly around a line" method (pi = 180 degrees).
  static const _lineRotationAngle = pi;

  // --- Visual styling ---
  static const _axisColor = Color(0xFFE53935);
  static const _lineColor = Color(0xFF2196F3);
  static const _objectColor = Color(0xFF000000);
  static const _intermediateColor = Color(0xFF757575);
  static const _strokeWidth = 1.5;
  static const _labelFontSize = 13.0;
  static const _instructionFontSize = 12.0;
  static const _backgroundColor = Color(0xFFFFFFFF);

  /// Column labels describing each rotation method.
  static const _columnLabels = [
    'Into Y-Z plane first',
    'Into X-Z plane first',
    'Directly around a line',
  ];

  @override
  State<RotOrderDemo> createState() => _RotOrderDemoState();
}

class _RotOrderDemoState extends State<RotOrderDemo> {
  double _eyeTheta = RotOrderDemo._initialEyeTheta;
  double _eyePhi = RotOrderDemo._initialEyePhi;

  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 13: 3D Transforms - Rotation Order'),
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    ),
    body: KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: _buildBody(),
    ),
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        _buildInstructions(),
        const SizedBox(height: 8),
        Expanded(child: _buildGrid()),
      ],
    ),
  );

  Widget _buildInstructions() => Text(
    'Arrow keys rotate the viewpoint',
    style: TextStyle(
      fontSize: RotOrderDemo._instructionFontSize,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );

  Widget _buildGrid() => Column(
    children: [
      // Column labels
      _buildLabelRow(),
      // Top row: intermediate steps
      Expanded(child: _buildPanelRow(_PanelRow.steps)),
      // Bottom row: final projected result
      Expanded(child: _buildPanelRow(_PanelRow.result)),
    ],
  );

  Widget _buildLabelRow() => Row(
    children: [
      for (final label in RotOrderDemo._columnLabels)
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: RotOrderDemo._labelFontSize,
            ),
          ),
        ),
    ],
  );

  Widget _buildPanelRow(_PanelRow row) => Row(
    children: [
      for (var col = 0; col < RotOrderDemo._columnCount; col++)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: AspectRatio(
              aspectRatio: 1.0,
              child: CustomPaint(
                size: Size.infinite,
                painter: _RotOrderPainter(
                  eyeTheta: _eyeTheta,
                  eyePhi: _eyePhi,
                  column: col,
                  row: row,
                ),
              ),
            ),
          ),
        ),
    ],
  );

  void _onKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    setState(() {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= RotOrderDemo._eyeStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += RotOrderDemo._eyeStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= RotOrderDemo._eyeStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += RotOrderDemo._eyeStep;
        default:
          return;
      }
    });
  }
}

/// Which row of the 2x3 grid to render.
enum _PanelRow { steps, result }

/// A line segment between two 3D points stored as (x, y, z) tuples.
typedef _Segment3D = ((double, double, double), (double, double, double));

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _RotOrderPainter extends CustomPainter {
  final double eyeTheta;
  final double eyePhi;
  final int column;
  final _PanelRow row;

  _RotOrderPainter({
    required this.eyeTheta,
    required this.eyePhi,
    required this.column,
    required this.row,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Clip to bounds.
    canvas.clipRect(Offset.zero & size);

    // Background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = RotOrderDemo._backgroundColor,
    );

    final projector = Matrix4x4.project(
      r: RotOrderDemo._initialEyeR,
      phi: eyePhi,
      theta: eyeTheta,
      focusX: RotOrderDemo._focusX,
      focusY: RotOrderDemo._focusY,
      focusZ: RotOrderDemo._focusZ,
      perspective: false,
    );

    switch (column) {
      case 0:
        _paintYZFirst(canvas, size, projector);
      case 1:
        _paintXZFirst(canvas, size, projector);
      case 2:
        _paintAroundLine(canvas, size, projector);
    }
  }

  // --- Column 0: Into Y-Z plane first ---
  void _paintYZFirst(Canvas canvas, Size size, Matrix4x4 projector) {
    final segments = _createObjectSegments();
    final axes = _createAxes();

    // Build rotation matrices matching VB6.
    const px = RotOrderDemo._px;
    const py = RotOrderDemo._py;
    const pz = RotOrderDemo._pz;
    final d1 = sqrt(px * px + pz * pz);
    final sin1 = -px / d1;
    final cos1 = pz / d1;
    final d2 = sqrt(px * px + py * py + pz * pz);
    final sin2 = py / d2;
    final cos2 = d1 / d2;

    final m1 = _yRotation(sin1, cos1); // Around Y into Y-Z plane.
    final m2 = _xRotation(sin2, cos2); // Around X into Z axis.

    if (row == _PanelRow.steps) {
      // Draw axes (red) and original object.
      _drawSegments(canvas, size, projector, axes, RotOrderDemo._axisColor);
      _drawSegments(
        canvas, size, projector, segments, RotOrderDemo._objectColor,
      );

      // First rotation: apply M1.
      final step1 = _applyToSegments(m1, segments);
      _drawSegments(
        canvas, size, projector, step1, RotOrderDemo._intermediateColor,
      );

      // Second rotation: apply M2.
      final step2 = _applyToSegments(m2, step1);
      _drawSegments(
        canvas, size, projector, step2, RotOrderDemo._objectColor,
      );
    } else {
      // Final result: apply both rotations then project.
      final combined = m1 * m2;
      final identity = Matrix4x4.identity();
      final finalSegs = _applyToSegments(combined, segments);
      _drawSegments(
        canvas, size, identity, axes, RotOrderDemo._axisColor,
      );
      _drawSegments(
        canvas, size, identity, finalSegs, RotOrderDemo._objectColor,
      );
    }
  }

  // --- Column 1: Into X-Z plane first ---
  void _paintXZFirst(Canvas canvas, Size size, Matrix4x4 projector) {
    final segments = _createObjectSegments();
    final axes = _createAxes();

    const px = RotOrderDemo._px;
    const py = RotOrderDemo._py;
    const pz = RotOrderDemo._pz;
    final d1 = sqrt(py * py + pz * pz);
    final sin1 = py / d1;
    final cos1 = pz / d1;
    final d2 = sqrt(px * px + py * py + pz * pz);
    final sin2 = -px / d2;
    final cos2 = d1 / d2;

    final m3 = _xRotation(sin1, cos1); // Around X into X-Z plane.
    final m4 = _yRotation(sin2, cos2); // Around Y into Z axis.

    if (row == _PanelRow.steps) {
      _drawSegments(canvas, size, projector, axes, RotOrderDemo._axisColor);
      _drawSegments(
        canvas, size, projector, segments, RotOrderDemo._objectColor,
      );

      final step1 = _applyToSegments(m3, segments);
      _drawSegments(
        canvas, size, projector, step1, RotOrderDemo._intermediateColor,
      );

      final step2 = _applyToSegments(m4, step1);
      _drawSegments(
        canvas, size, projector, step2, RotOrderDemo._objectColor,
      );
    } else {
      final combined = m3 * m4;
      final identity = Matrix4x4.identity();
      final finalSegs = _applyToSegments(combined, segments);
      _drawSegments(
        canvas, size, identity, axes, RotOrderDemo._axisColor,
      );
      _drawSegments(
        canvas, size, identity, finalSegs, RotOrderDemo._objectColor,
      );
    }
  }

  // --- Column 2: Directly around an arbitrary line ---
  void _paintAroundLine(Canvas canvas, Size size, Matrix4x4 projector) {
    final segments = _createObjectSegments();
    final axes = _createAxes();
    final line = _createLineSegment();

    final m5 = Matrix4x4.rotateAroundLine(
      0, 0, 0,
      RotOrderDemo._vx,
      RotOrderDemo._vy,
      RotOrderDemo._vz,
      RotOrderDemo._lineRotationAngle,
    );

    if (row == _PanelRow.steps) {
      _drawSegments(canvas, size, projector, axes, RotOrderDemo._axisColor);
      _drawSegments(canvas, size, projector, line, RotOrderDemo._lineColor);
      _drawSegments(
        canvas, size, projector, segments, RotOrderDemo._objectColor,
      );

      final rotated = _applyToSegments(m5, segments);
      _drawSegments(
        canvas, size, projector, rotated, RotOrderDemo._objectColor,
      );
    } else {
      final identity = Matrix4x4.identity();
      final rotated = _applyToSegments(m5, segments);
      _drawSegments(
        canvas, size, identity, axes, RotOrderDemo._axisColor,
      );
      _drawSegments(
        canvas, size, identity, rotated, RotOrderDemo._objectColor,
      );
    }
  }

  // --- Data creation (matching VB6 CreateData) ---

  List<_Segment3D> _createAxes() => [
    (
      (0.0, 0.0, 0.0),
      (RotOrderDemo._axisLength, 0.0, 0.0),
    ),
    (
      (0.0, 0.0, 0.0),
      (0.0, RotOrderDemo._axisLength, 0.0),
    ),
    (
      (0.0, 0.0, 0.0),
      (0.0, 0.0, RotOrderDemo._axisLength),
    ),
  ];

  List<_Segment3D> _createLineSegment() {
    const ext = RotOrderDemo._lineExtend;
    return [
      (
        (-ext * RotOrderDemo._vx, -ext * RotOrderDemo._vy, -ext * RotOrderDemo._vz),
        (ext * RotOrderDemo._vx, ext * RotOrderDemo._vy, ext * RotOrderDemo._vz),
      ),
    ];
  }

  List<_Segment3D> _createObjectSegments() {
    const px = RotOrderDemo._px;
    const py = RotOrderDemo._py;
    const pz = RotOrderDemo._pz;
    const d = RotOrderDemo._triangleOffset;
    return [
      ((px, py, pz), (px, py - d, pz - d)),
      ((px, py - d, pz - d), (px, py - d, pz + d)),
      ((px, py - d, pz + d), (px, py, pz)),
    ];
  }

  // --- Transform and draw ---

  List<_Segment3D> _applyToSegments(Matrix4x4 m, List<_Segment3D> segs) => [
    for (final (from, to) in segs)
      (m.apply3d(from.$1, from.$2, from.$3), m.apply3d(to.$1, to.$2, to.$3)),
  ];

  void _drawSegments(
    Canvas canvas,
    Size size,
    Matrix4x4 projector,
    List<_Segment3D> segs,
    Color color,
  ) {
    final viewport = WorldViewport(RotOrderDemo._worldRect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = RotOrderDemo._strokeWidth;

    for (final (from, to) in segs) {
      final p1 = projector.apply(from.$1, from.$2, from.$3);
      final p2 = projector.apply(to.$1, to.$2, to.$3);
      final s1 = viewport.worldToScreen(Offset(p1.$1, p1.$2), size);
      final s2 = viewport.worldToScreen(Offset(p2.$1, p2.$2), size);
      canvas.drawLine(s1, s2, paint);
    }
  }

  /// Build a rotation matrix from pre-computed sin/cos around the Y axis.
  /// Needed for the step-by-step intermediate rotation display.
  static Matrix4x4 _yRotation(double sinA, double cosA) {
    final m = Matrix4x4.identity();
    m.m[0][0] = cosA;
    m.m[0][2] = -sinA;
    m.m[2][0] = sinA;
    m.m[2][2] = cosA;
    return m;
  }

  /// Build a rotation matrix from pre-computed sin/cos around the X axis.
  /// Needed for the step-by-step intermediate rotation display.
  static Matrix4x4 _xRotation(double sinA, double cosA) {
    final m = Matrix4x4.identity();
    m.m[1][1] = cosA;
    m.m[1][2] = sinA;
    m.m[2][1] = -sinA;
    m.m[2][2] = cosA;
    return m;
  }

  @override
  bool shouldRepaint(covariant _RotOrderPainter oldDelegate) =>
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi ||
      column != oldDelegate.column ||
      row != oldDelegate.row;
}
