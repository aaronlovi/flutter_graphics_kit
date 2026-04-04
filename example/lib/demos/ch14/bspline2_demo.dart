import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch14/Bspline2.frm -- interactive 3D B-spline
/// surface editor with three orthographic side-view panels for dragging
/// control points and a perspective 3D view with keyboard camera control.
class Bspline2SurfaceDemo extends StatefulWidget {
  const Bspline2SurfaceDemo({super.key});

  static const _title = 'Chapter 14: Surfaces - B-Spline Surface';

  // --- Default grid dimensions ---
  static const _defaultNumX = 4;
  static const _defaultNumZ = 4;
  static const _minGridSize = 3;
  static const _maxGridSize = 8;

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 1.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _eyeRStep = 1.0;
  static const _dragSensitivity = 0.005;

  // --- Side view coordinate range ---
  static const _sideViewMin = -5.0;
  static const _sideViewRange = 10.0;

  // --- Control point display ---
  static const _controlPointGap = 0.2;
  static const _controlPointHitRadius = 0.3;
  static const _controlPointSize = 4.0;

  // --- Initial Y spread ---
  static const _initialYScale = 1.5;
  static const _gridPaddingSlots = 2; // extra slots on each side for spacing

  // --- Surface tessellation ---
  static const _surfaceDegree = 3;
  static const _surfaceGapU = 0.25;
  static const _surfaceGapV = 0.25;
  static const _surfaceDu = 0.25;
  static const _surfaceDv = 0.25;
  static const _stopEpsilonFraction = 10.0; // divisor for loop-stop epsilon
  static const _knotEpsilon = 0.001; // tolerance for endpoint knot comparison

  // --- 3D view transform constants ---
  static const _viewScaleX = 30.0;
  static const _viewScaleY = -30.0;
  static const _viewTranslateX = 200.0;
  static const _viewTranslateY = 100.0;

  // --- Drawing ---
  static const _wireframeStrokeWidth = 1.0;
  static const _wireframeMarginFraction = 0.05;
  static const _sideViewStrokeWidth = 1.0;
  static const _sideViewGridColor = Color(0xFF888888);
  static const _surfaceColor = Color(0xFF000000);
  static const _controlPointColor = Color(0xFF000000);
  static const _sideViewAxisColor = Color(0xFFCCCCCC);
  static const _sideViewAxisStrokeWidth = 0.5;

  // --- Layout ---
  static const _mainViewFlex = 3;
  static const _sideViewFlex = 2;
  static const _controlPanelWidth = 200.0;
  static const _dropdownWidth = 60.0;
  static const _sideViewLabelFontSize = 12.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _checkboxLabelFontSize = 13.0;
  static const _checkboxSize = 24.0;
  static const _borderColor = Color(0xFFE0E0E0);

  @override
  State<Bspline2SurfaceDemo> createState() => _Bspline2SurfaceDemoState();
}

class _Bspline2SurfaceDemoState extends State<Bspline2SurfaceDemo> {
  int _numX = Bspline2SurfaceDemo._defaultNumX;
  int _numZ = Bspline2SurfaceDemo._defaultNumZ;

  // 3D control points: _pts[i][j] = (x, y, z).
  late List<List<(double, double, double)>> _pts;

  double _eyeR = Bspline2SurfaceDemo._defaultEyeR;
  double _eyeTheta = Bspline2SurfaceDemo._defaultEyeTheta;
  double _eyePhi = Bspline2SurfaceDemo._defaultEyePhi;

  bool _showControlPoints = true;
  bool _showControlGrid = true;

  // Drag state for side views.
  int? _dragI;
  int? _dragJ;

