import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch13/Oblique.frm — compares three 3D projection
/// methods (orthographic/perspective, cavalier oblique, cabinet oblique) applied
/// to a wireframe cube with axis indicators.
class ObliqueDemo extends StatefulWidget {
  static const title = 'Chapter 13: 3D Graphics - Oblique Projections';

  // --- Eye position defaults (spherical coordinates) ---
  static const _defaultEyeR = 3.0;
  static const _defaultEyeTheta = 0.4 * pi; // fraction of pi
  static const _defaultEyePhi = 0.1 * pi;

  // --- Focus point ---
  static const _focusX = 0.0;
  static const _focusY = 0.0;
  static const _focusZ = 0.0;

  // --- Arrow key rotation step ---
  static const _rotationStepDivisor = 20;
  static const _dTheta = pi / _rotationStepDivisor;

  // --- Default oblique angle ---
  static const _defaultAngleDeg = 30.0;
  static const _minAngleDeg = 0.0;
  static const _maxAngleDeg = 360.0;

  // --- Cavalier vs cabinet scale factors ---
  static const _cavalierScale = 1.0;
  static const _cabinetScale = 0.5;

  // --- World coordinate range for each panel: [-3, 3] ---
  static const _worldHalf = 3.0;

  // --- Drawing ---
  static const _strokeWidth = 2.0;
  static const _axisLength = 3.0;
  static const _cubeSize = 2.0;
  static const _labelFontSize = 14.0;
  static const _axisLabelFontSize = 12.0;
  static const _panelSpacing = 8.0;
  static const _controlPanelHeight = 60.0;
  static const _angleDisplayWidth = 48.0;
  static const _angleDivisions = 360;
  static const _degreesToRadians = pi / 180;

  // --- Axis colors ---
  static const _xAxisColor = Color(0xFFFF0000);
  static const _yAxisColor = Color(0xFF00AA00);
  static const _zAxisColor = Color(0xFF0000FF);
  static const _cubeColor = Color(0xFF000000);
  static const _backgroundColor = Color(0xFFFFFFFF);

  const ObliqueDemo({super.key});

  @override
  State<ObliqueDemo> createState() => _ObliqueDemoState();
}

class _ObliqueDemoState extends State<ObliqueDemo> {
  double _eyeTheta = ObliqueDemo._defaultEyeTheta;
  double _eyePhi = ObliqueDemo._defaultEyePhi;
  double _angleDeg = ObliqueDemo._defaultAngleDeg;

  final FocusNode _focusNode = FocusNode();

  // --- 3D segment data: each segment is (x1,y1,z1, x2,y2,z2) ---
  late final List<_Segment3D> _axes;
  late final List<_Segment3D> _cube;

