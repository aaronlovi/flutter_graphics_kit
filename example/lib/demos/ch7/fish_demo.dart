import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';

/// Replicates vb_reference/Ch7/Fish.frm — applies a radial fisheye warp
/// centred at a user-selected point. Pixels near the tapped location are
/// magnified; pixels far away are compressed.
class FishDemo extends StatefulWidget {
  static const _imageSize = 200.0;
  static const _shapeCount = 14;
  static const _minRadius = 10.0;
  static const _maxRadius = 38.0;
  static const _crosshairRadius = 8.0;
  static const _crosshairStrokeWidth = 1.5;
  static const _crosshairColor = Color(0xFFFF0000);
  static const _defaultHitFraction = 0.5;

  const FishDemo({super.key});

  @override
  State<FishDemo> createState() => _FishDemoState();
}

class _FishDemoState extends State<FishDemo> {
  ui.Image? _sourceImage;
  ui.Image? _resultImage;
  Uint8List? _sourcePixels;

  /// Hit point as a fraction of image size (so it survives regeneration).
  double _hitFractionX = FishDemo._defaultHitFraction;
  double _hitFractionY = FishDemo._defaultHitFraction;

  @override
  void initState() {
    super.initState();
    _generateAndWarp();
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
    title: const Text('Chapter 7: Image Processing - Fish Eye'),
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
          'Tap anywhere on the original image to set the distortion centre. '
          'Pixels near the tapped point are magnified; pixels far away are '
          'compressed toward the edges.',
        ),
        const SizedBox(height: 16),
        _buildImagesRow(),
      ],
    ),
  );

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original (tap to set centre)',
        size: FishDemo._imageSize,
        child: _buildTappableOriginal(),
      ),
      const SizedBox(width: 24),
      LabeledImageBox(
        label: 'Fish Eye',
        size: FishDemo._imageSize,
        image: _resultImage,
      ),
    ],
  );

  Widget _buildTappableOriginal() => GestureDetector(
    onTapDown: _onTapDown,
    child: Stack(
      children: [
        SizedBox(
          width: FishDemo._imageSize,
          height: FishDemo._imageSize,
          child: _sourceImage != null
              ? RawImage(image: _sourceImage, fit: BoxFit.contain)
              : const SizedBox.shrink(),
        ),
        Positioned.fill(child: CustomPaint(painter: _CrosshairPainter(
          fractionX: _hitFractionX,
          fractionY: _hitFractionY,
        ))),
      ],
    ),
  );

  void _onTapDown(TapDownDetails details) {
    final fx = (details.localPosition.dx / FishDemo._imageSize).clamp(0.0, 1.0);
    final fy = (details.localPosition.dy / FishDemo._imageSize).clamp(0.0, 1.0);
    setState(() {
      _hitFractionX = fx;
      _hitFractionY = fy;
    });
    _applyWarp();
  }

  Future<void> _regenerate() async {
    _hitFractionX = FishDemo._defaultHitFraction;
    _hitFractionY = FishDemo._defaultHitFraction;
    await _generateAndWarp();
  }

  Future<void> _generateAndWarp() async {
    final source = await generateRandomShapesImage(
      size: FishDemo._imageSize,
      shapeCount: FishDemo._shapeCount,
      minRadius: FishDemo._minRadius,
      maxRadius: FishDemo._maxRadius,
    );

    if (!mounted) {
      source.dispose();
      return;
    }

    final byteData = await source.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (!mounted) {
      source.dispose();
      return;
    }

    final pixels = byteData!.buffer.asUint8List();
    final result = await _computeWarp(pixels, source.width, source.height);
    if (!mounted) {
      source.dispose();
      result.dispose();
      return;
    }

    setState(() {
      _sourceImage?.dispose();
      _resultImage?.dispose();
      _sourceImage = source;
      _sourcePixels = pixels;
      _resultImage = result;
    });
  }

  Future<void> _applyWarp() async {
    final pixels = _sourcePixels;
    final source = _sourceImage;
    if (pixels == null || source == null) return;

    final result = await _computeWarp(pixels, source.width, source.height);
    if (!mounted) {
      result.dispose();
      return;
    }

    setState(() {
      _resultImage?.dispose();
      _resultImage = result;
    });
  }

  Future<ui.Image> _computeWarp(
    Uint8List pixels,
    int width,
    int height,
  ) async {
    final hitX = _hitFractionX * (width - 1);
    final hitY = _hitFractionY * (height - 1);

    final dx = hitX > width / 2 ? hitX : width - hitX;
    final dy = hitY > height / 2 ? hitY : height - hitY;
    final rMax = sqrt(dx * dx + dy * dy);

    final warped = applyFisheyeWarp(pixels, width, height, hitX, hitY, rMax);
    return imageFromBytes(warped, width, height);
  }
}

/// Paints a small red crosshair at the fractional position ([fractionX], [fractionY]).
class _CrosshairPainter extends CustomPainter {
  final double fractionX;
  final double fractionY;

  const _CrosshairPainter({required this.fractionX, required this.fractionY});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = fractionX * size.width;
    final cy = fractionY * size.height;
    final r = FishDemo._crosshairRadius;
    final paint = Paint()
      ..color = FishDemo._crosshairColor
      ..strokeWidth = FishDemo._crosshairStrokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(cx - r, cy), Offset(cx + r, cy), paint);
    canvas.drawLine(Offset(cx, cy - r), Offset(cx, cy + r), paint);
    canvas.drawCircle(Offset(cx, cy), r, paint);
  }

  @override
  bool shouldRepaint(_CrosshairPainter old) =>
      old.fractionX != fractionX || old.fractionY != fractionY;
}
