import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch10/TileHex.frm — tiles a canvas with hexagonal
/// patterns using staggered row offsets. The VB6 version uses mask-based
/// compositing with preloaded bitmaps; this Flutter version draws hexagonal
/// tiles procedurally and tiles them across the canvas with the same
/// offset-based interlocking layout.
class TileHexDemo extends StatefulWidget {
  const TileHexDemo({super.key});

  /// Available tile patterns with their layout offsets.
  /// Each pattern defines:
  /// - [colDx]: horizontal spacing between tiles in the same row
  /// - [rowDx]: horizontal offset for alternating rows
  /// - [rowDy]: vertical spacing between rows
  /// - [tileWidth], [tileHeight]: tile dimensions
  static const _patterns = [
    _HexPattern(
      name: 'Large Hex',
      colDx: 108,
      rowDx: 54,
      rowDy: 31,
      tileWidth: 74,
      tileHeight: 65,
    ),
    _HexPattern(
      name: 'Small Hex',
      colDx: 72,
      rowDx: 35,
      rowDy: 20,
      tileWidth: 49,
      tileHeight: 43,
    ),
    _HexPattern(
      name: 'Brick Hex',
      colDx: 72,
      rowDx: 35,
      rowDy: 20,
      tileWidth: 49,
      tileHeight: 43,
    ),
    _HexPattern(
      name: 'Star Hex',
      colDx: 72,
      rowDx: 35,
      rowDy: 20,
      tileWidth: 49,
      tileHeight: 43,
    ),
    _HexPattern(
      name: 'Diamond',
      colDx: 46,
      rowDx: 23,
      rowDy: 13,
      tileWidth: 31,
      tileHeight: 27,
    ),
    _HexPattern(
      name: 'Flower Hex',
      colDx: 108,
      rowDx: 54,
      rowDy: 31,
      tileWidth: 74,
      tileHeight: 65,
    ),
  ];

  static const _fillColor1 = Color(0xFF4CAF50);
  static const _fillColor2 = Color(0xFF2196F3);
  static const _fillColor3 = Color(0xFFFFC107);
  static const _fillColor4 = Color(0xFFE91E63);
  static const _fillColor5 = Color(0xFF9C27B0);
  static const _fillColor6 = Color(0xFFFF5722);
  static const _outlineColor = Color(0xFF333333);
  static const _backgroundColor = Color(0xFFF5F5F5);
  static const _outlineStrokeWidth = 1.0;
  static const _starInnerRadiusRatio = 0.4;
  static const _starPoints = 6;
  static const _flowerPetalCount = 6;
  static const _flowerPetalRadiusRatio = 0.35;
  static const _flowerCentreRadiusRatio = 0.25;
  static const _diamondInsetRatio = 0.15;

  @override
  State<TileHexDemo> createState() => _TileHexDemoState();
}

class _HexPattern {
  final String name;
  final int colDx;
  final int rowDx;
  final int rowDy;
  final int tileWidth;
  final int tileHeight;

  const _HexPattern({
    required this.name,
    required this.colDx,
    required this.rowDx,
    required this.rowDy,
    required this.tileWidth,
    required this.tileHeight,
  });
}

class _TileHexDemoState extends State<TileHexDemo> {
  int _selectedPattern = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 10: Recursion - Hex Tiling'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPatternSelector(),
        const SizedBox(width: 16),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildPatternSelector() => CompactRadioGroup<int>(
    label: 'Tile Pattern',
    value: _selectedPattern,
    items: List.generate(TileHexDemo._patterns.length, (i) => i),
    nameOf: (i) => TileHexDemo._patterns[i].name,
    onChanged: (i) => setState(() => _selectedPattern = i),
  );

  Widget _buildCanvas() => ClipRect(
    child: CustomPaint(
      painter: _HexTilePainter(
        patternIndex: _selectedPattern,
        pattern: TileHexDemo._patterns[_selectedPattern],
      ),
      size: Size.infinite,
    ),
  );
}

class _HexTilePainter extends CustomPainter {
  final int patternIndex;
  final _HexPattern pattern;

  _HexTilePainter({required this.patternIndex, required this.pattern});

  @override
  void paint(Canvas canvas, Size size) {
    // Fill background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = TileHexDemo._backgroundColor,
    );

    final colDx = pattern.colDx.toDouble();
    final rowDx = pattern.rowDx.toDouble();
    final rowDy = pattern.rowDy.toDouble();
    final tileW = pattern.tileWidth.toDouble();
    final tileH = pattern.tileHeight.toDouble();

    // Start above and to the left of the visible area to ensure full coverage.
    var y = -tileH;
    final startX1 = -tileW;
    final startX2 = startX1 + rowDx;
    var useFirst = true;

