import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'quadtree_support.dart';
import 'world_viewport.dart';

/// Replicates vb_reference/Ch12/Hexes2.frm — demonstrates quadtree spatial
/// indexing for efficient hit-testing and viewport culling of 2500 hexagons.
/// The VB6 version uses a quadtree to store hex objects and supports pan/zoom
/// with scroll bars and rubber-band zoom. This Flutter version implements the
/// same quadtree with pan, zoom (scroll wheel and pinch), and tap-to-highlight.
class Hexes2Demo extends StatefulWidget {
  const Hexes2Demo({super.key});

  static const _title = 'Chapter 12: Spatial Data Structures - Hexes (Quadtree)';

  /// Grid dimensions for hex placement.
  static const _numRows = 50;
  static const _numCols = 50;

  /// Radius of each hexagon in world coordinates.
  static const _hexRadius = 0.4;

  /// Spacing between hex centres (world units).
  static const _hexSpacing = 2.0;

  /// Margin factor around the data bounds (10% on each side).
  static const _marginFactor = 0.1;

  /// Maximum objects per quadtree leaf before subdivision.
  static const _maxLeafObjects = 100;

  /// Number of sides for a hexagon.
  static const _hexSides = 6;

  /// Zoom factor per scroll-wheel tick or button press.
  static const _zoomStep = 1.5;

  /// Minimum visible world width/height.
  static const _minVisibleExtent = 5.0;

  /// Stroke width for normal hexagons.
  static const _hexStrokeWidth = 1.0;

  /// Stroke width for highlighted hexagon.
  static const _highlightStrokeWidth = 2.0;

  /// Stroke width for quadtree boundary lines.
  static const _qtreeBoundaryStrokeWidth = 0.5;

  /// Font size for the info label.
  static const _infoFontSize = 13.0;

  /// Opacity for quadtree boundary lines.
  static const _qtreeBoundaryOpacity = 0.25;

  /// Angle offset for hex vertex computation (pi/6 = 30 degrees).
  static const _hexAngleOffset = pi / 6;

  /// Color for the canvas background.
  static const _backgroundColor = Color(0xFFFFFFFF);

  /// Color for normal (unselected) hexagons.
  static const _normalHexColor = Color(0xFF000000);

  /// Color for highlighted hexagon stroke.
  static const _highlightColor = Color(0xFFF44336);

  /// Color for highlighted hexagon fill.
  static const _highlightFillColor = Color(0x33F44336);

  /// Sentinel value for no hex selected.
  static const _noSelection = -1;

  /// Start angle for hex vertices (top vertex at pi/2).
  static const _hexStartAngle = pi / 2;

  @override
  State<Hexes2Demo> createState() => _Hexes2DemoState();
}

class _Hexes2DemoState extends State<Hexes2Demo> {
  late QuadTree<_HexObject> _qtree;
  late Rect _dataBounds;

  /// Current visible world-coordinate window.
  late double _wxMin;
  late double _wxMax;
  late double _wyMin;
  late double _wyMax;

  /// Index of the currently highlighted hex, or -1 if none.
  int _selectedIndex = Hexes2Demo._noSelection;

  /// Whether to draw quadtree subdivision boundaries.
  bool _showBoundaries = true;

