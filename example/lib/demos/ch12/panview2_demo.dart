// Replicates vb_reference/Ch12/Panview2.frm — pan-and-zoom viewer with
// rubber-band zoom selection, magnification presets, scroll bar panning,
// and aspect-ratio-preserving world-to-viewport coordinate mapping.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import 'world_viewport.dart';

/// Pan-and-zoom viewer demonstrating world coordinate mapping.
///
/// Draws a smiley face in a 10x10 world coordinate space and allows the user
/// to zoom in via rubber-band selection or magnification presets, then pan
/// around using scroll bars.
class Panview2Demo extends StatefulWidget {
  /// World coordinate bounds.
  static const dataXMin = 0.0;
  static const dataXMax = 10.0;
  static const dataYMin = 0.0;
  static const dataYMax = 10.0;

  /// Minimum allowed world window dimensions.
  static const minWorldSize = 1.0;

  /// Grid line spacing in world units.
  static const gridSpacing = 0.5;

  /// Smiley face geometry (world coordinates).
  static const headCenter = Offset(5, 5);
  static const headRadius = 4.0;
  static const noseCenter = Offset(5, 5.5);
  static const noseRadiusX = 1.0;
  static const noseAspect = 1.5;
  static const leftEyeCenter = Offset(3.5, 4);
  static const rightEyeCenter = Offset(6.5, 4);
  static const eyeRadius = 0.75;
  static const eyeAspect = 1.25;
  static const leftPupilCenter = Offset(3.7, 4);
  static const rightPupilCenter = Offset(6.7, 4);
  static const pupilRadius = 0.5;
  static const pupilAspect = 1.25;
  static const smileCenter = Offset(5, 5);
  static const smileRadius = 2.75;
  static const smileStartAngle = 1.15 * pi;
  static const smileEndAngle = 1.8 * pi;

  /// Colors for the smiley face.
  static const headColor = Color(0xFFFFFF00);
  static const noseColor = Color(0xFF00FF80);
  static const eyeWhiteColor = Color(0xFFFFFFFF);
  static const pupilColor = Color(0xFF000000);

  /// Drawing stroke widths.
  static const smileyStrokeWidth = 2.0;
  static const gridStrokeWidth = 0.5;
  static const rubberBandStrokeWidth = 1.5;

  /// Grid line color.
  static const gridColor = Color(0xFF000000);

  /// Rubber band dash pattern.
  static const rubberBandColor = Color(0xFF333333);

  /// Scroll bar track width/height in logical pixels.
  static const scrollBarExtent = 24.0;

  /// Font size for coordinate display text.
  static const coordFontSize = 11.0;

  /// Decimal places for coordinate display.
  static const coordDecimalPlaces = 2;

  /// Grid line opacity.
  static const gridOpacity = 0.3;

  /// Magnification preset labels and factors.
  static const magOptions = ['Full', '2x', '4x'];
  static const magFactors = [1.0, 2.0, 4.0];

  const Panview2Demo({super.key});

  @override
  State<Panview2Demo> createState() => _Panview2DemoState();
}

class _Panview2DemoState extends State<Panview2Demo> {
  /// Current world window bounds.
  double _wxMin = Panview2Demo.dataXMin;
  double _wxMax = Panview2Demo.dataXMax;
  double _wyMin = Panview2Demo.dataYMin;
  double _wyMax = Panview2Demo.dataYMax;

  /// Rubber-band zoom state.
  bool _isZoomMode = false;
  Offset? _zoomStart;
  Offset? _zoomEnd;

  /// Selected magnification index.
  int _magIndex = 0;

