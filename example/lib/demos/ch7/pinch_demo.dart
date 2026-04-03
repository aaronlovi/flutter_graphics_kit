import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';

/// Replicates vb_reference/Ch7/Pinch.frm — applies a radial pinch warp to an
/// image: clicking a point squeezes pixels toward it using a squared-distance
/// mapping, with bilinear interpolation for smooth results.
class PinchDemo extends StatefulWidget {
  static const _imageSize = 240.0;
  static const _shapeCount = 14;
  static const _minRadius = 12.0;
  static const _maxRadius = 40.0;
  static const _hitPointFontSize = 13.0;

  const PinchDemo({super.key});

  @override
  State<PinchDemo> createState() => _PinchDemoState();
}

class _PinchDemoState extends State<PinchDemo> {
  ui.Image? _sourceImage;
  ui.Image? _resultImage;
  Uint8List? _sourcePixels;
  Offset? _hitPoint;

  @override
  void initState() {
    super.initState();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    _resultImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Pinch'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [
      TextButton(
        onPressed: _regenerate,
        child: const Text('Regenerate', style: TextStyle(color: Colors.black)),
      ),
    ],
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Click anywhere on the original image to apply a pinch warp '
          'toward that point. Pixels are squeezed inward using a squared-'
          'distance mapping with bilinear interpolation.',
        ),
        const SizedBox(height: 16),
        _buildImagesRow(),
        const SizedBox(height: 8),
        if (_hitPoint != null)
          Text(
            'Pinch centre: (${_hitPoint!.dx.toStringAsFixed(1)}, '
            '${_hitPoint!.dy.toStringAsFixed(1)})',
            style: const TextStyle(fontSize: PinchDemo._hitPointFontSize),
          ),
      ],
    ),
  );

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original (tap to pinch)',
        size: PinchDemo._imageSize,
        child: _buildInteractiveSource(),
      ),
      const SizedBox(width: 24),
      LabeledImageBox(
        label: 'Pinched',
        image: _resultImage,
        size: PinchDemo._imageSize,
      ),
    ],
  );

  Widget _buildInteractiveSource() {
    final source = _sourceImage;
    if (source == null) return const SizedBox.shrink();
    return GestureDetector(
      onTapDown: (details) => _onTap(details.localPosition),
      child: RawImage(image: source, fit: BoxFit.contain),
    );
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: PinchDemo._imageSize,
      shapeCount: PinchDemo._shapeCount,
      minRadius: PinchDemo._minRadius,
      maxRadius: PinchDemo._maxRadius,
    );
    if (!mounted) {
      image.dispose();
      return;
    }

    final byteData = await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _sourceImage?.dispose();
      _resultImage?.dispose();
      _sourceImage = image;
      _resultImage = null;
      _hitPoint = null;
      _sourcePixels = byteData!.buffer.asUint8List();
    });
  }

  void _onTap(Offset localPosition) {
    final source = _sourceImage;
    final pixels = _sourcePixels;
    if (source == null || pixels == null) return;

    final imgW = source.width.toDouble();
    final imgH = source.height.toDouble();

    // Map tap position from widget coordinates to image pixel coordinates.
    final scaleX = imgW / PinchDemo._imageSize;
    final scaleY = imgH / PinchDemo._imageSize;
    final hitX = localPosition.dx * scaleX;
    final hitY = localPosition.dy * scaleY;

    setState(() => _hitPoint = Offset(hitX, hitY));
    _applyPinch(pixels, source.width, source.height, hitX, hitY);
  }

  Future<void> _applyPinch(
    Uint8List srcPixels,
    int width,
    int height,
    double hitX,
    double hitY,
  ) async {
    final dx = hitX > width / 2 ? hitX : width - hitX;
    final dy = hitY > height / 2 ? hitY : height - hitY;
    final rMax = sqrt(dx * dx + dy * dy);

    final warped = applyFisheyeWarp(srcPixels, width, height, hitX, hitY, rMax);
    final resultImage = await imageFromBytes(warped, width, height);
    if (!mounted) {
      resultImage.dispose();
      return;
    }

    setState(() {
      _resultImage?.dispose();
      _resultImage = resultImage;
    });
  }

  Future<void> _regenerate() async {
    setState(() {
      _sourceImage?.dispose();
      _resultImage?.dispose();
      _sourceImage = null;
      _resultImage = null;
      _sourcePixels = null;
      _hitPoint = null;
    });
    await _generateSourceImage();
  }
}
