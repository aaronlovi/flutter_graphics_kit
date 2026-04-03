import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';

/// Replicates vb_reference/Ch7/Stretch.frm — demonstrates image upscaling by
/// taking progressively smaller centre crops of a source image (1/4, 1/8, and
/// 1/16 of the original area) and stretching each crop to fill the full display
/// size, showing the pixelation/blur introduced by successive magnification.
class StretchDemo extends StatefulWidget {
  static const _imageSize = 200.0;
  static const _shapeCount = 14;
  static const _minRadius = 12.0;
  static const _maxRadius = 40.0;
  static const _scaleFactor0 = 4.0;
  static const _scaleFactor1 = 8.0;
  static const _scaleFactor2 = 16.0;

  const StretchDemo({super.key});

  @override
  State<StretchDemo> createState() => _StretchDemoState();
}

class _StretchDemoState extends State<StretchDemo> {
  ui.Image? _original;
  ui.Image? _result0;
  ui.Image? _result1;
  ui.Image? _result2;

  @override
  void initState() {
    super.initState();
    _generateImages();
  }

  @override
  void dispose() {
    _original?.dispose();
    _result0?.dispose();
    _result1?.dispose();
    _result2?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Stretch'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'The original image is shown at full size. Each subsequent panel '
          'takes a progressively smaller centre crop (1/4, 1/8, and 1/16 of '
          'the original dimensions) and stretches it to fill the same display '
          'size, demonstrating the upscaling magnification effect.',
        ),
        const SizedBox(height: 16),
        _buildTopRow(),
        const SizedBox(height: 16),
        _buildBottomRow(),
      ],
    ),
  );

  Widget _buildTopRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original',
        image: _original,
        size: StretchDemo._imageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: '×${StretchDemo._scaleFactor0.toInt()} zoom (centre 1/4)',
        image: _result0,
        size: StretchDemo._imageSize,
      ),
    ],
  );

  Widget _buildBottomRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: '×${StretchDemo._scaleFactor1.toInt()} zoom (centre 1/8)',
        image: _result1,
        size: StretchDemo._imageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: '×${StretchDemo._scaleFactor2.toInt()} zoom (centre 1/16)',
        image: _result2,
        size: StretchDemo._imageSize,
      ),
    ],
  );

  Future<void> _generateImages() async {
    final source = await generateRandomShapesImage(
      size: StretchDemo._imageSize,
      shapeCount: StretchDemo._shapeCount,
      minRadius: StretchDemo._minRadius,
      maxRadius: StretchDemo._maxRadius,
    );

    if (!mounted) {
      source.dispose();
      return;
    }

    final r0 = await _stretchCentreCrop(source, StretchDemo._scaleFactor0);
    if (!mounted) {
      source.dispose();
      r0.dispose();
      return;
    }

    final r1 = await _stretchCentreCrop(source, StretchDemo._scaleFactor1);
    if (!mounted) {
      source.dispose();
      r0.dispose();
      r1.dispose();
      return;
    }

    final r2 = await _stretchCentreCrop(source, StretchDemo._scaleFactor2);
    if (!mounted) {
      source.dispose();
      r0.dispose();
      r1.dispose();
      r2.dispose();
      return;
    }

    setState(() {
      _original?.dispose();
      _result0?.dispose();
      _result1?.dispose();
      _result2?.dispose();
      _original = source;
      _result0 = r0;
      _result1 = r1;
      _result2 = r2;
    });
  }

  /// Creates a [ui.Image] of the same size as [source] by extracting a centred
  /// crop of size 1/[scaleFactor] and stretching it to fill the full output.
  Future<ui.Image> _stretchCentreCrop(
    ui.Image source,
    double scaleFactor,
  ) async {
    final srcW = source.width.toDouble();
    final srcH = source.height.toDouble();
    final cropW = srcW / scaleFactor;
    final cropH = srcH / scaleFactor;
    final cropX = (srcW - cropW) / 2;
    final cropY = (srcH - cropH) / 2;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawImageRect(
      source,
      Rect.fromLTWH(cropX, cropY, cropW, cropH),
      Rect.fromLTWH(0, 0, srcW, srcH),
      Paint()..filterQuality = FilterQuality.none,
    );

    final picture = recorder.endRecording();
    return picture.toImage(source.width, source.height);
  }
}