  /// Canvas size stored from the most recent LayoutBuilder pass.
  Size? _lastCanvasSize;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 12: Coordinate Systems - Pan & Zoom'),
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildControls(),
          const SizedBox(height: 8),
          _buildCoordinateDisplay(),
          const SizedBox(height: 8),
          Expanded(child: _buildViewport()),
        ],
      ),
    ),
  );

  Widget _buildControls() => Row(
    children: [
      CompactRadioGroup<int>(
        label: 'Magnification',
        items: List.generate(Panview2Demo.magOptions.length, (i) => i),
        nameOf: (i) => Panview2Demo.magOptions[i],
        value: _magIndex,
        onChanged: _onMagChanged,
      ),
      const SizedBox(width: 16),
      ElevatedButton.icon(
        onPressed: _toggleZoomMode,
        icon: Icon(_isZoomMode ? Icons.close : Icons.zoom_in),
        label: Text(_isZoomMode ? 'Cancel Zoom' : 'Rubber-Band Zoom'),
      ),
    ],
  );

  Widget _buildCoordinateDisplay() => Text(
    'World window: '
    '(${_wxMin.toStringAsFixed(Panview2Demo.coordDecimalPlaces)}, '
    '${_wyMin.toStringAsFixed(Panview2Demo.coordDecimalPlaces)}) to '
    '(${_wxMax.toStringAsFixed(Panview2Demo.coordDecimalPlaces)}, '
    '${_wyMax.toStringAsFixed(Panview2Demo.coordDecimalPlaces)})',
    style: const TextStyle(fontSize: Panview2Demo.coordFontSize),
  );

  Widget _buildViewport() => LayoutBuilder(
    builder: (context, constraints) {
      final viewWidth = constraints.maxWidth;
      final viewHeight = constraints.maxHeight;
      _adjustWorldWindow(viewWidth, viewHeight);

      return Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: _buildCanvas(viewWidth, viewHeight)),
                _buildVerticalScrollBar(viewHeight),
              ],
            ),
          ),
          _buildHorizontalScrollBar(viewWidth),
        ],
      );
    },
  );

  Widget _buildCanvas(double viewWidth, double viewHeight) =>
    ClipRect(
      child: MouseRegion(
        cursor: _isZoomMode
            ? SystemMouseCursors.precise
            : SystemMouseCursors.basic,
        child: GestureDetector(
          onPanStart: _isZoomMode ? _onZoomStart : null,
          onPanUpdate: _isZoomMode ? _onZoomUpdate : null,
          onPanEnd: _isZoomMode ? _onZoomEnd : null,
          child: CustomPaint(
            painter: _PanviewPainter(
              wxMin: _wxMin,
              wxMax: _wxMax,
              wyMin: _wyMin,
              wyMax: _wyMax,
              zoomStart: _zoomStart,
              zoomEnd: _zoomEnd,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );

  Widget _buildVerticalScrollBar(double viewHeight) {
    final worldHeight = _wyMax - _wyMin;
    final totalHeight = Panview2Demo.dataYMax - Panview2Demo.dataYMin;
    if (worldHeight >= totalHeight) return const SizedBox.shrink();

    // Scroll bar value represents _wyMin.
    // Range: dataYMin to (dataYMax - worldHeight).
    final maxScrollValue = totalHeight - worldHeight;
    final currentValue = (_wyMin - Panview2Demo.dataYMin).clamp(0.0, maxScrollValue);

    return SizedBox(
      width: Panview2Demo.scrollBarExtent,
      child: RotatedBox(
        quarterTurns: 1,
        child: Slider(
          value: maxScrollValue - currentValue,
          min: 0,
          max: maxScrollValue,
          onChanged: (value) {
            setState(() {
              _wyMin = Panview2Demo.dataYMin + (maxScrollValue - value);
              _wyMax = _wyMin + worldHeight;
            });
          },
        ),
      ),
    );
  }

  Widget _buildHorizontalScrollBar(double viewWidth) {
    final worldWidth = _wxMax - _wxMin;
    final totalWidth = Panview2Demo.dataXMax - Panview2Demo.dataXMin;
    if (worldWidth >= totalWidth) return const SizedBox.shrink();

    final maxScrollValue = totalWidth - worldWidth;
    final currentValue = (_wxMin - Panview2Demo.dataXMin).clamp(0.0, maxScrollValue);

    return SizedBox(
      height: Panview2Demo.scrollBarExtent,
      child: Slider(
        value: currentValue,
        min: 0,
        max: maxScrollValue,
        onChanged: (value) {
          setState(() {
            _wxMin = Panview2Demo.dataXMin + value;
            _wxMax = _wxMin + worldWidth;
          });
        },
      ),
    );
  }

  void _onMagChanged(int index) {
    setState(() {
      _magIndex = index;
      _isZoomMode = false;
      _zoomStart = null;
      _zoomEnd = null;
      _setScaleFactor(Panview2Demo.magFactors[index]);
    });
  }

  void _toggleZoomMode() {
    setState(() {
      _isZoomMode = !_isZoomMode;
      _zoomStart = null;
      _zoomEnd = null;
    });
  }

  void _onZoomStart(DragStartDetails details) {
    setState(() {
      _zoomStart = details.localPosition;
      _zoomEnd = details.localPosition;
    });
  }

  void _onZoomUpdate(DragUpdateDetails details) {
    setState(() {
      _zoomEnd = details.localPosition;
    });
  }

  void _onZoomEnd(DragEndDetails details) {
    if (_zoomStart == null || _zoomEnd == null) return;
    if (_lastCanvasSize == null) return;

    final start = _zoomStart!;
    final end = _zoomEnd!;
    final canvasSize = _lastCanvasSize!;
    final viewport = WorldViewport(Rect.fromLTRB(_wxMin, _wyMin, _wxMax, _wyMax));
    final worldStart = viewport.screenToWorld(start, canvasSize);
    final worldEnd = viewport.screenToWorld(end, canvasSize);

    setState(() {
      _wxMin = min(worldStart.dx, worldEnd.dx);
      _wxMax = max(worldStart.dx, worldEnd.dx);
      _wyMin = min(worldStart.dy, worldEnd.dy);
      _wyMax = max(worldStart.dy, worldEnd.dy);
      _isZoomMode = false;
      _zoomStart = null;
      _zoomEnd = null;
      _magIndex = -1; // Deselect presets.
    });
  }

  void _setScaleFactor(double factor) {
    if (factor <= 1) {
      _wxMin = Panview2Demo.dataXMin;
      _wxMax = Panview2Demo.dataXMax;
      _wyMin = Panview2Demo.dataYMin;
      _wyMax = Panview2Demo.dataYMax;
      return;
    }

    final invFactor = 1.0 / factor;
    final wid = (_wxMax - _wxMin) * invFactor;
    final hgt = (_wyMax - _wyMin) * invFactor;
    final xMid = (_wxMax + _wxMin) / 2;
    final yMid = (_wyMax + _wyMin) / 2;

    _wxMin = xMid - wid / 2;
    _wxMax = xMid + wid / 2;
    _wyMin = yMid - hgt / 2;
    _wyMax = yMid + hgt / 2;
  }

  /// Adjust world window to maintain aspect ratio, enforce bounds, and
  /// keep the view within the data range. Mirrors the VB6 SetWorldWindow.
  void _adjustWorldWindow(double viewWidth, double viewHeight) {
    if (viewWidth <= 0 || viewHeight <= 0) return;

    var wid = _wxMax - _wxMin;
    var hgt = _wyMax - _wyMin;
    final xMid = (_wxMax + _wxMin) / 2;
    final yMid = (_wyMax + _wyMin) / 2;
    final dataWidth = Panview2Demo.dataXMax - Panview2Demo.dataXMin;
    final dataHeight = Panview2Demo.dataYMax - Panview2Demo.dataYMin;

    // Clamp to min/max size.
    wid = wid.clamp(Panview2Demo.minWorldSize, dataWidth);
    hgt = hgt.clamp(Panview2Demo.minWorldSize, dataHeight);

    // Match viewport aspect ratio.
    final viewAspect = viewHeight / viewWidth;
    final worldAspect = hgt / wid;
    if (worldAspect > viewAspect) {
      wid = hgt / viewAspect;
    } else {
      hgt = wid * viewAspect;
    }

    // Recentre.
    _wxMin = xMid - wid / 2;
    _wxMax = xMid + wid / 2;
    _wyMin = yMid - hgt / 2;
    _wyMax = yMid + hgt / 2;

    // Clamp to data bounds.
    if (wid >= dataWidth) {
      final dataMidX = (Panview2Demo.dataXMax + Panview2Demo.dataXMin) / 2;
      _wxMin = dataMidX - wid / 2;
      _wxMax = dataMidX + wid / 2;
    } else {
      if (_wxMin < Panview2Demo.dataXMin) {
        _wxMax += Panview2Demo.dataXMin - _wxMin;
        _wxMin = Panview2Demo.dataXMin;
      }
      if (_wxMax > Panview2Demo.dataXMax) {
        _wxMin += Panview2Demo.dataXMax - _wxMax;
        _wxMax = Panview2Demo.dataXMax;
      }
    }
    if (hgt >= dataHeight) {
      final dataMidY = (Panview2Demo.dataYMax + Panview2Demo.dataYMin) / 2;
      _wyMin = dataMidY - hgt / 2;
      _wyMax = dataMidY + hgt / 2;
    } else {
      if (_wyMin < Panview2Demo.dataYMin) {
        _wyMax += Panview2Demo.dataYMin - _wyMin;
        _wyMin = Panview2Demo.dataYMin;
      }
      if (_wyMax > Panview2Demo.dataYMax) {
        _wyMin += Panview2Demo.dataYMax - _wyMax;
        _wyMax = Panview2Demo.dataYMax;
      }
    }

    // Store canvas size for zoom coordinate conversion.
    _lastCanvasSize = Size(viewWidth, viewHeight);
  }
}

class _PanviewPainter extends CustomPainter {
  final double wxMin;
  final double wxMax;
  final double wyMin;
  final double wyMax;
  final Offset? zoomStart;
  final Offset? zoomEnd;

  _PanviewPainter({
    required this.wxMin,
    required this.wxMax,
    required this.wyMin,
    required this.wyMax,
    this.zoomStart,
    this.zoomEnd,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );

    // World-to-screen mappers.
    final viewport = WorldViewport(Rect.fromLTRB(wxMin, wyMin, wxMax, wyMax));
    final xMap = viewport.xMapper(size);
    final yMap = viewport.yMapper(size);

    _drawGrid(canvas, size, xMap, yMap);
    _drawSmiley(canvas, xMap, yMap);
    _drawRubberBand(canvas);
  }

  void _drawGrid(Canvas canvas, Size size, RangeMapper xMap, RangeMapper yMap) {
    final paint = Paint()
      ..color = Panview2Demo.gridColor.withValues(alpha: Panview2Demo.gridOpacity)
      ..strokeWidth = Panview2Demo.gridStrokeWidth
      ..style = PaintingStyle.stroke;

    var x = Panview2Demo.dataXMin + Panview2Demo.gridSpacing;
    while (x < Panview2Demo.dataXMax) {
      final sx = xMap.map(x);
      canvas.drawLine(Offset(sx, 0), Offset(sx, size.height), paint);
      x += Panview2Demo.gridSpacing;
    }

    var y = Panview2Demo.dataYMin + Panview2Demo.gridSpacing;
    while (y < Panview2Demo.dataYMax) {
      final sy = yMap.map(y);
      canvas.drawLine(Offset(0, sy), Offset(size.width, sy), paint);
      y += Panview2Demo.gridSpacing;
    }
  }

  void _drawSmiley(Canvas canvas, RangeMapper xMap, RangeMapper yMap) {
    final strokePaint = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = Panview2Demo.smileyStrokeWidth
      ..style = PaintingStyle.stroke;

    // Head.
    _drawFilledEllipse(
      canvas, xMap, yMap,
      Panview2Demo.headCenter,
      Panview2Demo.headRadius, Panview2Demo.headRadius,
      Panview2Demo.headColor,
      strokePaint,
    );

    // Nose (ellipse with aspect ratio).
    _drawFilledEllipse(
      canvas, xMap, yMap,
      Panview2Demo.noseCenter,
      Panview2Demo.noseRadiusX,
      Panview2Demo.noseRadiusX * Panview2Demo.noseAspect,
      Panview2Demo.noseColor,
      strokePaint,
    );

    // Eye whites.
    _drawFilledEllipse(
      canvas, xMap, yMap,
      Panview2Demo.leftEyeCenter,
      Panview2Demo.eyeRadius,
      Panview2Demo.eyeRadius * Panview2Demo.eyeAspect,
      Panview2Demo.eyeWhiteColor,
      strokePaint,
    );
    _drawFilledEllipse(
      canvas, xMap, yMap,
      Panview2Demo.rightEyeCenter,
      Panview2Demo.eyeRadius,
      Panview2Demo.eyeRadius * Panview2Demo.eyeAspect,
      Panview2Demo.eyeWhiteColor,
      strokePaint,
    );

    // Pupils.
    _drawFilledEllipse(
      canvas, xMap, yMap,
      Panview2Demo.leftPupilCenter,
      Panview2Demo.pupilRadius,
      Panview2Demo.pupilRadius * Panview2Demo.pupilAspect,
      Panview2Demo.pupilColor,
      strokePaint,
    );
    _drawFilledEllipse(
      canvas, xMap, yMap,
      Panview2Demo.rightPupilCenter,
      Panview2Demo.pupilRadius,
      Panview2Demo.pupilRadius * Panview2Demo.pupilAspect,
      Panview2Demo.pupilColor,
      strokePaint,
    );

    // Smile arc.
    _drawArc(canvas, xMap, yMap, strokePaint);
  }

  /// Draws a filled ellipse at a world coordinate centre with given radii.
  void _drawFilledEllipse(
    Canvas canvas,
    RangeMapper xMap,
    RangeMapper yMap,
    Offset worldCenter,
    double worldRadiusX,
    double worldRadiusY,
    Color fillColor,
    Paint strokePaint,
  ) {
    final cx = xMap.map(worldCenter.dx);
    final cy = yMap.map(worldCenter.dy);
    final rx = (xMap.map(worldCenter.dx + worldRadiusX) - cx).abs();
    final ry = (yMap.map(worldCenter.dy + worldRadiusY) - cy).abs();

    final rect = Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2);

    canvas.drawOval(rect, Paint()..color = fillColor);
    canvas.drawOval(rect, strokePaint);
  }

  /// Draws the smile arc from the VB6 source.
  void _drawArc(
    Canvas canvas,
    RangeMapper xMap,
    RangeMapper yMap,
    Paint strokePaint,
  ) {
    final cx = xMap.map(Panview2Demo.smileCenter.dx);
    final cy = yMap.map(Panview2Demo.smileCenter.dy);
    final rx = (xMap.map(Panview2Demo.smileCenter.dx + Panview2Demo.smileRadius) - cx).abs();
    final ry = rx; // Smile is a circle, not an ellipse.

    final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: rx * 2,
      height: ry * 2,
    );

    // VB6 angles are counterclockwise from 3 o'clock (standard math).
    // Flutter drawArc expects clockwise from 3 o'clock.
    // VB6: 1.15*PI to 1.8*PI (lower half of circle, counterclockwise).
    // In VB6 with Y-up, these angles trace the bottom smile.
    // In Flutter (Y-down), we need to negate the angles and swap.
    final startAngle = -Panview2Demo.smileEndAngle;
    final sweepAngle = -(Panview2Demo.smileStartAngle - Panview2Demo.smileEndAngle);

    canvas.drawArc(rect, startAngle, sweepAngle, false, strokePaint);
  }

  void _drawRubberBand(Canvas canvas) {
    if (zoomStart == null || zoomEnd == null) return;

    final rect = Rect.fromPoints(zoomStart!, zoomEnd!);
    final path = Path()..addRect(rect);
    final dashedPath = path.dashed(rubberBandDash);

    canvas.drawPath(
      dashedPath,
      Paint()
        ..color = Panview2Demo.rubberBandColor
        ..strokeWidth = Panview2Demo.rubberBandStrokeWidth
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _PanviewPainter oldDelegate) =>
      wxMin != oldDelegate.wxMin ||
      wxMax != oldDelegate.wxMax ||
      wyMin != oldDelegate.wyMin ||
      wyMax != oldDelegate.wyMax ||
      zoomStart != oldDelegate.zoomStart ||
      zoomEnd != oldDelegate.zoomEnd;
}
