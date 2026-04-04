import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

// ---------------------------------------------------------------------------
// Simple 3D math helpers (inline, demo-specific — not general enough for lib)
// ---------------------------------------------------------------------------

/// A 3D point with homogeneous coordinate.
class _Point3D {
  double x, y, z;

  _Point3D(this.x, this.y, this.z);
}

/// A line segment between two 3D points.
class _Segment3D {
  final _Point3D from;
  final _Point3D to;

  _Segment3D(this.from, this.to);
}

/// 4x4 transformation matrix stored row-major.
class _Matrix4x4 {
  final List<List<double>> m;

  _Matrix4x4.identity()
      : m = List.generate(4, (i) => List.generate(4, (j) => i == j ? 1.0 : 0.0));

  _Matrix4x4.fromRows(this.m);

  /// Apply this transform to a 3D point (affine, last column is 0,0,0,1).
  _Point3D apply(_Point3D p) {
    final x = p.x * m[0][0] + p.y * m[1][0] + p.z * m[2][0] + m[3][0];
    final y = p.x * m[0][1] + p.y * m[1][1] + p.z * m[2][1] + m[3][1];
    final z = p.x * m[0][2] + p.y * m[1][2] + p.z * m[2][2] + m[3][2];
    return _Point3D(x, y, z);
  }

  /// Multiply: result = this * other (row-vector convention: v * M).
  _Matrix4x4 operator *(_Matrix4x4 other) {
    final r = List.generate(4, (_) => List.filled(4, 0.0));
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 4; j++) {
        var sum = 0.0;
        for (var k = 0; k < 4; k++) {
          sum += m[i][k] * other.m[k][j];
        }
        r[i][j] = sum;
      }
    }
    return _Matrix4x4.fromRows(r);
  }
}

/// Rotation around the Y axis.
_Matrix4x4 _yRotation(double sinA, double cosA) {
  final m = _Matrix4x4.identity();
  m.m[0][0] = cosA;
  m.m[0][2] = -sinA;
  m.m[2][0] = sinA;
  m.m[2][2] = cosA;
  return m;
}

/// Rotation around the X axis.
_Matrix4x4 _xRotation(double sinA, double cosA) {
  final m = _Matrix4x4.identity();
  m.m[1][1] = cosA;
  m.m[1][2] = sinA;
  m.m[2][1] = -sinA;
  m.m[2][2] = cosA;
  return m;
}

/// Rotation around the Z axis.
_Matrix4x4 _zRotation(double sinA, double cosA) {
  final m = _Matrix4x4.identity();
  m.m[0][0] = cosA;
  m.m[0][1] = sinA;
  m.m[1][0] = -sinA;
  m.m[1][1] = cosA;
  return m;
}

/// Translation matrix.
_Matrix4x4 _translation(double tx, double ty, double tz) {
  final m = _Matrix4x4.identity();
  m.m[3][0] = tx;
  m.m[3][1] = ty;
  m.m[3][2] = tz;
  return m;
}

/// Build a rotation matrix around an arbitrary line through the origin
/// in direction (d1, d2, d3) by angle theta.
/// Matches VB6 m3LineRotate (simplified for line through origin).
_Matrix4x4 _lineRotation(
  double d1,
  double d2,
  double d3,
  double theta,
) {
  final dXY = sqrt(d1 * d1 + d2 * d2);
  final length = sqrt(d1 * d1 + d2 * d2 + d3 * d3);

  // Rotate around Z to put line in Y-Z plane.
  final r1 = _zRotation(d1 / dXY, d2 / dXY);
  final r1i = _zRotation(-d1 / dXY, d2 / dXY);

  // Rotate around X to put line along Y axis.
  final r2 = _xRotation(-d3 / length, dXY / length);
  final r2i = _xRotation(d3 / length, dXY / length);

  // Rotate around Y axis by theta.
  final rot = _yRotation(sin(theta), cos(theta));

  return r1 * r2 * rot * r2i * r1i;
}