  @override
  void initState() {
    super.initState();
    _buildHexGrid();
    _resetView();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(Hexes2Demo._title)),
        body: Column(
          children: [
            _buildToolbar(),
            Expanded(child: _buildCanvas()),
          ],
        ),
      );

  // -- Private UI builders --------------------------------------------------

  Widget _buildToolbar() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.zoom_in),
              tooltip: 'Zoom in',
              onPressed: () => _zoom(Hexes2Demo._zoomStep),
            ),
            IconButton(
              icon: const Icon(Icons.zoom_out),
              tooltip: 'Zoom out',
              onPressed: () => _zoom(1 / Hexes2Demo._zoomStep),
            ),
            IconButton(
              icon: const Icon(Icons.fit_screen),
              tooltip: 'Reset view',
              onPressed: () => setState(_resetView),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  value: _showBoundaries,
                  onChanged: (v) => setState(() => _showBoundaries = v!),
                ),
                const Text('Show quadtree boundaries'),
              ],
            ),
            Text(
              _selectedIndex != Hexes2Demo._noSelection
                  ? 'Selected hex ${_selectedIndex + 1}'
                  : 'Tap a hex to select',
              style: const TextStyle(fontSize: Hexes2Demo._infoFontSize),
            ),
          ],
        ),
      );

  Widget _buildCanvas() => LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          return GestureDetector(
            onTapDown: (details) => _handleTap(details.localPosition, size),
            onScaleStart: _handleScaleStart,
            onScaleUpdate: (details) => _handleScaleUpdate(details, size),
            child: Listener(
              onPointerSignal: (event) => _handlePointerSignal(event, size),
              child: CustomPaint(
                size: size,
                painter: _HexesPainter(
                  qtree: _qtree,
                  wxMin: _wxMin,
                  wxMax: _wxMax,
                  wyMin: _wyMin,
                  wyMax: _wyMax,
                  selectedIndex: _selectedIndex,
                  showBoundaries: _showBoundaries,
                ),
              ),
            ),
          );
        },
      );

  // -- Data setup -----------------------------------------------------------

  void _buildHexGrid() {
    final worldWidth =
        Hexes2Demo._hexSpacing * Hexes2Demo._numCols + Hexes2Demo._hexSpacing;
    final worldHeight =
        Hexes2Demo._hexSpacing * Hexes2Demo._numRows + Hexes2Demo._hexSpacing;
    final mx = Hexes2Demo._marginFactor * worldWidth;
    final my = Hexes2Demo._marginFactor * worldHeight;

    _dataBounds = Rect.fromLTRB(
      -mx,
      -my,
      worldWidth + mx,
      worldHeight + my,
    );

    _qtree = QuadTree<_HexObject>(
      bounds: _dataBounds,
      maxPerLeaf: Hexes2Demo._maxLeafObjects,
    );

    var index = 0;
    for (var row = 0; row < Hexes2Demo._numRows; row++) {
      for (var col = 0; col < Hexes2Demo._numCols; col++) {
        final cx = col * Hexes2Demo._hexSpacing;
        final cy = row * Hexes2Demo._hexSpacing;
        _qtree.add(_HexObject(
          cx: cx,
          cy: cy,
          radius: Hexes2Demo._hexRadius,
          index: index,
        ));
        index++;
      }
    }
  }

  void _resetView() {
    _wxMin = _dataBounds.left;
    _wxMax = _dataBounds.right;
    _wyMin = _dataBounds.top;
    _wyMax = _dataBounds.bottom;
  }

  // -- Interaction ----------------------------------------------------------

  void _handleTap(Offset local, Size size) {
    final viewport = WorldViewport(Rect.fromLTRB(_wxMin, _wyMin, _wxMax, _wyMax));
    final hit = _qtree.objectAt(viewport.screenToWorld(local, size, flipY: false));
    setState(() {
      _selectedIndex = hit?.index ?? Hexes2Demo._noSelection;
    });
  }

  Offset? _panStart;
  double? _scaleStart;

  void _handleScaleStart(ScaleStartDetails details) {
    _panStart = Offset(_wxMin, _wyMin);
    _scaleStart = _wxMax - _wxMin;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details, Size size) {
    if (_panStart == null || _scaleStart == null) return;

    if (details.scale != 1.0) {
      // Pinch zoom.
      final factor = 1.0 / details.scale;
      final newWidth = _scaleStart! * factor;
      final newHeight =
          newWidth * (_wyMax - _wyMin) / (_wxMax - _wxMin);
      final midX = (_wxMax + _wxMin) / 2;
      final midY = (_wyMax + _wyMin) / 2;
      setState(() {
        _wxMin = midX - newWidth / 2;
        _wxMax = midX + newWidth / 2;
        _wyMin = midY - newHeight / 2;
        _wyMax = midY + newHeight / 2;
        _clampView();
      });
    } else {
      // Pan.
      final dx =
          details.focalPointDelta.dx / size.width * (_wxMax - _wxMin);
      final dy =
          details.focalPointDelta.dy / size.height * (_wyMax - _wyMin);
      setState(() {
        _wxMin -= dx;
        _wxMax -= dx;
        _wyMin -= dy;
        _wyMax -= dy;
        _clampView();
      });
    }
  }

  void _handlePointerSignal(PointerSignalEvent event, Size size) {
    if (event is! PointerScrollEvent) return;
    final factor =
        event.scrollDelta.dy > 0 ? 1 / Hexes2Demo._zoomStep : Hexes2Demo._zoomStep;
    _zoom(factor);
  }

  void _zoom(double factor) {
    final wWidth = _wxMax - _wxMin;
    final wHeight = _wyMax - _wyMin;
    final newWidth = wWidth / factor;
    final newHeight = wHeight / factor;

    if (newWidth < Hexes2Demo._minVisibleExtent ||
        newHeight < Hexes2Demo._minVisibleExtent) {
      return;
    }

    final midX = (_wxMax + _wxMin) / 2;
    final midY = (_wyMax + _wyMin) / 2;
    setState(() {
      _wxMin = midX - newWidth / 2;
      _wxMax = midX + newWidth / 2;
      _wyMin = midY - newHeight / 2;
      _wyMax = midY + newHeight / 2;
      _clampView();
    });
  }

  void _clampView() {
    final wWidth = _wxMax - _wxMin;
    final wHeight = _wyMax - _wyMin;

    if (wWidth < Hexes2Demo._minVisibleExtent) {
      final mid = (_wxMax + _wxMin) / 2;
      _wxMin = mid - Hexes2Demo._minVisibleExtent / 2;
      _wxMax = mid + Hexes2Demo._minVisibleExtent / 2;
    }
    if (wHeight < Hexes2Demo._minVisibleExtent) {
      final mid = (_wyMax + _wyMin) / 2;
      _wyMin = mid - Hexes2Demo._minVisibleExtent / 2;
      _wyMax = mid + Hexes2Demo._minVisibleExtent / 2;
    }

    // Keep within data bounds when possible.
    if (_wxMax - _wxMin <= _dataBounds.width) {
      if (_wxMin < _dataBounds.left) {
        _wxMax += _dataBounds.left - _wxMin;
        _wxMin = _dataBounds.left;
      }
      if (_wxMax > _dataBounds.right) {
        _wxMin += _dataBounds.right - _wxMax;
        _wxMax = _dataBounds.right;
      }
    }
    if (_wyMax - _wyMin <= _dataBounds.height) {
      if (_wyMin < _dataBounds.top) {
        _wyMax += _dataBounds.top - _wyMin;
        _wyMin = _dataBounds.top;
      }
      if (_wyMax > _dataBounds.bottom) {
        _wyMin += _dataBounds.bottom - _wyMax;
        _wyMax = _dataBounds.bottom;
      }
    }
  }
}

