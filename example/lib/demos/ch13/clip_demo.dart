import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch13/Clip.frm — 3D wireframe cubes with
/// perspective projection and optional z-clipping. Arrow keys rotate
/// the viewpoint; a slider controls the eye distance; a checkbox
/// toggles clipping of segments behind the center of projection.
///
/// Eight small cubes at the corners of a larger cube, viewed through a
/// perspective projection with interactive rotation and z-clipping.
class ClipDemo extends StatefulWidget {
  const ClipDemo({super.key});

  // -- title --
  static const title = 'Chapter 13: 3D Transformations - Clip';

  // -- geometry --
  /// Half-width of each small cube.
  static const double _cubeHalfWidth = 1.0;

  /// Coordinates where cube centres are placed (-2 and +2 on each axis).
  static const double _cubeOffset = 2.0;

  /// Step between cube-centre positions (only -2 and +2).
  static const double _cubeStep = 4.0;

  // -- camera defaults --
  static const double _defaultEyeR = 10.0;
  static const double _initialTheta = pi * 0.2;
  static const double _initialPhi = pi * 0.05;
  static const double _dTheta = pi / 20;
  static const double _dPhi = pi / 20;

  // -- slider range --
  static const double _minEyeR = 3.0;
  static const double _maxEyeR = 30.0;
  static const int _eyeRDivisions = 270;

  // -- rendering --
  static const double _strokeWidth = 1.5;
  static const double _viewportScale = 7.0;

  // -- focus point --
  static const double _focusX = 0.0;
  static const double _focusY = 0.0;
  static const double _focusZ = 0.0;

  @override
  State<ClipDemo> createState() => _ClipDemoState();
}

class _ClipDemoState extends State<ClipDemo> {
  double _eyeR = ClipDemo._defaultEyeR;
  double _eyeTheta = ClipDemo._initialTheta;
  double _eyePhi = ClipDemo._initialPhi;
  bool _clipEnabled = true;

  final FocusNode _focusNode = FocusNode();

  late final List<_Segment3D> _segments;

