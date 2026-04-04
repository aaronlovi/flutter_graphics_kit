import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch13/Axon.frm — demonstrates axonometric
/// orthographic projection by showing 6 panels: original 3D scene, translate
/// focus to origin, rotate into Y-Z plane, rotate into Y axis, project
/// (drop Y), and final top-down orthographic view. Arrow keys or sliders
/// adjust the viewing angle.
class AxonDemo extends StatefulWidget {
  const AxonDemo({super.key});

  // Eye position defaults (spherical coordinates).
  static const _defaultEyeR = 3.0;
  static const _defaultThetaFraction = 0.4; // theta = pi * 0.4
  static const _defaultPhiFraction = 0.2; // phi = pi * 0.2

  // Focus point for axonometric projection.
  static const _focusX = 2.0;
  static const _focusY = 2.0;
  static const _focusZ = 2.0;

  // Projection direction vector.
  static const _normalX = 2.0;
  static const _normalY = 1.0;
  static const _normalZ = 1.0;

  // Arrow key rotation increment.
  static const _dTheta = pi / 20;

  // Slider ranges.
  static const _thetaMin = -2.0;
  static const _thetaMax = 2.0;
  static const _phiMin = -0.49;
  static const _phiMax = 0.49;
  static const _thetaDivisions = 200;
  static const _phiDivisions = 98;

  // Viewport: each panel maps world [-5, 5] to screen.
  static const _worldExtent = 5.0;

  // Drawing constants.
  static const _axisStrokeWidth = 1.0;
  static const _normalStrokeWidth = 3.0;
  static const _segmentStrokeWidth = 1.5;
  static const _axisColor = Color(0xFFBDBDBD);
  static const _normalColor = Color(0xFFE53935);
  static const _planeColor = Color(0xFF4CAF50);
  static const _cubeColor = Color(0xFF1565C0);
  static const _panelBackgroundColor = Color(0xFFF5F5F5);
  static const _labelFontSize = 11.0;
  static const _planeEdgeSize = 3.0;

  // Cube bounds.
  static const _cubeMin = 1.0;
  static const _cubeMax = 3.0;

  // Axis length.
  static const _axisLength = 5.0;

  // Normal vector endpoint (from focus + direction).
  static const _normalEndX = 4.0;
  static const _normalEndY = 3.0;
  static const _normalEndZ = 3.0;

  // Layout.
  static const _gridColumns = 3;
  static const _gridAspectRatio = 1.0;
  static const _gridSpacing = 8.0;
  static const _controlPanelHeight = 100.0;

  /// Number of axis segments (X, Y, Z) at the start of the segment list.
  static const _axisSegmentCount = 3;

  /// Degrees per radian-fraction of pi, for display conversion.
  static const _degreesPerPiFraction = 180.0;

  @override
  State<AxonDemo> createState() => _AxonDemoState();
}

/// A 3D line segment with original and transformed endpoints.
class _Segment3D {
  final List<double> fromPt; // [x, y, z, 1]
  final List<double> toPt;
  List<double> fromTr; // transformed
  List<double> toTr;

  _Segment3D({
    required this.fromPt,
    required this.toPt,
  })  : fromTr = List.of(fromPt),
        toTr = List.of(toPt);
}

