import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/Bspline.frm — B-spline surface rendering with
/// nine preset 3D shapes, interactive camera rotation via arrow keys or drag,
/// and optional display of control points and control grid.
class BsplineDemo extends StatefulWidget {
  const BsplineDemo({super.key});

  static const _title = 'Chapter 14: Surfaces - B-Spline Surface';

  // --- Camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- B-spline surface parameters ---
  static const _surfaceOrder = 3;
  static const _gapU = 0.25;
  static const _gapV = 0.25;
  static const _stepSubdivisions = 3;
  static const _stepU = _gapU / _stepSubdivisions;
  static const _stepV = _gapV / _stepSubdivisions;

  // --- Drawing ---
  static const _surfaceStrokeWidth = 1.0;
  static const _gridStrokeWidth = 0.8;
  static const _controlPanelWidth = 200.0;
  static const _wireframeMarginFraction = 0.08;
  static const _controlPointRadius = 3.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _surfaceColor = Color(0xFF000000);
  static const _controlPointColor = Color(0xFF000000);
  static const _gridColor = Color(0xFF999999);
  static const _checkboxSize = 24.0;
  static const _checkboxFontSize = 11.0;

  @override
  State<BsplineDemo> createState() => _BsplineDemoState();
}

enum _SurfacePreset {
  hill('Hill'),
  wave('Wave'),
  tent('Tent'),
  curl('Curl'),
  pipe('Pipe'),
  cowling('Cowling'),
  twist('Twist'),
  spiral('Spiral'),
  urn('Urn');

  const _SurfacePreset(this.label);
  final String label;
}

