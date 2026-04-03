import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';

/// Replicates vb_reference/Ch7/Stretch2.frm — demonstrates bilinear
/// interpolation for image upscaling. Takes progressively smaller centre crops
/// (1/4, 1/8, and 1/16 of the original dimensions) and stretches each back to
/// the full display size using per-pixel bilinear interpolation, producing
/// smoother results than nearest-neighbor stretching.
class Stretch2Demo extends StatefulWidget {
  static const _imageSize = 200.0;
  static const _shapeCount = 14;
  static const _minRadius = 12.0;
  static const _maxRadius = 40.0;
  static const _scaleFactor0 = 4.0;
  static const _scaleFactor1 = 8.0;
  static const _scaleFactor2 = 16.0;

  const Stretch2Demo({super.key});

  @override
  State<Stretch2Demo> createState() => _Stretch2DemoState();
}

class _Stretch2DemoState extends State<Stretch2Demo> {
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
    title: const Text('Chapter 7: Image Processing - Stretch (Bilinear)'),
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
          'the original dimensions) and stretches it back to full size using '
          'bilinear interpolation, blending the four nearest source pixels to '
          'produce a smoother result than nearest-neighbor upscaling.',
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
        size: Stretch2Demo._imageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: '×${Stretch2Demo._scaleFactor0.toInt()} zoom — bilinear',
        image: _result0,
        size: Stretch2Demo._imageSize,
      ),
    ],
  );

  Widget _buildBottomRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: '×${Stretch2Demo._scaleFactor1.toInt()} zoom — bilinear',
        image: _result1,
        size: Stretch2Demo._imageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: '×${Stretch2Demo._scaleFactor2.toInt()} zoom — bilinear',
        image: _result2,
        size: Stretch2Demo._imageSize,
      ),
    ],
  );

  Future<void> _generateImages() async {
    final source = await generateRandomShapesImage(
      size: Stretch2Demo._imageSize,
      shapeCount: Stretch2Demo._shapeCount,
      minRadius: Stretch2Demo._minRadius,
      maxRadius: Stretch2Demo._maxRadius,
    );

    if (!mounted) {
      source.dispose();
      return;
    }

    final r0 = await _stretchBilinear(source, Stretch2Demo._scaleFactor0);
    if (!mounted) {
      source.dispose();
      r0.dispose();
      return;
    }

    final r1 = await _stretchBilinear(source, Stretch2Demo._scaleFactor1);
    if (!mounted) {
      source.dispose();
      r0.dispose();
      r1.dispose();
      return;
    }

    final r2 = await _stretchBilinear(source, Stretch2Demo._scaleFactor2);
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

  /// Stretches a centred crop of [source] (of size 1/[scaleFactor] each
  /// dimension) to fill the full output size using bilinear interpolation.
  Future<ui.Image> _stretchBilinear(
    ui.Image source,
    double scaleFactor,
  ) async {
    final srcW = source.width;
    final srcH = source.height;
    final byteData = await source.toByteData(format: ui.ImageByteFormat.rawRgba);
    final srcPixels = byteData!.buffer.asUint8List();

    final cropW = ((srcW - 1) / scaleFactor).round();
    final cropH = ((srcH - 1) / scaleFactor).round();
    final x0 = ((srcW - cropW) / 2).round();
    final y0 = ((srcH - cropH) / 2).round();

    final cropPixels = _extractCrop(srcPixels, srcW, x0, y0, cropW, cropH);
    final enlarged = bilinearEnlarge(cropPixels, cropW, cropH, srcW, srcH);
    return imageFromBytes(enlarged, srcW, srcH);
  }

  /// Extracts a rectangular sub-region from an RGBA8888 pixel buffer.
  static Uint8List _extractCrop(
    Uint8List pixels,
    int srcW,
    int x0,
    int y0,
    int cropW,
    int cropH,
  ) {
    const stride = 4;
    final crop = Uint8List(cropW * cropH * stride);
    for (var y = 0; y < cropH; y++) {
      for (var x = 0; x < cropW; x++) {
        final srcIdx = ((y0 + y) * srcW + (x0 + x)) * stride;
        final dstIdx = (y * cropW + x) * stride;
        crop[dstIdx] = pixels[srcIdx];
        crop[dstIdx + 1] = pixels[srcIdx + 1];
        crop[dstIdx + 2] = pixels[srcIdx + 2];
        crop[dstIdx + 3] = pixels[srcIdx + 3];
      }
    }
    return crop;
  }
}
