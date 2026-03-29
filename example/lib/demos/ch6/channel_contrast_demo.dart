import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/histogram_chart.dart';

/// Replicates vb_reference/Ch6/BinCont2.frm — converts an image to pure black
/// and white by thresholding on a single R, G, or B channel. Three per-channel
/// histograms are shown; clicking one selects that channel and sets the cutoff.
/// A red marker line indicates the active cutoff on the selected histogram.
class ChannelContrastDemo extends StatefulWidget {
  static const _sourceImageSize = 200.0;
  static const _shapeCount = 12;
  static const _minShapeRadius = 15.0;
  static const _maxShapeRadius = 45.0;
  static const _labelFontSize = 13.0;
  static const _histogramWidth = 280.0;
  static const _histogramHeight = 100.0;
  static const _defaultCutoff = 128;
  static const _markerColor = Color(0xFFFF0000);
  static const _markerWidth = 2.0;
  static const _redBarColor = Color(0xFFE57373);
  static const _greenBarColor = Color(0xFF81C784);
  static const _blueBarColor = Color(0xFF64B5F6);

  const ChannelContrastDemo({super.key});

  @override
  State<ChannelContrastDemo> createState() => _ChannelContrastDemoState();
}

class _ChannelContrastDemoState extends State<ChannelContrastDemo> {
  ui.Image? _sourceImage;
  ui.Image? _resultImage;
  Uint8List? _sourcePixels;
  List<List<int>>? _rgbHistograms;
  ColorChannel _activeChannel = ColorChannel.red;
  int _cutoff = ChannelContrastDemo._defaultCutoff;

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
    title: const Text(
      'Chapter 6: Image Processing - Per-Channel Contrast',
    ),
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
        _buildHistogramsRow(),
        const SizedBox(height: 16),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildHistogramsRow() {
    if (_rgbHistograms == null) return const SizedBox.shrink();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildChannelHistogram(
          ColorChannel.red,
          'Red',
          ChannelContrastDemo._redBarColor,
        ),
        const SizedBox(width: 12),
        _buildChannelHistogram(
          ColorChannel.green,
          'Green',
          ChannelContrastDemo._greenBarColor,
        ),
        const SizedBox(width: 12),
        _buildChannelHistogram(
          ColorChannel.blue,
          'Blue',
          ChannelContrastDemo._blueBarColor,
        ),
      ],
    );
  }

  Widget _buildChannelHistogram(
    ColorChannel channel,
    String label,
    Color barColor,
  ) {
    final isActive = channel == _activeChannel;
    final subtitle = isActive ? ' (cutoff $_cutoff)' : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('$label$subtitle'),
        const SizedBox(height: 4),
        HistogramChart(
          counts: _rgbHistograms![channel.index],
          barColor: barColor,
          width: ChannelContrastDemo._histogramWidth,
          height: ChannelContrastDemo._histogramHeight,
          markerIndex: isActive ? _cutoff : null,
          markerColor: ChannelContrastDemo._markerColor,
          markerWidth: ChannelContrastDemo._markerWidth,
          onBinTapped: (bin) => _onChannelTapped(channel, bin),
        ),
      ],
    );
  }

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildLabeledImage('Original', _sourceImage),
      const SizedBox(width: 16),
      _buildLabeledImage(
        'Binary (${_activeChannel.name} >= $_cutoff)',
        _resultImage,
      ),
    ],
  );

  Widget _buildLabeledImage(String label, ui.Image? image) => Column(
    children: [
      _buildLabel(label),
      const SizedBox(height: 4),
      SizedBox(
        width: ChannelContrastDemo._sourceImageSize,
        height: ChannelContrastDemo._sourceImageSize,
        child: image != null
            ? RawImage(image: image, fit: BoxFit.contain)
            : const SizedBox.shrink(),
      ),
    ],
  );

  Widget _buildLabel(String text) => Text(
    text,
    style: const TextStyle(fontSize: ChannelContrastDemo._labelFontSize),
  );

  void _onChannelTapped(ColorChannel channel, int bin) {
    setState(() {
      _activeChannel = channel;
      _cutoff = bin;
    });
    _applyThreshold();
  }

  void _regenerate() {
    _sourceImage?.dispose();
    _resultImage?.dispose();
    _sourceImage = null;
    _resultImage = null;
    _sourcePixels = null;
    _rgbHistograms = null;
    _activeChannel = ColorChannel.red;
    _cutoff = ChannelContrastDemo._defaultCutoff;
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: ChannelContrastDemo._sourceImageSize,
      shapeCount: ChannelContrastDemo._shapeCount,
      minRadius: ChannelContrastDemo._minShapeRadius,
      maxRadius: ChannelContrastDemo._maxShapeRadius,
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
      _rgbHistograms = computeRgbHistograms(pixels);
    });

    _applyThreshold();
  }

  Future<void> _applyThreshold() async {
    if (_sourcePixels == null || _sourceImage == null) return;

    final result = channelThreshold(_sourcePixels!, _activeChannel, _cutoff);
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
