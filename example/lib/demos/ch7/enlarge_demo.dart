import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch7/Enlarge.frm - demonstrates pixel-level image
/// enlargement via bilinear interpolation. Each output pixel is reverse-mapped
/// to a fractional input coordinate and its value is computed as a weighted
/// average of the four surrounding source pixels.
class EnlargeDemo extends StatefulWidget {
  static const _sourceSize = 120.0;
  static const _displaySize = 200.0;
  static const _scaleMin = 1.0;
  static const _scaleMax = 4.0;
  static const _scaleInitial = 2.0;
  static const _scaleDivisions = 30;
  static const _shapeCount = 10;
  static const _minRadius = 8.0;
  static const _maxRadius = 25.0;

  const EnlargeDemo({super.key});

  @override
  State<EnlargeDemo> createState() => _EnlargeDemoState();
}

class _EnlargeDemoState extends State<EnlargeDemo> {
  ui.Image? _sourceImage;
  Uint8List? _sourcePixels;
  ui.Image? _enlargedImage;
  double _scale = EnlargeDemo._scaleInitial;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _generateSource();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    _enlargedImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Enlarge'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [
      TextButton(
        onPressed: _processing ? null : _generateSource,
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
          'Each output pixel is reverse-mapped to a fractional input '
          'coordinate. Its value is computed as a weighted average of the '
          'four surrounding source pixels (bilinear interpolation), '
          'producing a smooth enlargement without hard pixel boundaries.',
        ),
        const SizedBox(height: 16),
        _buildScaleSlider(),
        const SizedBox(height: 16),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildScaleSlider() => SliderControl(
    label: 'Scale',
    value: _scale,
    min: EnlargeDemo._scaleMin,
    max: EnlargeDemo._scaleMax,
    displayValue: _scale.toStringAsFixed(2),
    divisions: EnlargeDemo._scaleDivisions,
    onChanged: _processing ? (_) {} : _onScaleChanged,
  );

  Widget _buildImagesRow() {
    final outSize = (EnlargeDemo._sourceSize * _scale).round();
    return Wrap(
      spacing: 24,
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: [
        LabeledImageBox(
          label: 'Original '
              '(${EnlargeDemo._sourceSize.toInt()}x'
              '${EnlargeDemo._sourceSize.toInt()})',
          image: _sourceImage,
          size: EnlargeDemo._displaySize,
        ),
        LabeledImageBox(
          label: 'Enlarged x${_scale.toStringAsFixed(2)} '
              '(${outSize}x$outSize, bilinear)',
          size: outSize.toDouble(),
          image: _enlargedImage,
        ),
      ],
    );
  }

  Future<void> _generateSource() async {
    if (_processing) return;
    setState(() => _processing = true);

    final image = await generateRandomShapesImage(
      size: EnlargeDemo._sourceSize,
      shapeCount: EnlargeDemo._shapeCount,
      minRadius: EnlargeDemo._minRadius,
      maxRadius: EnlargeDemo._maxRadius,
    );

    if (!mounted) {
      image.dispose();
      return;
    }

    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      image.dispose();
      return;
    }

    final pixels = byteData!.buffer.asUint8List();
    final enlarged = await _computeEnlarged(
      pixels,
      image.width,
      image.height,
      _scale,
    );

    if (!mounted) {
      image.dispose();
      enlarged.dispose();
      return;
    }

    setState(() {
      _sourceImage?.dispose();
      _enlargedImage?.dispose();
      _sourceImage = image;
      _sourcePixels = pixels;
      _enlargedImage = enlarged;
      _processing = false;
    });
  }

  Future<void> _onScaleChanged(double value) async {
    final pixels = _sourcePixels;
    final src = _sourceImage;
    if (pixels == null || src == null) return;
    if (_processing) return;

    setState(() {
      _scale = value;
      _processing = true;
    });

    final enlarged = await _computeEnlarged(
      pixels,
      src.width,
      src.height,
      value,
    );

    if (!mounted) {
      enlarged.dispose();
      return;
    }

    setState(() {
      _enlargedImage?.dispose();
      _enlargedImage = enlarged;
      _processing = false;
    });
  }

  Future<ui.Image> _computeEnlarged(
    Uint8List pixels,
    int srcWidth,
    int srcHeight,
    double scale,
  ) async {
    final outWidth = (srcWidth * scale).round();
    final outHeight = (srcHeight * scale).round();
    final enlarged = bilinearEnlarge(
      pixels,
      srcWidth,
      srcHeight,
      outWidth,
      outHeight,
    );
    return imageFromBytes(enlarged, outWidth, outHeight);
  }
}
