import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch6/Bright.frm and ColorBal.frm — per-channel
/// brightness adjustment using independent Red, Green, and Blue sliders with
/// a ColorFilter matrix. Setting all three channels equally is equivalent to
/// a uniform brightness adjustment.
class ColorBalanceDemo extends StatefulWidget {
  static const _sourceImageSize = 200.0;
  static const _shapeCount = 12;
  static const _minShapeRadius = 15.0;
  static const _maxShapeRadius = 45.0;
  static const _labelFontSize = 13.0;
  static const _hintFontSize = 12.0;
  static const _maxChannelValue = 255.0;
  static const _sliderMin = -1.0;
  static const _sliderMax = 1.0;
  static const _sliderDivisions = 200;
  static const _percentMultiplier = 100;

  const ColorBalanceDemo({super.key});

  @override
  State<ColorBalanceDemo> createState() => _ColorBalanceDemoState();
}

class _ColorBalanceDemoState extends State<ColorBalanceDemo> {
  double _redFactor = 0.0;
  double _greenFactor = 0.0;
  double _blueFactor = 0.0;
  ui.Image? _sourceImage;

  /// Builds a ColorFilter matrix for the current per-channel factors.
  ///
  /// For each channel independently:
  ///   factor < 0: scale = (1 + factor), offset = 0 — darkens that channel
  ///   factor > 0: scale = (1 - factor), offset = factor * 255 — brightens
  ColorFilter get _colorBalanceFilter {
    final (rScale, rOffset) = _scaleAndOffset(_redFactor);
    final (gScale, gOffset) = _scaleAndOffset(_greenFactor);
    final (bScale, bOffset) = _scaleAndOffset(_blueFactor);
    return ColorFilter.matrix(<double>[
      rScale, 0, 0, 0, rOffset, //
      0, gScale, 0, 0, gOffset, //
      0, 0, bScale, 0, bOffset, //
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
    title: const Text('Chapter 6: Image Processing - Color Balance'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [
      TextButton(
        onPressed: _resetSliders,
        child: const Text('Reset', style: TextStyle(color: Colors.black)),
      ),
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
        _buildChannelSlider('Red', Colors.red, _redFactor, _onRedChanged),
        _buildChannelSlider('Green', Colors.green, _greenFactor, _onGreenChanged),
        _buildChannelSlider('Blue', Colors.blue, _blueFactor, _onBlueChanged),
        _buildSliderRangeHint(),
        const SizedBox(height: 8),
        _buildHint(),
      ],
    ),
  );

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildLabeledImage('Original', null),
      const SizedBox(width: 16),
      _buildLabeledImage('Adjusted', _colorBalanceFilter),
    ],
  );

  Widget _buildLabeledImage(String label, ColorFilter? filter) => Column(
    children: [
      Text(label, style: const TextStyle(fontSize: ColorBalanceDemo._labelFontSize)),
      const SizedBox(height: 4),
      _buildImageBox(filter),
    ],
  );

  Widget _buildImageBox(ColorFilter? filter) {
    final imageWidget = SizedBox(
      width: ColorBalanceDemo._sourceImageSize,
      height: ColorBalanceDemo._sourceImageSize,
      child: _sourceImage != null
          ? RawImage(image: _sourceImage, fit: BoxFit.contain)
          : const SizedBox.shrink(),
    );
    if (filter == null) return imageWidget;
    return ColorFiltered(colorFilter: filter, child: imageWidget);
  }

  Widget _buildChannelSlider(
    String label,
    Color color,
    double value,
    ValueChanged<double> onChanged,
  ) => SliderControl(
    label: label,
    value: value,
    min: ColorBalanceDemo._sliderMin,
    max: ColorBalanceDemo._sliderMax,
    divisions: ColorBalanceDemo._sliderDivisions,
    displayValue: '${(value * ColorBalanceDemo._percentMultiplier).round()}%',
    onChanged: onChanged,
    labelColor: color,
  );

  Widget _buildSliderRangeHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: const [
        Text('Darker', style: TextStyle(fontSize: ColorBalanceDemo._labelFontSize)),
        Text('Brighter', style: TextStyle(fontSize: ColorBalanceDemo._labelFontSize)),
      ],
    ),
  );

  Widget _buildHint() => const Text(
    'Tip: equal R, G, B values adjust overall brightness without shifting color.',
    style: TextStyle(fontSize: ColorBalanceDemo._hintFontSize),
  );

  void _onRedChanged(double value) => setState(() => _redFactor = value);
  void _onGreenChanged(double value) => setState(() => _greenFactor = value);
  void _onBlueChanged(double value) => setState(() => _blueFactor = value);

  void _resetSliders() => setState(() {
    _redFactor = 0.0;
    _greenFactor = 0.0;
    _blueFactor = 0.0;
  });

  void _regenerate() {
    _sourceImage?.dispose();
    _sourceImage = null;
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: ColorBalanceDemo._sourceImageSize,
      shapeCount: ColorBalanceDemo._shapeCount,
      minRadius: ColorBalanceDemo._minShapeRadius,
      maxRadius: ColorBalanceDemo._maxShapeRadius,
    );
    if (mounted) setState(() => _sourceImage = image);
  }

  (double, double) _scaleAndOffset(double factor) {
    if (factor < 0) return (1.0 + factor, 0.0);
    return (1.0 - factor, factor * ColorBalanceDemo._maxChannelValue);
  }
}
