import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/Bezier.frm — 3D Bezier surface rendering with
/// nine preset surface shapes (hill, wave, tent, curl, pipe, cowling, twist,
/// spiral, urn), optional control point and control grid overlays, and
/// interactive camera rotation via arrow keys or drag gestures.
class BezierSurfaceDemo extends StatefulWidget {
  const BezierSurfaceDemo({super.key});

  static const _title = 'Chapter 14: Surfaces - Bezier Surface';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Surface tessellation ---
  static const _gapU = 0.1;
  static const _gapV = 0.1;
  static const _stepU = 0.02;
  static const _stepV = 0.02;

  // --- Drawing constants ---
  static const _surfaceStrokeWidth = 1.0;
  static const _controlGridStrokeWidth = 1.0;
  static const _controlPointRadius = 3.0;
  static const _controlPanelWidth = 200.0;
  static const _checkboxFontSize = 12.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _surfaceColor = Color(0xFF000000);
  static const _controlGridColor = Color(0xFF2196F3);
  static const _controlPointColor = Color(0xFFF44336);
  static const _marginFraction = 0.05;
  static const _epsilonDivisor = 100.0;

  // --- VB6 viewport scale/translate for projection ---
  static const _viewScaleX = 35.0;
  static const _viewScaleY = -35.0;
  static const _viewTranslateX = 230.0;
  static const _viewTranslateY = 175.0;

  // --- Cowling constants ---
  static const _cowlSizeBase = 2.0;
  static const _cowlSizeStep = 0.5;
  static const _cowlXScale = 1.25;
  static const _cowlXOffset = -1.0;
  static const _cowlYCenter = 3.0;
  static const _cowlYScale = 2.0;
  static const _cowlYHalfSpan = 2.5;

  // --- Curl constants ---
  static const _curlZScale = 1.5;
  static const _curlZCenter = 2.5;
  static const _curlRBase = 6.0;
  static const _curlRCenterScale = 2.0;
  static const _curlRCenterOffset = 5.0;

  // --- Hill/Wave grid constants ---
  static const _flatGridScale = 2.0;
  static const _flatGridOffset = 5.0;
  static const _hillHeight = 7.0;
  static const _waveAmplitude = 10.0;

  // --- Pipe constants ---
  static const _pipeRadius = 3.0;
  static const _pipeXScale = 1.5;
  static const _pipeXCenter = 2.5;

  // --- Spiral constants ---
  static const _spiralXSmall = 2.0;
  static const _spiralXLarge = 4.0;
  static const _spiralYSmall = 2.0;
  static const _spiralYLarge = 6.0;
  static const _spiralZSmall = 4.0;

  // --- Tent constants ---
  static const _tentEdge = 3.0;
  static const _tentLow = -2.0;
  static const _tentMid = 2.0;
  static const _tentHigh = 4.0;

  // --- Twist constants ---
  static const _twistSmall = 2.0;
  static const _twistMedium = 3.0;
  static const _twistLarge = 4.0;

  // --- Urn constants ---
  static const _urnCircleScale = 1.5;
  static const _urnLargeScale = 2.0;

  @override
  State<BezierSurfaceDemo> createState() => _BezierSurfaceDemoState();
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

class _BezierSurfaceDemoState extends State<BezierSurfaceDemo> {
  _SurfacePreset _selectedSurface = _SurfacePreset.hill;
  double _eyeTheta = BezierSurfaceDemo._defaultEyeTheta;
  double _eyePhi = BezierSurfaceDemo._defaultEyePhi;
  bool _showControlPoints = false;
  bool _showControlGrid = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(BezierSurfaceDemo._title)),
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
    width: BezierSurfaceDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCheckbox('Show Control Points', _showControlPoints,
            (v) => setState(() => _showControlPoints = v ?? false)),
          _buildCheckbox('Show Control Grid', _showControlGrid,
            (v) => setState(() => _showControlGrid = v ?? false)),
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

  Widget _buildCheckbox(
    String label,
    bool value,
    ValueChanged<bool?> onChanged,
  ) =>
      Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(value: value, onChanged: onChanged),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(label, style: const TextStyle(
                fontSize: BezierSurfaceDemo._checkboxFontSize)),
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
          painter: _BezierSurfacePainter(
            preset: _selectedSurface,
            eyeR: BezierSurfaceDemo._defaultEyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
            showControlPoints: _showControlPoints,
            showControlGrid: _showControlGrid,
          ),
        ),
      ),
    ),
  );

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= BezierSurfaceDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += BezierSurfaceDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= BezierSurfaceDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += BezierSurfaceDemo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * BezierSurfaceDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * BezierSurfaceDemo._dragSensitivity;
    });
  }

  Widget _buildHint() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate the view.',
      style: TextStyle(
        fontSize: BezierSurfaceDemo._hintFontSize,
        color: BezierSurfaceDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );
}

