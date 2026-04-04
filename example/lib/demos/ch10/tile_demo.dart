import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Replicates vb_reference/Ch10/Tile.frm — demonstrates tiling a canvas with
/// a repeating pattern image. The user selects from a palette of procedurally
/// generated tile patterns and the chosen tile fills the display canvas.
class TileDemo extends StatefulWidget {
  static const _canvasSize = 300.0;
  static const _tilePaletteColumns = 4;
  static const _thumbnailSize = 48.0;
  static const _thumbnailBorderWidth = 2.0;
  static const _paletteSpacing = 12.0;

  const TileDemo({super.key});

  @override
  State<TileDemo> createState() => _TileDemoState();
}

class _TileDemoState extends State<TileDemo> {
  final List<ui.Image> _tileImages = [];
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _generateTiles();
  }

  @override
  void dispose() {
    for (final image in _tileImages) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  Future<void> _generateTiles() async {
    final generators = <Future<ui.Image> Function()>[
      () => _generateCheckerTile(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      () => _generateCheckerTile(const Color(0xFFFF0000), const Color(0xFF0000FF)),
      () => _generateCheckerTile(const Color(0xFF00AA00), const Color(0xFFFFFF00)),
      () => _generateCheckerTile(const Color(0xFF8800CC), const Color(0xFFFFCC00)),
      () => _generateStripeTile(const Color(0xFF000000), const Color(0xFFFFFFFF), vertical: true),
      () => _generateStripeTile(const Color(0xFFFF0000), const Color(0xFF00FF00), vertical: false),
      () => _generateStripeTile(const Color(0xFF0000FF), const Color(0xFFFFFF00), vertical: true),
      () => _generateStripeTile(const Color(0xFFFF00FF), const Color(0xFF00FFFF), vertical: false),
      () => _generateDiagonalTile(const Color(0xFF000000), const Color(0xFFCCCCCC)),
      () => _generateDiagonalTile(const Color(0xFF0000FF), const Color(0xFFFFFFFF)),
      () => _generateDotTile(const Color(0xFFFF0000), const Color(0xFFFFFFFF)),
      () => _generateDotTile(const Color(0xFF000000), const Color(0xFF00FF00)),
      () => _generateDiamondTile(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      () => _generateDiamondTile(const Color(0xFFFF6600), const Color(0xFF003366)),
      () => _generateBrickTile(const Color(0xFFCC4400), const Color(0xFFFFCC88)),
      () => _generateCrossTile(const Color(0xFF000000), const Color(0xFFFFFFFF)),
    ];

    final images = <ui.Image>[];
    for (final generator in generators) {
      final image = await generator();
      if (!mounted) {
        image.dispose();
        for (final prev in images) {
          prev.dispose();
        }
        return;
      }
      images.add(image);
    }

    setState(() {
      _tileImages.addAll(images);
    });
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 10: Tiling - Tile'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTilePalette(),
        const SizedBox(width: 16),
        _buildTiledCanvas(),
      ],
    ),
  );

  Widget _buildTilePalette() => SizedBox(
    width: (TileDemo._thumbnailSize + TileDemo._thumbnailBorderWidth * 2) *
        TileDemo._tilePaletteColumns +
        TileDemo._paletteSpacing * (TileDemo._tilePaletteColumns - 1),
    child: Wrap(
      spacing: TileDemo._paletteSpacing,
      runSpacing: TileDemo._paletteSpacing,
      children: [
        for (var i = 0; i < _tileImages.length; i++) _buildThumbnail(i),
      ],
    ),
  );

  Widget _buildThumbnail(int index) {
    final isSelected = index == _selectedIndex;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        width: TileDemo._thumbnailSize + TileDemo._thumbnailBorderWidth * 2,
        height: TileDemo._thumbnailSize + TileDemo._thumbnailBorderWidth * 2,
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey,
            width: TileDemo._thumbnailBorderWidth,
          ),
        ),
        child: RawImage(
          image: _tileImages[index],
          fit: BoxFit.fill,
          filterQuality: FilterQuality.none,
        ),
      ),
    );
  }

  Widget _buildTiledCanvas() {
    if (_tileImages.isEmpty) {
      return const SizedBox(
        width: TileDemo._canvasSize,
        height: TileDemo._canvasSize,
      );
    }
    return ClipRect(
      child: SizedBox(
        width: TileDemo._canvasSize,
        height: TileDemo._canvasSize,
        child: CustomPaint(
          size: const Size(TileDemo._canvasSize, TileDemo._canvasSize),
          painter: _TilePainter(tile: _tileImages[_selectedIndex]),
        ),
      ),
    );
  }
}

class _TilePainter extends CustomPainter {
  final ui.Image tile;

  _TilePainter({required this.tile});

