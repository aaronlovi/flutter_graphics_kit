import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/labeled_image_box.dart';

/// Replicates vb_reference/Ch7/Warp.frm — demonstrates pixel-level image warp
/// transformations (Fish Eye, Twist, Wave, Small Top, Wiggles, Double Wave)
/// using inverse mapping with bilinear interpolation.
class WarpDemo extends StatefulWidget {
  static const _imageSize = 200.0;

  static const _warpModes = [
    (label: 'Fish Eye', mode: WarpMode.fishEye),
    (label: 'Twist', mode: WarpMode.twist),
    (label: 'Wave', mode: WarpMode.wave),
    (label: 'Small Top', mode: WarpMode.smallTop),
    (label: 'Wiggles', mode: WarpMode.wiggles),
    (label: 'Double Wave', mode: WarpMode.doubleWave),
  ];

  const WarpDemo({super.key});

  @override
  State<WarpDemo> createState() => _WarpDemoState();
}

class _WarpDemoState extends State<WarpDemo> {
  ui.Image? _sourceImage;
  ui.Image? _resultImage;
  Uint8List? _sourcePixels;
  var _selectedMode = WarpDemo._warpModes.first;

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
    title: const Text('Chapter 7: Image Processing - Warp'),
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
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildControls(),
        const SizedBox(width: 24),
        _buildImages(),
      ],
    ),
  );

  Widget _buildControls() => CompactRadioGroup(
    label: 'Transformation',
    value: _selectedMode,
    items: WarpDemo._warpModes,
    nameOf: (m) => m.label,
    onChanged: _onModeChanged,
  );

  Widget _buildImages() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original',
        image: _sourceImage,
        size: WarpDemo._imageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: _selectedMode.label,
        image: _resultImage,
        size: WarpDemo._imageSize,
      ),
    ],
  );

  void _onModeChanged(({String label, WarpMode mode}) mode) {
    setState(() => _selectedMode = mode);
    _applyWarp();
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
    final image = await generateRandomShapesImage(size: WarpDemo._imageSize);
    if (!mounted) {
      image.dispose();
      return;
    }

    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _sourceImage = image;
      _sourcePixels = byteData!.buffer.asUint8List();
    });

    _applyWarp();
  }

  Future<void> _applyWarp() async {
    final pixels = _sourcePixels;
    final src = _sourceImage;
    if (pixels == null || src == null) return;

    final w = src.width;
    final h = src.height;
    final result = applyWarpTransform(pixels, w, h, _selectedMode.mode);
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
