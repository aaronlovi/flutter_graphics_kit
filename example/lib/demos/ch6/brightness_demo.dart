import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch6/Bright.frm — adjusts image brightness using a
/// ColorFilter matrix. Negative values darken (scale channels toward 0),
/// positive values brighten (push channels toward 255).
class BrightnessDemo extends StatefulWidget {
  static const _sourceImageSize = 200.0;
  static const _shapeCount = 12;
  static const _minShapeRadius = 15.0;
  static const _maxShapeRadius = 45.0;
  static const _labelFontSize = 13.0;
  static const _maxChannelValue = 255.0;
  static const _sliderMin = -1.0;
  static const _sliderMax = 1.0;
  static const _sliderDivisions = 200;
  static const _percentMultiplier = 100;

  const BrightnessDemo({super.key});

  @override
  State<BrightnessDemo> createState() => _BrightnessDemoState();
}

class _BrightnessDemoState extends State<BrightnessDemo> {
  double _factor = 0.0;
  ui.Image? _sourceImage;

  /// Builds a ColorFilter matrix for the current brightness factor.
  ///
  /// When factor < 0: scale = (1 + factor), offset = 0
  ///   -> channels are multiplied by a fraction, darkening the image.
  /// When factor > 0: scale = (1 - factor), offset = factor * 255
  ///   -> channels are scaled down and offset up, brightening toward white.
  ColorFilter get _brightnessFilter {
    final double scale;
    final double offset;
    if (_factor < 0) {
      scale = 1.0 + _factor;
      offset = 0.0;
    } else {
      scale = 1.0 - _factor;
      offset = _factor * BrightnessDemo._maxChannelValue;
    }
    return ColorFilter.matrix(<double>[
      scale, 0, 0, 0, offset, //
      0, scale, 0, 0, offset, //
      0, 0, scale, 0, offset, //
      0, 0, 0, 1, 0, //
    ]);
  }

  @override
  void initState() {
    super.initState();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 6: Image Processing - Brightness'),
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
        _buildImagesRow(),
        const SizedBox(height: 24),
        _buildSlider(),
      ],
    ),
  );

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildLabeledImage('Original', null),
      const SizedBox(width: 16),
      _buildLabeledImage('Adjusted', _brightnessFilter),
    ],
  );

  Widget _buildLabeledImage(String label, ColorFilter? filter) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: BrightnessDemo._labelFontSize),
      ),
      const SizedBox(height: 4),
      _buildImageBox(filter),
    ],
  );

  Widget _buildImageBox(ColorFilter? filter) {
    final imageWidget = SizedBox(
      width: BrightnessDemo._sourceImageSize,
      height: BrightnessDemo._sourceImageSize,
      child: _sourceImage != null
          ? RawImage(image: _sourceImage, fit: BoxFit.contain)
          : const SizedBox.shrink(),
    );

    if (filter == null) return imageWidget;

    return ColorFiltered(colorFilter: filter, child: imageWidget);
  }

  Widget _buildSlider() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SliderControl(
        label: 'Brightness',
        value: _factor,
        min: BrightnessDemo._sliderMin,
        max: BrightnessDemo._sliderMax,
        divisions: BrightnessDemo._sliderDivisions,
        displayValue:
            '${(_factor * BrightnessDemo._percentMultiplier).round()}%',
        onChanged: (value) => setState(() => _factor = value),
      ),
      _buildSliderLabels(),
    ],
  );

  Widget _buildSliderLabels() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: const [
        Text(
          'Darker',
          style: TextStyle(fontSize: BrightnessDemo._labelFontSize),
        ),
        Text(
          'Brighter',
          style: TextStyle(fontSize: BrightnessDemo._labelFontSize),
        ),
      ],
    ),
  );

  void _regenerate() {
    _sourceImage?.dispose();
    _sourceImage = null;
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: BrightnessDemo._sourceImageSize,
      shapeCount: BrightnessDemo._shapeCount,
      minRadius: BrightnessDemo._minShapeRadius,
      maxRadius: BrightnessDemo._maxShapeRadius,
    );
    if (mounted) {
      setState(() => _sourceImage = image);
    }
  }
}
