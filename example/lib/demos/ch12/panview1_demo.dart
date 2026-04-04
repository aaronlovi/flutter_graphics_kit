import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';
import 'world_viewport.dart';

/// Replicates vb_reference/Ch12/Panview1.frm — a pannable, zoomable viewport
/// that draws a smiley face in world coordinates (0-10, 0-10). Demonstrates
/// world-to-screen coordinate mapping with aspect ratio preservation,
/// magnification levels, and scroll-based panning.
class Panview1Demo extends StatefulWidget {
  const Panview1Demo({super.key});

  // World coordinate bounds.
  static const _dataXmin = 0.0;
  static const _dataXmax = 10.0;
  static const _dataYmin = 0.0;
  static const _dataYmax = 10.0;

  // Minimum visible window size (prevents over-zoom).
  static const _minWindowSize = 1.0;

  // Grid spacing in world units.
  static const _gridSpacing = 0.5;

  // Smiley geometry (world coordinates, centred at 5,5).
  static const _headCentre = Offset(5.0, 5.0);
  static const _headRadius = 4.0;
  static const _noseCentreY = 4.5;
  static const _noseRadiusX = 1.0;
  static const _noseRadiusY = 1.5;
  static const _eyeY = 6.0;
  static const _leftEyeX = 3.5;
  static const _rightEyeX = 6.5;
  static const _eyeWhiteRadiusX = 0.75;
  static const _eyeWhiteRadiusY = 0.9375; // 0.75 * 1.25
  static const _leftPupilX = 3.7;
  static const _rightPupilX = 6.7;
  static const _pupilRadiusX = 0.5;
  static const _pupilRadiusY = 0.625; // 0.5 * 1.25
  static const _smileRadius = 2.75;
  // VB6 draws from 1.15*pi to 1.8*pi in Y-up coords (bottom arc).
  // Flutter drawArc uses Y-down screen angles. Reflecting the VB6
  // midpoint angle (~1.475*pi) across the X axis gives ~0.525*pi,
  // so start = 0.525*pi - sweep/2 ≈ 0.2*pi with sweep 0.65*pi.
  static const _smileStartAngle = 0.2 * pi;
  static const _smileSweepAngle = 0.65 * pi;

  // Drawing style constants.
  static const _gridStrokeWidth = 0.5;
  static const _outlineStrokeWidth = 2.0;
  static const _gridColor = Color(0xFFCCCCCC);
  static const _headColor = Color(0xFFFFFF00);
  static const _noseColor = Color(0xFF00FF80);
  static const _eyeWhiteColor = Color(0xFFFFFFFF);
  static const _pupilColor = Color(0xFF000000);
  static const _outlineColor = Color(0xFF000000);

  // Zoom levels offered in the radio group.
  static const _zoomLevels = [
    (label: '1/4x', factor: 0.25),
    (label: '1/2x', factor: 0.5),
    (label: 'Full', factor: 1.0),
    (label: '2x', factor: 2.0),
    (label: '4x', factor: 4.0),
  ];
  static const _defaultZoomIndex = 2; // Full

  @override
  State<Panview1Demo> createState() => _Panview1DemoState();
}

class _Panview1DemoState extends State<Panview1Demo> {
  // Current world window bounds.
  double _wxMin = Panview1Demo._dataXmin;
  double _wxMax = Panview1Demo._dataXmax;
  double _wyMin = Panview1Demo._dataYmin;
  double _wyMax = Panview1Demo._dataYmax;

  int _zoomIndex = Panview1Demo._defaultZoomIndex;

