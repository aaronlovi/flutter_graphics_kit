import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch7/Trans.frm — demonstrates pixel-level image
/// rotation using reverse-mapped bilinear interpolation via a MapPixel
/// abstraction. For each output pixel the polar offset from the output centre
/// is computed, the rotation angle is added, and the result is reverse-mapped
/// to a fractional source coordinate that is bilinearly interpolated. The
/// output canvas expands to contain the full rotated image without clipping:
///   outW = |cos(a)| × w + |sin(a)| × h
///   outH = |sin(a)| × w + |cos(a)| × h
class TransDemo extends StatefulWidget {
  static const _sourceSize = 120.0;
  static const _shapeCount = 10;
  static const _minRadius = 8.0;
  static const _maxRadius = 28.0;
  static const _angleMin = 0.0;
  static const _angleMax = 360.0;
  static const _angleInitial = 30.0;
  static const _angleDivisions = 360;
  static const _degreesToRadians = pi / 180.0;
  static const _displaySize = 200.0;
  static const _presetGridSpacing = 16.0;

  /// Preset angles shown in the four-up grid.
  static const _presetDegrees = [0.0, 30.0, 60.0, 90.0];

  const TransDemo({super.key});

  @override
  State<TransDemo> createState() => _TransDemoState();
}

class _TransDemoState extends State<TransDemo> {
  ui.Image? _sourceImage;
  Uint8List? _sourcePixels;
  ui.Image? _rotatedImage;
  final List<ui.Image?> _presetImages = List.filled(
    TransDemo._presetDegrees.length,
    null,
  );
  double _angleDegrees = TransDemo._angleInitial;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _generateSource();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    _rotatedImage?.dispose();
    for (final img in _presetImages) {
      img?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Trans (Rotation)'),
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
          'Image rotation via reverse-mapped bilinear interpolation. '
          'For each output pixel the polar offset from the centre is computed, '
          'the angle is added, and the result is reverse-mapped to a fractional '
          'source coordinate. The output canvas expands so no content is clipped: '
          'outW = |cos a|×w + |sin a|×h.',
        ),
        const SizedBox(height: 16),
        _buildAngleSlider(),
        const SizedBox(height: 16),
        _buildInteractiveRow(),
        const SizedBox(height: 24),
        const Text(
          'Canvas expansion at preset angles:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildPresetGrid(),
      ],
    ),
  );

  Widget _buildAngleSlider() => SliderControl(
    label: 'Angle',
    value: _angleDegrees,
    min: TransDemo._angleMin,
    max: TransDemo._angleMax,
    displayValue: '${_angleDegrees.toStringAsFixed(0)}°',
    divisions: TransDemo._angleDivisions,
    onChanged: _processing ? (_) {} : _onAngleChanged,
  );

  Widget _buildInteractiveRow() {
    final rot = _rotatedImage;
    final rotW = rot?.width ?? 0;
    final rotH = rot?.height ?? 0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LabeledImageBox(
          label: 'Original',
          image: _sourceImage,
          size: TransDemo._displaySize,
        ),
        const SizedBox(width: 24),
        LabeledImageBox(
          label: 'Rotated ${_angleDegrees.toStringAsFixed(0)}° '
              '($rotW×$rotH)',
          image: _rotatedImage,
          size: TransDemo._displaySize,
        ),
      ],
    );
  }

  Widget _buildPresetGrid() => Wrap(
    spacing: TransDemo._presetGridSpacing,
    runSpacing: TransDemo._presetGridSpacing,
    children: [
      for (var i = 0; i < TransDemo._presetDegrees.length; i++)
        _buildPresetBox(i),
    ],
  );

  Widget _buildPresetBox(int index) {
    final deg = TransDemo._presetDegrees[index];
    final img = _presetImages[index];
    final w = img?.width ?? 0;
    final h = img?.height ?? 0;
    return LabeledImageBox(
      label: '${deg.toInt()}° ($w×$h)',
      image: img,
      size: TransDemo._displaySize,
    );
  }

  Future<void> _generateSource() async {
    if (_processing) return;
    setState(() => _processing = true);

    final image = await generateRandomShapesImage(
      size: TransDemo._sourceSize,
      shapeCount: TransDemo._shapeCount,
      minRadius: TransDemo._minRadius,
      maxRadius: TransDemo._maxRadius,
    );

    if (!mounted) {
      image.dispose();
      return;
    }

    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      image.dispose();
      return;
    }

    final pixels = byteData!.buffer.asUint8List();
    final rotated = await _computeRotated(pixels, image.width, image.height, _angleDegrees);

    if (!mounted) {
      image.dispose();
      rotated.dispose();
      return;
    }

    final presets = <ui.Image>[];
    for (final deg in TransDemo._presetDegrees) {
      if (!mounted) break;
      presets.add(await _computeRotated(pixels, image.width, image.height, deg));
    }

    if (!mounted) {
      image.dispose();
      rotated.dispose();
      for (final p in presets) {
        p.dispose();
      }
      return;
    }

    setState(() {
      _sourceImage?.dispose();
      _rotatedImage?.dispose();
      for (var i = 0; i < _presetImages.length; i++) {
        _presetImages[i]?.dispose();
        _presetImages[i] = i < presets.length ? presets[i] : null;
      }
      _sourceImage = image;
      _sourcePixels = pixels;
      _rotatedImage = rotated;
      _processing = false;
    });
  }

  Future<void> _onAngleChanged(double value) async {
    final pixels = _sourcePixels;
    final src = _sourceImage;
    if (pixels == null || src == null) return;
    if (_processing) return;

    setState(() {
      _angleDegrees = value;
      _processing = true;
    });

    final rotated = await _computeRotated(pixels, src.width, src.height, value);

    if (!mounted) {
      rotated.dispose();
      return;
    }

    setState(() {
      _rotatedImage?.dispose();
      _rotatedImage = rotated;
      _processing = false;
    });
  }

  Future<ui.Image> _computeRotated(
    Uint8List pixels,
    int srcWidth,
    int srcHeight,
    double angleDegrees,
  ) async {
    final angleRadians = angleDegrees * TransDemo._degreesToRadians;
    final (outPixels, outWidth, outHeight) = rotateImage(
      pixels,
      srcWidth,
      srcHeight,
      angleRadians,
    );
    return imageFromBytes(outPixels, outWidth, outHeight);
  }
}