/// Build a parallel projection matrix from spherical eye coordinates.
/// Matches VB6 m3PProject with m3Parallel.
_Matrix4x4 _parallelProjection(
  double eyeR,
  double eyePhi,
  double eyeTheta,
  double fx,
  double fy,
  double fz,
) {
  // Translate focus to origin.
  final t1 = _translation(-fx, -fy, -fz);

  // Eye position in Cartesian.
  final cy = eyeR * sin(eyePhi);
  final r2 = eyeR * cos(eyePhi);
  final cx = r2 * cos(eyeTheta);
  final cz = r2 * sin(eyeTheta);

  final a = cx - fx;
  final b = cy - fy;
  final c = cz - fz;
  final d1 = sqrt(a * a + c * c);
  final d2 = sqrt(a * a + b * b + c * c);

  // Rotate around Y to place eye in Y-Z plane.
  _Matrix4x4 m2;
  if (d1 != 0) {
    m2 = _yRotation(-a / d1, c / d1);
  } else {
    m2 = _Matrix4x4.identity();
  }

  // Rotate around X to place eye on Z axis.
  _Matrix4x4 m3;
  if (d2 != 0) {
    m3 = _xRotation(b / d2, d1 / d2);
  } else {
    m3 = _Matrix4x4.identity();
  }

  // UP vector (0,1,0) transformed through m2 and m3.
  final up0 = _Point3D(0, 1, 0);
  final up1 = m2.apply(up0);
  final up2 = m3.apply(up1);

  final d3 = sqrt(up2.x * up2.x + up2.y * up2.y);
  _Matrix4x4 m4;
  if (d3 != 0) {
    m4 = _zRotation(up2.x / d3, up2.y / d3);
  } else {
    m4 = _Matrix4x4.identity();
  }

  return t1 * m2 * m3 * m4;
}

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

    final projector = _parallelProjection(
      RotOrderDemo._initialEyeR,
      eyePhi,
      eyeTheta,
      RotOrderDemo._focusX,
      RotOrderDemo._focusY,
      RotOrderDemo._focusZ,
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
  void _paintYZFirst(Canvas canvas, Size size, _Matrix4x4 projector) {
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
      _drawSegments(canvas, size, projector, segments, RotOrderDemo._objectColor);

      // First rotation: apply M1.
      final step1 = _applyToSegments(m1, segments);
      _drawSegments(canvas, size, projector, step1, RotOrderDemo._intermediateColor);

      // Second rotation: apply M2.
      final step2 = _applyToSegments(m2, step1);
      _drawSegments(canvas, size, projector, step2, RotOrderDemo._objectColor);
    } else {
      // Final result: apply both rotations then project.
      final combined = m1 * m2;
      final finalSegs = _applyToSegments(combined, segments);
      _drawSegments(canvas, size, _Matrix4x4.identity(), axes, RotOrderDemo._axisColor);
      _drawSegments(canvas, size, _Matrix4x4.identity(), finalSegs, RotOrderDemo._objectColor);
    }
  }

  // --- Column 1: Into X-Z plane first ---
  void _paintXZFirst(Canvas canvas, Size size, _Matrix4x4 projector) {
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
      _drawSegments(canvas, size, projector, segments, RotOrderDemo._objectColor);

      final step1 = _applyToSegments(m3, segments);
      _drawSegments(canvas, size, projector, step1, RotOrderDemo._intermediateColor);

      final step2 = _applyToSegments(m4, step1);
      _drawSegments(canvas, size, projector, step2, RotOrderDemo._objectColor);
    } else {
      final combined = m3 * m4;
      final finalSegs = _applyToSegments(combined, segments);
      _drawSegments(canvas, size, _Matrix4x4.identity(), axes, RotOrderDemo._axisColor);
      _drawSegments(canvas, size, _Matrix4x4.identity(), finalSegs, RotOrderDemo._objectColor);
    }
  }

  // --- Column 2: Directly around an arbitrary line ---
  void _paintAroundLine(Canvas canvas, Size size, _Matrix4x4 projector) {
    final segments = _createObjectSegments();
    final axes = _createAxes();
    final line = _createLineSegment();

    final m5 = _lineRotation(
      RotOrderDemo._vx,
      RotOrderDemo._vy,
      RotOrderDemo._vz,
      RotOrderDemo._lineRotationAngle,
    );

    if (row == _PanelRow.steps) {
      _drawSegments(canvas, size, projector, axes, RotOrderDemo._axisColor);
      _drawSegments(canvas, size, projector, line, RotOrderDemo._lineColor);
      _drawSegments(canvas, size, projector, segments, RotOrderDemo._objectColor);

      final rotated = _applyToSegments(m5, segments);
      _drawSegments(canvas, size, projector, rotated, RotOrderDemo._objectColor);
    } else {
      final rotated = _applyToSegments(m5, segments);
      _drawSegments(canvas, size, _Matrix4x4.identity(), axes, RotOrderDemo._axisColor);
      _drawSegments(canvas, size, _Matrix4x4.identity(), rotated, RotOrderDemo._objectColor);
    }
  }

  // --- Data creation (matching VB6 CreateData) ---

  List<_Segment3D> _createAxes() => [
    _Segment3D(
      _Point3D(0, 0, 0),
      _Point3D(RotOrderDemo._axisLength, 0, 0),
    ),
    _Segment3D(
      _Point3D(0, 0, 0),
      _Point3D(0, RotOrderDemo._axisLength, 0),
    ),
    _Segment3D(
      _Point3D(0, 0, 0),
      _Point3D(0, 0, RotOrderDemo._axisLength),
    ),
  ];

  List<_Segment3D> _createLineSegment() {
    const ext = RotOrderDemo._lineExtend;
    return [
      _Segment3D(
        _Point3D(-ext * RotOrderDemo._vx, -ext * RotOrderDemo._vy, -ext * RotOrderDemo._vz),
        _Point3D(ext * RotOrderDemo._vx, ext * RotOrderDemo._vy, ext * RotOrderDemo._vz),
      ),
    ];
  }

  List<_Segment3D> _createObjectSegments() {
    const px = RotOrderDemo._px;
    const py = RotOrderDemo._py;
    const pz = RotOrderDemo._pz;
    const d = RotOrderDemo._triangleOffset;
    return [
      _Segment3D(_Point3D(px, py, pz), _Point3D(px, py - d, pz - d)),
      _Segment3D(_Point3D(px, py - d, pz - d), _Point3D(px, py - d, pz + d)),
      _Segment3D(_Point3D(px, py - d, pz + d), _Point3D(px, py, pz)),
    ];
  }

  // --- Transform and draw ---

  List<_Segment3D> _applyToSegments(_Matrix4x4 m, List<_Segment3D> segs) => [
    for (final s in segs)
      _Segment3D(m.apply(s.from), m.apply(s.to)),
  ];

  void _drawSegments(
    Canvas canvas,
    Size size,
    _Matrix4x4 projector,
    List<_Segment3D> segs,
    Color color,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = RotOrderDemo._strokeWidth;

    for (final seg in segs) {
      final p1 = projector.apply(seg.from);
      final p2 = projector.apply(seg.to);
      final s1 = _toScreen(size, p1.x, p1.y);
      final s2 = _toScreen(size, p2.x, p2.y);
      canvas.drawLine(s1, s2, paint);
    }
  }

  /// Map world X,Y (after projection) to screen coordinates.
  /// VB6 scale: x in [-2, 3], y in [-3, 2] (ScaleTop=2, ScaleHeight=-5).
  Offset _toScreen(Size size, double wx, double wy) {
    const wMin = RotOrderDemo._worldMin;
    const wRange = RotOrderDemo._worldMax - RotOrderDemo._worldMin;
    final sx = (wx - wMin) / wRange * size.width;
    final sy = (1.0 - (wy - wMin) / wRange) * size.height;
    return Offset(sx, sy);
  }

  @override
  bool shouldRepaint(covariant _RotOrderPainter oldDelegate) =>
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi ||
      column != oldDelegate.column ||
      row != oldDelegate.row;
}