  @override
  void initState() {
    super.initState();
    _initializePoints();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Bspline2SurfaceDemo._title)),
    body: Column(
      children: [
        Expanded(
          flex: Bspline2SurfaceDemo._mainViewFlex,
          child: Row(
            children: [
              _buildControlPanel(),
              Expanded(child: _build3DView()),
            ],
          ),
        ),
        _buildSideViewLabels(),
        Expanded(
          flex: Bspline2SurfaceDemo._sideViewFlex,
          child: Row(
            children: [
              Expanded(child: _buildSideView('X-Z (top)', _xzProject, _xzUpdate)),
              Expanded(child: _buildSideView('X-Y (side)', _xyProject, _xyUpdate)),
              Expanded(child: _buildSideView('Z-Y (side)', _zyProject, _zyUpdate)),
            ],
          ),
        ),
        _buildHint(),
      ],
    ),
  );

  // ---------------------------------------------------------------------------
  // Public/override methods above, private methods below
  // ---------------------------------------------------------------------------

  void _initializePoints() {
    final gap = Bspline2SurfaceDemo._controlPointGap;
    final viewMin = Bspline2SurfaceDemo._sideViewMin;
    final viewRange = Bspline2SurfaceDemo._sideViewRange;
    final dx = viewRange / (_numX + Bspline2SurfaceDemo._gridPaddingSlots);
    final dz = viewRange / (_numZ + Bspline2SurfaceDemo._gridPaddingSlots);
    final dy = gap * Bspline2SurfaceDemo._initialYScale;

    _pts = List.generate(_numX, (i) =>
      List.generate(_numZ, (j) => (
        viewMin + (i + 1) * dx,
        (i + j) * dy,
        viewMin + (j + 1) * dz,
      )),
    );
  }

  // --- Control panel ---

  Widget _buildControlPanel() => SizedBox(
    width: Bspline2SurfaceDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildGridSizeControls(),
          const SizedBox(height: 12),
          _buildCheckbox('Show Control Points', _showControlPoints, (v) {
            setState(() => _showControlPoints = v);
          }),
          _buildCheckbox('Show Control Grid', _showControlGrid, (v) {
            setState(() => _showControlGrid = v);
          }),
          const SizedBox(height: 12),
          _buildInitializeButton(),
        ],
      ),
    ),
  );

  Widget _buildGridSizeControls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Grid Size', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Wrap(
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('NumX: '),
              SizedBox(
                width: Bspline2SurfaceDemo._dropdownWidth,
                child: DropdownButton<int>(
                  value: _numX,
                  isExpanded: true,
                  items: _gridSizeItems,
                  onChanged: (v) => setState(() => _numX = v!),
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('NumZ: '),
              SizedBox(
                width: Bspline2SurfaceDemo._dropdownWidth,
                child: DropdownButton<int>(
                  value: _numZ,
                  isExpanded: true,
                  items: _gridSizeItems,
                  onChanged: (v) => setState(() => _numZ = v!),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  List<DropdownMenuItem<int>> get _gridSizeItems => [
    for (var i = Bspline2SurfaceDemo._minGridSize;
         i <= Bspline2SurfaceDemo._maxGridSize; i++)
      DropdownMenuItem(value: i, child: Text('$i')),
  ];

  Widget _buildCheckbox(String label, bool value, ValueChanged<bool> onChanged) =>
    Row(
      children: [
        SizedBox(
          width: Bspline2SurfaceDemo._checkboxSize,
          height: Bspline2SurfaceDemo._checkboxSize,
          child: Checkbox(
            value: value,
            onChanged: (v) => onChanged(v!),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(
          fontSize: Bspline2SurfaceDemo._checkboxLabelFontSize,
        )),
      ],
    );

  Widget _buildInitializeButton() => ElevatedButton(
    onPressed: () => setState(_initializePoints),
    child: const Text('Initialize'),
  );

  // --- 3D perspective view ---

  Widget _build3DView() => KeyInterceptor(
    keys: {
      ...KeyInterceptor.arrowKeys,
      LogicalKeyboardKey.equal,     // + key
      LogicalKeyboardKey.minus,     // - key
      LogicalKeyboardKey.numpadAdd,       // numpad +
      LogicalKeyboardKey.numpadSubtract,  // numpad -
    },
    onKey: _onKey,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Bspline2SurfaceDemo._borderColor),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => CustomPaint(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: _BsplineSurfacePainter(
              pts: _pts,
              numX: _numX,
              numZ: _numZ,
              eyeR: _eyeR,
              eyeTheta: _eyeTheta,
              eyePhi: _eyePhi,
              showControlPoints: _showControlPoints,
              showControlGrid: _showControlGrid,
            ),
          ),
        ),
      ),
    ),
  );

  void _onKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= Bspline2SurfaceDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += Bspline2SurfaceDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= Bspline2SurfaceDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += Bspline2SurfaceDemo._keyRotateStep;
        case LogicalKeyboardKey.equal || LogicalKeyboardKey.numpadAdd:
          _eyeR += Bspline2SurfaceDemo._eyeRStep;
        case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
          _eyeR -= Bspline2SurfaceDemo._eyeRStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * Bspline2SurfaceDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * Bspline2SurfaceDemo._dragSensitivity;
    });
  }

  // --- Side view labels ---

  Widget _buildSideViewLabels() => Row(
    children: [
      for (final label in ['X-Z (top view)', 'X-Y (side view)', 'Z-Y (side view)'])
        Expanded(
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: Bspline2SurfaceDemo._sideViewLabelFontSize,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
    ],
  );

  // --- Side views ---

  Widget _buildSideView(
    String label,
    Offset Function(int i, int j) project,
    void Function(int i, int j, Offset pos) update,
  ) => Container(
    decoration: BoxDecoration(
      border: Border.all(color: Bspline2SurfaceDemo._borderColor),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          onPanStart: (d) => _onSideViewPanStart(d, size, project),
          onPanUpdate: (d) => _onSideViewPanUpdate(d, size, update),
          onPanEnd: (_) => _onSideViewPanEnd(),
          child: CustomPaint(
            size: size,
            painter: _SideViewPainter(
              pts: _pts,
              numX: _numX,
              numZ: _numZ,
              project: project,
            ),
          ),
        );
      },
    ),
  );

  // --- Side view coordinate helpers ---

  Offset _screenToWorld(Offset screen, Size size) {
    final sx = screen.dx / size.width * Bspline2SurfaceDemo._sideViewRange +
        Bspline2SurfaceDemo._sideViewMin;
    final sy = (1 - screen.dy / size.height) * Bspline2SurfaceDemo._sideViewRange +
        Bspline2SurfaceDemo._sideViewMin;
    return Offset(sx, sy);
  }

  // Projection functions return (horizontal, vertical) for each view.
  Offset _xzProject(int i, int j) => Offset(_pts[i][j].$1, _pts[i][j].$3);
  Offset _xyProject(int i, int j) => Offset(_pts[i][j].$1, _pts[i][j].$2);
  Offset _zyProject(int i, int j) => Offset(_pts[i][j].$3, _pts[i][j].$2);

  // Update functions set the appropriate coordinates.
  void _xzUpdate(int i, int j, Offset pos) {
    final old = _pts[i][j];
    _pts[i][j] = (pos.dx, old.$2, pos.dy);
  }

  void _xyUpdate(int i, int j, Offset pos) {
    final old = _pts[i][j];
    _pts[i][j] = (pos.dx, pos.dy, old.$3);
  }

  void _zyUpdate(int i, int j, Offset pos) {
    final old = _pts[i][j];
    _pts[i][j] = (old.$1, pos.dy, pos.dx);
  }

  // --- Side view drag handling ---

  void _onSideViewPanStart(
    DragStartDetails details,
    Size size,
    Offset Function(int i, int j) project,
  ) {
    final world = _screenToWorld(details.localPosition, size);
    final hitRadius = Bspline2SurfaceDemo._controlPointHitRadius;

    for (var i = 0; i < _numX; i++) {
      for (var j = 0; j < _numZ; j++) {
        final projected = project(i, j);
        if ((projected - world).distance < hitRadius) {
          _dragI = i;
          _dragJ = j;
          return;
        }
      }
    }
    _dragI = null;
    _dragJ = null;
  }

  void _onSideViewPanUpdate(
    DragUpdateDetails details,
    Size size,
    void Function(int i, int j, Offset pos) update,
  ) {
    if (_dragI == null || _dragJ == null) return;
    final world = _screenToWorld(details.localPosition, size);
    setState(() => update(_dragI!, _dragJ!, world));
  }

  void _onSideViewPanEnd() {
    _dragI = null;
    _dragJ = null;
  }

  // --- Hint ---

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.all(4),
    child: Text(
      'Drag in side views to move control points. '
      'Drag or use arrow keys in the 3D view to rotate camera.',
      style: const TextStyle(
        fontSize: Bspline2SurfaceDemo._hintFontSize,
        color: Bspline2SurfaceDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );
}

