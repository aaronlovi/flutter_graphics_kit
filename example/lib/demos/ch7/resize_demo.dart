import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch7/Resize.frm - demonstrates arbitrary image
/// rescaling: area-averaging when shrinking and bilinear interpolation when
/// enlarging, applied to a randomly generated source image.
class ResizeDemo extends StatefulWidget {
  static const _sourceSize = 200.0;
  static const _displaySize = 200.0;
  static const _shapeCount = 14;
  static const _minRadius = 12.0;
  static const _maxRadius = 40.0;
  static const _scaleMin = 0.25;
  static const _scaleMax = 4.0;
  static const _scaleDefault = 1.0;
  static const _scaleDivisions = 60;
  static const _minOutputPixels = 1;
  static const _maxOutputMultiplier = 4;
  static const _scaleDisplayDecimals = 2;

  const ResizeDemo({super.key});

  @override
  State<ResizeDemo> createState() => _ResizeDemoState();
}

class _ResizeDemoState extends State<ResizeDemo> {
  ui.Image? _source;
  Uint8List? _sourcePixels;
  ui.Image? _result;
  double _scale = ResizeDemo._scaleDefault;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _generateSource();
  }

  @override
  void dispose() {
    _source?.dispose();
    _result?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Resize'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDescription(),
        const SizedBox(height: 16),
        _buildScaleSlider(),
        const SizedBox(height: 16),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildDescription() => const Text(
    'The source image is rescaled by the chosen factor. '
    'Scale < 1 uses area-averaging (each output pixel averages the input '
    'block that maps to it). Scale >= 1 uses bilinear interpolation '
    '(fractional weighted blend of four nearest neighbours).',
  );

  Widget _buildScaleSlider() => SliderControl(
    label: 'Scale',
    value: _scale,
    min: ResizeDemo._scaleMin,
    max: ResizeDemo._scaleMax,
    displayValue: _scale.toStringAsFixed(ResizeDemo._scaleDisplayDecimals),
    divisions: ResizeDemo._scaleDivisions,
    onChanged: _onScaleChanged,
  );

  Widget _buildImagesRow() {
    final scaledSize = (ResizeDemo._sourceSize * _scale)
        .round()
        .clamp(
          ResizeDemo._minOutputPixels,
          ResizeDemo._sourceSize.toInt() * ResizeDemo._maxOutputMultiplier,
        );

    return Wrap(
      spacing: 24,
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: [
        LabeledImageBox(
          label: 'Original '
              '(${ResizeDemo._sourceSize.toInt()}x'
              '${ResizeDemo._sourceSize.toInt()})',
          image: _source,
          size: ResizeDemo._displaySize,
        ),
        LabeledImageBox(
          label: _resultLabel,
          image: _result,
          size: scaledSize.toDouble(),
        ),
      ],
    );
  }

  String get _resultLabel {
    final srcSize = ResizeDemo._sourceSize.toInt();
    final dstW = (srcSize * _scale)
        .round()
        .clamp(
          ResizeDemo._minOutputPixels,
          srcSize * ResizeDemo._maxOutputMultiplier,
        );
    final dstH = (srcSize * _scale)
        .round()
        .clamp(
          ResizeDemo._minOutputPixels,
          srcSize * ResizeDemo._maxOutputMultiplier,
        );
    final method =
        _scale < ResizeDemo._scaleDefault ? 'area-avg' : 'bilinear';
    return 'Scaled x${_scale.toStringAsFixed(ResizeDemo._scaleDisplayDecimals)} '
        '($dstW x $dstH, $method)';
  }

  void _onScaleChanged(double value) {
    setState(() => _scale = value);
    _applyResize();
  }

  Future<void> _generateSource() async {
    final image = await generateRandomShapesImage(
      size: ResizeDemo._sourceSize,
      shapeCount: ResizeDemo._shapeCount,
      minRadius: ResizeDemo._minRadius,
      maxRadius: ResizeDemo._maxRadius,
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

    setState(() {
      _source?.dispose();
      _source = image;
      _sourcePixels = byteData!.buffer.asUint8List();
    });

    _applyResize();
  }

  Future<void> _applyResize() async {
    final pixels = _sourcePixels;
    if (pixels == null || _processing) return;

    _processing = true;

    final srcW = ResizeDemo._sourceSize.toInt();
    final srcH = ResizeDemo._sourceSize.toInt();
    final dstW = (srcW * _scale)
        .round()
        .clamp(
          ResizeDemo._minOutputPixels,
          srcW * ResizeDemo._maxOutputMultiplier,
        );
    final dstH = (srcH * _scale)
        .round()
        .clamp(
          ResizeDemo._minOutputPixels,
          srcH * ResizeDemo._maxOutputMultiplier,
        );

    final resized = resizePixels(pixels, srcW, srcH, dstW, dstH);
    final image = await imageFromBytes(resized, dstW, dstH);

    if (!mounted) {
      image.dispose();
      _processing = false;
      return;
    }

    setState(() {
      _result?.dispose();
      _result = image;
      _processing = false;
    });
  }
}