class _BsplineDemoState extends State<BsplineDemo> {
  _SurfacePreset _selectedSurface = _SurfacePreset.hill;
  double _eyeTheta = BsplineDemo._defaultEyeTheta;
  double _eyePhi = BsplineDemo._defaultEyePhi;
  bool _showControlPoints = true;
  bool _showControlGrid = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(BsplineDemo._title)),
    body: Column(
      children: [
        Expanded(
          child: Row(
            children: [
              _buildControlPanel(),
              Expanded(child: _buildCanvas()),
            ],
          ),
        ),
        _buildHint(),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: BsplineDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildShowControlPointsCheckbox(),
          _buildShowControlGridCheckbox(),
          const SizedBox(height: 8),
          CompactRadioGroup<_SurfacePreset>(
            label: 'Surface',
            value: _selectedSurface,
            items: _SurfacePreset.values,
            nameOf: (s) => s.label,
            onChanged: (s) => setState(() => _selectedSurface = s),
          ),
        ],
      ),
    ),
  );

  Widget _buildShowControlPointsCheckbox() => Row(
    children: [
      SizedBox(
        width: BsplineDemo._checkboxSize,
        height: BsplineDemo._checkboxSize,
        child: Checkbox(
          value: _showControlPoints,
          onChanged: (v) => setState(() => _showControlPoints = v!),
        ),
      ),
      const SizedBox(width: 4),
      const Text(
        'Show Control Points',
        style: TextStyle(fontSize: BsplineDemo._checkboxFontSize),
      ),
    ],
  );

  Widget _buildShowControlGridCheckbox() => Row(
    children: [
      SizedBox(
        width: BsplineDemo._checkboxSize,
        height: BsplineDemo._checkboxSize,
        child: Checkbox(
          value: _showControlGrid,
          onChanged: (v) => setState(() => _showControlGrid = v!),
        ),
      ),
      const SizedBox(width: 4),
      const Text(
        'Show Control Grid',
        style: TextStyle(fontSize: BsplineDemo._checkboxFontSize),
      ),
    ],
  );

  Widget _buildCanvas() => KeyInterceptor(
    keys: KeyInterceptor.arrowKeys,
    onKey: _onArrowKey,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _BsplineSurfacePainter(
            preset: _selectedSurface,
            eyeR: BsplineDemo._defaultEyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
            showControlPoints: _showControlPoints,
            showControlGrid: _showControlGrid,
          ),
        ),
      ),
    ),
  );

  Widget _buildHint() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate the view.',
      style: TextStyle(
        fontSize: BsplineDemo._hintFontSize,
        color: BsplineDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= BsplineDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += BsplineDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= BsplineDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += BsplineDemo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * BsplineDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * BsplineDemo._dragSensitivity;
    });
  }
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _BsplineSurfacePainter extends CustomPainter {
  final _SurfacePreset preset;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool showControlPoints;
  final bool showControlGrid;

  const _BsplineSurfacePainter({
    required this.preset,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.showControlPoints,
    required this.showControlGrid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final (controlPoints, rowsU, colsV) = _controlPointsForPreset(preset);

    // Build the projection matrix.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    // Generate the surface wireframe segments.
    final surfaceSegments3d = bsplineSurfaceSegments(
      controlPoints: controlPoints,
      rowsU: rowsU,
      colsV: colsV,
      orderU: BsplineDemo._surfaceOrder,
      orderV: BsplineDemo._surfaceOrder,
      gapU: BsplineDemo._gapU,
      gapV: BsplineDemo._gapV,
      du: BsplineDemo._stepU,
      dv: BsplineDemo._stepV,
    );

    final allSegments3d = <Segment3D>[...surfaceSegments3d];

    if (showControlGrid) {
      allSegments3d.addAll(bsplineSurfaceControlGrid(
        controlPoints: controlPoints,
        rowsU: rowsU,
        colsV: colsV,
      ));
    }

    // Project all 3D segments to 2D.
    final projected = projectSegments(allSegments3d, projector);
    if (projected.isEmpty) return;

    // Compute auto-fit transform.
    final fit = _computeFit(projected, size);
    if (fit == null) return;
    final (scale, offsetX, offsetY) = fit;

    // Draw surface wireframe.
    final surfacePaint = Paint()
      ..color = BsplineDemo._surfaceColor
      ..strokeWidth = BsplineDemo._surfaceStrokeWidth
      ..style = PaintingStyle.stroke;

    final surfaceCount = surfaceSegments3d.length;
    for (var i = 0; i < surfaceCount; i++) {
      final s = projected[i];
      canvas.drawLine(
        _transform(s.x1, s.y1, scale, offsetX, offsetY, size.height),
        _transform(s.x2, s.y2, scale, offsetX, offsetY, size.height),
        surfacePaint,
      );
    }

    // Draw control grid.
    if (showControlGrid) {
      final gridPaint = Paint()
        ..color = BsplineDemo._gridColor
        ..strokeWidth = BsplineDemo._gridStrokeWidth
        ..style = PaintingStyle.stroke;

      for (var i = surfaceCount; i < projected.length; i++) {
        final s = projected[i];
        canvas.drawLine(
          _transform(s.x1, s.y1, scale, offsetX, offsetY, size.height),
          _transform(s.x2, s.y2, scale, offsetX, offsetY, size.height),
          gridPaint,
        );
      }
    }

    // Draw control points.
    if (showControlPoints) {
      final pointPaint = Paint()
        ..color = BsplineDemo._controlPointColor
        ..style = PaintingStyle.fill;

      for (final cp in controlPoints) {
        final (px, py) = projector.apply(cp.$1, cp.$2, cp.$3);
        final pos = _transform(px, py, scale, offsetX, offsetY, size.height);
        canvas.drawRect(
          Rect.fromCenter(
            center: pos,
            width: BsplineDemo._controlPointRadius * 2,
            height: BsplineDemo._controlPointRadius * 2,
          ),
          pointPaint,
        );
      }
    }
  }

  Offset _transform(
    double x, double y,
    double scale, double offsetX, double offsetY,
    double canvasHeight,
  ) => Offset(
    x * scale + offsetX,
    canvasHeight - (y * scale + offsetY),
  );

  (double, double, double)? _computeFit(
    List<Segment2D> projected,
    Size size,
  ) {
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final s in projected) {
      minX = min(minX, min(s.x1, s.x2));
      minY = min(minY, min(s.y1, s.y2));
      maxX = max(maxX, max(s.x1, s.x2));
      maxY = max(maxY, max(s.y1, s.y2));
    }

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;
    if (dataWidth == 0 && dataHeight == 0) return null;

    final margin =
        min(size.width, size.height) * BsplineDemo._wireframeMarginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataWidth == 0)
        ? availH / dataHeight
        : (dataHeight == 0)
            ? availW / dataWidth
            : min(availW / dataWidth, availH / dataHeight);

    final offsetX = (size.width - dataWidth * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataHeight * scale) / 2 - minY * scale;

    return (scale, offsetX, offsetY);
  }

  @override
  bool shouldRepaint(covariant _BsplineSurfacePainter oldDelegate) =>
      oldDelegate.preset != preset ||
      oldDelegate.eyeR != eyeR ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.showControlPoints != showControlPoints ||
      oldDelegate.showControlGrid != showControlGrid;
}

// ---------------------------------------------------------------------------
// Surface presets (control point data)
// ---------------------------------------------------------------------------

(List<(double, double, double)>, int, int) _controlPointsForPreset(
  _SurfacePreset preset,
) {
  switch (preset) {
    case _SurfacePreset.hill:
      return _makeHill();
    case _SurfacePreset.wave:
      return _makeWave();
    case _SurfacePreset.tent:
      return _makeTent();
    case _SurfacePreset.curl:
      return _makeCurl();
    case _SurfacePreset.pipe:
      return _makePipe();
    case _SurfacePreset.cowling:
      return _makeCowling();
    case _SurfacePreset.twist:
      return _makeTwist();
    case _SurfacePreset.spiral:
      return _makeSpiral();
    case _SurfacePreset.urn:
      return _makeUrn();
  }
}

(List<(double, double, double)>, int, int) _makeHill() {
  const rows = 5;
  const cols = 5;
  final points = <(double, double, double)>[];
  for (var i = 0; i < rows; i++) {
    for (var j = 0; j < cols; j++) {
      points.add((2.0 * (i - 2), 0.0, 2.0 * (j - 2)));
    }
  }
  // Raise the centre point.
  points[2 * cols + 2] = (0, 5, 0);
  return (points, rows, cols);
}