// ---------------------------------------------------------------------------
// Bezier surface data model
// ---------------------------------------------------------------------------

/// A 3D control grid and its tessellated wireframe polylines.
class _BezierSurface {
  /// Control points indexed [u][v], each a (x, y, z) triple.
  final List<List<List<double>>> controlPoints;

  /// Wireframe segments generated by tessellating the surface.
  final List<Segment3D> segments;

  const _BezierSurface({
    required this.controlPoints,
    required this.segments,
  });
}

double _factorial(int n) {
  var result = 1.0;
  for (var i = 2; i <= n; i++) {
    result *= i;
  }
  return result;
}

/// Evaluates the Bezier surface at parameters (u, v).
(double, double, double) _surfaceValue(
  List<List<List<double>>> pts,
  double u,
  double v,
) {
  final maxU = pts.length - 1;
  final maxV = pts[0].length - 1;
  var x = 0.0, y = 0.0, z = 0.0;

  for (var i = 0; i <= maxU; i++) {
    final bix = _factorial(maxU) /
        _factorial(i) /
        _factorial(maxU - i) *
        pow(u, i) *
        pow(1 - u, maxU - i);

    for (var j = 0; j <= maxV; j++) {
      final bjv = _factorial(maxV) /
          _factorial(j) /
          _factorial(maxV - j) *
          pow(v, j) *
          pow(1 - v, maxV - j);

      final w = bix * bjv;
      x += pts[i][j][0] * w;
      y += pts[i][j][1] * w;
      z += pts[i][j][2] * w;
    }
  }
  return (x, y, z);
}

/// Tessellates the Bezier surface into wireframe segments.
List<Segment3D> _tessellate(
  List<List<List<double>>> pts,
  double gapU,
  double gapV,
  double du,
  double dv,
) {
  final segments = <Segment3D>[];
  final epsilon = gapU / BezierSurfaceDemo._epsilonDivisor;

  // Curves with constant u.
  var u = 0.0;
  while (u <= 1.0 + epsilon) {
    final uc = u.clamp(0.0, 1.0);
    var (x1, y1, z1) = _surfaceValue(pts, uc, 0);
    var v = dv;
    while (v <= 1.0 + dv / BezierSurfaceDemo._epsilonDivisor) {
      final vc = v.clamp(0.0, 1.0);
      final (x2, y2, z2) = _surfaceValue(pts, uc, vc);
      segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
      x1 = x2;
      y1 = y2;
      z1 = z2;
      v += dv;
    }
    u += gapU;
  }

  // Curves with constant v.
  var v0 = 0.0;
  while (v0 <= 1.0 + epsilon) {
    final vc = v0.clamp(0.0, 1.0);
    var (x1, y1, z1) = _surfaceValue(pts, 0, vc);
    var u2 = du;
    while (u2 <= 1.0 + du / BezierSurfaceDemo._epsilonDivisor) {
      final uc = u2.clamp(0.0, 1.0);
      final (x2, y2, z2) = _surfaceValue(pts, uc, vc);
      segments.add(Segment3D(x1, y1, z1, x2, y2, z2));
      x1 = x2;
      y1 = y2;
      z1 = z2;
      u2 += du;
    }
    v0 += gapV;
  }

  return segments;
}

// ---------------------------------------------------------------------------
// Surface presets (ported from VB6 Bezier3d.cls / frmBezier)
// ---------------------------------------------------------------------------

List<List<List<double>>> _makeGrid(int rows, int cols) =>
    List.generate(rows, (_) =>
        List.generate(cols, (_) => [0.0, 0.0, 0.0]));

void _setPoint(
  List<List<List<double>>> pts,
  int i, int j,
  double x, double y, double z,
) {
  pts[i - 1][j - 1] = [x, y, z];
}

