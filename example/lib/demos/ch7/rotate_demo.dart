import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch7/Rotate.frm — rotates an image by an arbitrary
/// angle using inverse mapping with bilinear interpolation. The output canvas
/// expands to fit the full rotated content; out-of-bounds pixels are white.
class RotateDemo extends StatefulWidget {
  static const _imageSize = 180.0;
  static const _angleMin = 0.0;
  static const _angleMax = 360.0;
  static const _angleInitial = 30.0;
  static const _angleDivisions = 360;
  static const _degreesToRadians = pi / 180.0;

  const RotateDemo({super.key});

  @override
  State<RotateDemo> createState() => _RotateDemoState();
}

class _RotateDemoState extends State<RotateDemo> {
  ui.Image? _sourceImage;
  Uint8List? _sourcePixels;
  ui.Image? _rotatedImage;
  double _angleDeg = RotateDemo._angleInitial;

  @override
  void initState() {
    super.initState();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    _rotatedImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Rotate'),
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
        _buildAngleSlider(),
        const SizedBox(height: 16),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildAngleSlider() => SliderControl(
    label: 'Angle',
    value: _angleDeg,
    min: RotateDemo._angleMin,
    max: RotateDemo._angleMax,
    divisions: RotateDemo._angleDivisions,
    displayValue: '${_angleDeg.round()}°',
    onChanged: _onAngleChanged,
  );

  Widget _buildImagesRow() {
    final outSize = _rotatedOutputSize;
    final labelW = outSize?.width ?? RotateDemo._imageSize;
    final labelH = outSize?.height ?? RotateDemo._imageSize;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LabeledImageBox(
          label: 'Original',
          image: _sourceImage,
          size: RotateDemo._imageSize,
        ),
        const SizedBox(width: 24),
        LabeledImageBox(
          label: 'Rotated (${labelW.toInt()}×${labelH.toInt()})',
          image: _rotatedImage,
          size: RotateDemo._imageSize,
        ),
      ],
    );
  }

  Size? get _rotatedOutputSize {
    final img = _rotatedImage;
    if (img == null) return null;
    return Size(img.width.toDouble(), img.height.toDouble());
  }

  void _onAngleChanged(double value) {
    setState(() => _angleDeg = value);
    _applyRotation();
  }

  void _regenerate() {
    _sourceImage?.dispose();
    _rotatedImage?.dispose();
    setState(() {
      _sourceImage = null;
      _rotatedImage = null;
      _sourcePixels = null;
    });
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(size: RotateDemo._imageSize);
    if (!mounted) return;

    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) return;

    setState(() {
      _sourceImage = image;
      _sourcePixels = byteData!.buffer.asUint8List();
    });

    _applyRotation();
  }

  Future<void> _applyRotation() async {
    final pixels = _sourcePixels;
    final source = _sourceImage;
    if (pixels == null || source == null) return;

    final angleRad = _angleDeg * RotateDemo._degreesToRadians;
    final (rotated, outW, outH) = rotateImage(
      pixels,
      source.width,
      source.height,
      angleRad,
    );
    final image = await imageFromBytes(rotated, outW, outH);
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _rotatedImage?.dispose();
      _rotatedImage = image;
    });
  }
}
