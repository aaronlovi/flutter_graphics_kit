import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'world_viewport.dart';

/// Replicates vb_reference/Ch12/Hexes1.frm — a pannable, zoomable grid of
/// hexagons with click-to-highlight. The VB6 version uses GDI region-based
/// hit testing and scroll bars for panning; this Flutter version uses gesture
/// detection for pan/zoom and geometric point-in-polygon for hit testing.
class Hexes1Demo extends StatefulWidget {
  const Hexes1Demo({super.key});

  static const _title = 'Chapter 12: OOP - Hexes';

  /// Number of hexagon rows in the grid.
  static const _numRows = 50;

  /// Number of hexagon columns in the grid.
  static const _numCols = 50;

  /// Radius of each hexagon in world units.
  static const _hexRadius = 0.4;

  /// Spacing between hex centres in world units.
  static const _hexSpacing = 2.0;

  /// Number of sides of a hexagon.
  static const _hexSides = 6;

  /// Start angle for hex vertices (top vertex at pi/2).
  static const _hexStartAngle = pi / 2;

  /// Cosine of pi/6 (30 degrees), used for hex half-width computation.
  static final _hexCos30 = cos(pi / 6);

  /// Margin around the data as a fraction of the data extent.
  static const _marginFraction = 0.1;

  /// Minimum world-window dimension (prevents over-zoom).
  static const _minWorldExtent = 10.0;

  /// Scale multiplier per mouse-wheel notch.
  static const _scrollZoomFactor = 1.1;

  /// Stroke width for normal hexagons.
  static const _normalStrokeWidth = 1.0;

  /// Stroke width for the highlighted hexagon.
  static const _highlightStrokeWidth = 2.5;

  /// Font size for the info text overlay.
  static const _infoFontSize = 13.0;

  /// Background color of the info overlay.
  static const _infoBackgroundOpacity = 0.85;

  /// Border radius for the info bar.
  static const _infoBorderRadius = 4.0;

  /// Sentinel value for no hex selected.
  static const _noSelection = -1;

  @override
  State<Hexes1Demo> createState() => _Hexes1DemoState();
}

class _Hexes1DemoState extends State<Hexes1Demo> {
  /// Index of the currently highlighted hex, or [Hexes1Demo._noSelection] if none.
  int _selectedIndex = Hexes1Demo._noSelection;

  /// Current world-window bounds.
  late double _wxMin;
  late double _wxMax;
  late double _wyMin;
  late double _wyMax;

  /// Full data bounds (with margin).
  late double _dataXMin;
  late double _dataXMax;
  late double _dataYMin;
  late double _dataYMax;

  /// Precomputed hex centre positions (row-major).
  late List<Offset> _hexCentres;

  /// For tracking pan gesture in world coordinates.
  Offset? _panStartWorld;
  double _panStartWxMin = 0;
  double _panStartWyMin = 0;

