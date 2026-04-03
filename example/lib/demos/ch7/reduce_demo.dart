import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch7/Reduce.frm - demonstrates area-average
/// downscaling. For each output pixel the algorithm averages all input pixels
/// that map to it, producing a high-quality result that minimises aliasing.
class ReduceDemo extends StatefulWidget {
  static const _imageSize = 200.0;
  static const _shapeCount = 14;
  static const _minRadius = 10.0;
  static const _maxRadius = 42.0;
  static const _scaleMin = 0.1;
  static const _scaleMax = 1.0;
  static const _scaleDivisions = 18;
  static const _scaleDefault = 0.5;
  static const _scalePrecision = 2;
  static const _minOutputDimension = 1;

  const ReduceDemo({super.key});

  @override
  State<ReduceDemo> createState() => _ReduceDemoState();
}

class _ReduceDemoState extends State<ReduceDemo> {
  ui.Image? _sourceImage;
  ui.Image? _resultImage;
  Uint8List? _sourcePixels;
  int _sourceWidth = 0;
  int _sourceHeight = 0;
  double _scale = ReduceDemo._scaleDefault;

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
    title: const Text('Chapter 7: Image Processing - Reduce'),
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
          'Area-averaging downscales each output pixel by averaging all source '
          'pixels that map to it. This produces better quality than nearest-'
          'neighbour sampling because aliasing is reduced.',
        ),
        const SizedBox(height: 12),
        _buildScaleSlider(),
        const SizedBox(height: 16),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildScaleSlider() => SliderControl(
    label: 'Scale',
    value: _scale,
    min: ReduceDemo._scaleMin,
    max: ReduceDemo._scaleMax,
    divisions: ReduceDemo._scaleDivisions,
    displayValue: _scale.toStringAsFixed(ReduceDemo._scalePrecision),
    onChanged: _onScaleChanged,
  );

  Widget _buildImagesRow() {
    final srcW = _sourceWidth;
    final srcH = _sourceHeight;
    final hasSource = srcW > 0 && srcH > 0;
    final outW = hasSource
        ? (srcW * _scale).round().clamp(ReduceDemo._minOutputDimension, srcW)
        : 0;
    final outH = hasSource
        ? (srcH * _scale).round().clamp(ReduceDemo._minOutputDimension, srcH)
        : 0;

    return Wrap(
      spacing: 24,
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: [
        LabeledImageBox(
          label: hasSource ? 'Original (${srcW}x$srcH)' : 'Original',
          image: _sourceImage,
          size: ReduceDemo._imageSize,
        ),
        LabeledImageBox(
          label: hasSource ? 'Reduced (${outW}x$outH)' : 'Reduced',
          image: _resultImage,
          size: outW.toDouble(),
        ),
      ],
    );
  }

  void _onScaleChanged(double value) {
    setState(() => _scale = value);
    _applyReduce();
  }

  void _regenerate() {
    _sourceImage?.dispose();
    _resultImage?.dispose();
    setState(() {
      _sourceImage = null;
      _resultImage = null;
      _sourcePixels = null;
    });
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: ReduceDemo._imageSize,
      shapeCount: ReduceDemo._shapeCount,
      minRadius: ReduceDemo._minRadius,
      maxRadius: ReduceDemo._maxRadius,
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

    final pixels = byteData!.buffer.asUint8List();

    setState(() {
      _sourceImage?.dispose();
      _sourceImage = image;
      _sourcePixels = pixels;
      _sourceWidth = image.width;
      _sourceHeight = image.height;
    });

    await _applyReduce();
  }

  Future<void> _applyReduce() async {
    final pixels = _sourcePixels;
    if (pixels == null) return;

    final inW = _sourceWidth;
    final inH = _sourceHeight;
    final outW = (inW * _scale)
        .round()
        .clamp(ReduceDemo._minOutputDimension, inW);
    final outH = (inH * _scale)
        .round()
        .clamp(ReduceDemo._minOutputDimension, inH);

    final reduced = areaAverageReduce(pixels, inW, inH, outW, outH);
    final result = await imageFromBytes(reduced, outW, outH);

    if (!mounted) {
      result.dispose();
      return;
    }

    setState(() {
      _resultImage?.dispose();
      _resultImage = result;
    });
  }
}
