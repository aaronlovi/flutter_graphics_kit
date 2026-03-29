import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch6/Complem.frm — demonstrates color complement
/// (inversion) using a ColorFilter matrix that maps each channel to 255 minus
/// its value, with a slider to blend between original and inverted.
class ComplementDemo extends StatefulWidget {
  static const _sourceImageSize = 200.0;
  static const _shapeCount = 12;
  static const _minShapeRadius = 15.0;
  static const _maxShapeRadius = 45.0;
  static const _labelFontSize = 13.0;
  static const _headerFontSize = 16.0;
  static const _maxChannelValue = 255.0;
  static const _blendDivisions = 100;
  static const _percentMultiplier = 100;

  /// Color inversion matrix: output = 255 - input for each RGB channel.
  static const _invertMatrix = ColorFilter.matrix(<double>[
    // R   G   B   A   offset
    -1, 0, 0, 0, _maxChannelValue, //
    0, -1, 0, 0, _maxChannelValue, //
    0, 0, -1, 0, _maxChannelValue, //
    0, 0, 0, 1, 0, //
  ]);

  const ComplementDemo({super.key});

  @override
  State<ComplementDemo> createState() => _ComplementDemoState();
}

class _ComplementDemoState extends State<ComplementDemo> {
  double _blendAmount = 0.0;
  ui.Image? _sourceImage;

  /// Interpolates from the identity matrix (t=0) to the inversion matrix (t=1).
  ColorFilter get _blendedInvertMatrix {
    final t = _blendAmount;
    final s = 1.0 - t;
    final offset = t * ComplementDemo._maxChannelValue;
    return ColorFilter.matrix(<double>[
      s - t, 0, 0, 0, offset, //
      0, s - t, 0, 0, offset, //
      0, 0, s - t, 0, offset, //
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
    title: const Text('Chapter 6: Image Processing - Complement'),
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
        _buildSideBySideSection(),
        const SizedBox(height: 24),
        _buildBlendSection(),
      ],
    ),
  );

  Widget _buildSideBySideSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Original vs. Complement (Inverted)',
        style: TextStyle(
          fontSize: ComplementDemo._headerFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 8),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabeledImage('Original', null),
          const SizedBox(width: 16),
          _buildLabeledImage('Complement', ComplementDemo._invertMatrix),
        ],
      ),
    ],
  );

  Widget _buildLabeledImage(String label, ColorFilter? filter) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: ComplementDemo._labelFontSize),
      ),
      const SizedBox(height: 4),
      _buildImageBox(filter),
    ],
  );

  Widget _buildImageBox(ColorFilter? filter) {
    final imageWidget = SizedBox(
      width: ComplementDemo._sourceImageSize,
      height: ComplementDemo._sourceImageSize,
      child: _sourceImage != null
          ? RawImage(image: _sourceImage, fit: BoxFit.contain)
          : const SizedBox.shrink(),
    );

    if (filter == null) return imageWidget;

    return ColorFiltered(colorFilter: filter, child: imageWidget);
  }

  Widget _buildBlendSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Original-to-Complement Blend',
        style: TextStyle(
          fontSize: ComplementDemo._headerFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 8),
      _buildBlendSlider(),
      const SizedBox(height: 8),
      _buildBlendedImage(),
    ],
  );

  Widget _buildBlendSlider() => SliderControl(
    label: 'Inversion blend',
    value: _blendAmount,
    min: 0,
    max: 1,
    divisions: ComplementDemo._blendDivisions,
    displayValue:
        '${(_blendAmount * ComplementDemo._percentMultiplier).round()}%',
    onChanged: (value) => setState(() => _blendAmount = value),
  );

  Widget _buildBlendedImage() => SizedBox(
    width: ComplementDemo._sourceImageSize,
    height: ComplementDemo._sourceImageSize,
    child: _sourceImage != null
        ? ColorFiltered(
            colorFilter: _blendedInvertMatrix,
            child: RawImage(image: _sourceImage, fit: BoxFit.contain),
          )
        : const SizedBox.shrink(),
  );

  void _regenerate() {
    _sourceImage?.dispose();
    _sourceImage = null;
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: ComplementDemo._sourceImageSize,
      shapeCount: ComplementDemo._shapeCount,
      minRadius: ComplementDemo._minShapeRadius,
      maxRadius: ComplementDemo._maxShapeRadius,
    );
    if (mounted) {
      setState(() => _sourceImage = image);
    }
  }
}