  @override
  void initState() {
    super.initState();
    _buildHexGrid();
    _resetView();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Hexes1Demo._title)),
    body: Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          _buildToolbar(),
          const SizedBox(height: 4),
          Expanded(child: _buildCanvas()),
        ],
      ),
    ),
  );

  // -- Private build methods --------------------------------------------------

  Widget _buildToolbar() => Row(
    children: [
      Expanded(child: _buildInfoBar()),
      const SizedBox(width: 8),
      IconButton(
        icon: const Icon(Icons.zoom_in),
        tooltip: 'Zoom In',
        onPressed: _zoomIn,
      ),
      IconButton(
        icon: const Icon(Icons.zoom_out),
        tooltip: 'Zoom Out',
        onPressed: _canZoomOut ? _zoomOut : null,
      ),
      IconButton(
        icon: const Icon(Icons.zoom_out_map),
        tooltip: 'Reset View',
        onPressed: () => setState(_resetView),
      ),
    ],
  );

  Widget _buildInfoBar() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.grey.withValues(alpha: Hexes1Demo._infoBackgroundOpacity),
      borderRadius: BorderRadius.circular(Hexes1Demo._infoBorderRadius),
    ),
    child: Text(
      _selectedIndex != Hexes1Demo._noSelection
          ? 'Selected hex ${_selectedIndex + 1} at '
              '(${_hexCentres[_selectedIndex].dx.toStringAsFixed(0)}, '
              '${_hexCentres[_selectedIndex].dy.toStringAsFixed(0)})  |  '
              'Scroll to zoom, drag to pan, tap to select'
          : 'Scroll to zoom, drag to pan, tap to select',
      style: const TextStyle(fontSize: Hexes1Demo._infoFontSize),
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) {
      final size = Size(constraints.maxWidth, constraints.maxHeight);
      return Listener(
        onPointerSignal: (event) {
          if (event is PointerScrollEvent) {
            _onScrollZoom(event, size);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) => _onPanStart(details, size),
          onPanUpdate: (details) => _onPanUpdate(details, size),
          onTapUp: (details) => _onTap(details, size),
          child: CustomPaint(
            size: size,
            painter: _HexGridPainter(
              hexCentres: _hexCentres,
              hexRadius: Hexes1Demo._hexRadius,
              selectedIndex: _selectedIndex,
              wxMin: _wxMin,
              wxMax: _wxMax,
              wyMin: _wyMin,
              wyMax: _wyMax,
            ),
          ),
        ),
      );
    },
  );

  // -- Data setup -------------------------------------------------------------

  void _buildHexGrid() {
    _hexCentres = [];
    for (var row = 0; row < Hexes1Demo._numRows; row++) {
      final y = row * Hexes1Demo._hexSpacing;
      for (var col = 0; col < Hexes1Demo._numCols; col++) {
        final x = col * Hexes1Demo._hexSpacing;
        _hexCentres.add(Offset(x, y));
      }
    }

    final dataWidth =
        Hexes1Demo._hexSpacing * Hexes1Demo._numCols + Hexes1Demo._hexSpacing;
    final dataHeight =
        Hexes1Demo._hexSpacing * Hexes1Demo._numRows + Hexes1Demo._hexSpacing;
    _dataXMin = -Hexes1Demo._marginFraction * dataWidth;
    _dataXMax = (1 + Hexes1Demo._marginFraction) * dataWidth;
    _dataYMin = -Hexes1Demo._marginFraction * dataHeight;
    _dataYMax = (1 + Hexes1Demo._marginFraction) * dataHeight;
  }

  void _resetView() {
    _wxMin = _dataXMin;
    _wxMax = _dataXMax;
    _wyMin = _dataYMin;
    _wyMax = _dataYMax;
  }

  // -- Interaction handlers ---------------------------------------------------

  /// Convert screen coordinates to world coordinates.
  Offset _screenToWorld(Offset screen, Size canvasSize) {
    final viewport = WorldViewport(Rect.fromLTRB(_wxMin, _wyMin, _wxMax, _wyMax));
    return viewport.screenToWorld(screen, canvasSize);
  }

  bool get _canZoomOut =>
      (_wxMax - _wxMin) < (_dataXMax - _dataXMin) ||
      (_wyMax - _wyMin) < (_dataYMax - _dataYMin);

  void _zoomIn() => _zoomCentre(1 / Hexes1Demo._scrollZoomFactor);

  void _zoomOut() => _zoomCentre(Hexes1Demo._scrollZoomFactor);

  void _zoomCentre(double factor) {
    final cx = (_wxMin + _wxMax) / 2;
    final cy = (_wyMin + _wyMax) / 2;
    _applyZoom(factor, cx, cy);
  }

  void _applyZoom(double factor, double focusX, double focusY) {
    final newWidth = (_wxMax - _wxMin) * factor;
    final newHeight = (_wyMax - _wyMin) * factor;

    if (newWidth < Hexes1Demo._minWorldExtent ||
        newHeight < Hexes1Demo._minWorldExtent) {
      return;
    }
    if (newWidth > (_dataXMax - _dataXMin) ||
        newHeight > (_dataYMax - _dataYMin)) {
      return;
    }

    final fx = (focusX - _wxMin) / (_wxMax - _wxMin);
    final fy = (focusY - _wyMin) / (_wyMax - _wyMin);

    setState(() {
      _wxMin = focusX - fx * newWidth;
      _wxMax = _wxMin + newWidth;
      _wyMin = focusY - fy * newHeight;
      _wyMax = _wyMin + newHeight;
      _clampWorldWindow();
    });
  }

  void _onScrollZoom(PointerScrollEvent event, Size size) {
    final worldPoint = _screenToWorld(event.localPosition, size);
    final zoomIn = event.scrollDelta.dy < 0;
    final factor =
        zoomIn ? 1 / Hexes1Demo._scrollZoomFactor : Hexes1Demo._scrollZoomFactor;
    _applyZoom(factor, worldPoint.dx, worldPoint.dy);
  }

  void _onPanStart(DragStartDetails details, Size size) {
    _panStartWorld = _screenToWorld(details.localPosition, size);
    _panStartWxMin = _wxMin;
    _panStartWyMin = _wyMin;
  }

  void _onPanUpdate(DragUpdateDetails details, Size size) {
    if (_panStartWorld == null) return;
    final currentWorld = _screenToWorld(details.localPosition, size);
    final dx = currentWorld.dx - _panStartWorld!.dx;
    final dy = currentWorld.dy - _panStartWorld!.dy;

    setState(() {
      final width = _wxMax - _wxMin;
      final height = _wyMax - _wyMin;
      // We need to invert the delta because moving the mouse right means
      // moving the world window left.
      _wxMin = _panStartWxMin - dx;
      _wxMax = _wxMin + width;
      _wyMin = _panStartWyMin - dy;
      _wyMax = _wyMin + height;
      _clampWorldWindow();
    });
  }

  void _onTap(TapUpDetails details, Size size) {
    final world = _screenToWorld(details.localPosition, size);
    final hitIndex = _findHexAt(world);
    setState(() {
      _selectedIndex = hitIndex;
    });
  }

  /// Find which hex contains the given world-space point, or
  /// [Hexes1Demo._noSelection] if none.
  int _findHexAt(Offset worldPoint) {
    for (var i = 0; i < _hexCentres.length; i++) {
      if (_isInsideHex(worldPoint, _hexCentres[i])) return i;
    }
    return Hexes1Demo._noSelection;
  }

  /// Algebraic point-in-hexagon test for a regular hexagon (flat-top).
  bool _isInsideHex(Offset point, Offset centre) {
    final dx = (point.dx - centre.dx).abs();
    final dy = (point.dy - centre.dy).abs();
    if (dy > Hexes1Demo._hexRadius) return false;
    final halfWidth = Hexes1Demo._hexRadius * Hexes1Demo._hexCos30;
    if (dx > halfWidth) return false;
    return dx / halfWidth + dy / Hexes1Demo._hexRadius <= 1.0;
  }

  /// Clamp the world window so it doesn't go beyond data bounds.
  void _clampWorldWindow() {
    final width = _wxMax - _wxMin;
    final height = _wyMax - _wyMin;

    if (width >= _dataXMax - _dataXMin) {
      final mid = (_dataXMax + _dataXMin) / 2;
      _wxMin = mid - width / 2;
      _wxMax = mid + width / 2;
    } else {
      if (_wxMin < _dataXMin) {
        _wxMin = _dataXMin;
        _wxMax = _wxMin + width;
      }
      if (_wxMax > _dataXMax) {
        _wxMax = _dataXMax;
        _wxMin = _wxMax - width;
      }
    }

    if (height >= _dataYMax - _dataYMin) {
      final mid = (_dataYMax + _dataYMin) / 2;
      _wyMin = mid - height / 2;
      _wyMax = mid + height / 2;
    } else {
      if (_wyMin < _dataYMin) {
        _wyMin = _dataYMin;
        _wyMax = _wyMin + height;
      }
      if (_wyMax > _dataYMax) {
        _wyMax = _dataYMax;
        _wyMin = _wyMax - height;
      }
    }
  }
}

