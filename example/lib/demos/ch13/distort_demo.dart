import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/compact_radio_group.dart';

/// The type of 3D distortion to apply before projection.
enum _DistortionType {
  none('None'),
  wave('Wave'),
  sines('Sines'),
  twist('Twist');

  const _DistortionType(this.label);

  final String label;
}

/// Replicates vb_reference/Ch13/Distort.frm — demonstrates 3D wireframe grid
/// distortions (wave, sines, twist) projected with perspective. Arrow keys
/// rotate the viewpoint around the scene.
class DistortDemo extends StatefulWidget {
  /// Grid half-extent in world units (-gridExtent to +gridExtent).
  static const gridExtent = 200.0;

  /// Spacing between grid lines in world units.
  static const gridGap = 25.0;

  /// Distance from the eye to the focus point.
  static const eyeRadius = 1500.0;

  /// Initial theta angle (radians) for the spherical eye position.
  static const initialTheta = pi * 0.17;

  /// Initial phi angle (radians) for the spherical eye position.
  static const initialPhi = pi * 0.16;

  /// Angular step per arrow key press (radians).
  static const angleDelta = pi / 20;

  /// Wave distortion amplitude.
  static const waveAmplitude = 12.5;

  /// Wave distortion period.
  static const wavePeriod = 150.0;

  /// Sines distortion amplitude.
  static const sinesAmplitude = 30.0;

  /// Sines distortion period.
  static const sinesPeriod = 150.0;

  /// Twist Y-axis offset.
  static const twistOffset = -100.0;

  /// Twist period (multiplied by pi in VB6: 500 * PI).
  static const twistPeriodFactor = 500.0;

  /// Stroke width for wireframe lines.
  static const wireStrokeWidth = 1.0;

  /// Colors for each face of the wireframe cube.
  static const topFaceColor = Color(0xFF2196F3);
  static const frontFaceColor = Color(0xFF4CAF50);
  static const sideFaceColor = Color(0xFFF44336);

  /// Background color of the canvas.
  static const canvasBackground = Color(0xFFFFFFFF);

  /// Label font size in the control panel.
  static const labelFontSize = 13.0;

  /// Hint text font size.
  static const hintFontSize = 12.0;

  /// Hint text color.
  static const hintColor = Color(0xFF888888);

  /// Half-extent of the projected world coordinate space (VB6 ScaleWidth/2).
  static const worldExtent = 400.0;

  const DistortDemo({super.key});

  @override
  State<DistortDemo> createState() => _DistortDemoState();
}

class _DistortDemoState extends State<DistortDemo> {
  _DistortionType _mode = _DistortionType.none;
  double _theta = DistortDemo.initialTheta;
  double _phi = DistortDemo.initialPhi;

  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 13: 3D Transformations - Distort'),
    ),
    body: KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Row(
        children: [
          _buildControlPanel(),
          Expanded(child: _buildCanvas()),
        ],
      ),
    ),
  );

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    setState(() {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
          _theta -= DistortDemo.angleDelta;
        case LogicalKeyboardKey.arrowRight:
          _theta += DistortDemo.angleDelta;
        case LogicalKeyboardKey.arrowUp:
          _phi -= DistortDemo.angleDelta;
        case LogicalKeyboardKey.arrowDown:
          _phi += DistortDemo.angleDelta;
        default:
          return;
      }
    });
  }

  Widget _buildControlPanel() => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CompactRadioGroup<_DistortionType>(
          label: 'Distortion',
          value: _mode,
          items: _DistortionType.values,
          nameOf: (m) => m.label,
          onChanged: (m) => setState(() => _mode = m),
        ),
        const SizedBox(height: 16),
        Text(
          'Arrow keys rotate view',
          style: TextStyle(
            fontSize: DistortDemo.hintFontSize,
            color: DistortDemo.hintColor,
          ),
        ),
      ],
    ),
  );

  Widget _buildCanvas() => Container(
    color: DistortDemo.canvasBackground,
    child: LayoutBuilder(
      builder: (context, constraints) => CustomPaint(
        size: Size(constraints.maxWidth, constraints.maxHeight),
        painter: _Distort3dPainter(
          mode: _mode,
          theta: _theta,
          phi: _phi,
        ),
      ),
    ),
  );
}