(List<(double, double, double)>, int, int) _makeWave() {
  const rows = 4;
  const cols = 4;
  final points = <(double, double, double)>[];
  for (var i = 0; i < rows; i++) {
    for (var j = 0; j < cols; j++) {
      points.add((2.0 * i - 5, 0, 2.0 * j - 5));
    }
  }
  // Modify the inner four points.
  points[1 * cols + 1] = (-1, -7, -1);
  points[1 * cols + 2] = (-1, 7, 1);
  points[2 * cols + 1] = (1, -7, -1);
  points[2 * cols + 2] = (1, 7, 1);
  return (points, rows, cols);
}

(List<(double, double, double)>, int, int) _makeTent() {
  const rows = 3;
  const cols = 3;
  final points = <(double, double, double)>[
    (-3, -2, -3), (-3, 2, 0), (-3, -2, 3),
    (0, 2, -3), (0, 4, 0), (0, 2, 3),
    (3, -2, -3), (3, 2, 0), (3, -2, 3),
  ];
  return (points, rows, cols);
}

(List<(double, double, double)>, int, int) _makeCurl() {
  const rows = 4;
  const cols = 4;
  final points = <(double, double, double)>[];
  for (var j = 0; j < cols; j++) {
    final z = 1.5 * (j - 1.5);
    final r = 6.0 - (2 * j - 3).abs();
    for (var ang = 0; ang < rows; ang++) {
      final x = r * cos(ang * pi / 2);
      final y = r * sin(ang * pi / 2);
      points.add((x, y, z));
    }
  }
  // Points are stored (ang, j) but we need (ang=row, j=col), which is
  // transposed from the VB6 layout. We built them as col-major; restructure
  // to row-major.
  final rowMajor = <(double, double, double)>[];
  for (var ang = 0; ang < rows; ang++) {
    for (var j = 0; j < cols; j++) {
      rowMajor.add(points[j * rows + ang]);
    }
  }
  return (rowMajor, rows, cols);
}

(List<(double, double, double)>, int, int) _makePipe() {
  const rows = 4;
  const cols = 6;
  const s = 3.0;
  final points = <(double, double, double)>[];
  for (var i = 0; i < rows; i++) {
    final x = 1.5 * (i - 1.5);
    points.addAll([
      (x, -s, 0), (x, -s, -s), (x, s, -s),
      (x, s, s), (x, -s, s), (x, -s, 0),
    ]);
  }
  return (points, rows, cols);
}

(List<(double, double, double)>, int, int) _makeCowling() {
  const rows = 4;
  const cols = 6;
  final points = <(double, double, double)>[];
  for (var i = 0; i < rows; i++) {
    final y = 3.0 - 2.0 * (i - 1.5).abs();
    final s = 2.0 + (i + 1) / 2.0;
    points.addAll([
      (1.25 * s - 1, y, 0), (1.25 * s - 1, y, s), (-s - 1, y, s),
      (-s - 1, y, -s), (1.25 * s - 1, y, -s), (1.25 * s - 1, y, 0),
    ]);
  }
  return (points, rows, cols);
}

(List<(double, double, double)>, int, int) _makeTwist() {
  const rows = 3;
  const cols = 3;
  final points = <(double, double, double)>[
    (-3, 0, -3), (-3, 0, 0), (-3, 0, 3),
    (0, -1.7, -1.7), (0, 0, 0), (0, 1.7, 1.7),
    (3, -3, 0), (3, 0, 0), (3, 3, 0),
  ];
  return (points, rows, cols);
}

(List<(double, double, double)>, int, int) _makeSpiral() {
  const rows = 5;
  const cols = 3;
  final points = <(double, double, double)>[
    (-4, 2, 0), (-4, 0, 0), (-4, -2, 0),
    (-2, 0, -4), (-2, 0, 0), (-2, 0, 4),
    (0, -4, 0), (0, 0, 0), (0, 4, 0),
    (2, 0, 4), (2, 0, 0), (2, 0, -4),
    (4, 2, 0), (4, 0, 0), (4, -2, 0),
  ];
  return (points, rows, cols);
}

(List<(double, double, double)>, int, int) _makeUrn() {
  const rows = 5;
  const cols = 6;
  const radii = [0.5, 0.5, 2.5, 0.75, 0.75];
  const heights = [4.0, 3.5, 2.0, -1.0, -3.0];
  const scaleFactor = 1.5;
  final points = <(double, double, double)>[];
  for (var i = 0; i < rows; i++) {
    final r = radii[i];
    final h = heights[i];
    final sr = scaleFactor * r;
    points.addAll([
      (-sr, h, 0), (-sr, h, -sr), (sr, h, -sr),
      (sr, h, sr), (-sr, h, sr), (-sr, h, 0),
    ]);
  }
  return (points, rows, cols);
}
