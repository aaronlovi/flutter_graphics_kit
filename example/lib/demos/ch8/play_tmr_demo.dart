/// Replicates vb_reference/Ch8/PlayTmr.frm — timer-driven frame animation
/// with live-adjustable interval and three playback modes (one-time,
/// reversing, looping).
///
/// The VB6 original uses a VB Timer control to drive playback of pre-loaded
/// BMP frames. This Flutter port generates frames procedurally (a rotating
/// polygon with trail) and plays them via [Timer.periodic], allowing the
/// timer interval to be changed on-the-fly during playback — the key
/// distinction from the busy-wait approach in PlayWait.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

enum _PlaybackMode { oneTime, reversing, looping }

/// Timer-driven frame animation demo with live-adjustable speed.
class PlayTmrDemo extends StatefulWidget {
  static const _title = 'Chapter 8: Animation - Play Timer';
  static const _canvasSize = 250.0;
  static const _defaultFrameCount = 60;
  static const _minFrameCount = 10;
  static const _maxFrameCount = 120;
  static const _defaultFps = 20;
  static const _minFps = 1;
  static const _maxFps = 60;
  static const _polygonSides = 5;
  static const _polygonRadius = 60.0;
  static const _trailCount = 6;
  static const _trailAlphaStep = 30;
  static const _trailScaleStep = 0.08;
  static const _trailSpacingMultiplier = 2;
  static const _maxAlpha = 255;
  static const _polygonStrokeWidth = 3.0;
  static const _backgroundColor = Color(0xFFFFFFFF);
  static const _polygonColor = Color(0xFF2196F3);
  static const _overlayFontSize = 12.0;
  static const _overlayBackgroundColor = Color(0x99000000);
  static const _overlayTextColor = Color(0xFFFFFFFF);
  static const _overlayPaddingH = 6.0;
  static const _overlayPaddingV = 3.0;
  static const _overlayBorderRadius = 4.0;
  static const _statsFontSize = 13.0;
  static const _controlPanelWidth = 210.0;
  static const _millisPerSecond = 1000;

  const PlayTmrDemo({super.key});

  @override
  State<PlayTmrDemo> createState() => _PlayTmrDemoState();
}

class _PlayTmrDemoState extends State<PlayTmrDemo> {
  List<ui.Image> _frames = [];
  int _currentFrame = 0;
  int _frameCount = PlayTmrDemo._defaultFrameCount;
  int _fps = PlayTmrDemo._defaultFps;
  _PlaybackMode _mode = _PlaybackMode.oneTime;
  bool _isPlaying = false;
  bool _isGenerating = false;
  bool _runForward = true;
  Timer? _timer;

  int _framesPlayed = 0;
  DateTime? _startTime;
  String _statsText = '';