/// Custom painter that draws the hexagonal grid with world-to-screen mapping.
class _HexGridPainter extends CustomPainter {
  final List<Offset> hexCentres;
  final double hexRadius;
  final int selectedIndex;
  final double wxMin;
  final double wxMax;
  final double wyMin;
  final double wyMax;

  _HexGridPainter({
    required this.hexCentres,
    required this.hexRadius,
    required this.selectedIndex,
    required this.wxMin,
    required this.wxMax,
    required this.wyMin,
    required this.wyMax,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);

    final viewport = WorldViewport(Rect.fromLTRB(wxMin, wyMin, wxMax, wyMax));

    final normalPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = Hexes1Demo._normalStrokeWidth;

    final highlightPaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = Hexes1Demo._highlightStrokeWidth;

    for (var i = 0; i < hexCentres.length; i++) {
      final centre = hexCentres[i];

      // Quick frustum cull: skip hexes completely outside the world window.
      if (centre.dx + hexRadius < wxMin ||
          centre.dx - hexRadius > wxMax ||
          centre.dy + hexRadius < wyMin ||
          centre.dy - hexRadius > wyMax) {
        continue;
      }

      final screenCenter = viewport.worldToScreen(centre, size);
      final screenRadius = viewport.radiusToScreenX(hexRadius, size);
      final path = regularPolygonPath(
        screenCenter,
        screenRadius,
        Hexes1Demo._hexSides,
        startAngle: Hexes1Demo._hexStartAngle,
      );
      canvas.drawPath(path, i == selectedIndex ? highlightPaint : normalPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HexGridPainter oldDelegate) =>
      selectedIndex != oldDelegate.selectedIndex ||
      wxMin != oldDelegate.wxMin ||
      wxMax != oldDelegate.wxMax ||
      wyMin != oldDelegate.wyMin ||
      wyMax != oldDelegate.wyMax;
}