  @override
  void initState() {
    super.initState();
    _segments = _createSegments();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ClipDemo.title)),
    body: Column(
      children: [
        _buildControls(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  // --------------- controls ---------------

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: SliderControl(
            label: 'Distance',
            value: _eyeR,
            min: ClipDemo._minEyeR,
            max: ClipDemo._maxEyeR,
            divisions: ClipDemo._eyeRDivisions,
            displayValue: _eyeR.toStringAsFixed(1),
            onChanged: (v) => setState(() => _eyeR = v),
          ),
        ),
        const SizedBox(width: 16),
        _buildClipCheckbox(),
      ],
    ),
  );

  Widget _buildClipCheckbox() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Checkbox(
        value: _clipEnabled,
        onChanged: (v) => setState(() => _clipEnabled = v ?? false),
      ),
      const Text('Clip'),
    ],
  );

  // --------------- canvas ---------------

  Widget _buildCanvas() => KeyboardListener(
    focusNode: _focusNode,
    autofocus: true,
    onKeyEvent: _handleKey,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final projected = _projectSegments();
        return CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _WireframePainter(
            segments: projected,
            clipEnabled: _clipEnabled,
            eyeR: _eyeR,
          ),
        );
      },
    ),
  );

  // --------------- keyboard ---------------

  void _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        setState(() => _eyeTheta -= ClipDemo._dTheta);
      case LogicalKeyboardKey.arrowRight:
        setState(() => _eyeTheta += ClipDemo._dTheta);
      case LogicalKeyboardKey.arrowUp:
        setState(() => _eyePhi -= ClipDemo._dPhi);
      case LogicalKeyboardKey.arrowDown:
        setState(() => _eyePhi += ClipDemo._dPhi);
      default:
        return;
    }
  }

  // --------------- 3D data ---------------

  /// Creates the eight cubes' edge segments in world coordinates.
  List<_Segment3D> _createSegments() {
    final segs = <_Segment3D>[];
    const w = ClipDemo._cubeHalfWidth;
    for (var x = -ClipDemo._cubeOffset;
        x <= ClipDemo._cubeOffset;
        x += ClipDemo._cubeStep) {
      for (var y = -ClipDemo._cubeOffset;
          y <= ClipDemo._cubeOffset;
          y += ClipDemo._cubeStep) {
        for (var z = -ClipDemo._cubeOffset;
            z <= ClipDemo._cubeOffset;
            z += ClipDemo._cubeStep) {
          _addCubeEdges(segs, x, y, z, w);
        }
      }
    }
    return segs;
  }

  void _addCubeEdges(
    List<_Segment3D> segs,
    double cx,
    double cy,
    double cz,
    double w,
  ) {
    void seg(
      double x1, double y1, double z1,
      double x2, double y2, double z2,
    ) {
      segs.add(_Segment3D(x1, y1, z1, x2, y2, z2));
    }

    // Four edges on the -X face
    seg(cx - w, cy - w, cz - w, cx - w, cy - w, cz + w);
    seg(cx - w, cy - w, cz + w, cx - w, cy + w, cz + w);
    seg(cx - w, cy + w, cz + w, cx - w, cy + w, cz - w);
    seg(cx - w, cy + w, cz - w, cx - w, cy - w, cz - w);
    // Four edges on the +X face
    seg(cx + w, cy - w, cz - w, cx + w, cy - w, cz + w);
    seg(cx + w, cy - w, cz + w, cx + w, cy + w, cz + w);
    seg(cx + w, cy + w, cz + w, cx + w, cy + w, cz - w);
    seg(cx + w, cy + w, cz - w, cx + w, cy - w, cz - w);
    // Four connecting edges
    seg(cx - w, cy - w, cz - w, cx + w, cy - w, cz - w);
    seg(cx - w, cy - w, cz + w, cx + w, cy - w, cz + w);
    seg(cx - w, cy + w, cz + w, cx + w, cy + w, cz + w);
    seg(cx - w, cy + w, cz - w, cx + w, cy + w, cz - w);
  }

  // --------------- projection ---------------

  /// Projects all world-space segments through the perspective matrix,
  /// returning projected 2D coordinates and the pre-projection z value
  /// for clipping.
  List<_ProjectedSegment> _projectSegments() {
    final mat = _buildProjectionMatrix(
      _eyeR,
      _eyePhi,
      _eyeTheta,
      ClipDemo._focusX,
      ClipDemo._focusY,
      ClipDemo._focusZ,
    );
    return [
      for (final s in _segments)
        _projectOne(s, mat),
    ];
  }

  _ProjectedSegment _projectOne(_Segment3D s, List<double> mat) {
    final (x1, y1, z1) = _applyFull(s.x1, s.y1, s.z1, mat);
    final (x2, y2, z2) = _applyFull(s.x2, s.y2, s.z2, mat);
    return _ProjectedSegment(x1, y1, z1, x2, y2, z2);
  }

  /// Builds the full 4x4 perspective projection matrix matching VB6's
  /// m3PProject with m3Perspective mode.
  ///
  /// Steps: translate focus to origin, rotate Y to put eye in Y-Z plane,
  /// rotate X to put eye on Z axis, rotate Z to align UP vector, then
  /// apply perspective division.
  List<double> _buildProjectionMatrix(
    double r,
    double phi,
    double theta,
    double fx,
    double fy,
    double fz,
  ) {
    // Convert spherical to Cartesian for the center of projection.
    final cy = r * sin(phi);
    final r2 = r * cos(phi);
    final cx = r2 * cos(theta);
    final cz = r2 * sin(theta);

    final a = cx - fx;
    final b = cy - fy;
    final c = cz - fz;
    final d1 = sqrt(a * a + c * c);
    final d2 = sqrt(a * a + b * b + c * c);

    // M1: translate focus to origin.
    final m1 = _identity();
    m1[12] = -fx;
    m1[13] = -fy;
    m1[14] = -fz;

    // M2: rotate around Y axis to put eye in the Y-Z plane.
    final m2 = _identity();
    if (d1 != 0) {
      final sin1 = -a / d1;
      final cos1 = c / d1;
      m2[0] = cos1;
      m2[2] = -sin1;
      m2[8] = sin1;
      m2[10] = cos1;
    }

    // M3: rotate around X axis to put eye on Z axis.
    final m3 = _identity();
    if (d2 != 0) {
      final sin2 = b / d2;
      final cos2 = d1 / d2;
      m3[5] = cos2;
      m3[6] = sin2;
      m3[9] = -sin2;
      m3[10] = cos2;
    }

    // Apply M2 and M3 to the UP vector (0, 1, 0) to determine M4.
    const ux = 0.0;
    const uy = 1.0;
    const uz = 0.0;
    final up1 = _applySimple(ux, uy, uz, m2);
    final up2 = _applySimple(up1.$1, up1.$2, up1.$3, m3);

    // M4: rotate around Z to put UP in the Y-Z plane.
    final d3 = sqrt(up2.$1 * up2.$1 + up2.$2 * up2.$2);
    final m4 = _identity();
    if (d3 != 0) {
      final sin3 = up2.$1 / d3;
      final cos3 = up2.$2 / d3;
      m4[0] = cos3;
      m4[1] = sin3;
      m4[4] = -sin3;
      m4[5] = cos3;
    }

    // M5: perspective projection along Z axis.
    final m5 = _identity();
    if (d2 != 0) {
      m5[11] = -1.0 / d2;
    }

    // Combine: M = M1 * M2 * M3 * M4 * M5
    final m12 = _matMul(m1, m2);
    final m34 = _matMul(m3, m4);
    final m1234 = _matMul(m12, m34);
    return _matMulFull(m1234, m5);
  }
}