/// A 3D point with original and transformed coordinates.
class _Point3d {
  double x, y, z;
  double tx = 0, ty = 0, tz = 0, tw = 1;

  _Point3d(this.x, this.y, this.z);
}

/// A line segment referencing two points by index.
class _Segment {
  final int p1;
  final int p2;

  const _Segment(this.p1, this.p2);
}

/// A polyline of 3D points and segments, analogous to VB6 Polyline3d.
class _Polyline3d {
  final List<_Point3d> points = [];
  final List<_Segment> segments = [];

  /// Adds a segment from (x1,y1,z1) to (x2,y2,z2), reusing existing points.
  void addSegment(
    double x1, double y1, double z1,
    double x2, double y2, double z2,
  ) {
    final i1 = _findOrAddPoint(x1, y1, z1);
    final i2 = _findOrAddPoint(x2, y2, z2);
    segments.add(_Segment(i1, i2));
  }

  int _findOrAddPoint(double x, double y, double z) {
    for (var i = 0; i < points.length; i++) {
      if (points[i].x == x && points[i].y == y && points[i].z == z) return i;
    }
    points.add(_Point3d(x, y, z));
    return points.length - 1;
  }

  /// Applies a nonlinear distortion to all point coordinates.
  void applyDistortion(void Function(double, double, double, List<double>) fn) {
    final result = [0.0, 0.0, 0.0];
    for (final p in points) {
      fn(p.x, p.y, p.z, result);
      p.x = result[0];
      p.y = result[1];
      p.z = result[2];
    }
  }

  /// Applies a 4x4 projection matrix (with perspective divide) to all points.
  void applyProjection(List<List<double>> m) {
    for (final p in points) {
      final x = p.x, y = p.y, z = p.z;
      final rx = x * m[0][0] + y * m[1][0] + z * m[2][0] + m[3][0];
      final ry = x * m[0][1] + y * m[1][1] + z * m[2][1] + m[3][1];
      final rz = x * m[0][2] + y * m[1][2] + z * m[2][2] + m[3][2];
      final rw = x * m[0][3] + y * m[1][3] + z * m[2][3] + m[3][3];
      if (rw != 0) {
        p.tx = rx / rw;
        p.ty = ry / rw;
      } else {
        p.tx = double.infinity;
        p.ty = double.infinity;
      }
      p.tz = rz;
      p.tw = rw;
    }
  }
}

class _Distort3dPainter extends CustomPainter {
  static const _focusX = 0.0;
  static const _focusY = 0.0;
  static const _focusZ = 0.0;
  static const _upX = 0.0;
  static const _upY = 1.0;
  static const _upZ = 0.0;

  final _DistortionType mode;
  final double theta;
  final double phi;

