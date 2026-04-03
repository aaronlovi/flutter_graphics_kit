import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../widgets/labeled_image_box.dart';

/// Replicates vb_reference/Ch7/Shrink.frm — draws a starburst pattern at full
/// size, then displays it shrunk to half dimensions, demonstrating image
/// downscaling via Flutter's RawImage fit modes.
class ShrinkDemo extends StatefulWidget {
  static const _numLines = 40;
  static const _outerRadiusRatio = 0.45;
  static const _innerRadiusRatio = 0.10;
  static const _fullSize = 240.0;
  static const _halfSize = _fullSize / 2;
  static const _strokeWidth = 1.0;
  static const _backgroundColor = Color(0xFFFFFFFF);
  static const _lineColor = Color(0xFF000000);

  const ShrinkDemo({super.key});

  @override
  State<ShrinkDemo> createState() => _ShrinkDemoState();
}

class _ShrinkDemoState extends State<ShrinkDemo> {
  ui.Image? _starburstImage;

  @override
  void initState() {
    super.initState();
    _renderStarburst();
  }

  @override
  void dispose() {
    _starburstImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Shrink'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'A starburst is drawn at full size and then shrunk to half size, '
          'demonstrating image downscaling.',
        ),
        const SizedBox(height: 16),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original (${ShrinkDemo._fullSize.toInt()}×'
            '${ShrinkDemo._fullSize.toInt()})',
        image: _starburstImage,
        size: ShrinkDemo._fullSize,
      ),
      const SizedBox(width: 24),
      LabeledImageBox(
        label: 'Shrunk (${ShrinkDemo._halfSize.toInt()}×'
            '${ShrinkDemo._halfSize.toInt()})',
        image: _starburstImage,
        size: ShrinkDemo._halfSize,
      ),
    ],
  );

  Future<void> _renderStarburst() async {
    final size = ShrinkDemo._fullSize;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // White background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size, size),
      Paint()..color = ShrinkDemo._backgroundColor,
    );

    final paint = Paint()
      ..color = ShrinkDemo._lineColor
      ..strokeWidth = ShrinkDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    final xmid = size / 2;
    final ymid = size / 2;
    final r1 = size * ShrinkDemo._outerRadiusRatio;
    final r2 = size * ShrinkDemo._innerRadiusRatio;
    final dtheta = 2 * pi / ShrinkDemo._numLines;

    for (var i = 0; i < ShrinkDemo._numLines; i++) {
      final theta = i * dtheta;
      final x1 = xmid + r1 * cos(theta);
      final y1 = ymid + r1 * sin(theta);
      final x2 = xmid + r2 * cos(theta);
      final y2 = ymid + r2 * sin(theta);
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _starburstImage?.dispose();
      _starburstImage = image;
    });
  }
}
