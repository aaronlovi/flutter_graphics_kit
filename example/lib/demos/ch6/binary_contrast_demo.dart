import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/histogram_chart.dart';

/// Replicates vb_reference/Ch6/BinCont.frm — converts an image to pure black
/// and white using a brightness threshold. A brightness histogram lets the user
/// click to set the cutoff; pixels with brightness >= cutoff become white, and
/// pixels below become black.
class BinaryContrastDemo extends StatefulWidget {
  static const _sourceImageSize = 200.0;
  static const _shapeCount = 12;
  static const _minShapeRadius = 15.0;
  static const _maxShapeRadius = 45.0;
  static const _labelFontSize = 13.0;
  static const _histogramWidth = 400.0;
  static const _histogramHeight = 120.0;
  static const _defaultCutoff = 128;
  static const _histogramBarColor = Color(0xFF757575);
  static const _markerColor = Color(0xFFFF0000);
  static const _markerWidth = 2.0;

  const BinaryContrastDemo({super.key});

  @override
  State<BinaryContrastDemo> createState() => _BinaryContrastDemoState();
}

class _BinaryContrastDemoState extends State<BinaryContrastDemo> {
  ui.Image? _sourceImage;
  ui.Image? _resultImage;
  Uint8List? _sourcePixels;
  List<int>? _brightnessHistogram;
  int _cutoff = BinaryContrastDemo._defaultCutoff;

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
    title: const Text('Chapter 6: Image Processing - Binary Contrast'),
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
        _buildHistogramSection(),
        const SizedBox(height: 16),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildHistogramSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildLabel('Brightness Histogram (click to set cutoff at $_cutoff)'),
      const SizedBox(height: 4),
      _buildHistogram(),
    ],
  );

  Widget _buildHistogram() {
    if (_brightnessHistogram == null) return const SizedBox.shrink();

    return HistogramChart(
      counts: _brightnessHistogram!,
      barColor: BinaryContrastDemo._histogramBarColor,
      width: BinaryContrastDemo._histogramWidth,
      height: BinaryContrastDemo._histogramHeight,
      markerIndex: _cutoff,
      markerColor: BinaryContrastDemo._markerColor,
      markerWidth: BinaryContrastDemo._markerWidth,
      onBinTapped: _onCutoffChanged,
    );
  }

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildLabeledImage('Original', _sourceImage),
      const SizedBox(width: 16),
      _buildLabeledImage('Binary (cutoff $_cutoff)', _resultImage),
    ],
  );

  Widget _buildLabeledImage(String label, ui.Image? image) => Column(
    children: [
      _buildLabel(label),
      const SizedBox(height: 4),
      SizedBox(
        width: BinaryContrastDemo._sourceImageSize,
        height: BinaryContrastDemo._sourceImageSize,
        child: image != null
            ? RawImage(image: image, fit: BoxFit.contain)
            : const SizedBox.shrink(),
      ),
    ],
  );

  Widget _buildLabel(String text) => Text(
    text,
    style: const TextStyle(fontSize: BinaryContrastDemo._labelFontSize),
  );

  void _onCutoffChanged(int bin) {
    setState(() => _cutoff = bin);
    _applyThreshold();
  }

  void _regenerate() {
    _sourceImage?.dispose();
    _resultImage?.dispose();
    _sourceImage = null;
    _resultImage = null;
    _sourcePixels = null;
    _brightnessHistogram = null;
    _cutoff = BinaryContrastDemo._defaultCutoff;
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: BinaryContrastDemo._sourceImageSize,
      shapeCount: BinaryContrastDemo._shapeCount,
      minRadius: BinaryContrastDemo._minShapeRadius,
      maxRadius: BinaryContrastDemo._maxShapeRadius,
    );
    if (!mounted) return;

    final byteData = await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (!mounted) return;

    final pixels = byteData!.buffer.asUint8List();

    setState(() {
      _sourceImage = image;
      _sourcePixels = Uint8List.fromList(pixels);
      _brightnessHistogram = computeBrightnessHistogram(pixels);
    });

    _applyThreshold();
  }

  Future<void> _applyThreshold() async {
    if (_sourcePixels == null || _sourceImage == null) return;

    final result = binaryThreshold(_sourcePixels!, _cutoff);
    final image = await imageFromBytes(
      result,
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