  @override
  void paint(Canvas canvas, Size size) {
    final tileWidth = tile.width.toDouble();
    final tileHeight = tile.height.toDouble();
    final cols = (size.width / tileWidth).ceil();
    final rows = (size.height / tileHeight).ceil();

    final paint = Paint()..filterQuality = FilterQuality.none;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        canvas.drawImage(
          tile,
          Offset(c * tileWidth, r * tileHeight),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TilePainter oldDelegate) =>
      tile != oldDelegate.tile;
}

// ---------------------------------------------------------------------------
// Tile pattern generators — each creates a small ui.Image tile.
// ---------------------------------------------------------------------------

const _checkerTileSize = 16;
const _stripeTileSize = 16;
const _stripeWidth = 4;
const _diagonalTileSize = 16;
const _dotTileSize = 16;
const _dotRadius = 3.0;
const _diamondTileSize = 16;
const _brickTileWidth = 24;
const _brickTileHeight = 12;
const _brickMortarWidth = 2;
const _crossTileSize = 16;
const _crossArmWidth = 2;
const _tileStrokeWidth = 1.0;

Future<ui.Image> _generateCheckerTile(Color c1, Color c2) async {
  final half = _checkerTileSize ~/ 2;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final p1 = Paint()..color = c1;
  final p2 = Paint()..color = c2;
  final s = _checkerTileSize.toDouble();
  final h = half.toDouble();

  canvas.drawRect(Rect.fromLTWH(0, 0, h, h), p1);
  canvas.drawRect(Rect.fromLTWH(h, 0, h, h), p2);
  canvas.drawRect(Rect.fromLTWH(0, h, h, h), p2);
  canvas.drawRect(Rect.fromLTWH(h, h, h, h), p1);

  final picture = recorder.endRecording();
  final image = await picture.toImage(s.toInt(), s.toInt());
  picture.dispose();
  return image;
}

Future<ui.Image> _generateStripeTile(
  Color c1,
  Color c2, {
  required bool vertical,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = _stripeTileSize.toDouble();

  canvas.drawRect(Rect.fromLTWH(0, 0, size, size), Paint()..color = c2);

  final paint = Paint()..color = c1;
  final stripeW = _stripeWidth.toDouble();
  if (vertical) {
    canvas.drawRect(Rect.fromLTWH(0, 0, stripeW, size), paint);
  } else {
    canvas.drawRect(Rect.fromLTWH(0, 0, size, stripeW), paint);
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(size.toInt(), size.toInt());
  picture.dispose();
  return image;
}

Future<ui.Image> _generateDiagonalTile(Color fg, Color bg) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = _diagonalTileSize.toDouble();

  canvas.drawRect(Rect.fromLTWH(0, 0, size, size), Paint()..color = bg);

  final paint = Paint()
    ..color = fg
    ..strokeWidth = _tileStrokeWidth
    ..style = PaintingStyle.stroke;
  canvas.drawLine(Offset(0, size), Offset(size, 0), paint);
  canvas.drawLine(Offset.zero, Offset(size, size), paint);

  final picture = recorder.endRecording();
  final image = await picture.toImage(size.toInt(), size.toInt());
  picture.dispose();
  return image;
}

Future<ui.Image> _generateDotTile(Color dotColor, Color bg) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = _dotTileSize.toDouble();
  final center = size / 2;

  canvas.drawRect(Rect.fromLTWH(0, 0, size, size), Paint()..color = bg);
  canvas.drawCircle(Offset(center, center), _dotRadius, Paint()..color = dotColor);

  final picture = recorder.endRecording();
  final image = await picture.toImage(size.toInt(), size.toInt());
  picture.dispose();
  return image;
}

Future<ui.Image> _generateDiamondTile(Color fg, Color bg) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = _diamondTileSize.toDouble();
  final half = size / 2;

  canvas.drawRect(Rect.fromLTWH(0, 0, size, size), Paint()..color = bg);

  final path = Path()
    ..moveTo(half, 0)
    ..lineTo(size, half)
    ..lineTo(half, size)
    ..lineTo(0, half)
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..color = fg
      ..style = PaintingStyle.stroke
      ..strokeWidth = _tileStrokeWidth,
  );

  final picture = recorder.endRecording();
  final image = await picture.toImage(size.toInt(), size.toInt());
  picture.dispose();
  return image;
}

Future<ui.Image> _generateBrickTile(Color brick, Color mortar) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final w = _brickTileWidth.toDouble();
  final h = _brickTileHeight.toDouble();

  canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = mortar);

  final paint = Paint()..color = brick;
  final mw = _brickMortarWidth.toDouble();
  final halfW = w / 2;
  final halfH = h / 2;

  // Top brick
  canvas.drawRect(Rect.fromLTWH(mw, mw, halfW - mw, halfH - mw), paint);
  canvas.drawRect(Rect.fromLTWH(halfW + mw, mw, halfW - mw * 2, halfH - mw), paint);

  // Bottom brick offset by half
  final quarterW = w / 4;
  canvas.drawRect(Rect.fromLTWH(0, halfH + mw, quarterW, halfH - mw * 2), paint);
  canvas.drawRect(
    Rect.fromLTWH(quarterW + mw, halfH + mw, halfW - mw, halfH - mw * 2),
    paint,
  );
  canvas.drawRect(
    Rect.fromLTWH(quarterW + halfW + mw, halfH + mw, quarterW - mw, halfH - mw * 2),
    paint,
  );

  final picture = recorder.endRecording();
  final image = await picture.toImage(w.toInt(), h.toInt());
  picture.dispose();
  return image;
}

Future<ui.Image> _generateCrossTile(Color fg, Color bg) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = _crossTileSize.toDouble();
  final half = size / 2;
  final armHalf = _crossArmWidth / 2;

  canvas.drawRect(Rect.fromLTWH(0, 0, size, size), Paint()..color = bg);

  final paint = Paint()..color = fg;
  canvas.drawRect(Rect.fromLTWH(half - armHalf, 0, armHalf * 2, size), paint);
  canvas.drawRect(Rect.fromLTWH(0, half - armHalf, size, armHalf * 2), paint);

  final picture = recorder.endRecording();
  final image = await picture.toImage(size.toInt(), size.toInt());
  picture.dispose();
  return image;
}