  @override
  void initState() {
    super.initState();
    _axes = _buildAxes();
    _cube = _buildCube();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(ObliqueDemo.title)),
        body: KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _onKeyEvent,
          child: Column(
            children: [
              _buildControls(),
              Expanded(child: _buildPanels()),
            ],
          ),
        ),
      );

  // --- Public/override methods above, private below ---

  void _onKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        setState(() => _eyeTheta -= ObliqueDemo._dTheta);
      case LogicalKeyboardKey.arrowRight:
        setState(() => _eyeTheta += ObliqueDemo._dTheta);
      case LogicalKeyboardKey.arrowUp:
        setState(() => _eyePhi -= ObliqueDemo._dTheta);
      case LogicalKeyboardKey.arrowDown:
        setState(() => _eyePhi += ObliqueDemo._dTheta);
      default:
        return;
    }
  }

  Widget _buildControls() => SizedBox(
        height: ObliqueDemo._controlPanelHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Text('Oblique Angle:'),
              Expanded(
                child: Slider(
                  value: _angleDeg,
                  min: ObliqueDemo._minAngleDeg,
                  max: ObliqueDemo._maxAngleDeg,
                  divisions: ObliqueDemo._angleDivisions,
                  onChanged: (v) => setState(() => _angleDeg = v),
                ),
              ),
              SizedBox(
                width: ObliqueDemo._angleDisplayWidth,
                child: Text('${_angleDeg.round()}°'),
              ),
              const SizedBox(width: 16),
              const Text(
                'Arrow keys rotate perspective view',
                style: TextStyle(
                  fontSize: ObliqueDemo._labelFontSize,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildPanels() => Padding(
        padding: const EdgeInsets.all(ObliqueDemo._panelSpacing),
        child: Row(
          children: [
            _buildPanel('Orthographic (Perspective)', _projectPerspective),
            SizedBox(width: ObliqueDemo._panelSpacing),
            _buildPanel('Cavalier', _projectCavalier),
            SizedBox(width: ObliqueDemo._panelSpacing),
            _buildPanel('Cabinet', _projectCabinet),
          ],
        ),
      );

  Widget _buildPanel(
    String label,
    Offset Function(double x, double y, double z) projector,
  ) =>
      Expanded(
        child: Column(
          children: [
            Expanded(
              child: ClipRect(
                child: CustomPaint(
                  painter: _ObliquePainter(
                    axes: _axes,
                    cube: _cube,
                    projector: projector,
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: ObliqueDemo._labelFontSize),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );

  // --- Projection functions ---

  Offset _projectPerspective(double x, double y, double z) {
    final matrix = Matrix4x4.project(
      r: ObliqueDemo._defaultEyeR,
      phi: _eyePhi,
      theta: _eyeTheta,
      focusX: ObliqueDemo._focusX,
      focusY: ObliqueDemo._focusY,
      focusZ: ObliqueDemo._focusZ,
    );
    final (px, py) = matrix.apply(x, y, z);
    return Offset(px, py);
  }

  Offset _projectCavalier(double x, double y, double z) {
    final angleRad = _angleDeg * ObliqueDemo._degreesToRadians;
    final matrix = Matrix4x4.obliqueXY(ObliqueDemo._cavalierScale, angleRad);
    final (px, py) = matrix.apply(x, y, z);
    return Offset(px, py);
  }

  Offset _projectCabinet(double x, double y, double z) {
    final angleRad = _angleDeg * ObliqueDemo._degreesToRadians;
    final matrix = Matrix4x4.obliqueXY(ObliqueDemo._cabinetScale, angleRad);
    final (px, py) = matrix.apply(x, y, z);
    return Offset(px, py);
  }

  // --- 3D data construction ---

  List<_Segment3D> _buildAxes() => [
        _Segment3D(0, 0, 0, ObliqueDemo._axisLength, 0, 0,
            ObliqueDemo._xAxisColor),
        _Segment3D(0, 0, 0, 0, ObliqueDemo._axisLength, 0,
            ObliqueDemo._yAxisColor),
        _Segment3D(0, 0, 0, 0, 0, ObliqueDemo._axisLength,
            ObliqueDemo._zAxisColor),
      ];

  List<_Segment3D> _buildCube() {
    const s = ObliqueDemo._cubeSize;
    const c = ObliqueDemo._cubeColor;
    return [
      // Front face
      _Segment3D(0, 0, 0, s, 0, 0, c),
      _Segment3D(s, 0, 0, s, s, 0, c),
      _Segment3D(s, s, 0, 0, s, 0, c),
      _Segment3D(0, s, 0, 0, 0, 0, c),
      // Back face
      _Segment3D(0, 0, s, s, 0, s, c),
      _Segment3D(s, 0, s, s, s, s, c),
      _Segment3D(s, s, s, 0, s, s, c),
      _Segment3D(0, s, s, 0, 0, s, c),
      // Connecting edges
      _Segment3D(0, 0, 0, 0, 0, s, c),
      _Segment3D(s, 0, 0, s, 0, s, c),
      _Segment3D(s, s, 0, s, s, s, c),
      _Segment3D(0, s, 0, 0, s, s, c),
    ];
  }
}

// --- Data class for a 3D line segment with color ---

class _Segment3D {
  final double x1, y1, z1;
  final double x2, y2, z2;
  final Color color;

  const _Segment3D(
      this.x1, this.y1, this.z1, this.x2, this.y2, this.z2, this.color);
}

// --- CustomPainter that draws projected segments ---

class _ObliquePainter extends CustomPainter {
  static const _axisLabelOffset = 0.15;

  final List<_Segment3D> axes;
  final List<_Segment3D> cube;
  final Offset Function(double x, double y, double z) projector;

  const _ObliquePainter({
    required this.axes,
    required this.cube,
    required this.projector,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final side = min(size.width, size.height);
    final ox = size.width / 2;
    final oy = size.height / 2;
    final scale = side / (ObliqueDemo._worldHalf * 2);

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = ObliqueDemo._backgroundColor,
    );

    // Convert world-projected coordinates to screen pixels.
    Offset toScreen(Offset projected) => Offset(
          ox + projected.dx * scale,
          oy - projected.dy * scale, // Y flipped
        );

    // Draw cube segments.
    for (final seg in cube) {
      final p1 = toScreen(projector(seg.x1, seg.y1, seg.z1));
      final p2 = toScreen(projector(seg.x2, seg.y2, seg.z2));
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = seg.color
          ..strokeWidth = ObliqueDemo._strokeWidth
          ..style = PaintingStyle.stroke,
      );
    }

    // Draw axis segments on top.
    for (final seg in axes) {
      final p1 = toScreen(projector(seg.x1, seg.y1, seg.z1));
      final p2 = toScreen(projector(seg.x2, seg.y2, seg.z2));
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = seg.color
          ..strokeWidth = ObliqueDemo._strokeWidth
          ..style = PaintingStyle.stroke,
      );
    }

    // Draw axis labels.
    _drawAxisLabel(canvas, toScreen, 'X', ObliqueDemo._axisLength,
        _axisLabelOffset, 0, ObliqueDemo._xAxisColor);
    _drawAxisLabel(canvas, toScreen, 'Y', _axisLabelOffset,
        ObliqueDemo._axisLength, 0, ObliqueDemo._yAxisColor);
    _drawAxisLabel(canvas, toScreen, 'Z', _axisLabelOffset, 0,
        ObliqueDemo._axisLength, ObliqueDemo._zAxisColor);
  }

  void _drawAxisLabel(
    Canvas canvas,
    Offset Function(Offset) toScreen,
    String label,
    double x,
    double y,
    double z,
    Color color,
  ) {
    final pos = toScreen(projector(x, y, z));
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          fontSize: ObliqueDemo._axisLabelFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(pos.dx - textPainter.width / 2,
          pos.dy - textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _ObliquePainter oldDelegate) => true;
}
