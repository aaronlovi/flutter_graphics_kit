import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch7/Resize2.frm — demonstrates hardware-quality
/// image resizing by comparing Flutter's FilterQuality modes (nearest-neighbour,
/// bilinear, and Lanczos) at a user-controlled scale factor, contrasting with
/// the pixel-level software algorithms in Resize.bas.
class Resize2Demo extends StatefulWidget {
  static const _sourceSize = 160.0;
  static const _displaySize = 240.0;
  static const _shapeCount = 14;
  static const _minRadius = 8.0;
  static const _maxRadius = 30.0;
  static const _scaleMin = 0.25;
  static const _scaleMax = 4.0;
  static const _scaleDefault = 2.0;
  static const _scaleDivisions = 15;

  const Resize2Demo({super.key});

  @override
  State<Resize2Demo> createState() => _Resize2DemoState();
}

class _Resize2DemoState extends State<Resize2Demo> {
  ui.Image? _source;
  double _scale = Resize2Demo._scaleDefault;
  FilterQuality _quality = FilterQuality.none;

  @override
  void initState() {
    super.initState();
    _generateSource();
  }

  @override
  void dispose() {
    _source?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Resize (Quality)'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDescription(),
        const SizedBox(height: 16),
        _buildControls(),
        const SizedBox(height: 16),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildDescription() => const Text(
    'Resize2 uses the OS rendering pipeline for quality resizing. '
    'Here Flutter\'s FilterQuality modes replicate that concept: '
    'None (nearest-neighbour), Low (bilinear), and High (Lanczos/bicubic). '
    'Adjust the scale and quality to see the difference.',
  );

  Widget _buildControls() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _buildScaleSlider()),
      const SizedBox(width: 24),
      _buildQualityPicker(),
    ],
  );

  Widget _buildScaleSlider() => SliderControl(
    label: 'Scale',
    value: _scale,
    min: Resize2Demo._scaleMin,
    max: Resize2Demo._scaleMax,
    displayValue: _scale.toStringAsFixed(2),
    divisions: Resize2Demo._scaleDivisions,
    onChanged: (v) => setState(() => _scale = v),
  );

  Widget _buildQualityPicker() => CompactRadioGroup<FilterQuality>(
    label: 'Filter Quality',
    value: _quality,
    items: FilterQuality.values,
    nameOf: _qualityLabel,
    onChanged: (q) => setState(() => _quality = q),
  );

  String _qualityLabel(FilterQuality q) => switch (q) {
    FilterQuality.none => 'None (nearest)',
    FilterQuality.low => 'Low (bilinear)',
    FilterQuality.medium => 'Medium',
    FilterQuality.high => 'High (Lanczos)',
  };

  Widget _buildImagesRow() => Wrap(
    spacing: 24,
    runSpacing: 16,
    crossAxisAlignment: WrapCrossAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original (${Resize2Demo._sourceSize.toInt()}'
            '×${Resize2Demo._sourceSize.toInt()})',
        image: _source,
        size: Resize2Demo._displaySize,
      ),
      _buildResizedPanel(),
    ],
  );

  Widget _buildResizedPanel() {
    final scaledSize = Resize2Demo._sourceSize * _scale;
    final label = '${_qualityLabel(_quality)} — '
        '×${_scale.toStringAsFixed(2)} '
        '(${scaledSize.toInt()}×${scaledSize.toInt()})';
    return LabeledImageBox(
      label: label,
      size: Resize2Demo._displaySize,
      child: _buildResizedImage(scaledSize),
    );
  }

  Widget _buildResizedImage(double scaledSize) {
    if (_source == null) return const SizedBox.shrink();
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topLeft,
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        child: RawImage(
          image: _source,
          width: scaledSize,
          height: scaledSize,
          filterQuality: _quality,
          fit: BoxFit.fill,
        ),
      ),
    );
  }

  Future<void> _generateSource() async {
    final img = await generateRandomShapesImage(
      size: Resize2Demo._sourceSize,
      shapeCount: Resize2Demo._shapeCount,
      minRadius: Resize2Demo._minRadius,
      maxRadius: Resize2Demo._maxRadius,
    );
    if (!mounted) {
      img.dispose();
      return;
    }
    setState(() {
      _source?.dispose();
      _source = img;
    });
  }
}
