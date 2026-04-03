import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch7/Unsharp.frm — demonstrates unsharp masking,
/// which sharpens an image by subtracting a blurred copy from the original.
class UnsharpDemo extends StatefulWidget {
  static const _imageSize = 220.0;
  static const _amountMin = 0.0;
  static const _amountMax = 3.0;
  static const _amountDivisions = 30;
  static const _amountDefault = 1.0;
  static const _amountDisplayPrecision = 2;

  const UnsharpDemo({super.key});

  @override
  State<UnsharpDemo> createState() => _UnsharpDemoState();
}

class _UnsharpDemoState extends State<UnsharpDemo> {
  ui.Image? _sourceImage;
  ui.Image? _resultImage;
  Uint8List? _sourcePixels;
  double _amount = UnsharpDemo._amountDefault;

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
    title: const Text('Chapter 7: Image Processing - Unsharp Mask'),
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
        _buildAmountSlider(),
        const SizedBox(height: 12),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildAmountSlider() => SliderControl(
    label: 'Amount',
    value: _amount,
    min: UnsharpDemo._amountMin,
    max: UnsharpDemo._amountMax,
    displayValue: _amount.toStringAsFixed(UnsharpDemo._amountDisplayPrecision),
    divisions: UnsharpDemo._amountDivisions,
    onChanged: _onAmountChanged,
  );

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original',
        image: _sourceImage,
        size: UnsharpDemo._imageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: 'Unsharp Mask (amount: ${_amount.toStringAsFixed(UnsharpDemo._amountDisplayPrecision)})',
        image: _resultImage,
        size: UnsharpDemo._imageSize,
      ),
    ],
  );

  void _onAmountChanged(double value) {
    setState(() => _amount = value);
    _applyFilter();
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
    final image = await generateRandomShapesImage(size: UnsharpDemo._imageSize);
    if (!mounted) return;

    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _sourceImage = image;
      _sourcePixels = byteData!.buffer.asUint8List();
    });

    _applyFilter();
  }

  Future<void> _applyFilter() async {
    if (_sourcePixels == null || _sourceImage == null) return;

    final w = _sourceImage!.width;
    final h = _sourceImage!.height;
    final result = applyUnsharpMask(_sourcePixels!, w, h, amount: _amount);
    final image = await imageFromBytes(result, w, h);
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _resultImage?.dispose();
      _resultImage = image;
    });
  }
}