// =============================================================================
// Side view painter
// =============================================================================

class _SideViewPainter extends CustomPainter {
  final List<List<(double, double, double)>> pts;
  final int numX;
  final int numZ;
  final Offset Function(int i, int j) project;

  const _SideViewPainter({
    required this.pts,
    required this.numX,
    required this.numZ,
    required this.project,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawAxes(canvas, size);
    _drawGrid(canvas, size);
    _drawPoints(canvas, size);
  }

  void _drawAxes(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Bspline2SurfaceDemo._sideViewAxisColor
      ..strokeWidth = Bspline2SurfaceDemo._sideViewAxisStrokeWidth
      ..style = PaintingStyle.stroke;

    // Horizontal axis (y=0 in world).
    final y0 = _worldToScreen(const Offset(0, 0), size).dy;
    canvas.drawLine(Offset(0, y0), Offset(size.width, y0), paint);

    // Vertical axis (x=0 in world).
    final x0 = _worldToScreen(const Offset(0, 0), size).dx;
    canvas.drawLine(Offset(x0, 0), Offset(x0, size.height), paint);
  }

  void _drawGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Bspline2SurfaceDemo._sideViewGridColor
      ..strokeWidth = Bspline2SurfaceDemo._sideViewStrokeWidth
      ..style = PaintingStyle.stroke;

    // Lines along i (connecting j values).
    for (var i = 0; i < numX; i++) {
      for (var j = 0; j < numZ - 1; j++) {
        final p1 = _worldToScreen(project(i, j), size);
        final p2 = _worldToScreen(project(i, j + 1), size);
        canvas.drawLine(p1, p2, paint);
      }
    }

    // Lines along j (connecting i values).
    for (var j = 0; j < numZ; j++) {
      for (var i = 0; i < numX - 1; i++) {
        final p1 = _worldToScreen(project(i, j), size);
        final p2 = _worldToScreen(project(i + 1, j), size);
        canvas.drawLine(p1, p2, paint);
      }
    }
  }

