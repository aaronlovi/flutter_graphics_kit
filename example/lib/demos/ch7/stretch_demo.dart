import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/labeled_image_box.dart';

enum _StretchMode {
  nearest('Nearest Neighbour'),
  bilinear('Bilinear');

  const _StretchMode(this.label);
  final String label;
}

/// Replicates vb_reference/Ch7/Stretch.frm and Stretch2.frm — demonstrates
/// image upscaling by taking progressively smaller centre crops and stretching
/// each to fill the full display size, comparing nearest-neighbour vs bilinear
/// interpolation.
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
  Uint8List? _sourcePixels;
  _StretchMode _mode = _StretchMode.nearest;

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
    actions: [
      TextButton(
        onPressed: _generateImages,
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
          'The original image is shown at full size. Each subsequent panel '
          'takes a progressively smaller centre crop (1/4, 1/8, and 1/16 of '
          'the original dimensions) and stretches it to fill the same display '
          'size. Toggle between nearest-neighbour (blocky) and bilinear '
          '(smooth) interpolation.',
        ),
        const SizedBox(height: 12),
        _buildModePicker(),
        const SizedBox(height: 16),
        _buildTopRow(),
        const SizedBox(height: 16),
        _buildBottomRow(),
      ],
    ),
  );

  Widget _buildModePicker() => CompactRadioGroup<_StretchMode>(
    label: 'Interpolation',
    value: _mode,
    items: _StretchMode.values,
    nameOf: (m) => m.label,
    onChanged: _onModeChanged,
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
        label: '×${StretchDemo._scaleFactor0.toInt()} zoom — ${_mode.label}',
        image: _result0,
        size: StretchDemo._imageSize,
      ),
    ],
  );

  Widget _buildBottomRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: '×${StretchDemo._scaleFactor1.toInt()} zoom — ${_mode.label}',
        image: _result1,
        size: StretchDemo._imageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: '×${StretchDemo._scaleFactor2.toInt()} zoom — ${_mode.label}',
        image: _result2,
        size: StretchDemo._imageSize,
      ),
    ],
  );

  void _onModeChanged(_StretchMode mode) {
    setState(() => _mode = mode);
    _recomputeResults();
  }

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

    final byteData = await source.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      source.dispose();
      return;
    }

    setState(() {
      _original?.dispose();
      _result0?.dispose();
      _result1?.dispose();
      _result2?.dispose();
      _original = source;
      _sourcePixels = byteData!.buffer.asUint8List();
      _result0 = null;
      _result1 = null;
      _result2 = null;
    });

    await _recomputeResults();
  }

  Future<void> _recomputeResults() async {
    final source = _original;
    final pixels = _sourcePixels;
    if (source == null || pixels == null) return;

    final r0 = await _stretch(source, pixels, StretchDemo._scaleFactor0);
    if (!mounted) { r0.dispose(); return; }

    final r1 = await _stretch(source, pixels, StretchDemo._scaleFactor1);
    if (!mounted) { r0.dispose(); r1.dispose(); return; }

    final r2 = await _stretch(source, pixels, StretchDemo._scaleFactor2);
    if (!mounted) { r0.dispose(); r1.dispose(); r2.dispose(); return; }

    setState(() {
      _result0?.dispose();
      _result1?.dispose();
      _result2?.dispose();
      _result0 = r0;
      _result1 = r1;
      _result2 = r2;
    });
  }

  Future<ui.Image> _stretch(
    ui.Image source,
    Uint8List pixels,
    double scaleFactor,
  ) async {
    if (_mode == _StretchMode.nearest) {
      return stretchCentreCrop(source, scaleFactor);
    }
    final srcW = source.width;
    final srcH = source.height;
    final cropW = ((srcW - 1) / scaleFactor).round();
    final cropH = ((srcH - 1) / scaleFactor).round();
    final x0 = ((srcW - cropW) / 2).round();
    final y0 = ((srcH - cropH) / 2).round();

    final cropped = cropPixels(pixels, srcW, x0, y0, cropW, cropH);
    final enlarged = bilinearEnlarge(cropped, cropW, cropH, srcW, srcH);
    return imageFromBytes(enlarged, srcW, srcH);
  }
}