// --------------- 3D math helpers ---------------

/// 4x4 identity matrix stored in row-major order as a flat list.
/// Index = row * 4 + col.
List<double> _identity() => [
  1, 0, 0, 0,
  0, 1, 0, 0,
  0, 0, 1, 0,
  0, 0, 0, 1,
];

/// Multiply two 4x4 matrices (row-major) where the last column is
/// assumed to be (0, 0, 0, 1) — matching VB6's m3MatMultiply.
List<double> _matMul(List<double> a, List<double> b) {
  final r = List<double>.filled(16, 0);
  for (var i = 0; i < 3; i++) {
    for (var j = 0; j < 3; j++) {
      r[i * 4 + j] = a[i * 4] * b[j] +
          a[i * 4 + 1] * b[4 + j] +
          a[i * 4 + 2] * b[8 + j];
    }
    r[i * 4 + 3] = 0;
  }
  // Row 3 (translation row)
  for (var j = 0; j < 3; j++) {
    r[12 + j] = a[12] * b[j] +
        a[13] * b[4 + j] +
        a[14] * b[8 + j] +
        b[12 + j];
  }
  r[15] = 1;
  return r;
}

/// Full 4x4 matrix multiply (no assumptions about last column).
List<double> _matMulFull(List<double> a, List<double> b) {
  final r = List<double>.filled(16, 0);
  for (var i = 0; i < 4; i++) {
    for (var j = 0; j < 4; j++) {
      var v = 0.0;
      for (var k = 0; k < 4; k++) {
        v += a[i * 4 + k] * b[k * 4 + j];
      }
      r[i * 4 + j] = v;
    }
  }
  return r;
}

/// Apply a simple (non-perspective) 4x4 matrix to a 3D point.
(double, double, double) _applySimple(
  double x, double y, double z, List<double> m,
) => (
  x * m[0] + y * m[4] + z * m[8] + m[12],
  x * m[1] + y * m[5] + z * m[9] + m[13],
  x * m[2] + y * m[6] + z * m[10] + m[14],
);

/// Apply a full (perspective) 4x4 matrix to a 3D point, returning
/// the normalized X, Y and the un-normalized Z (for clipping).
(double, double, double) _applyFull(
  double x, double y, double z, List<double> m,
) {
  final rx = x * m[0] + y * m[4] + z * m[8] + m[12];
  final ry = x * m[1] + y * m[5] + z * m[9] + m[13];
  final rz = x * m[2] + y * m[6] + z * m[10] + m[14];
  final rw = x * m[3] + y * m[7] + z * m[11] + m[15];
  if (rw == 0) {
    return (0, 0, double.infinity);
  }
  return (rx / rw, ry / rw, rz);
}

// --------------- data classes ---------------

class _Segment3D {
  final double x1, y1, z1, x2, y2, z2;
  const _Segment3D(this.x1, this.y1, this.z1, this.x2, this.y2, this.z2);
}

class _ProjectedSegment {
  final double x1, y1, z1, x2, y2, z2;
  const _ProjectedSegment(
    this.x1, this.y1, this.z1,
    this.x2, this.y2, this.z2,
  );
}

// --------------- painter ---------------

class _WireframePainter extends CustomPainter {
  static const _lineColor = Color(0xFF000000);

  final List<_ProjectedSegment> segments;
  final bool clipEnabled;
  final double eyeR;

  const _WireframePainter({
    required this.segments,
    required this.clipEnabled,
    required this.eyeR,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _lineColor
      ..strokeWidth = ClipDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    // Map the VB6 coordinate system [-7, 7] in both axes to the canvas,
    // keeping aspect ratio 1:1 centred in the available space.
    final side = min(size.width, size.height);
    final scale = side / (ClipDemo._viewportScale * 2);
    final cx = size.width / 2;
    final cy = size.height / 2;

    for (final s in segments) {
      if (clipEnabled && (s.z1 >= eyeR || s.z2 >= eyeR)) continue;
      final px1 = cx + s.x1 * scale;
      final py1 = cy - s.y1 * scale; // Y flipped
      final px2 = cx + s.x2 * scale;
      final py2 = cy - s.y2 * scale;
      canvas.drawLine(Offset(px1, py1), Offset(px2, py2), paint);
    }
  }

  @override
  bool shouldRepaint(_WireframePainter oldDelegate) =>
      segments != oldDelegate.segments ||
      clipEnabled != oldDelegate.clipEnabled ||
      eyeR != oldDelegate.eyeR;
}
