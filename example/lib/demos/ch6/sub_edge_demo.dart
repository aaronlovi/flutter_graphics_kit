import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch6/SubEdge.frm and SubEdge2.frm — compares
/// diagonal and omnidirectional subtractive edge detection side by side.
/// The diagonal method compares each pixel to its (x+1, y+1) neighbor only;
/// the omnidirectional method sums differences against all 8 neighbors.
class SubEdgeDemo extends StatefulWidget {
  static const _imageSize = 200.0;
  static const _shapeCount = 12;
  static const _minShapeRadius = 15.0;
  static const _maxShapeRadius = 45.0;
  static const _descriptionFontSize = 12.0;
  static const _defaultAmplify = 1.0;
  static const _maxAmplify = 10.0;
  static const _amplifyDivisions = 90;

  const SubEdgeDemo({super.key});

  @override
  State<SubEdgeDemo> createState() => _SubEdgeDemoState();
}

class _SubEdgeDemoState extends State<SubEdgeDemo> {
  ui.Image? _sourceImage;
  ui.Image? _diagonalResult;
  ui.Image? _neighborhoodResult;
  Uint8List? _diagonalPixels;
  Uint8List? _neighborhoodPixels;
  double _amplify = SubEdgeDemo._defaultAmplify;

  @override
  void initState() {
    super.initState();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    _diagonalResult?.dispose();
    _neighborhoodResult?.dispose();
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
        _buildPanelsRow(),
        const SizedBox(height: 16),
        _buildAmplifySlider(),
      ],
    ),
  );

  Widget _buildPanelsRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildPanel(
        label: 'Original',
        image: _sourceImage,
        description: 'Source image used as input to both edge detectors.',
      ),
      const SizedBox(width: 16),
      _buildPanel(
        label: 'Diagonal',
        image: _diagonalResult,
        description:
            'Each pixel = |pixel(x,y) − pixel(x+1, y+1)| per channel. '
            'Compares against one diagonal neighbor only — detects edges '
            'in the 45° direction.',
      ),
      const SizedBox(width: 16),
      _buildPanel(
        label: 'Omnidirectional',
        image: _neighborhoodResult,
        description:
            'Each pixel = sum of |pixel(x,y) − neighbor| per channel '
            'across all 8 neighbors. Detects edges in every direction '
            'with stronger responses at boundaries.',
      ),
    ],
  );

  Widget _buildPanel({
    required String label,
    required ui.Image? image,
    required String description,
  }) => SizedBox(
    width: SubEdgeDemo._imageSize,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LabeledImageBox(label: label, image: image, size: SubEdgeDemo._imageSize),
        const SizedBox(height: 8),
        Text(
          description,
          style: const TextStyle(fontSize: SubEdgeDemo._descriptionFontSize),
        ),
      ],
    ),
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

  void _regenerate() {
    _sourceImage?.dispose();
    _diagonalResult?.dispose();
    _neighborhoodResult?.dispose();
    _sourceImage = null;
    _diagonalResult = null;
    _neighborhoodResult = null;
    _diagonalPixels = null;
    _neighborhoodPixels = null;
    _amplify = SubEdgeDemo._defaultAmplify;
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: SubEdgeDemo._imageSize,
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
      _diagonalPixels = subtractiveEdge(pixels, width, height);
      _neighborhoodPixels = neighborhoodEdge(pixels, width, height);
    });

    await _applyAmplify();
  }

  Future<void> _applyAmplify() async {
    if (_diagonalPixels == null || _neighborhoodPixels == null ||
        _sourceImage == null) {
      return;
    }

    final diagAmplified = amplifyEdges(_diagonalPixels!, _amplify);
    final neighAmplified = amplifyEdges(_neighborhoodPixels!, _amplify);

    final diagImage = await imageFromBytes(
      diagAmplified,
      _sourceImage!.width,
      _sourceImage!.height,
    );
    if (!mounted) return;

    final neighImage = await imageFromBytes(
      neighAmplified,
      _sourceImage!.width,
      _sourceImage!.height,
    );
    if (!mounted) return;

    setState(() {
      _diagonalResult?.dispose();
      _neighborhoodResult?.dispose();
      _diagonalResult = diagImage;
      _neighborhoodResult = neighImage;
    });
  }
}
