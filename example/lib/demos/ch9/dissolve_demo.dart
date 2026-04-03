import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch9/Dissolve.frm — cross-fade dissolve transition
/// between two images using per-pixel linear interpolation.
///
/// Demonstrates a dissolve (cross-fade) transition between two source images.
///
/// The user can drag a blend slider to manually scrub between the two images,
/// or press Play to auto-animate the dissolve over a configurable number of
/// frames. Each intermediate frame is computed via per-pixel linear
/// interpolation: `output = (1 - t) * imageA + t * imageB`.
class DissolveDemo extends StatefulWidget {
  static const title = 'Chapter 9: Transitions - Dissolve';
  static const imageSize = 200.0;
  static const defaultNumFrames = 30;
  static const minFrames = 5;
  static const maxFrames = 60;
  static const animationFramesPerSecond = 30.0;
  static const msPerSecond = 1000;
  static const blendDisplayPrecision = 2;

  const DissolveDemo({super.key});

  @override
  State<DissolveDemo> createState() => _DissolveDemoState();
}

class _DissolveDemoState extends State<DissolveDemo>
    with SingleTickerProviderStateMixin {
  ui.Image? _imageA;
  ui.Image? _imageB;
  ui.Image? _resultImage;
  Uint8List? _pixelsA;
  Uint8List? _pixelsB;

  double _blendFactor = 0.0;
  int _numFrames = DissolveDemo.defaultNumFrames;
  bool _isPlaying = false;
  late final Ticker _ticker;
  Duration _animationStart = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _generateImages();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _imageA?.dispose();
    _imageB?.dispose();
    _resultImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(DissolveDemo.title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildControls(),
          const SizedBox(height: 12),
          _buildImages(),
        ],
      ),
    ),
  );

  // ── Private methods ──────────────────────────────────────────────────────

  Future<void> _generateImages() async {
    final imageA = await generateRandomShapesImage(
      size: DissolveDemo.imageSize,
    );
    if (!mounted) {
      imageA.dispose();
      return;
    }

    final imageB = await generateRandomShapesImage(
      size: DissolveDemo.imageSize,
    );
    if (!mounted) {
      imageA.dispose();
      imageB.dispose();
      return;
    }

    final bytesA = await imageA.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      imageA.dispose();
      imageB.dispose();
      return;
    }

    final bytesB = await imageB.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      imageA.dispose();
      imageB.dispose();
      return;
    }

    final pixelsA = bytesA!.buffer.asUint8List();
    final pixelsB = bytesB!.buffer.asUint8List();

    final dim = DissolveDemo.imageSize.toInt();
    final resultPixels = dissolveImages(pixelsA, pixelsB, _blendFactor);
    final resultImage = await imageFromBytes(resultPixels, dim, dim);
    if (!mounted) {
      imageA.dispose();
      imageB.dispose();
      resultImage.dispose();
      return;
    }

    setState(() {
      _imageA?.dispose();
      _imageB?.dispose();
      _resultImage?.dispose();
      _imageA = imageA;
      _imageB = imageB;
      _pixelsA = pixelsA;
      _pixelsB = pixelsB;
      _resultImage = resultImage;
    });
  }

  Future<void> _updateResult() async {
    if (_pixelsA == null || _pixelsB == null) return;

    final dim = DissolveDemo.imageSize.toInt();
    final resultPixels = dissolveImages(_pixelsA!, _pixelsB!, _blendFactor);
    final resultImage = await imageFromBytes(resultPixels, dim, dim);
    if (!mounted) {
      resultImage.dispose();
      return;
    }

    setState(() {
      _resultImage?.dispose();
      _resultImage = resultImage;
    });
  }

  void _startAnimation() {
    _animationStart = Duration.zero;
    setState(() => _isPlaying = true);
    _ticker.start();
  }

  void _stopAnimation() {
    _ticker.stop();
    setState(() => _isPlaying = false);
  }

  void _onTick(Duration elapsed) {
    if (_animationStart == Duration.zero) {
      _animationStart = elapsed;
    }

    final elapsedSince = elapsed - _animationStart;
    final totalDuration = Duration(
      milliseconds:
          (_numFrames / DissolveDemo.animationFramesPerSecond * DissolveDemo.msPerSecond).round(),
    );

    if (elapsedSince >= totalDuration) {
      _stopAnimation();
      setState(() => _blendFactor = 1.0);
      _updateResult();
      return;
    }

    final t = elapsedSince.inMilliseconds / totalDuration.inMilliseconds;
    setState(() => _blendFactor = t.clamp(0.0, 1.0));
    _updateResult();
  }

  Widget _buildControls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          ElevatedButton(
            onPressed: _isPlaying ? null : _generateImages,
            child: const Text('Randomize'),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed:
                _isPlaying || _pixelsA == null
                    ? null
                    : _startAnimation,
            child: const Text('Play'),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: _isPlaying ? _stopAnimation : null,
            child: const Text('Stop'),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: DissolveDemo.imageSize,
            child: SliderControl(
              label: 'Frames',
              value: _numFrames.toDouble(),
              min: DissolveDemo.minFrames.toDouble(),
              max: DissolveDemo.maxFrames.toDouble(),
              divisions: DissolveDemo.maxFrames - DissolveDemo.minFrames,
              displayValue: '$_numFrames',
              onChanged: _isPlaying
                  ? (_) {}
                  : (v) => setState(() => _numFrames = v.round()),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      SliderControl(
        label: 'Blend',
        value: _blendFactor,
        min: 0.0,
        max: 1.0,
        displayValue: _blendFactor.toStringAsFixed(DissolveDemo.blendDisplayPrecision),
        onChanged: _isPlaying
            ? (_) {}
            : (v) {
                setState(() => _blendFactor = v);
                _updateResult();
              },
      ),
    ],
  );

  Widget _buildImages() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Source A',
        size: DissolveDemo.imageSize,
        image: _imageA,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: 'Source B',
        size: DissolveDemo.imageSize,
        image: _imageB,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: 'Result (t = ${_blendFactor.toStringAsFixed(DissolveDemo.blendDisplayPrecision)})',
        size: DissolveDemo.imageSize,
        image: _resultImage,
      ),
    ],
  );
}