  void _drawPoints(Canvas canvas, Size size) {
    final paint = Paint()..color = Bspline2SurfaceDemo._controlPointColor;
    final ptSize = Bspline2SurfaceDemo._controlPointSize;

    for (var i = 0; i < numX; i++) {
      for (var j = 0; j < numZ; j++) {
        final screen = _worldToScreen(project(i, j), size);
        canvas.drawRect(
          Rect.fromCenter(center: screen, width: ptSize, height: ptSize),
          paint,
        );
      }
    }
  }

  Offset _worldToScreen(Offset world, Size size) {
    final sx = (world.dx - Bspline2SurfaceDemo._sideViewMin) /
        Bspline2SurfaceDemo._sideViewRange * size.width;
    final sy = (1 - (world.dy - Bspline2SurfaceDemo._sideViewMin) /
        Bspline2SurfaceDemo._sideViewRange) * size.height;
    return Offset(sx, sy);
  }

  @override
  bool shouldRepaint(covariant _SideViewPainter oldDelegate) => true;
}

// =============================================================================
// 3D surface painter
// =============================================================================

class _BsplineSurfacePainter extends CustomPainter {
  final List<List<(double, double, double)>> pts;
  final int numX;
  final int numZ;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool showControlPoints;
  final bool showControlGrid;

