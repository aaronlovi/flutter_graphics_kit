import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';

/// Replicates vb_reference/Ch2/Flood.frm — draws the word "FLOOD" using
/// polygon outlines, then lets you click to flood fill any region with a
/// random color.
class FloodDemo extends StatefulWidget {
  static const _canvasWidth = 320;
  static const _canvasHeight = 260;
  static const _outlineStrokeWidth = 2.0;
  static const _fillTolerance = 0;

  const FloodDemo({super.key});

  @override
  State<FloodDemo> createState() => _FloodDemoState();
}

class _FloodDemoState extends State<FloodDemo> {
  ui.Image? _image;
  Uint8List? _pixels;

  @override
  void initState() {
    super.initState();
    _generateInitialImage();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 2: Drawing - Flood Fill'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildResetButton()],
  );

  Widget _buildResetButton() => IconButton(
    icon: const Icon(Icons.restart_alt),
    tooltip: 'Reset',
    onPressed: _generateInitialImage,
  );

  Widget _buildBody() => Center(
    child: _image != null
        ? LayoutBuilder(builder: _buildScaledCanvas)
        : const CircularProgressIndicator(),
  );

  Widget _buildScaledCanvas(BuildContext context, BoxConstraints constraints) {
    final canvasW = FloodDemo._canvasWidth.toDouble();
    final canvasH = FloodDemo._canvasHeight.toDouble();
    final aspect = canvasW / canvasH;

    // Fit within available space while maintaining aspect ratio.
    double displayW, displayH;
    if (constraints.maxWidth / constraints.maxHeight > aspect) {
      displayH = constraints.maxHeight;
      displayW = displayH * aspect;
    } else {
      displayW = constraints.maxWidth;
      displayH = displayW / aspect;
    }

    final scaleX = canvasW / displayW;
    final scaleY = canvasH / displayH;

    return GestureDetector(
      onTapDown: (details) => _onTapDown(details, scaleX, scaleY),
      child: SizedBox(
        width: displayW,
        height: displayH,
        child: FittedBox(
          child: SizedBox(
            width: canvasW,
            height: canvasH,
            child: CustomPaint(
              painter: _FloodPainter(image: _image!),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _generateInitialImage() async {
    final w = FloodDemo._canvasWidth;
    final h = FloodDemo._canvasHeight;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // White background.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..color = Colors.white,
    );

    // Draw "FLOOD" letter outlines.
    final strokePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = FloodDemo._outlineStrokeWidth
      ..isAntiAlias = false;

    for (final letter in _floodLetters) {
      final path = Path();
      for (var i = 0; i < letter.length; i++) {
        if (i == 0) {
          path.moveTo(letter[i].dx, letter[i].dy);
        } else {
          path.lineTo(letter[i].dx, letter[i].dy);
        }
      }
      path.close();
      canvas.drawPath(path, strokePaint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);

    if (mounted) {
      setState(() {
        _image?.dispose();
        _image = image;
        _pixels = byteData!.buffer.asUint8List().sublist(0);
      });
    }
  }

  Future<void> _onTapDown(
    TapDownDetails details,
    double scaleX,
    double scaleY,
  ) async {
    if (_pixels == null) return;

    final x = (details.localPosition.dx * scaleX).round();
    final y = (details.localPosition.dy * scaleY).round();
    final w = FloodDemo._canvasWidth;
    final h = FloodDemo._canvasHeight;

    if (x < 0 || x >= w || y < 0 || y >= h) return;

    final color = randomColor();
    final fillColorInt = color.toARGB32();

    floodFill(
      _pixels!,
      width: w,
      height: h,
      startX: x,
      startY: y,
      fillColor: fillColorInt,
      tolerance: FloodDemo._fillTolerance,
    );

    final image = await imageFromBytes(_pixels!, w, h);
    if (mounted) {
      setState(() {
        _image?.dispose();
        _image = image;
      });
    }
  }

}

class _FloodPainter extends CustomPainter {
  final ui.Image image;

  _FloodPainter({required this.image});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImage(
      image,
      Offset.zero,
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(covariant _FloodPainter oldDelegate) =>
      oldDelegate.image != image;
}

// Letter outlines for "FLOOD" — polygon points adapted from VB source.
// Each list is a closed polygon forming part of a letter.
const _floodLetters = <List<Offset>>[
  // F
  [
    Offset(25, 248), Offset(16, 163), Offset(71, 152), Offset(65, 171),
    Offset(32, 173), Offset(35, 190), Offset(59, 186), Offset(62, 206),
    Offset(38, 210), Offset(46, 243),
  ],
  // L
  [
    Offset(83, 169), Offset(82, 239), Offset(126, 241), Offset(127, 214),
    Offset(96, 222), Offset(105, 166),
  ],
  // O (outer)
  [
    Offset(153, 168), Offset(144, 185), Offset(143, 212), Offset(156, 236),
    Offset(175, 241), Offset(190, 222), Offset(192, 186), Offset(177, 165),
  ],
  // O (inner hole)
  [
    Offset(166, 182), Offset(155, 198), Offset(164, 221), Offset(176, 219),
    Offset(179, 195),
  ],
  // O (outer)
  [
    Offset(213, 165), Offset(206, 184), Offset(204, 215), Offset(219, 235),
    Offset(237, 236), Offset(248, 211), Offset(246, 176), Offset(231, 164),
  ],
  // O (inner hole)
  [
    Offset(225, 175), Offset(217, 192), Offset(219, 215), Offset(230, 220),
    Offset(239, 198), Offset(234, 182),
  ],
  // D (outer)
  [
    Offset(262, 166), Offset(264, 236), Offset(287, 238), Offset(303, 227),
    Offset(310, 201), Offset(303, 174), Offset(282, 160),
  ],
  // D (inner hole)
  [
    Offset(280, 182), Offset(279, 217), Offset(291, 213), Offset(295, 197),
    Offset(290, 184),
  ],
  // Star decoration
  [
    Offset(158, 32), Offset(142, 63), Offset(105, 57), Offset(131, 91),
    Offset(121, 127), Offset(160, 101), Offset(200, 124), Offset(190, 81),
    Offset(213, 49), Offset(174, 58),
  ],
];
