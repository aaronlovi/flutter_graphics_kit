import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch9/Fade.frm — fades an image to black over a
/// configurable number of frames. Uses a ColorFilter matrix to scale RGB
/// channels by a decreasing fraction, producing a smooth fade-to-black
/// transition. Supports both interactive slider control and animated playback.
class FadeDemo extends StatefulWidget {
  static const _title = 'Chapter 9: Image Transitions - Fade';
  static const _canvasSize = 300.0;
  static const _defaultNumFrames = 10;
  static const _minNumFrames = 2;
  static const _maxNumFrames = 30;
  static const _defaultFps = 8.0;
  static const _minFps = 1.0;
  static const _maxFps = 30.0;
  static const _controlsPanelWidth = 220.0;
  static const _frameLabelFontSize = 13.0;
  static const _msPerSecond = 1000;
  static const _percentMultiplier = 100;

  const FadeDemo({super.key});

  @override
  State<FadeDemo> createState() => _FadeDemoState();
}

class _FadeDemoState extends State<FadeDemo> {
  ui.Image? _image;
  int _numFrames = FadeDemo._defaultNumFrames;
  int _currentFrame = 0;
  double _fps = FadeDemo._defaultFps;
  bool _playing = false;
  Timer? _timer;

  double get _fraction =>
      _numFrames > 0 ? (_numFrames - _currentFrame) / _numFrames : 1.0;

  @override
  void initState() {
    super.initState();
    _generateImage();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(FadeDemo._title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCanvas(),
          const SizedBox(width: 16),
          SizedBox(
            width: FadeDemo._controlsPanelWidth,
            child: _buildControls(),
          ),
        ],
      ),
    ),
  );

  Future<void> _generateImage() async {
    final image = await generateRandomShapesImage(
      size: FadeDemo._canvasSize,
    );
    if (!mounted) {
      image.dispose();
      return;
    }
    setState(() {
      _image?.dispose();
      _image = image;
    });
  }

  void _play() {
    if (_playing) return;
    setState(() {
      _playing = true;
      _currentFrame = 0;
    });
    final interval = Duration(
      milliseconds: (FadeDemo._msPerSecond / _fps).round(),
    );
    _timer = Timer.periodic(interval, _onTimerTick);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    setState(() => _playing = false);
  }

  void _reset() {
    _stop();
    setState(() => _currentFrame = 0);
  }

  void _onTimerTick(Timer timer) {
    if (_currentFrame >= _numFrames) {
      _stop();
      return;
    }
    setState(() => _currentFrame++);
  }

  Widget _buildCanvas() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Frame $_currentFrame / $_numFrames'
        '  (brightness: ${(_fraction * FadeDemo._percentMultiplier).round()}%)',
        style: const TextStyle(fontSize: FadeDemo._frameLabelFontSize),
      ),
      const SizedBox(height: 4),
      SizedBox(
        width: FadeDemo._canvasSize,
        height: FadeDemo._canvasSize,
        child: _image != null
            ? ColorFiltered(
                colorFilter: ColorFilter.matrix(_fadeMatrix(_fraction)),
                child: RawImage(image: _image, fit: BoxFit.contain),
              )
            : const SizedBox.shrink(),
      ),
    ],
  );

  Widget _buildControls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SliderControl(
        label: 'Frames',
        value: _numFrames.toDouble(),
        min: FadeDemo._minNumFrames.toDouble(),
        max: FadeDemo._maxNumFrames.toDouble(),
        divisions: FadeDemo._maxNumFrames - FadeDemo._minNumFrames,
        displayValue: '$_numFrames',
        onChanged: _playing
            ? (_) {}
            : (v) => setState(() {
                  _numFrames = v.round();
                  _currentFrame = _currentFrame.clamp(0, _numFrames);
                }),
      ),
      SliderControl(
        label: 'Frame',
        value: _currentFrame.toDouble(),
        min: 0,
        max: _numFrames.toDouble(),
        divisions: _numFrames,
        displayValue: '$_currentFrame',
        onChanged: _playing
            ? (_) {}
            : (v) => setState(() => _currentFrame = v.round()),
      ),
      SliderControl(
        label: 'FPS',
        value: _fps,
        min: FadeDemo._minFps,
        max: FadeDemo._maxFps,
        divisions: (FadeDemo._maxFps - FadeDemo._minFps).round(),
        displayValue: '${_fps.round()}',
        onChanged: _playing
            ? (_) {}
            : (v) => setState(() => _fps = v),
      ),
      const SizedBox(height: 12),
      _buildPlaybackButtons(),
      const SizedBox(height: 12),
      ElevatedButton(
        onPressed: _playing ? null : _generateImage,
        child: const Text('New Image'),
      ),
    ],
  );

  Widget _buildPlaybackButtons() => Wrap(
    spacing: 8,
    children: [
      ElevatedButton(
        onPressed: _playing ? null : _play,
        child: const Text('Play'),
      ),
      ElevatedButton(
        onPressed: _playing ? _stop : null,
        child: const Text('Stop'),
      ),
      ElevatedButton(
        onPressed: _playing ? null : _reset,
        child: const Text('Reset'),
      ),
    ],
  );

  /// Builds a 4x5 color matrix that scales R, G, B by [fraction],
  /// leaving alpha unchanged. At fraction 1.0 the image is unchanged;
  /// at 0.0 the image is fully black.
  List<double> _fadeMatrix(double fraction) => <double>[
    fraction, 0, 0, 0, 0, //
    0, fraction, 0, 0, 0,
    0, 0, fraction, 0, 0,
    0, 0, 0, 1, 0,
  ];
}