  // Track pan gesture.
  Offset? _panStart;
  double _panStartWxMin = 0;
  double _panStartWyMin = 0;
  double _panStartWxMax = 0;
  double _panStartWyMax = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 12: Coordinate Systems - Pan View'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Column(
    children: [
      _buildControls(),
      Expanded(child: _buildViewport()),
    ],
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    child: CompactRadioGroup<int>(
      label: 'Zoom',
      value: _zoomIndex,
      items: List.generate(Panview1Demo._zoomLevels.length, (i) => i),
      nameOf: (i) => Panview1Demo._zoomLevels[i].label,
      onChanged: _onZoomChanged,
    ),
  );

  Widget _buildViewport() => LayoutBuilder(
    builder: (context, constraints) {
      final size = Size(constraints.maxWidth, constraints.maxHeight);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (details) => _onPanStart(details, size),
        onPanUpdate: (details) => _onPanUpdate(details, size),
        child: CustomPaint(
          size: Size.infinite,
          painter: _PanviewPainter(
            wxMin: _wxMin,
            wxMax: _wxMax,
            wyMin: _wyMin,
            wyMax: _wyMax,
          ),
        ),
      );
    },
  );

  void _onZoomChanged(int index) {
    final factor = Panview1Demo._zoomLevels[index].factor;
    const dataWid = Panview1Demo._dataXmax - Panview1Demo._dataXmin;
    const dataHgt = Panview1Demo._dataYmax - Panview1Demo._dataYmin;

    // Window size is inversely proportional to zoom factor.
    final wid = dataWid / factor;
    final hgt = dataHgt / factor;
    final xMid = (_wxMax + _wxMin) / 2;
    final yMid = (_wyMax + _wyMin) / 2;

    setState(() {
      _zoomIndex = index;
      _wxMin = xMid - wid / 2;
      _wxMax = xMid + wid / 2;
      _wyMin = yMid - hgt / 2;
      _wyMax = yMid + hgt / 2;
      _clampWorldWindow();
    });
  }

  void _onPanStart(DragStartDetails details, Size size) {
    _panStart = details.localPosition;
    _panStartWxMin = _wxMin;
    _panStartWyMin = _wyMin;
    _panStartWxMax = _wxMax;
    _panStartWyMax = _wyMax;
  }

  void _onPanUpdate(DragUpdateDetails details, Size size) {
    if (_panStart == null) return;

    // Use the starting viewport for consistent screen-to-world mapping.
    final startViewport = WorldViewport(
      Rect.fromLTRB(
        _panStartWxMin, _panStartWyMin,
        _panStartWxMax, _panStartWyMax,
      ),
    );
    final startWorld = startViewport.screenToWorld(_panStart!, size);
    final currentWorld = startViewport.screenToWorld(details.localPosition, size);
    final worldDx = startWorld.dx - currentWorld.dx;
    final worldDy = startWorld.dy - currentWorld.dy;
    final wid = _panStartWxMax - _panStartWxMin;
    final hgt = _panStartWyMax - _panStartWyMin;

    setState(() {
      _wxMin = _panStartWxMin + worldDx;
      _wxMax = _wxMin + wid;
      _wyMin = _panStartWyMin + worldDy;
      _wyMax = _wyMin + hgt;
      _clampWorldWindow();
    });
  }

  /// Adjusts the world window to maintain minimum size and keep the data
  /// visible. When zoomed in, the window is constrained to stay within data
  /// bounds. When zoomed out, the data is centred in the larger window.
  void _clampWorldWindow() {
    final wid = _wxMax - _wxMin;
    final hgt = _wyMax - _wyMin;
    const dataWid = Panview1Demo._dataXmax - Panview1Demo._dataXmin;
    const dataHgt = Panview1Demo._dataYmax - Panview1Demo._dataYmin;

    // Enforce minimum window size.
    if (wid < Panview1Demo._minWindowSize || hgt < Panview1Demo._minWindowSize) {
      final clampedWid = wid.clamp(Panview1Demo._minWindowSize, wid);
      final clampedHgt = hgt.clamp(Panview1Demo._minWindowSize, hgt);
      final xMid = (_wxMax + _wxMin) / 2;
      final yMid = (_wyMax + _wyMin) / 2;
      _wxMin = xMid - clampedWid / 2;
      _wxMax = xMid + clampedWid / 2;
      _wyMin = yMid - clampedHgt / 2;
      _wyMax = yMid + clampedHgt / 2;
    }

    // When zoomed out (window >= data), centre the data.
    if (wid >= dataWid) {
      const dataCx = (Panview1Demo._dataXmax + Panview1Demo._dataXmin) / 2;
      _wxMin = dataCx - wid / 2;
      _wxMax = dataCx + wid / 2;
    } else {
      // Zoomed in: keep window inside data bounds.
      if (_wxMin < Panview1Demo._dataXmin) {
        _wxMax += Panview1Demo._dataXmin - _wxMin;
        _wxMin = Panview1Demo._dataXmin;
      }
      if (_wxMax > Panview1Demo._dataXmax) {
        _wxMin += Panview1Demo._dataXmax - _wxMax;
        _wxMax = Panview1Demo._dataXmax;
      }
    }

    if (hgt >= dataHgt) {
      const dataCy = (Panview1Demo._dataYmax + Panview1Demo._dataYmin) / 2;
      _wyMin = dataCy - hgt / 2;
      _wyMax = dataCy + hgt / 2;
    } else {
      if (_wyMin < Panview1Demo._dataYmin) {
        _wyMax += Panview1Demo._dataYmin - _wyMin;
        _wyMin = Panview1Demo._dataYmin;
      }
      if (_wyMax > Panview1Demo._dataYmax) {
        _wyMin += Panview1Demo._dataYmax - _wyMax;
        _wyMax = Panview1Demo._dataYmax;
      }
    }
  }
}