  const _BsplineSurfacePainter({
    required this.pts,
    required this.numX,
    required this.numZ,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.showControlPoints,
    required this.showControlGrid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final segments = _buildSurfaceSegments();
    if (showControlGrid) {
      segments.addAll(_buildControlGridSegments());
    }

    // Build projection: perspective * scale * translate.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );
    final scaleM = Matrix4x4.scale(
      Bspline2SurfaceDemo._viewScaleX,
      Bspline2SurfaceDemo._viewScaleY,
      1,
    );
    final translateM = Matrix4x4.translate(
      Bspline2SurfaceDemo._viewTranslateX,
      Bspline2SurfaceDemo._viewTranslateY,
      0,
    );
    final combined = projector * scaleM * translateM;
    final projected = projectSegments(segments, combined);

    // Draw surface wireframe.
    final painter = WireframePainter(
      projected: projected,
      color: Bspline2SurfaceDemo._surfaceColor,
      strokeWidth: Bspline2SurfaceDemo._wireframeStrokeWidth,
      marginFraction: Bspline2SurfaceDemo._wireframeMarginFraction,
    );
    painter.paint(canvas, size);

    // Draw control points if enabled.
    if (showControlPoints) {
      _drawControlPoints(canvas, size, combined, projected);
    }
  }

  List<Segment3D> _buildSurfaceSegments() {
    final segments = <Segment3D>[];
    final degree = Bspline2SurfaceDemo._surfaceDegree;
    final gapU = Bspline2SurfaceDemo._surfaceGapU;
    final gapV = Bspline2SurfaceDemo._surfaceGapV;
    final du = Bspline2SurfaceDemo._surfaceDu;
    final dv = Bspline2SurfaceDemo._surfaceDv;

    final maxU = numX - 1;
    final maxV = numZ - 1;
    final stopU = maxU - degree + 2 + gapU / Bspline2SurfaceDemo._stopEpsilonFraction;
    final stopV = maxV - degree + 2 + dv / Bspline2SurfaceDemo._stopEpsilonFraction;

    // Curves with constant u.
    for (var u = 0.0; u <= stopU; u += gapU) {
      final (x1, y1, z1) = _surfaceValue(u, 0, degree, maxU, maxV);
      var prev = (x1, y1, z1);
      for (var v = dv; v <= stopV; v += dv) {
        final cur = _surfaceValue(u, v, degree, maxU, maxV);
        segments.add(Segment3D(prev.$1, prev.$2, prev.$3, cur.$1, cur.$2, cur.$3));
        prev = cur;
      }
    }

    // Curves with constant v.
    final stopU2 = maxU - degree + 2 + du / Bspline2SurfaceDemo._stopEpsilonFraction;
    final stopV2 = maxV - degree + 2 + gapV / Bspline2SurfaceDemo._stopEpsilonFraction;
    for (var v = 0.0; v <= stopV2; v += gapV) {
      final (x1, y1, z1) = _surfaceValue(0, v, degree, maxU, maxV);
      var prev = (x1, y1, z1);
      for (var u = du; u <= stopU2; u += du) {
        final cur = _surfaceValue(u, v, degree, maxU, maxV);
        segments.add(Segment3D(prev.$1, prev.$2, prev.$3, cur.$1, cur.$2, cur.$3));
        prev = cur;
      }
    }

    return segments;
  }

  (double, double, double) _surfaceValue(
    double u, double v, int degree, int maxU, int maxV,
  ) {
    var x = 0.0, y = 0.0, z = 0.0;
    for (var i = 0; i <= maxU; i++) {
      final ni = _nValue(i, maxU, degree, degree, u);
      for (var j = 0; j <= maxV; j++) {
        final nj = _nValue(j, maxV, degree, degree, v);
        final w = ni * nj;
        x += pts[i][j].$1 * w;
        y += pts[i][j].$2 * w;
        z += pts[i][j].$3 * w;
      }
    }
    return (x, y, z);
  }

  double _nValue(int i, int maxIdx, int degree, int maxDegree, double u) {
    if (degree == 1) {
      final ki = _knot(i, maxIdx, maxDegree);
      final ki1 = _knot(i + 1, maxIdx, maxDegree);
      if (ki <= u && u < ki1) return 1;
      // Handle u == tmax.
      if (i == maxIdx && ki <= u && u <= ki1 + Bspline2SurfaceDemo._knotEpsilon) return 1;
      return 0;
    }

    final ki = _knot(i, maxIdx, maxDegree);
    final kikm1 = _knot(i + degree - 1, maxIdx, maxDegree);
    final ki1 = _knot(i + 1, maxIdx, maxDegree);
    final kik = _knot(i + degree, maxIdx, maxDegree);

    var v1 = 0.0;
    final denom1 = kikm1 - ki;
    if (denom1 != 0) {
      v1 = (u - ki) * _nValue(i, maxIdx, degree - 1, maxDegree, u) / denom1;
    }

    var v2 = 0.0;
    final denom2 = kik - ki1;
    if (denom2 != 0) {
      v2 = (kik - u) * _nValue(i + 1, maxIdx, degree - 1, maxDegree, u) / denom2;
    }

    return v1 + v2;
  }

  double _knot(int i, int maxIdx, int degree) {
    if (i < degree) return 0;
    if (i <= maxIdx) return (i - degree + 1).toDouble();
    return (maxIdx - degree + 2).toDouble();
  }

  List<Segment3D> _buildControlGridSegments() {
    final segments = <Segment3D>[];

    // Lines along j (for each i).
    for (var i = 0; i < numX; i++) {
      for (var j = 0; j < numZ - 1; j++) {
        final p1 = pts[i][j];
        final p2 = pts[i][j + 1];
        segments.add(Segment3D(p1.$1, p1.$2, p1.$3, p2.$1, p2.$2, p2.$3));
      }
    }

    // Lines along i (for each j).
    for (var j = 0; j < numZ; j++) {
      for (var i = 0; i < numX - 1; i++) {
        final p1 = pts[i][j];
        final p2 = pts[i + 1][j];
        segments.add(Segment3D(p1.$1, p1.$2, p1.$3, p2.$1, p2.$2, p2.$3));
      }
    }

    return segments;
  }

  void _drawControlPoints(
    Canvas canvas,
    Size size,
    Matrix4x4 combined,
    List<Segment2D> projected,
  ) {
    // We need to project the control points and find the same auto-fit
    // transform used by WireframePainter.
    final allProjected = <Offset>[];
    for (var i = 0; i < numX; i++) {
      for (var j = 0; j < numZ; j++) {
        final p = pts[i][j];
        final (px, py) = combined.apply(p.$1, p.$2, p.$3);
        allProjected.add(Offset(px, py));
      }
    }

    // Find the bounding box of projected segments to match WireframePainter's
    // auto-fit.
    if (projected.isEmpty && allProjected.isEmpty) return;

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
    for (final p in allProjected) {
      minX = min(minX, p.dx);
      minY = min(minY, p.dy);
      maxX = max(maxX, p.dx);
      maxY = max(maxY, p.dy);
    }

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;
    if (dataWidth == 0 && dataHeight == 0) return;

    final margin = min(size.width, size.height) *
        Bspline2SurfaceDemo._wireframeMarginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataWidth == 0)
        ? availH / dataHeight
        : (dataHeight == 0)
            ? availW / dataWidth
            : min(availW / dataWidth, availH / dataHeight);

    final offsetX = (size.width - dataWidth * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataHeight * scale) / 2 - minY * scale;

    final paint = Paint()..color = Bspline2SurfaceDemo._controlPointColor;
    final ptSize = Bspline2SurfaceDemo._controlPointSize;

    for (final p in allProjected) {
      final sx = p.dx * scale + offsetX;
      final sy = size.height - (p.dy * scale + offsetY);
      canvas.drawRect(
        Rect.fromCenter(center: Offset(sx, sy), width: ptSize, height: ptSize),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BsplineSurfacePainter oldDelegate) => true;
}