  @override
  void initState() {
    super.initState();
    _generateFrames();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final frame in _frames) {
      frame.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(PlayTmrDemo._title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildControls(),
          const SizedBox(width: 16),
          _buildCanvas(),
        ],
      ),
    ),
  );

  Widget _buildControls() => SizedBox(
    width: PlayTmrDemo._controlPanelWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFrameCountSlider(),
        _buildFpsSlider(),
        const SizedBox(height: 8),
        _buildModeSelector(),
        const SizedBox(height: 16),
        _buildStartButton(),
        const SizedBox(height: 8),
        _buildGenerateButton(),
        const SizedBox(height: 12),
        _buildStats(),
      ],
    ),
  );

  Widget _buildFrameCountSlider() => SliderControl(
    label: 'Frames',
    value: _frameCount.toDouble(),
    min: PlayTmrDemo._minFrameCount.toDouble(),
    max: PlayTmrDemo._maxFrameCount.toDouble(),
    divisions: PlayTmrDemo._maxFrameCount - PlayTmrDemo._minFrameCount,
    displayValue: '$_frameCount',
    onChanged: _onFrameCountChanged,
  );

  Widget _buildFpsSlider() => SliderControl(
    label: 'FPS (timer interval: ${_frameDurationMs}ms)',
    value: _fps.toDouble(),
    min: PlayTmrDemo._minFps.toDouble(),
    max: PlayTmrDemo._maxFps.toDouble(),
    divisions: PlayTmrDemo._maxFps - PlayTmrDemo._minFps,
    displayValue: '$_fps',
    onChanged: _onFpsChanged,
  );

  Widget _buildModeSelector() => CompactRadioGroup<_PlaybackMode>(
    label: 'Playback Mode',
    value: _mode,
    items: _PlaybackMode.values,
    nameOf: _playbackModeName,
    onChanged: (v) => setState(() => _mode = v),
  );

  Widget _buildStartButton() => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: _frames.isEmpty || _isGenerating ? null : _togglePlayback,
      child: Text(_isPlaying ? 'Stop' : 'Start'),
    ),
  );

  Widget _buildGenerateButton() => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: _isPlaying || _isGenerating ? null : _generateFrames,
      child: Text(_isGenerating ? 'Generating...' : 'Regenerate'),
    ),
  );

  Widget _buildStats() => Text(
    _isGenerating ? 'Generating frames...' : _statsText,
    style: const TextStyle(fontSize: PlayTmrDemo._statsFontSize),
  );

  Widget _buildCanvas() => Column(
    children: [
      Container(
        width: PlayTmrDemo._canvasSize,
        height: PlayTmrDemo._canvasSize,
        decoration: BoxDecoration(border: Border.all()),
        child: _buildCanvasContent(),
      ),
    ],
  );

  Widget _buildCanvasContent() {
    if (_frames.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(
      children: [
        RawImage(
          image: _frames[_currentFrame],
          width: PlayTmrDemo._canvasSize,
          height: PlayTmrDemo._canvasSize,
          fit: BoxFit.contain,
        ),
        _buildFrameOverlay(),
      ],
    );
  }

  Widget _buildFrameOverlay() => Positioned(
    left: PlayTmrDemo._overlayPaddingH,
    top: PlayTmrDemo._overlayPaddingV,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PlayTmrDemo._overlayPaddingH,
        vertical: PlayTmrDemo._overlayPaddingV,
      ),
      decoration: BoxDecoration(
        color: PlayTmrDemo._overlayBackgroundColor,
        borderRadius: BorderRadius.circular(
          PlayTmrDemo._overlayBorderRadius,
        ),
      ),
      child: Text(
        'Frame ${_currentFrame + 1} / ${_frames.length}',
        style: const TextStyle(
          color: PlayTmrDemo._overlayTextColor,
          fontSize: PlayTmrDemo._overlayFontSize,
        ),
      ),
    ),
  );

  int get _frameDurationMs =>
      (PlayTmrDemo._millisPerSecond / _fps).round();

  String _playbackModeName(_PlaybackMode mode) => switch (mode) {
    _PlaybackMode.oneTime => 'One time',
    _PlaybackMode.reversing => 'Reversing',
    _PlaybackMode.looping => 'Looping',
  };

  void _onFrameCountChanged(double value) {
    if (_isPlaying) return;
    setState(() => _frameCount = value.round());
  }

  void _onFpsChanged(double value) {
    setState(() {
      _fps = value.round();
      if (_isPlaying) {
        _restartTimer();
      }
    });
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(
      Duration(milliseconds: _frameDurationMs),
      (_) => _advanceFrame(),
    );
  }

  void _togglePlayback() {
    if (_isPlaying) {
      _stopAnimation();
    } else {
      _startAnimation();
    }
  }

  void _startAnimation() {
    setState(() {
      _isPlaying = true;
      _framesPlayed = 0;
      _currentFrame = 0;
      _runForward = true;
      _statsText = '';
      _startTime = DateTime.now();
    });
    _restartTimer();
  }

  void _stopAnimation() {
    _timer?.cancel();
    _timer = null;
    final elapsed = DateTime.now().difference(_startTime!);
    final seconds =
        elapsed.inMilliseconds / PlayTmrDemo._millisPerSecond;
    final actualFps = seconds > 0 ? _framesPlayed / seconds : 0.0;
    setState(() {
      _isPlaying = false;
      _statsText = '$_framesPlayed frames / '
          '${seconds.toStringAsFixed(2)} sec\n'
          '${actualFps.toStringAsFixed(2)} frames/sec';
    });
  }

  void _advanceFrame() {
    setState(() {
      _framesPlayed++;

      if (_runForward) {
        _currentFrame++;
        if (_currentFrame >= _frames.length) {
          switch (_mode) {
            case _PlaybackMode.oneTime:
              _currentFrame = _frames.length - 1;
              _stopAnimation();
              return;
            case _PlaybackMode.reversing:
              _runForward = false;
              _currentFrame = _frames.length - 2;
            case _PlaybackMode.looping:
              _currentFrame = 0;
          }
        }
      } else {
        _currentFrame--;
        if (_currentFrame < 0) {
          _runForward = true;
          _currentFrame = 1;
        }
      }
    });
  }

  Future<void> _generateFrames() async {
    setState(() {
      _isGenerating = true;
      _statsText = '';
      _currentFrame = 0;
    });

    final oldFrames = _frames;
    final newFrames = <ui.Image>[];

    for (var i = 0; i < _frameCount; i++) {
      final image = await _renderFrame(i, _frameCount);
      if (!mounted) {
        image.dispose();
        for (final f in newFrames) {
          f.dispose();
        }
        return;
      }
      newFrames.add(image);
    }

    for (final frame in oldFrames) {
      frame.dispose();
    }

    setState(() {
      _frames = newFrames;
      _isGenerating = false;
    });
  }

  /// Renders a single frame: a rotating polygon with fading trail.
  Future<ui.Image> _renderFrame(int frameIndex, int totalFrames) async {
    final size = PlayTmrDemo._canvasSize;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size, size),
      Paint()..color = PlayTmrDemo._backgroundColor,
    );

    final center = Offset(size / 2, size / 2);
    final baseAngle = (frameIndex / totalFrames) * 2 * pi;

    // Draw trail (older = fainter and smaller).
    for (var t = PlayTmrDemo._trailCount; t >= 1; t--) {
      final trailAngle = baseAngle -
          t * (2 * pi / totalFrames) * PlayTmrDemo._trailSpacingMultiplier;
      final alphaInt = (PlayTmrDemo._maxAlpha -
              t * PlayTmrDemo._trailAlphaStep)
          .clamp(0, PlayTmrDemo._maxAlpha);
      if (alphaInt <= 0) continue;
      final scale = 1.0 - t * PlayTmrDemo._trailScaleStep;
      final trailColor = PlayTmrDemo._polygonColor.withAlpha(alphaInt);
      _drawPolygon(
        canvas,
        center,
        PlayTmrDemo._polygonRadius * scale,
        PlayTmrDemo._polygonSides,
        trailAngle,
        trailColor,
      );
    }

    // Draw current polygon.
    _drawPolygon(
      canvas,
      center,
      PlayTmrDemo._polygonRadius,
      PlayTmrDemo._polygonSides,
      baseAngle,
      PlayTmrDemo._polygonColor,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    picture.dispose();
    return image;
  }

  void _drawPolygon(
    Canvas canvas,
    Offset center,
    double radius,
    int sides,
    double angle,
    Color color,
  ) {
    final path = Path();
    for (var i = 0; i < sides; i++) {
      final a = angle + i * 2 * pi / sides;
      final point = Offset(
        center.dx + radius * cos(a),
        center.dy + radius * sin(a),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = PlayTmrDemo._polygonStrokeWidth;
    canvas.drawPath(path, paint);
  }
}