class _PanviewPainter extends CustomPainter {
  final double wxMin;
  final double wxMax;
  final double wyMin;
  final double wyMax;

  _PanviewPainter({
    required this.wxMin,
    required this.wxMax,
    required this.wyMin,
    required this.wyMax,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Clip to the viewport area.
    canvas.clipRect(Offset.zero & size);

    // Build world-to-screen mappers. Y is inverted (world Y up, screen Y down).
    final viewport = WorldViewport(Rect.fromLTRB(wxMin, wyMin, wxMax, wyMax));
    final xMapper = viewport.xMapper(size);
    final yMapper = viewport.yMapper(size);

    _drawGrid(canvas, xMapper, yMapper);
    _drawSmiley(canvas, xMapper, yMapper);
  }

  /// Converts world coordinates to screen offset.
  Offset _toScreen(RangeMapper xMapper, RangeMapper yMapper, double wx, double wy) =>
      Offset(xMapper.map(wx), yMapper.map(wy));

  /// Converts a world-space radius to screen pixels (using X axis scale).
  double _toScreenRadius(RangeMapper xMapper, double worldRadius) =>
      (worldRadius / (wxMax - wxMin)) * (xMapper.outputMax - xMapper.outputMin);

  void _drawGrid(Canvas canvas, RangeMapper xMapper, RangeMapper yMapper) {
    final paint = Paint()
      ..color = Panview1Demo._gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = Panview1Demo._gridStrokeWidth;

    // Vertical grid lines.
    var x = Panview1Demo._dataXmin + Panview1Demo._gridSpacing;
    while (x < Panview1Demo._dataXmax) {
      final sx = xMapper.map(x);
      canvas.drawLine(
        Offset(sx, yMapper.map(Panview1Demo._dataYmin)),
        Offset(sx, yMapper.map(Panview1Demo._dataYmax)),
        paint,
      );
      x += Panview1Demo._gridSpacing;
    }

    // Horizontal grid lines.
    var y = Panview1Demo._dataYmin + Panview1Demo._gridSpacing;
    while (y < Panview1Demo._dataYmax) {
      final sy = yMapper.map(y);
      canvas.drawLine(
        Offset(xMapper.map(Panview1Demo._dataXmin), sy),
        Offset(xMapper.map(Panview1Demo._dataXmax), sy),
        paint,
      );
      y += Panview1Demo._gridSpacing;
    }
  }

  void _drawSmiley(Canvas canvas, RangeMapper xMapper, RangeMapper yMapper) {
    final outlinePaint = Paint()
      ..color = Panview1Demo._outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = Panview1Demo._outlineStrokeWidth;

    // Head (filled yellow circle).
    _drawFilledEllipse(
      canvas, xMapper, yMapper,
      Panview1Demo._headCentre.dx, Panview1Demo._headCentre.dy,
      Panview1Demo._headRadius, Panview1Demo._headRadius,
      Panview1Demo._headColor,
    );
    _drawEllipseOutline(
      canvas, xMapper, yMapper,
      Panview1Demo._headCentre.dx, Panview1Demo._headCentre.dy,
      Panview1Demo._headRadius, Panview1Demo._headRadius,
      outlinePaint,
    );

    // Nose (green ellipse).
    _drawFilledEllipse(
      canvas, xMapper, yMapper,
      Panview1Demo._headCentre.dx, Panview1Demo._noseCentreY,
      Panview1Demo._noseRadiusX, Panview1Demo._noseRadiusY,
      Panview1Demo._noseColor,
    );
    _drawEllipseOutline(
      canvas, xMapper, yMapper,
      Panview1Demo._headCentre.dx, Panview1Demo._noseCentreY,
      Panview1Demo._noseRadiusX, Panview1Demo._noseRadiusY,
      outlinePaint,
    );

    // Eye whites.
    for (final eyeX in [Panview1Demo._leftEyeX, Panview1Demo._rightEyeX]) {
      _drawFilledEllipse(
        canvas, xMapper, yMapper,
        eyeX, Panview1Demo._eyeY,
        Panview1Demo._eyeWhiteRadiusX, Panview1Demo._eyeWhiteRadiusY,
        Panview1Demo._eyeWhiteColor,
      );
      _drawEllipseOutline(
        canvas, xMapper, yMapper,
        eyeX, Panview1Demo._eyeY,
        Panview1Demo._eyeWhiteRadiusX, Panview1Demo._eyeWhiteRadiusY,
        outlinePaint,
      );
    }

    // Pupils.
    for (final pupilX in [Panview1Demo._leftPupilX, Panview1Demo._rightPupilX]) {
      _drawFilledEllipse(
        canvas, xMapper, yMapper,
        pupilX, Panview1Demo._eyeY,
        Panview1Demo._pupilRadiusX, Panview1Demo._pupilRadiusY,
        Panview1Demo._pupilColor,
      );
    }

    // Smile arc.
    _drawArc(
      canvas, xMapper, yMapper,
      Panview1Demo._headCentre.dx, Panview1Demo._headCentre.dy,
      Panview1Demo._smileRadius, Panview1Demo._smileRadius,
      Panview1Demo._smileStartAngle, Panview1Demo._smileSweepAngle,
      outlinePaint,
    );
  }

  /// Draws a filled ellipse in world coordinates.
  void _drawFilledEllipse(
    Canvas canvas,
    RangeMapper xMapper,
    RangeMapper yMapper,
    double cx,
    double cy,
    double rx,
    double ry,
    Color color,
  ) {
    final centre = _toScreen(xMapper, yMapper, cx, cy);
    final screenRx = _toScreenRadius(xMapper, rx);
    final screenRy = _toScreenRadius(xMapper, ry);
    final rect = Rect.fromCenter(
      center: centre,
      width: screenRx * 2,
      height: screenRy * 2,
    );
    canvas.drawOval(rect, Paint()..color = color);
  }

  /// Draws an ellipse outline in world coordinates.
  void _drawEllipseOutline(
    Canvas canvas,
    RangeMapper xMapper,
    RangeMapper yMapper,
    double cx,
    double cy,
    double rx,
    double ry,
    Paint paint,
  ) {
    final centre = _toScreen(xMapper, yMapper, cx, cy);
    final screenRx = _toScreenRadius(xMapper, rx);
    final screenRy = _toScreenRadius(xMapper, ry);
    final rect = Rect.fromCenter(
      center: centre,
      width: screenRx * 2,
      height: screenRy * 2,
    );
    canvas.drawOval(rect, paint);
  }

  /// Draws an arc in world coordinates.
  void _drawArc(
    Canvas canvas,
    RangeMapper xMapper,
    RangeMapper yMapper,
    double cx,
    double cy,
    double rx,
    double ry,
    double startAngle,
    double sweepAngle,
    Paint paint,
  ) {
    final centre = _toScreen(xMapper, yMapper, cx, cy);
    final screenRx = _toScreenRadius(xMapper, rx);
    final screenRy = _toScreenRadius(xMapper, ry);
    final rect = Rect.fromCenter(
      center: centre,
      width: screenRx * 2,
      height: screenRy * 2,
    );
    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
  }

  @override
  bool shouldRepaint(covariant _PanviewPainter oldDelegate) =>
      oldDelegate.wxMin != wxMin ||
      oldDelegate.wxMax != wxMax ||
      oldDelegate.wyMin != wyMin ||
      oldDelegate.wyMax != wyMax;
}