// -- Quadtree data structures -----------------------------------------------

/// A single hexagon in world coordinates.
class _HexObject implements SpatialObject {
  final double cx;
  final double cy;
  final double radius;
  final int index;

  const _HexObject({
    required this.cx,
    required this.cy,
    required this.radius,
    required this.index,
  });

  @override
  Rect get bounds {
    final dx = radius * cos(Hexes2Demo._hexAngleOffset);
    return Rect.fromLTRB(cx - dx, cy - radius, cx + dx, cy + radius);
  }

  @override
  bool containsPoint(Offset point) {
    final dx = (point.dx - cx).abs();
    final dy = (point.dy - cy).abs();
    if (dy > radius) return false;
    final halfWidth = radius * cos(Hexes2Demo._hexAngleOffset);
    if (dx > halfWidth) return false;
    return dx / halfWidth + dy / radius <= 1.0;
  }
}

// -- Painter ----------------------------------------------------------------

class _HexesPainter extends CustomPainter {
  final QuadTree<_HexObject> qtree;
  final double wxMin, wxMax, wyMin, wyMax;
  final int selectedIndex;
  final bool showBoundaries;

  const _HexesPainter({
    required this.qtree,
    required this.wxMin,
    required this.wxMax,
    required this.wyMin,
    required this.wyMax,
    required this.selectedIndex,
    required this.showBoundaries,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // White background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Hexes2Demo._backgroundColor,
    );

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final visibleRegion = Rect.fromLTRB(wxMin, wyMin, wxMax, wyMax);
    final viewport = WorldViewport(visibleRegion);

    // Draw quadtree boundaries.
    if (showBoundaries) {
      _drawBoundaries(canvas, size, visibleRegion);
    }

    // Collect and draw visible hexes.
    final visibleHexes = <_HexObject>[];
    qtree.collectVisible(visibleHexes, visibleRegion);

    final normalPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Hexes2Demo._hexStrokeWidth
      ..color = Hexes2Demo._normalHexColor;

    final highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Hexes2Demo._highlightStrokeWidth
      ..color = Hexes2Demo._highlightColor;

    final highlightFill = Paint()
      ..style = PaintingStyle.fill
      ..color = Hexes2Demo._highlightFillColor;

    for (final hex in visibleHexes) {
      final screenCenter = viewport.worldToScreen(
        Offset(hex.cx, hex.cy),
        size,
        flipY: false,
      );
      final screenRadius = viewport.radiusToScreenX(hex.radius, size);
      final path = regularPolygonPath(
        screenCenter,
        screenRadius,
        Hexes2Demo._hexSides,
        startAngle: Hexes2Demo._hexStartAngle,
      );

      if (hex.index == selectedIndex) {
        canvas.drawPath(path, highlightFill);
        canvas.drawPath(path, highlightPaint);
      } else {
        canvas.drawPath(path, normalPaint);
      }
    }

    canvas.restore();
  }

  void _drawBoundaries(Canvas canvas, Size size, Rect visibleRegion) {
    final boundaries = <Rect>[];
    qtree.collectBoundaries(boundaries, visibleRegion);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Hexes2Demo._qtreeBoundaryStrokeWidth
      ..color = Hexes2Demo._highlightColor
          .withValues(alpha: Hexes2Demo._qtreeBoundaryOpacity);

    for (final b in boundaries) {
      final viewport = WorldViewport(Rect.fromLTRB(wxMin, wyMin, wxMax, wyMax));
      final topLeft = viewport.worldToScreen(
        Offset(b.left, b.top),
        size,
        flipY: false,
      );
      final bottomRight = viewport.worldToScreen(
        Offset(b.right, b.bottom),
        size,
        flipY: false,
      );
      canvas.drawRect(
        Rect.fromPoints(topLeft, bottomRight),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HexesPainter oldDelegate) =>
      wxMin != oldDelegate.wxMin ||
      wxMax != oldDelegate.wxMax ||
      wyMin != oldDelegate.wyMin ||
      wyMax != oldDelegate.wyMax ||
      selectedIndex != oldDelegate.selectedIndex ||
      showBoundaries != oldDelegate.showBoundaries;
}