class _AxonDemoState extends State<AxonDemo> {
  // Eye angles as fractions of pi.
  double _thetaFraction = AxonDemo._defaultThetaFraction;
  double _phiFraction = AxonDemo._defaultPhiFraction;

  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text(
            'Chapter 13: 3D Transforms - Axonometric Projection',
          ),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        ),
        body: KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _handleKeyEvent,
          child: Column(
            children: [
              Expanded(child: _buildGrid()),
              _buildControls(),
            ],
          ),
        ),
      );

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    setState(() {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
          _thetaFraction -= AxonDemo._dTheta / pi;
        case LogicalKeyboardKey.arrowRight:
          _thetaFraction += AxonDemo._dTheta / pi;
        case LogicalKeyboardKey.arrowUp:
          _phiFraction -= AxonDemo._dTheta / pi;
        case LogicalKeyboardKey.arrowDown:
          _phiFraction += AxonDemo._dTheta / pi;
        default:
          return;
      }
      _thetaFraction = _thetaFraction.clamp(
        AxonDemo._thetaMin,
        AxonDemo._thetaMax,
      );
      _phiFraction = _phiFraction.clamp(
        AxonDemo._phiMin,
        AxonDemo._phiMax,
      );
    });
  }

  Widget _buildGrid() {
    final panels = _computePanels();
    return LayoutBuilder(
      builder: (context, constraints) => GridView.count(
        crossAxisCount: AxonDemo._gridColumns,
        mainAxisSpacing: AxonDemo._gridSpacing,
        crossAxisSpacing: AxonDemo._gridSpacing,
        padding: const EdgeInsets.all(8.0),
        childAspectRatio: AxonDemo._gridAspectRatio,
        children: panels,
      ),
    );
  }

  Widget _buildControls() => SizedBox(
        height: AxonDemo._controlPanelHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Expanded(
                child: SliderControl(
                  label: 'Theta',
                  value: _thetaFraction,
                  min: AxonDemo._thetaMin,
                  max: AxonDemo._thetaMax,
                  divisions: AxonDemo._thetaDivisions,
                  displayValue:
                      '${(_thetaFraction * AxonDemo._degreesPerPiFraction).toStringAsFixed(0)} deg',
                  onChanged: (v) => setState(() => _thetaFraction = v),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SliderControl(
                  label: 'Phi',
                  value: _phiFraction,
                  min: AxonDemo._phiMin,
                  max: AxonDemo._phiMax,
                  divisions: AxonDemo._phiDivisions,
                  displayValue:
                      '${(_phiFraction * AxonDemo._degreesPerPiFraction).toStringAsFixed(0)} deg',
                  onChanged: (v) => setState(() => _phiFraction = v),
                ),
              ),
            ],
          ),
        ),
      );

  // -- Panel computation --

  static const _panelLabels = [
    'Original picture',
    'Translate to origin',
    'Rotate into Y-Z plane',
    'Rotate into Y axis',
    'Project',
    'The final projection',
  ];

  List<Widget> _computePanels() {
    final theta = _thetaFraction * pi;
    final phi = _phiFraction * pi;
    final projector = _buildPerspectiveProjection(
      AxonDemo._defaultEyeR,
      phi,
      theta,
    );

    // Build the 5 axonometric decomposition matrices.
    final matrices = _createAxonMatrices(
      AxonDemo._focusX,
      AxonDemo._focusY,
      AxonDemo._focusZ,
      AxonDemo._normalX,
      AxonDemo._normalY,
      AxonDemo._normalZ,
    );

    // Create the 3D scene data.
    final baseSegments = _createSceneData();
    const firstNonAxis = AxonDemo._axisSegmentCount;

    final panels = <Widget>[];
    for (var step = 0; step < matrices.length; step++) {
      // Clone segments for this step.
      final segments = baseSegments.map((s) => _Segment3D(
            fromPt: List.of(s.fromPt),
            toPt: List.of(s.toPt),
          )).toList();

      // Apply cumulative transforms to non-axis segments.
      for (var m = 0; m <= step; m++) {
        _transformSegments(segments, matrices[m], firstNonAxis);
        _commitTransforms(segments, firstNonAxis);
      }

      // Apply perspective projection to all segments for display.
      _transformSegments(segments, projector, 0);

      panels.add(_buildPanel(segments, _panelLabels[step], firstNonAxis));
    }

    // Panel 6: final orthographic top-down view.
    {
      final segments = baseSegments.map((s) => _Segment3D(
            fromPt: List.of(s.fromPt),
            toPt: List.of(s.toPt),
          )).toList();

      // Apply all 5 transforms.
      for (var m = 0; m < matrices.length; m++) {
        _transformSegments(segments, matrices[m], firstNonAxis);
        _commitTransforms(segments, firstNonAxis);
      }

      // Apply top-down orthographic projection.
      final orthoTop = _orthoTopMatrix();
      _transformSegments(segments, orthoTop, 0);

      panels.add(_buildPanel(segments, _panelLabels[5], firstNonAxis));
    }

    return panels;
  }

  Widget _buildPanel(
    List<_Segment3D> segments,
    String label,
    int firstNonAxis,
  ) =>
      Column(
        children: [
          Expanded(
            child: Container(
              color: AxonDemo._panelBackgroundColor,
              child: CustomPaint(
                painter: _AxonPainter(
                  segments: segments,
                  firstNonAxis: firstNonAxis,
                ),
                size: Size.infinite,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: AxonDemo._labelFontSize),
            textAlign: TextAlign.center,
          ),
        ],
      );

  // -- 3D math helpers --

  /// 4x4 identity matrix (row-major, indexed [row][col]).
  static List<List<double>> _identity() => [
        [1, 0, 0, 0],
        [0, 1, 0, 0],
        [0, 0, 1, 0],
        [0, 0, 0, 1],
      ];

  /// Multiply two 4x4 matrices: result = a * b.
  static List<List<double>> _matMul(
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

  /// Apply a 4x4 matrix to a point [x, y, z, 1]. Returns [x', y', z', 1].
  static List<double> _apply(List<List<double>> m, List<double> v) {
    final r = List.filled(4, 0.0);
    for (var i = 0; i < 4; i++) {
      var sum = 0.0;
      for (var j = 0; j < 4; j++) {
        sum += v[j] * m[j][i];
      }
      r[i] = sum;
    }
    return r;
  }

  /// Translation matrix.
  static List<List<double>> _translateMatrix(
          double tx, double ty, double tz) =>
      [
        [1, 0, 0, 0],
        [0, 1, 0, 0],
        [0, 0, 1, 0],
        [tx, ty, tz, 1],
      ];

  /// Cross product of two 3D vectors.
  static (double, double, double) _cross(
    double x1,
    double y1,
    double z1,
    double x2,
    double y2,
    double z2,
  ) =>
      (
        y1 * z2 - z1 * y2,
        z1 * x2 - x1 * z2,
        x1 * y2 - y1 * x2,
      );

  /// Perspective projection matrix from spherical coordinates.
  static List<List<double>> _buildPerspectiveProjection(
    double r,
    double phi,
    double theta,
  ) {
    // Convert spherical to Cartesian (camera position).
    final cy = r * sin(phi);
    final r2 = r * cos(phi);
    final cx = r2 * cos(theta);
    final cz = r2 * sin(theta);

    // Focus at origin, UP = (0, 1, 0).
    return _buildProjectionMatrix(cx, cy, cz, 0, 0, 0, 0, 1, 0,
        perspective: true);
  }

  /// Full projection matrix: translate, Y-rotate into YZ, X-rotate into Z,
  /// Z-rotate UP into YZ, then perspective or orthographic.
  static List<List<double>> _buildProjectionMatrix(
    double cx,
    double cy,
    double cz,
    double fx,
    double fy,
    double fz,
    double ux,
    double uy,
    double uz, {
    required bool perspective,
  }) {
    // M1: translate focus to origin.
    final m1 = _translateMatrix(-fx, -fy, -fz);

    final a = cx - fx;
    final b = cy - fy;
    final c = cz - fz;
    final d1 = sqrt(a * a + c * c);
    final d2 = sqrt(a * a + b * b + c * c);

    // M2: rotate around Y so camera is in YZ plane.
    final m2 = _identity();
    if (d1 != 0) {
      final cos1 = c / d1;
      final sin1 = -a / d1;
      m2[0][0] = cos1;
      m2[0][2] = -sin1;
      m2[2][0] = sin1;
      m2[2][2] = cos1;
    }

    // M3: rotate around X so camera is along Z.
    final m3 = _identity();
    if (d2 != 0) {
      final cos2 = d1 / d2;
      final sin2 = b / d2;
      m3[1][1] = cos2;
      m3[1][2] = sin2;
      m3[2][1] = -sin2;
      m3[2][2] = cos2;
    }

    // Apply M2 and M3 to UP vector to find Z-rotation.
    var up = [ux, uy, uz, 1.0];
    up = _apply(m2, up);
    up = _apply(m3, up);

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

    // M5: perspective or identity.
    final m5 = _identity();
    if (perspective && d2 != 0) {
      m5[2][3] = -1.0 / d2;
    }

    // Combine: M1 * M2 * M3 * M4 * M5.
    var result = _matMul(m1, m2);
    result = _matMul(result, m3);
    result = _matMul(result, m4);
    result = _matMul(result, m5);
    return result;
  }

  /// Orthographic top-down projection (drop Y, negate Z into Y).
  static List<List<double>> _orthoTopMatrix() => [
        [1, 0, 0, 0],
        [0, 0, 0, 0],
        [0, -1, 0, 0],
        [0, 0, 0, 1],
      ];

  /// Create the 5 axonometric decomposition matrices (identity, translate,
  /// rotate into YZ, rotate into Y, project out Y).
  static List<List<List<double>>> _createAxonMatrices(
    double fx,
    double fy,
    double fz,
    double nx,
    double ny,
    double nz,
  ) {
    // M0: identity (original).
    final m0 = _identity();

    // M1: translate focus to origin.
    final m1 = _translateMatrix(-fx, -fy, -fz);

    // M2: rotate around Z until projection direction is in Y-Z plane.
    final m2 = _identity();
    final d = sqrt(nx * nx + ny * ny);
    m2[0][0] = ny / d;
    m2[0][1] = nx / d;
    m2[1][0] = -nx / d;
    m2[1][1] = ny / d;

    // M3: rotate around X until normal lies along Y axis.
    final m3 = _identity();
    final l = sqrt(nx * nx + ny * ny + nz * nz);
    m3[1][1] = d / l;
    m3[1][2] = -nz / l;
    m3[2][1] = nz / l;
    m3[2][2] = d / l;

    // M4: project — drop Y coordinate.
    final m4 = _identity();
    m4[1][1] = 0;

    return [m0, m1, m2, m3, m4];
  }

  /// Create 3D scene: axes, projection normal, projection plane, and cube.
  static List<_Segment3D> _createSceneData() {
    final segments = <_Segment3D>[];

    _Segment3D seg(
            double x1, double y1, double z1, double x2, double y2, double z2) =>
        _Segment3D(
          fromPt: [x1, y1, z1, 1],
          toPt: [x2, y2, z2, 1],
        );

    // 3 axes.
    segments.add(seg(0, 0, 0, AxonDemo._axisLength, 0, 0)); // X
    segments.add(seg(0, 0, 0, 0, AxonDemo._axisLength, 0)); // Y
    segments.add(seg(0, 0, 0, 0, 0, AxonDemo._axisLength)); // Z

    // Non-axis segments start here (index 3).

    // Projection direction vector (bold line).
    segments.add(seg(
      AxonDemo._focusX,
      AxonDemo._focusY,
      AxonDemo._focusZ,
      AxonDemo._normalEndX,
      AxonDemo._normalEndY,
      AxonDemo._normalEndZ,
    ));

    // Projection plane edges (perpendicular to normal at focus point).
    final (v1x0, v1y0, v1z0) = _cross(
      AxonDemo._normalX,
      AxonDemo._normalY,
      AxonDemo._normalZ,
      0,
      1,
      0,
    );
    final v1Len = sqrt(v1x0 * v1x0 + v1y0 * v1y0 + v1z0 * v1z0);
    final v1x = AxonDemo._planeEdgeSize * v1x0 / v1Len;
    final v1y = AxonDemo._planeEdgeSize * v1y0 / v1Len;
    final v1z = AxonDemo._planeEdgeSize * v1z0 / v1Len;

    final (v2x0, v2y0, v2z0) = _cross(
      AxonDemo._normalX,
      AxonDemo._normalY,
      AxonDemo._normalZ,
      v1x,
      v1y,
      v1z,
    );
    final v2Len = sqrt(v2x0 * v2x0 + v2y0 * v2y0 + v2z0 * v2z0);
    final v2x = AxonDemo._planeEdgeSize * v2x0 / v2Len;
    final v2y = AxonDemo._planeEdgeSize * v2y0 / v2Len;
    final v2z = AxonDemo._planeEdgeSize * v2z0 / v2Len;

    const fx = AxonDemo._focusX;
    const fy = AxonDemo._focusY;
    const fz = AxonDemo._focusZ;
    final p1 = (fx + v1x + v2x, fy + v1y + v2y, fz + v1z + v2z);
    final p2 = (fx - v1x + v2x, fy - v1y + v2y, fz - v1z + v2z);
    final p3 = (fx - v1x - v2x, fy - v1y - v2y, fz - v1z - v2z);
    final p4 = (fx + v1x - v2x, fy + v1y - v2y, fz + v1z - v2z);
    segments.add(seg(p1.$1, p1.$2, p1.$3, p2.$1, p2.$2, p2.$3));
    segments.add(seg(p2.$1, p2.$2, p2.$3, p3.$1, p3.$2, p3.$3));
    segments.add(seg(p3.$1, p3.$2, p3.$3, p4.$1, p4.$2, p4.$3));
    segments.add(seg(p4.$1, p4.$2, p4.$3, p1.$1, p1.$2, p1.$3));

    // Cube (12 edges).
    const lo = AxonDemo._cubeMin;
    const hi = AxonDemo._cubeMax;
    // Bottom face.
    segments.add(seg(lo, lo, lo, lo, hi, lo));
    segments.add(seg(lo, hi, lo, hi, hi, lo));
    segments.add(seg(hi, hi, lo, hi, lo, lo));
    segments.add(seg(hi, lo, lo, lo, lo, lo));
    // Top face.
    segments.add(seg(lo, lo, hi, lo, hi, hi));
    segments.add(seg(lo, hi, hi, hi, hi, hi));
    segments.add(seg(hi, hi, hi, hi, lo, hi));
    segments.add(seg(hi, lo, hi, lo, lo, hi));
    // Vertical edges.
    segments.add(seg(lo, lo, lo, lo, lo, hi));
    segments.add(seg(lo, hi, lo, lo, hi, hi));
    segments.add(seg(hi, hi, lo, hi, hi, hi));
    segments.add(seg(hi, lo, lo, hi, lo, hi));

    return segments;
  }

  /// Apply a transformation matrix to segments from [startIndex] onward.
  static void _transformSegments(
    List<_Segment3D> segments,
    List<List<double>> m,
    int startIndex,
  ) {
    for (var i = startIndex; i < segments.length; i++) {
      segments[i].fromTr = _apply(m, segments[i].fromPt);
      segments[i].toTr = _apply(m, segments[i].toPt);
    }
  }

  /// Copy transformed coordinates back to original for chaining.
  static void _commitTransforms(List<_Segment3D> segments, int startIndex) {
    for (var i = startIndex; i < segments.length; i++) {
      for (var j = 0; j < 3; j++) {
        segments[i].fromPt[j] = segments[i].fromTr[j];
        segments[i].toPt[j] = segments[i].toTr[j];
      }
    }
  }
}

class _AxonPainter extends CustomPainter {
  static const _normalSegmentIndex = 3;
  static const _planeStartIndex = 4;
  static const _planeEndIndex = 7;
  static const _cubeStartIndex = 8;
  final List<_Segment3D> segments;
  final int firstNonAxis;

  _AxonPainter({
    required this.segments,
    required this.firstNonAxis,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final halfW = size.width / 2;
    final halfH = size.height / 2;
    final scale = min(halfW, halfH) / AxonDemo._worldExtent;

    Offset toScreen(List<double> pt) => Offset(
          halfW + pt[0] * scale,
          halfH - pt[1] * scale,
        );

    // Draw axes.
    final axisPaint = Paint()
      ..color = AxonDemo._axisColor
      ..strokeWidth = AxonDemo._axisStrokeWidth
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < AxonDemo._axisSegmentCount && i < segments.length; i++) {
      canvas.drawLine(
        toScreen(segments[i].fromTr),
        toScreen(segments[i].toTr),
        axisPaint,
      );
    }

    // Draw normal vector (bold).
    if (segments.length > _normalSegmentIndex) {
      final normalPaint = Paint()
        ..color = AxonDemo._normalColor
        ..strokeWidth = AxonDemo._normalStrokeWidth
        ..style = PaintingStyle.stroke;
      final s = segments[_normalSegmentIndex];
      canvas.drawLine(toScreen(s.fromTr), toScreen(s.toTr), normalPaint);
    }

    // Draw projection plane.
    final planePaint = Paint()
      ..color = AxonDemo._planeColor
      ..strokeWidth = AxonDemo._segmentStrokeWidth
      ..style = PaintingStyle.stroke;
    for (var i = _planeStartIndex;
        i <= _planeEndIndex && i < segments.length;
        i++) {
      canvas.drawLine(
        toScreen(segments[i].fromTr),
        toScreen(segments[i].toTr),
        planePaint,
      );
    }

    // Draw cube.
    final cubePaint = Paint()
      ..color = AxonDemo._cubeColor
      ..strokeWidth = AxonDemo._segmentStrokeWidth
      ..style = PaintingStyle.stroke;
    for (var i = _cubeStartIndex; i < segments.length; i++) {
      canvas.drawLine(
        toScreen(segments[i].fromTr),
        toScreen(segments[i].toTr),
        cubePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_AxonPainter oldDelegate) => true;
}
