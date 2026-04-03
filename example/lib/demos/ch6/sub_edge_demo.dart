import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch6/SubEdge.frm — demonstrates diagonal subtractive
/// edge detection. For each pixel (x, y), the result is the absolute per-channel
/// difference between that pixel and its diagonal neighbor at (x+1, y+1). An
/// amplification slider makes faint edges more visible.
class SubEdgeDemo extends StatefulWidget {
  static const _sourceImageSize = 200.0;
  static const _shapeCount = 12;
  static const _minShapeRadius = 15.0;
  static const _maxShapeRadius = 45.0;
  static const _labelFontSize = 13.0;
  static const _defaultAmplify = 1.0;
  static const _maxAmplify = 10.0;
  static const _amplifyDivisions = 90;

  const SubEdgeDemo({super.key});

  @override
  State<SubEdgeDemo> createState() => _SubEdgeDemoState();
}

class _SubEdgeDemoState extends State<SubEdgeDemo> {
  ui.Image? _sourceImage;
  ui.Image? _resultImage;
  Uint8List? _edgePixels;
  double _amplify = SubEdgeDemo._defaultAmplify;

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
    title: const Text('Chapter 6: Image Processing - Subtractive Edge'),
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
        const SizedBox(height: 16),
        _buildAmplifySlider(),
        const SizedBox(height: 16),
        _buildExplanation(),
      ],
    ),
  );

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original',
        image: _sourceImage,
        size: SubEdgeDemo._sourceImageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: 'Subtractive Edge',
        image: _resultImage,
        size: SubEdgeDemo._sourceImageSize,
      ),
    ],
  );

  Widget _buildAmplifySlider() => SliderControl(
    label: 'Edge amplification',
    value: _amplify,
    min: SubEdgeDemo._defaultAmplify,
    max: SubEdgeDemo._maxAmplify,
    divisions: SubEdgeDemo._amplifyDivisions,
    displayValue: '${_amplify.toStringAsFixed(1)}x',
    onChanged: (value) {
      setState(() => _amplify = value);
      _applyAmplify();
    },
  );

  Widget _buildExplanation() => const Text(
    'Each output pixel = |pixel(x,y) − pixel(x+1, y+1)| per channel.\n'
    'Bright areas show where neighboring pixels differ (edges);\n'
    'dark areas show uniformity.',
    style: TextStyle(fontSize: SubEdgeDemo._labelFontSize),
  );

  void _regenerate() {
    _sourceImage?.dispose();
    _resultImage?.dispose();
    _sourceImage = null;
    _resultImage = null;
    _edgePixels = null;
    _amplify = SubEdgeDemo._defaultAmplify;
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: SubEdgeDemo._sourceImageSize,
      shapeCount: SubEdgeDemo._shapeCount,
      minRadius: SubEdgeDemo._minShapeRadius,
      maxRadius: SubEdgeDemo._maxShapeRadius,
    );
    if (!mounted) return;

    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) return;

    final pixels = byteData!.buffer.asUint8List();
    final width = image.width;
    final height = image.height;

    setState(() {
      _sourceImage = image;
      _edgePixels = subtractiveEdge(pixels, width, height);
    });

    await _applyAmplify();
  }

  Future<void> _applyAmplify() async {
    if (_edgePixels == null || _sourceImage == null) return;

    final amplified = amplifyEdges(_edgePixels!, _amplify);
    final image = await imageFromBytes(
      amplified,
      _sourceImage!.width,
      _sourceImage!.height,
    );
    if (!mounted) return;

    setState(() {
      _resultImage?.dispose();
      _resultImage = image;
    });
  }
}