  _Distort3dPainter({
    required this.mode,
    required this.theta,
    required this.phi,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final polylines = _createData();

    _applyDistortion(polylines);

    final projMatrix = _buildProjectionMatrix();

    for (final poly in polylines) {
      poly.applyProjection(projMatrix);
    }

    _drawPolylines(canvas, size, polylines);
  }

  List<_Polyline3d> _createData() {
    const ext = DistortDemo.gridExtent;
    const gap = DistortDemo.gridGap;
    final polylines = <_Polyline3d>[];

    // Top face (perpendicular to Y axis, Y = ext).
    final top = _Polyline3d();
    for (var i = -ext; i <= ext; i += gap) {
      for (var j = -ext; j < ext; j += gap) {
        top.addSegment(i, ext, j, i, ext, j + gap);
        top.addSegment(j, ext, i, j + gap, ext, i);
      }
    }
    polylines.add(top);

    // Front face (perpendicular to Z axis, Z = ext).
    final front = _Polyline3d();
    for (var i = -ext; i <= ext; i += gap) {
      for (var j = -ext; j < ext; j += gap) {
        front.addSegment(i, j, ext, i, j + gap, ext);
        front.addSegment(j, i, ext, j + gap, i, ext);
      }
    }
    polylines.add(front);

    // Side face (perpendicular to X axis, X = ext).
    final side = _Polyline3d();
    for (var i = -ext; i <= ext; i += gap) {
      for (var j = -ext; j < ext; j += gap) {
        side.addSegment(ext, i, j, ext, i, j + gap);
        side.addSegment(ext, j, i, ext, j + gap, i);
      }
    }
    polylines.add(side);

    return polylines;
  }

  void _applyDistortion(List<_Polyline3d> polylines) {
    switch (mode) {
      case _DistortionType.none:
        return;
      case _DistortionType.wave:
        for (final p in polylines) {
          p.applyDistortion(_waveDistortion);
        }
      case _DistortionType.sines:
        for (final p in polylines) {
          p.applyDistortion(_sinesDistortion);
        }
      case _DistortionType.twist:
        for (final p in polylines) {
          p.applyDistortion(_twistDistortion);
        }
    }
  }

  void _waveDistortion(double x, double y, double z, List<double> out) {
    final d = sqrt(x * x + z * z);
    final twoPiOverPeriod = 2 * pi / DistortDemo.wavePeriod;
    out[0] = x;
    out[1] = y + DistortDemo.waveAmplitude * sin(d * twoPiOverPeriod);
    out[2] = z;
  }

  void _sinesDistortion(double x, double y, double z, List<double> out) {
    final halfAmp = DistortDemo.sinesAmplitude / 2;
    final twoPiOverPeriod = 2 * pi / DistortDemo.sinesPeriod;
    final sy = sin(y * twoPiOverPeriod);
    final sz = sin(z * twoPiOverPeriod);
    out[0] = x + halfAmp * (sy + sz);
    out[1] = y;
    out[2] = z;
  }

  void _twistDistortion(double x, double y, double z, List<double> out) {
    final period = DistortDemo.twistPeriodFactor * pi;
    final thetaVal = (DistortDemo.twistOffset - y) * pi / period;
    final cosT = cos(thetaVal);
    final sinT = sin(thetaVal);
    // VB6 bug: uses X after modifying it. We replicate faithfully.
    final newX = x * cosT - z * sinT;
    final newZ = newX * sinT + z * cosT;
    out[0] = newX;
    out[1] = y;
    out[2] = newZ;
  }

  /// Builds a 4x4 perspective projection matrix matching VB6 m3PProject.
  ///
  /// Spherical eye coords (R, phi, theta) -> Cartesian -> full projection.
  List<List<double>> _buildProjectionMatrix() {
    final r = DistortDemo.eyeRadius;
    final cy = r * sin(phi);
    final r2 = r * cos(phi);
    final cx = r2 * cos(theta);
    final cz = r2 * sin(theta);
    return _buildProjection(
      cx, cy, cz,
      _focusX, _focusY, _focusZ,
      _upX, _upY, _upZ,
    );
  }

  /// Implements the full VB6 m3Project for perspective projection.
  List<List<double>> _buildProjection(
    double cx, double cy, double cz,
    double fx, double fy, double fz,
    double ux, double uy, double uz,
  ) {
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

    // M1: translate focus to origin.
    final m1 = _identity();
    m1[3][0] = -fx;
    m1[3][1] = -fy;
    m1[3][2] = -fz;

    // M2: rotate around Y to put COP in Y-Z plane.
    final m2 = _identity();
    if (d1 != 0) {
      m2[0][0] = cos1;
      m2[0][2] = -sin1;
      m2[2][0] = sin1;
      m2[2][2] = cos1;
    }

    // M3: rotate around X to put COP on Z axis.
    final m3 = _identity();
    if (d2 != 0) {
      m3[1][1] = cos2;
      m3[1][2] = sin2;
      m3[2][1] = -sin2;
      m3[2][2] = cos2;
    }

    // Apply M2 and M3 to the UP vector.
    final up1 = _applyMat(m2, [ux, uy, uz, 1]);
    final up2 = _applyMat(m3, up1);

    // M4: rotate around Z to put UP in Y-Z plane.
    final d3 = sqrt(up2[0] * up2[0] + up2[1] * up2[1]);
    final m4 = _identity();
    if (d3 != 0) {
      final sin3 = up2[0] / d3;
      final cos3 = up2[1] / d3;
      m4[0][0] = cos3;
      m4[0][1] = sin3;
      m4[1][0] = -sin3;
      m4[1][1] = cos3;
    }

    // M5: perspective projection.
    final m5 = _identity();
    if (d2 != 0) {
      m5[2][3] = -1 / d2;
    }

    // Combine: M = M1 * M2 * M3 * M4 * M5.
    final m12 = _matMul(m1, m2);
    final m34 = _matMul(m3, m4);
    final m1234 = _matMul(m12, m34);
    return _matMulFull(m1234, m5);
  }

  List<List<double>> _identity() => [
    [1, 0, 0, 0],
    [0, 1, 0, 0],
    [0, 0, 1, 0],
    [0, 0, 0, 1],
  ];

  /// Standard matrix multiply (last column assumed [0,0,0,1]).
  List<List<double>> _matMul(List<List<double>> a, List<List<double>> b) {
    final r = List.generate(4, (_) => List.filled(4, 0.0));
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        r[i][j] = a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j];
      }
      r[i][3] = 0;
    }
    for (var j = 0; j < 3; j++) {
      r[3][j] = a[3][0] * b[0][j] + a[3][1] * b[1][j] + a[3][2] * b[2][j] + b[3][j];
    }
    r[3][3] = 1;
    return r;
  }

  /// Full 4x4 matrix multiply (no assumptions about last column).
  List<List<double>> _matMulFull(List<List<double>> a, List<List<double>> b) {
    final r = List.generate(4, (_) => List.filled(4, 0.0));
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 4; j++) {
        var v = 0.0;
        for (var k = 0; k < 4; k++) {
          v += a[i][k] * b[k][j];
        }
        r[i][j] = v;
      }
    }
    return r;
  }

  /// Apply a 4x4 matrix to a 4-element vector.
  List<double> _applyMat(List<List<double>> m, List<double> v) {
    final r = [0.0, 0.0, 0.0, 0.0];
    for (var i = 0; i < 4; i++) {
      r[i] = v[0] * m[0][i] + v[1] * m[1][i] + v[2] * m[2][i] + v[3] * m[3][i];
    }
    return r;
  }

  void _drawPolylines(
    Canvas canvas,
    Size size,
    List<_Polyline3d> polylines,
  ) {
    // Map projected coordinates to screen.
    // VB6 uses ScaleLeft=-400, ScaleWidth=800, ScaleTop=400, ScaleHeight=-800.
    // So world X in [-worldExtent, worldExtent] maps to screen.
    final scaleX = size.width / (DistortDemo.worldExtent * 2);
    final scaleY = size.height / (DistortDemo.worldExtent * 2);
    final offsetX = size.width / 2;
    final offsetY = size.height / 2;

    final colors = [
      DistortDemo.topFaceColor,
      DistortDemo.frontFaceColor,
      DistortDemo.sideFaceColor,
    ];

    for (var pi = 0; pi < polylines.length; pi++) {
      final poly = polylines[pi];
      final paint = Paint()
        ..color = colors[pi]
        ..strokeWidth = DistortDemo.wireStrokeWidth
        ..style = PaintingStyle.stroke;

      final path = Path();
      for (final seg in poly.segments) {
        final p1 = poly.points[seg.p1];
        final p2 = poly.points[seg.p2];

        // Clip segments behind the camera.
        if (p1.tz >= DistortDemo.eyeRadius || p2.tz >= DistortDemo.eyeRadius) {
          continue;
        }

        final sx1 = offsetX + p1.tx * scaleX;
        final sy1 = offsetY - p1.ty * scaleY;
        final sx2 = offsetX + p2.tx * scaleX;
        final sy2 = offsetY - p2.ty * scaleY;

        path.moveTo(sx1, sy1);
        path.lineTo(sx2, sy2);
      }

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _Distort3dPainter oldDelegate) =>
      mode != oldDelegate.mode ||
      theta != oldDelegate.theta ||
      phi != oldDelegate.phi;
}