    while (y <= size.height) {
      var x = useFirst ? startX1 : startX2;
      while (x <= size.width) {
        _drawTile(canvas, x, y, tileW, tileH);
        x += colDx;
      }
      useFirst = !useFirst;
      y += rowDy;
    }
  }

  void _drawTile(Canvas canvas, double x, double y, double w, double h) {
    switch (patternIndex) {
      case 0:
        _drawLargeHex(canvas, x, y, w, h);
      case 1:
        _drawSmallHex(canvas, x, y, w, h);
      case 2:
        _drawBrickHex(canvas, x, y, w, h);
      case 3:
        _drawStarHex(canvas, x, y, w, h);
      case 4:
        _drawDiamond(canvas, x, y, w, h);
      case 5:
        _drawFlowerHex(canvas, x, y, w, h);
    }
  }

  /// Draws a flat-topped hexagon filled with a solid color.
  void _drawLargeHex(Canvas canvas, double x, double y, double w, double h) {
    final path = _hexPath(x, y, w, h);
    canvas.drawPath(path, Paint()..color = TileHexDemo._fillColor1);
    _strokePath(canvas, path);
  }

  /// Draws a smaller hex with a contrasting fill.
  void _drawSmallHex(Canvas canvas, double x, double y, double w, double h) {
    final path = _hexPath(x, y, w, h);
    canvas.drawPath(path, Paint()..color = TileHexDemo._fillColor2);
    _strokePath(canvas, path);
  }

  /// Draws a hex with an inner concentric hex to create a brick-like effect.
  void _drawBrickHex(Canvas canvas, double x, double y, double w, double h) {
    final outer = _hexPath(x, y, w, h);
    canvas.drawPath(outer, Paint()..color = TileHexDemo._fillColor3);
    _strokePath(canvas, outer);

    final insetFraction = TileHexDemo._diamondInsetRatio;
    final innerW = w * (1.0 - 2 * insetFraction);
    final innerH = h * (1.0 - 2 * insetFraction);
    final innerX = x + w * insetFraction;
    final innerY = y + h * insetFraction;
    final inner = _hexPath(innerX, innerY, innerW, innerH);
    canvas.drawPath(inner, Paint()..color = TileHexDemo._fillColor4);
    _strokePath(canvas, inner);
  }

  /// Draws a six-pointed star inscribed in the hex bounds.
  void _drawStarHex(Canvas canvas, double x, double y, double w, double h) {
    final outer = _hexPath(x, y, w, h);
    canvas.drawPath(outer, Paint()..color = TileHexDemo._fillColor5);

    final cx = x + w / 2;
    final cy = y + h / 2;
    final outerR = min(w, h) / 2;
    final innerR = outerR * TileHexDemo._starInnerRadiusRatio;
    final starPath = _starPath(
      cx,
      cy,
      outerR,
      innerR,
      TileHexDemo._starPoints,
    );
    canvas.drawPath(starPath, Paint()..color = TileHexDemo._fillColor3);
    _strokePath(canvas, outer);
    _strokePath(canvas, starPath);
  }

  /// Draws a diamond shape within the tile bounds.
  void _drawDiamond(Canvas canvas, double x, double y, double w, double h) {
    final cx = x + w / 2;
    final cy = y + h / 2;
    final path = Path()
      ..moveTo(cx, y)
      ..lineTo(x + w, cy)
      ..lineTo(cx, y + h)
      ..lineTo(x, cy)
      ..close();
    canvas.drawPath(path, Paint()..color = TileHexDemo._fillColor6);
    _strokePath(canvas, path);
  }

  /// Draws a hex with petal shapes radiating from the centre.
  void _drawFlowerHex(Canvas canvas, double x, double y, double w, double h) {
    final outer = _hexPath(x, y, w, h);
    canvas.drawPath(outer, Paint()..color = TileHexDemo._fillColor1);

    final cx = x + w / 2;
    final cy = y + h / 2;
    final petalR = min(w, h) * TileHexDemo._flowerPetalRadiusRatio;
    final centreR = min(w, h) * TileHexDemo._flowerCentreRadiusRatio;
    final petalDist = min(w, h) / 2 - petalR;

    final petalPaint = Paint()..color = TileHexDemo._fillColor3;
    for (var i = 0; i < TileHexDemo._flowerPetalCount; i++) {
      final angle = i * 2 * pi / TileHexDemo._flowerPetalCount - pi / 2;
      final px = cx + cos(angle) * petalDist;
      final py = cy + sin(angle) * petalDist;
      canvas.drawOval(
        Rect.fromCircle(center: Offset(px, py), radius: petalR),
        petalPaint,
      );
    }

    canvas.drawCircle(Offset(cx, cy), centreR, Paint()..color = TileHexDemo._fillColor4);
    _strokePath(canvas, outer);
  }

  /// Creates a flat-topped hexagon path at the given position.
  Path _hexPath(double x, double y, double w, double h) {
    final cx = x + w / 2;
    final cy = y + h / 2;
    final rx = w / 2;
    final ry = h / 2;
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = i * pi / 3; // flat-topped hexagon
      final px = cx + rx * cos(angle);
      final py = cy + ry * sin(angle);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    return path;
  }

  /// Creates a star polygon path with the given number of points.
  Path _starPath(
    double cx,
    double cy,
    double outerR,
    double innerR,
    int points,
  ) {
    final path = Path();
    final totalVertices = points * 2;
    for (var i = 0; i < totalVertices; i++) {
      final angle = i * pi / points - pi / 2;
      final r = i.isEven ? outerR : innerR;
      final px = cx + r * cos(angle);
      final py = cy + r * sin(angle);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    return path;
  }

  void _strokePath(Canvas canvas, Path path) {
    canvas.drawPath(
      path,
      Paint()
        ..color = TileHexDemo._outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = TileHexDemo._outlineStrokeWidth,
    );
  }

  @override
  bool shouldRepaint(covariant _HexTilePainter oldDelegate) =>
      patternIndex != oldDelegate.patternIndex;
}