_BezierSurface _buildPreset(_SurfacePreset preset) {
  final pts = _controlPointsForPreset(preset);
  final segments = _tessellate(
    pts,
    BezierSurfaceDemo._gapU,
    BezierSurfaceDemo._gapV,
    BezierSurfaceDemo._stepU,
    BezierSurfaceDemo._stepV,
  );
  return _BezierSurface(controlPoints: pts, segments: segments);
}

List<List<List<double>>> _controlPointsForPreset(_SurfacePreset preset) {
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

List<List<List<double>>> _makeHill() {
  final pts = _makeGrid(4, 4);
  for (var i = 1; i <= 4; i++) {
    for (var j = 1; j <= 4; j++) {
      _setPoint(pts, i, j,
          BezierSurfaceDemo._flatGridScale * i -
              BezierSurfaceDemo._flatGridOffset,
          0,
          BezierSurfaceDemo._flatGridScale * j -
              BezierSurfaceDemo._flatGridOffset);
    }
  }
  _setPoint(pts, 2, 2, -1, BezierSurfaceDemo._hillHeight, -1);
  _setPoint(pts, 2, 3, -1, BezierSurfaceDemo._hillHeight, 1);
  _setPoint(pts, 3, 2, 1, BezierSurfaceDemo._hillHeight, -1);
  _setPoint(pts, 3, 3, 1, BezierSurfaceDemo._hillHeight, 1);
  return pts;
}

List<List<List<double>>> _makeWave() {
  final pts = _makeGrid(4, 4);
  for (var i = 1; i <= 4; i++) {
    for (var j = 1; j <= 4; j++) {
      _setPoint(pts, i, j,
          BezierSurfaceDemo._flatGridScale * i -
              BezierSurfaceDemo._flatGridOffset,
          0,
          BezierSurfaceDemo._flatGridScale * j -
              BezierSurfaceDemo._flatGridOffset);
    }
  }
  _setPoint(pts, 2, 2, -1, -BezierSurfaceDemo._waveAmplitude, -1);
  _setPoint(pts, 2, 3, -1, BezierSurfaceDemo._waveAmplitude, 1);
  _setPoint(pts, 3, 2, 1, -BezierSurfaceDemo._waveAmplitude, -1);
  _setPoint(pts, 3, 3, 1, BezierSurfaceDemo._waveAmplitude, 1);
  return pts;
}

List<List<List<double>>> _makeTent() {
  final pts = _makeGrid(3, 3);
  const e = BezierSurfaceDemo._tentEdge;
  const lo = BezierSurfaceDemo._tentLow;
  const mid = BezierSurfaceDemo._tentMid;
  const hi = BezierSurfaceDemo._tentHigh;
  _setPoint(pts, 1, 1, -e, lo, -e);
  _setPoint(pts, 1, 2, -e, mid, 0);
  _setPoint(pts, 1, 3, -e, lo, e);
  _setPoint(pts, 2, 1, 0, mid, -e);
  _setPoint(pts, 2, 2, 0, hi, 0);
  _setPoint(pts, 2, 3, 0, mid, e);
  _setPoint(pts, 3, 1, e, lo, -e);
  _setPoint(pts, 3, 2, e, mid, 0);
  _setPoint(pts, 3, 3, e, lo, e);
  return pts;
}

List<List<List<double>>> _makeCurl() {
  final pts = _makeGrid(4, 4);
  for (var j = 1; j <= 4; j++) {
    final z = BezierSurfaceDemo._curlZScale *
        (j - BezierSurfaceDemo._curlZCenter);
    final r = BezierSurfaceDemo._curlRBase -
        (BezierSurfaceDemo._curlRCenterScale * j -
                BezierSurfaceDemo._curlRCenterOffset)
            .abs();
    for (var ang = 1; ang <= 4; ang++) {
      final x = r * cos((ang - 1) * pi / 2);
      final y = r * sin((ang - 1) * pi / 2);
      _setPoint(pts, ang, j, x, y, z);
    }
  }
  return pts;
}

List<List<List<double>>> _makePipe() {
  final pts = _makeGrid(4, 6);
  const s = BezierSurfaceDemo._pipeRadius;
  for (var i = 1; i <= 4; i++) {
    final x = BezierSurfaceDemo._pipeXScale *
        (i - BezierSurfaceDemo._pipeXCenter);
    _setPoint(pts, i, 1, x, -s, 0);
    _setPoint(pts, i, 2, x, -s, -s);
    _setPoint(pts, i, 3, x, s, -s);
    _setPoint(pts, i, 4, x, s, s);
    _setPoint(pts, i, 5, x, -s, s);
    _setPoint(pts, i, 6, x, -s, 0);
  }
  return pts;
}

List<List<List<double>>> _makeCowling() {
  final pts = _makeGrid(4, 6);
  for (var i = 1; i <= 4; i++) {
    final y = BezierSurfaceDemo._cowlYCenter -
        BezierSurfaceDemo._cowlYScale *
            (i - BezierSurfaceDemo._cowlYHalfSpan).abs();
    final s = BezierSurfaceDemo._cowlSizeBase +
        i * BezierSurfaceDemo._cowlSizeStep;
    _setPoint(pts, i, 1,
        BezierSurfaceDemo._cowlXScale * s + BezierSurfaceDemo._cowlXOffset,
        y, 0);
    _setPoint(pts, i, 2,
        BezierSurfaceDemo._cowlXScale * s + BezierSurfaceDemo._cowlXOffset,
        y, s);
    _setPoint(pts, i, 3, -s + BezierSurfaceDemo._cowlXOffset, y, s);
    _setPoint(pts, i, 4, -s + BezierSurfaceDemo._cowlXOffset, y, -s);
    _setPoint(pts, i, 5,
        BezierSurfaceDemo._cowlXScale * s + BezierSurfaceDemo._cowlXOffset,
        y, -s);
    _setPoint(pts, i, 6,
        BezierSurfaceDemo._cowlXScale * s + BezierSurfaceDemo._cowlXOffset,
        y, 0);
  }
  return pts;
}

List<List<List<double>>> _makeTwist() {
  final pts = _makeGrid(2, 2);
  const sm = BezierSurfaceDemo._twistSmall;
  const md = BezierSurfaceDemo._twistMedium;
  const lg = BezierSurfaceDemo._twistLarge;
  _setPoint(pts, 1, 1, -sm, md, md);
  _setPoint(pts, 1, 2, -md, md, -md);
  _setPoint(pts, 2, 1, md, lg, -sm);
  _setPoint(pts, 2, 2, sm, -md, 0);
  return pts;
}

List<List<List<double>>> _makeSpiral() {
  final pts = _makeGrid(5, 2);
  const xs = BezierSurfaceDemo._spiralXSmall;
  const xl = BezierSurfaceDemo._spiralXLarge;
  const ys = BezierSurfaceDemo._spiralYSmall;
  const yl = BezierSurfaceDemo._spiralYLarge;
  const zs = BezierSurfaceDemo._spiralZSmall;
  _setPoint(pts, 1, 1, -xl, ys, 0);
  _setPoint(pts, 1, 2, -xl, -ys, 0);
  _setPoint(pts, 2, 1, -xs, 0, -zs);
  _setPoint(pts, 2, 2, -xs, 0, zs);
  _setPoint(pts, 3, 1, 0, -yl, 0);
  _setPoint(pts, 3, 2, 0, yl, 0);
  _setPoint(pts, 4, 1, xs, 0, zs);
  _setPoint(pts, 4, 2, xs, 0, -zs);
  _setPoint(pts, 5, 1, xl, ys, 0);
  _setPoint(pts, 5, 2, xl, -ys, 0);
  return pts;
}

List<List<List<double>>> _makeUrn() {
  final pts = _makeGrid(5, 6);
  final radii = [1.0, 1.0, 5.0, 1.5, 1.5];
  final heights = [4.0, 3.5, 2.0, -1.0, -3.0];
  for (var i = 0; i < 5; i++) {
    final r = radii[i];
    final h = heights[i];
    _setPoint(pts, i + 1, 1, -r, h, 0);
    _setPoint(pts, i + 1, 2, -r, h,
        -BezierSurfaceDemo._urnCircleScale * r);
    _setPoint(pts, i + 1, 3, BezierSurfaceDemo._urnLargeScale * r, h,
        -BezierSurfaceDemo._urnCircleScale * r);
    _setPoint(pts, i + 1, 4, BezierSurfaceDemo._urnLargeScale * r, h,
        BezierSurfaceDemo._urnCircleScale * r);
    _setPoint(pts, i + 1, 5, -r, h,
        BezierSurfaceDemo._urnCircleScale * r);
    _setPoint(pts, i + 1, 6, -r, h, 0);
  }
  return pts;
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _BezierSurfacePainter extends CustomPainter {
  final _SurfacePreset preset;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool showControlPoints;
  final bool showControlGrid;

  const _BezierSurfacePainter({
    required this.preset,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.showControlPoints,
    required this.showControlGrid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final surface = _buildPreset(preset);
    final proj = _buildProjection();

    // Project surface wireframe.
    final projected = projectSegments(surface.segments, proj);

    // Draw surface wireframe using WireframePainter's logic inline
    // (we need to also draw control overlays using the same transform).
    if (projected.isEmpty) return;

    // Compute bounding box including control points if shown.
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

    // Also include control points in bounds.
    final projectedControls = _projectControlPoints(surface.controlPoints, proj);
    for (final row in projectedControls) {
      for (final pt in row) {
        minX = min(minX, pt.$1);
        minY = min(minY, pt.$2);
        maxX = max(maxX, pt.$1);
        maxY = max(maxY, pt.$2);
      }
    }

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;
    if (dataWidth == 0 && dataHeight == 0) return;

    final margin = min(size.width, size.height) *
        BezierSurfaceDemo._marginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataWidth == 0)
        ? availH / dataHeight
        : (dataHeight == 0)
            ? availW / dataWidth
            : min(availW / dataWidth, availH / dataHeight);

    final offsetX = (size.width - dataWidth * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataHeight * scale) / 2 - minY * scale;

    Offset toCanvas(double px, double py) => Offset(
      px * scale + offsetX,
      size.height - (py * scale + offsetY),
    );

    // Draw surface wireframe.
    final surfacePaint = Paint()
      ..color = BezierSurfaceDemo._surfaceColor
      ..strokeWidth = BezierSurfaceDemo._surfaceStrokeWidth
      ..style = PaintingStyle.stroke;

    for (final s in projected) {
      canvas.drawLine(toCanvas(s.x1, s.y1), toCanvas(s.x2, s.y2), surfacePaint);
    }

    // Draw control grid.
    if (showControlGrid) {
      final gridPaint = Paint()
        ..color = BezierSurfaceDemo._controlGridColor
        ..strokeWidth = BezierSurfaceDemo._controlGridStrokeWidth
        ..style = PaintingStyle.stroke;

      for (var i = 0; i < projectedControls.length; i++) {
        for (var j = 1; j < projectedControls[i].length; j++) {
          final p1 = projectedControls[i][j - 1];
          final p2 = projectedControls[i][j];
          canvas.drawLine(toCanvas(p1.$1, p1.$2), toCanvas(p2.$1, p2.$2), gridPaint);
        }
      }
      for (var j = 0; j < projectedControls[0].length; j++) {
        for (var i = 1; i < projectedControls.length; i++) {
          final p1 = projectedControls[i - 1][j];
          final p2 = projectedControls[i][j];
          canvas.drawLine(toCanvas(p1.$1, p1.$2), toCanvas(p2.$1, p2.$2), gridPaint);
        }
      }
    }

    // Draw control points.
    if (showControlPoints) {
      final pointPaint = Paint()
        ..color = BezierSurfaceDemo._controlPointColor
        ..style = PaintingStyle.fill;

      for (final row in projectedControls) {
        for (final pt in row) {
          canvas.drawCircle(
            toCanvas(pt.$1, pt.$2),
            BezierSurfaceDemo._controlPointRadius,
            pointPaint,
          );
        }
      }
    }
  }

  Matrix4x4 _buildProjection() {
    final projector = Matrix4x4.project(
      r: eyeR,
      theta: eyeTheta,
      phi: eyePhi,
    );
    final scaleM = Matrix4x4.scale(
      BezierSurfaceDemo._viewScaleX,
      BezierSurfaceDemo._viewScaleY,
      1,
    );
    final translateM = Matrix4x4.translate(
      BezierSurfaceDemo._viewTranslateX,
      BezierSurfaceDemo._viewTranslateY,
      0,
    );
    return projector * scaleM * translateM;
  }

  List<List<(double, double)>> _projectControlPoints(
    List<List<List<double>>> pts,
    Matrix4x4 proj,
  ) =>
      pts.map((row) =>
          row.map((p) => proj.apply(p[0], p[1], p[2])).toList()).toList();

  @override
  bool shouldRepaint(_BezierSurfacePainter oldDelegate) =>
      preset != oldDelegate.preset ||
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi ||
      showControlPoints != oldDelegate.showControlPoints ||
      showControlGrid != oldDelegate.showControlGrid;
}
