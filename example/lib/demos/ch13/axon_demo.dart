import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';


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
  static const _gridRows = 2;
  static const _gridSpacing = 8.0;
  static const _controlPanelHeight = 100.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  /// Number of axis segments (X, Y, Z) at the start of the segment list.
  static const _axisSegmentCount = 3;

  /// Degrees per radian-fraction of pi, for display conversion.
  static const _degreesPerPiFraction = 180.0;

  @override
  State<AxonDemo> createState() => _AxonDemoState();
}

/// A 3D line segment with original and transformed endpoints.
class _Segment3D {
  double fromX, fromY, fromZ;
  double toX, toY, toZ;
  double fromTrX, fromTrY, fromTrZ;
  double toTrX, toTrY, toTrZ;

  _Segment3D({
    required this.fromX,
    required this.fromY,
    required this.fromZ,
    required this.toX,
    required this.toY,
    required this.toZ,
  })  : fromTrX = fromX,
        fromTrY = fromY,
        fromTrZ = fromZ,
        toTrX = toX,
        toTrY = toY,
        toTrZ = toZ;
}

class _AxonDemoState extends State<AxonDemo> {
  // Eye angles as fractions of pi.
  double _thetaFraction = AxonDemo._defaultThetaFraction;
  double _phiFraction = AxonDemo._defaultPhiFraction;
  bool _showInfo = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text(
            'Chapter 13: 3D Transforms - Axonometric Projection',
          ),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        ),
        body: KeyInterceptor(keys: KeyInterceptor.arrowKeys,
          onKey: _onArrowKey,
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: _buildGrid()),
                    if (_showInfo) _buildInfoPanel(),
                  ],
                ),
              ),
              _buildControls(),
              _buildHint(),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.small(
          onPressed: () => setState(() => _showInfo = !_showInfo),
          tooltip: _showInfo ? 'Hide descriptions' : 'Show descriptions',
          child: Icon(_showInfo ? Icons.info : Icons.info_outline),
        ),
      );

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _thetaFraction -= AxonDemo._dTheta / pi;
        case LogicalKeyboardKey.arrowRight:
          _thetaFraction += AxonDemo._dTheta / pi;
        case LogicalKeyboardKey.arrowUp:
          _phiFraction -= AxonDemo._dTheta / pi;
        case LogicalKeyboardKey.arrowDown:
          _phiFraction += AxonDemo._dTheta / pi;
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
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          for (var row = 0; row < AxonDemo._gridRows; row++) ...[
            if (row > 0) const SizedBox(height: AxonDemo._gridSpacing),
            Expanded(
              child: Row(
                children: [
                  for (var col = 0; col < AxonDemo._gridColumns; col++) ...[
                    if (col > 0) const SizedBox(width: AxonDemo._gridSpacing),
                    Expanded(child: panels[row * AxonDemo._gridColumns + col]),
                  ],
                ],
              ),
            ),
          ],
        ],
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

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys rotate the view.',
      style: const TextStyle(
        fontSize: AxonDemo._hintFontSize,
        color: AxonDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );

  static const _infoPanelWidth = 260.0;
  static const _infoFontSize = 12.0;
  static const _infoLabelFontSize = 13.0;

  Widget _buildInfoPanel() => Container(
        width: _infoPanelWidth,
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: Color(0xFFDDDDDD))),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < _panelLabels.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                Text(
                  '${i + 1}. ${_panelLabels[i]}',
                  style: const TextStyle(
                    fontSize: _infoLabelFontSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _panelDescriptions[i],
                  style: const TextStyle(fontSize: _infoFontSize),
                ),
              ],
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

  static const _panelDescriptions = [
    'The 3D scene with a cube (blue), coordinate axes (grey), '
        'projection plane (green), and the projection normal vector (red).',
    'Translate the focus point to the origin so subsequent '
        'rotations pivot around it.',
    'Rotate around the Y axis so the projection direction '
        'lies in the Y-Z plane.',
    'Rotate around the X axis so the projection direction '
        'aligns with the Y axis.',
    'Drop the Y coordinate to project onto the X-Z plane, '
        'producing the axonometric view.',
    'The final orthographic result after all transformations '
        'are combined into a single matrix.',
  ];

  List<Widget> _computePanels() {
    final theta = _thetaFraction * pi;
    final phi = _phiFraction * pi;
    final projector = Matrix4x4.project(
      r: AxonDemo._defaultEyeR,
      phi: phi,
      theta: theta,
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
      final segments = baseSegments
          .map((s) => _Segment3D(
                fromX: s.fromX,
                fromY: s.fromY,
                fromZ: s.fromZ,
                toX: s.toX,
                toY: s.toY,
                toZ: s.toZ,
              ))
          .toList();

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
      final segments = baseSegments
          .map((s) => _Segment3D(
                fromX: s.fromX,
                fromY: s.fromY,
                fromZ: s.fromZ,
                toX: s.toX,
                toY: s.toY,
                toZ: s.toZ,
              ))
          .toList();

      // Apply all 5 transforms.
      for (var m = 0; m < matrices.length; m++) {
        _transformSegments(segments, matrices[m], firstNonAxis);
        _commitTransforms(segments, firstNonAxis);
      }

      // Apply top-down orthographic projection.
      final orthoTop = Matrix4x4.orthoTop();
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
            child: ClipRect(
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

  /// Create the 5 axonometric decomposition matrices (identity, translate,
  /// rotate into YZ, rotate into Y, project out Y).
  static List<Matrix4x4> _createAxonMatrices(
    double fx,
    double fy,
    double fz,
    double nx,
    double ny,
    double nz,
  ) {
    // M0: identity (original).
    final m0 = Matrix4x4.identity();

    // M1: translate focus to origin.
    final m1 = Matrix4x4.translate(-fx, -fy, -fz);

    // M2: rotate around Z until projection direction is in Y-Z plane.
    final m2 = Matrix4x4.identity();
    final d = sqrt(nx * nx + ny * ny);
    m2.m[0][0] = ny / d;
    m2.m[0][1] = nx / d;
    m2.m[1][0] = -nx / d;
    m2.m[1][1] = ny / d;

    // M3: rotate around X until normal lies along Y axis.
    final m3 = Matrix4x4.identity();
    final l = sqrt(nx * nx + ny * ny + nz * nz);
    m3.m[1][1] = d / l;
    m3.m[1][2] = -nz / l;
    m3.m[2][1] = nz / l;
    m3.m[2][2] = d / l;

    // M4: project — drop Y coordinate.
    final m4 = Matrix4x4.identity();
    m4.m[1][1] = 0;

    return [m0, m1, m2, m3, m4];
  }

  /// Create 3D scene: axes, projection normal, projection plane, and cube.
  static List<_Segment3D> _createSceneData() {
    final segments = <_Segment3D>[];

    _Segment3D seg(
            double x1, double y1, double z1, double x2, double y2, double z2) =>
        _Segment3D(
          fromX: x1,
          fromY: y1,
          fromZ: z1,
          toX: x2,
          toY: y2,
          toZ: z2,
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
  ///
  /// Uses [Matrix4x4.apply3d] so all three coordinates are available for
  /// subsequent chaining steps.
  static void _transformSegments(
    List<_Segment3D> segments,
    Matrix4x4 matrix,
    int startIndex,
  ) {
    for (var i = startIndex; i < segments.length; i++) {
      final s = segments[i];
      final (fx, fy, fz) = matrix.apply3d(s.fromX, s.fromY, s.fromZ);
      final (tx, ty, tz) = matrix.apply3d(s.toX, s.toY, s.toZ);
      s.fromTrX = fx;
      s.fromTrY = fy;
      s.fromTrZ = fz;
      s.toTrX = tx;
      s.toTrY = ty;
      s.toTrZ = tz;
    }
  }

  /// Copy transformed coordinates back to original for chaining.
  static void _commitTransforms(List<_Segment3D> segments, int startIndex) {
    for (var i = startIndex; i < segments.length; i++) {
      final s = segments[i];
      s.fromX = s.fromTrX;
      s.fromY = s.fromTrY;
      s.fromZ = s.fromTrZ;
      s.toX = s.toTrX;
      s.toY = s.toTrY;
      s.toZ = s.toTrZ;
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

    Offset toScreen(_Segment3D s, {required bool from}) => Offset(
          halfW + (from ? s.fromTrX : s.toTrX) * scale,
          halfH - (from ? s.fromTrY : s.toTrY) * scale,
        );

    // Draw axes.
    final axisPaint = Paint()
      ..color = AxonDemo._axisColor
      ..strokeWidth = AxonDemo._axisStrokeWidth
      ..style = PaintingStyle.stroke;
    for (var i = 0;
        i < AxonDemo._axisSegmentCount && i < segments.length;
        i++) {
      canvas.drawLine(
        toScreen(segments[i], from: true),
        toScreen(segments[i], from: false),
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
      canvas.drawLine(
        toScreen(s, from: true),
        toScreen(s, from: false),
        normalPaint,
      );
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
        toScreen(segments[i], from: true),
        toScreen(segments[i], from: false),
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
        toScreen(segments[i], from: true),
        toScreen(segments[i], from: false),
        cubePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_AxonPainter oldDelegate) => true;
}
