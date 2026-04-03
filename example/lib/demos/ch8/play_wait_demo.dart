import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch8/PlayWait.frm — frame-by-frame animation
/// playback with configurable frames per second, frame count, and three
/// playback modes (one-time, reversing, looping). Generates frames
/// procedurally as a bouncing ball animation.
class PlayWaitDemo extends StatefulWidget {
  static const _canvasSize = 250.0;
  static const _defaultFrameCount = 30;
  static const _minFrameCount = 5;
  static const _maxFrameCount = 100;
  static const _defaultFps = 20.0;
  static const _minFps = 1.0;
  static const _maxFps = 60.0;
  static const _ballRadius = 20.0;
  static const _ballMargin = 20.0;
  static const _backgroundColor = Color(0xFFFFFFFF);
  static const _ballColor = Color(0xFF2196F3);
  static const _shadowColor = Color(0x40000000);
  static const _shadowOffsetX = 3.0;
  static const _shadowOffsetY = 3.0;
  static const _highlightOffsetRatio = 0.3;
  static const _highlightStartColor = Color(0x80FFFFFF);
  static const _highlightEndColor = Color(0x00FFFFFF);
  static const _bounceCount = 2;
  static const _parabolicPeak = 4.0;
  static const _controlsPanelWidth = 200.0;
  static const _millisPerSecond = 1000;
  static const _statsPrecision = 2;
  static const _statsLabelFontSize = 13.0;
  static const _resultFontSize = 12.0;

  const PlayWaitDemo({super.key});

  @override
  State<PlayWaitDemo> createState() => _PlayWaitDemoState();
}

enum _PlaybackMode { oneTime, reversing, looping }

class _PlayWaitDemoState extends State<PlayWaitDemo> {
  List<ui.Image> _frames = [];
  int _currentFrameIndex = 0;
  bool _playing = false;
  bool _generating = false;
  int _frameCount = PlayWaitDemo._defaultFrameCount;
  double _fps = PlayWaitDemo._defaultFps;
  _PlaybackMode _playbackMode = _PlaybackMode.oneTime;
  String _stats = '';
  Timer? _timer;
  int _framesPlayed = 0;
  DateTime? _playStartTime;
  bool _forward = true;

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
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 8: Animation - Play Wait'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildControls(),
        const SizedBox(width: 24),
        _buildCanvas(),
      ],
    ),
  );

  Widget _buildControls() => SizedBox(
    width: PlayWaitDemo._controlsPanelWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFrameCountSlider(),
        const SizedBox(height: 8),
        _buildFpsSlider(),
        const SizedBox(height: 12),
        _buildModeSelector(),
        const SizedBox(height: 16),
        _buildStartButton(),
        const SizedBox(height: 8),
        _buildGenerateButton(),
        const SizedBox(height: 16),
        _buildStats(),
      ],
    ),
  );

  Widget _buildFrameCountSlider() => SliderControl(
    label: 'Frames',
    value: _frameCount.toDouble(),
    min: PlayWaitDemo._minFrameCount.toDouble(),
    max: PlayWaitDemo._maxFrameCount.toDouble(),
    divisions:
        PlayWaitDemo._maxFrameCount - PlayWaitDemo._minFrameCount,
    displayValue: '$_frameCount',
    onChanged: _onFrameCountChanged,
  );

  Widget _buildFpsSlider() => SliderControl(
    label: 'Frames per second',
    value: _fps,
    min: PlayWaitDemo._minFps,
    max: PlayWaitDemo._maxFps,
    divisions: (PlayWaitDemo._maxFps - PlayWaitDemo._minFps).toInt(),
    displayValue: _fps.toInt().toString(),
    onChanged: (v) => setState(() => _fps = v),
  );

  Widget _buildModeSelector() => CompactRadioGroup<_PlaybackMode>(
    label: 'Playback Mode',
    value: _playbackMode,
    items: _PlaybackMode.values,
    nameOf: _playbackModeName,
    onChanged: (v) => setState(() => _playbackMode = v),
  );

  Widget _buildStartButton() => ElevatedButton(
    onPressed: _frames.isEmpty || _generating ? null : _togglePlayback,
    child: Text(_playing ? 'Stop' : 'Start'),
  );

  Widget _buildGenerateButton() => ElevatedButton(
    onPressed: _playing || _generating ? null : _generateFrames,
    child: Text(_generating ? 'Generating...' : 'Generate Frames'),
  );

  Widget _buildStats() => Text(
    _generating ? 'Generating frames...' : _stats,
    style: const TextStyle(fontSize: PlayWaitDemo._resultFontSize),
  );

  Widget _buildCanvas() => Column(
    children: [
      Text(
        'Frame ${_frames.isEmpty ? 0 : _currentFrameIndex + 1} / ${_frames.length}',
        style: const TextStyle(fontSize: PlayWaitDemo._statsLabelFontSize),
      ),
      const SizedBox(height: 8),
      Container(
        width: PlayWaitDemo._canvasSize,
        height: PlayWaitDemo._canvasSize,
        decoration: BoxDecoration(border: Border.all()),
        child: _buildCanvasContent(),
      ),
    ],
  );

  Widget _buildCanvasContent() {
    if (_frames.isEmpty) {
      return const Center(child: Text('No frames'));
    }
    return RawImage(
      image: _frames[_currentFrameIndex],
      width: PlayWaitDemo._canvasSize,
      height: PlayWaitDemo._canvasSize,
      fit: BoxFit.contain,
    );
  }

  String _playbackModeName(_PlaybackMode mode) => switch (mode) {
    _PlaybackMode.oneTime => 'One time',
    _PlaybackMode.reversing => 'Reversing',
    _PlaybackMode.looping => 'Looping',
  };

  void _onFrameCountChanged(double value) {
    setState(() => _frameCount = value.toInt());
  }

  void _togglePlayback() {
    if (_playing) {
      _stopPlayback();
    } else {
      _startPlayback();
    }
  }

  void _startPlayback() {
    if (_frames.isEmpty) return;

    setState(() {
      _playing = true;
      _framesPlayed = 0;
      _currentFrameIndex = 0;
      _forward = true;
      _stats = '';
      _playStartTime = DateTime.now();
    });

    final interval = Duration(
      milliseconds: (PlayWaitDemo._millisPerSecond / _fps).round(),
    );
    _timer = Timer.periodic(interval, _onTimerTick);
  }

  void _onTimerTick(Timer timer) {
    if (!_playing) {
      timer.cancel();
      return;
    }

    setState(() {
      _framesPlayed++;

      switch (_playbackMode) {
        case _PlaybackMode.oneTime:
          _advanceOneTime();
        case _PlaybackMode.reversing:
          _advanceReversing();
        case _PlaybackMode.looping:
          _advanceLooping();
      }
    });
  }

  void _advanceOneTime() {
    _currentFrameIndex++;
    if (_currentFrameIndex >= _frames.length) {
      _currentFrameIndex = _frames.length - 1;
      _stopPlayback();
    }
  }

  void _advanceReversing() {
    if (_forward) {
      _currentFrameIndex++;
      if (_currentFrameIndex >= _frames.length) {
        _currentFrameIndex = _frames.length - 2;
        _forward = false;
        if (_currentFrameIndex < 0) _currentFrameIndex = 0;
      }
    } else {
      _currentFrameIndex--;
      if (_currentFrameIndex < 0) {
        _currentFrameIndex = 1;
        _forward = true;
        if (_currentFrameIndex >= _frames.length) {
          _currentFrameIndex = 0;
        }
      }
    }
  }

  void _advanceLooping() {
    _currentFrameIndex = (_currentFrameIndex + 1) % _frames.length;
  }

  void _stopPlayback() {
    _timer?.cancel();
    _timer = null;

    final elapsed = _playStartTime != null
        ? DateTime.now().difference(_playStartTime!).inMilliseconds /
              PlayWaitDemo._millisPerSecond
        : 0.0;

    setState(() {
      _playing = false;
      if (elapsed > 0) {
        final p = PlayWaitDemo._statsPrecision;
        _stats = '$_framesPlayed frames / '
            '${elapsed.toStringAsFixed(p)} sec\n'
            '${(_framesPlayed / elapsed).toStringAsFixed(p)} frames/sec';
      }
    });
  }

  Future<void> _generateFrames() async {
    setState(() {
      _generating = true;
      _stats = '';
    });

    // Dispose old frames.
    for (final frame in _frames) {
      frame.dispose();
    }

    final newFrames = <ui.Image>[];
    final size = PlayWaitDemo._canvasSize.toInt();

    for (var i = 0; i < _frameCount; i++) {
      final t = i / (_frameCount - 1);
      final image = await _renderFrame(size, t);
      if (!mounted) {
        image.dispose();
        for (final f in newFrames) {
          f.dispose();
        }
        return;
      }
      newFrames.add(image);
    }

    if (!mounted) {
      for (final f in newFrames) {
        f.dispose();
      }
      return;
    }

    setState(() {
      _frames = newFrames;
      _currentFrameIndex = 0;
      _generating = false;
    });
  }

  Future<ui.Image> _renderFrame(int size, double t) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // White background.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      Paint()..color = PlayWaitDemo._backgroundColor,
    );

    // Bouncing ball: horizontal linear, vertical parabolic bounce.
    final margin = PlayWaitDemo._ballMargin;
    final radius = PlayWaitDemo._ballRadius;
    final range = size - 2 * margin;
    final cx = margin + t * range;
    // Parabolic bounce: y goes down and back up twice.
    final bounceT = (t * PlayWaitDemo._bounceCount) % 1.0;
    final bounceY = PlayWaitDemo._parabolicPeak * bounceT * (1 - bounceT);
    final cy = size - margin - bounceY * (range - radius);

    // Shadow.
    canvas.drawCircle(
      Offset(
        cx + PlayWaitDemo._shadowOffsetX,
        cy + PlayWaitDemo._shadowOffsetY,
      ),
      radius,
      Paint()..color = PlayWaitDemo._shadowColor,
    );

    // Ball.
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()..color = PlayWaitDemo._ballColor,
    );

    // Highlight.
    final highlightPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(
          cx - radius * PlayWaitDemo._highlightOffsetRatio,
          cy - radius * PlayWaitDemo._highlightOffsetRatio,
        ),
        radius,
        [PlayWaitDemo._highlightStartColor, PlayWaitDemo._highlightEndColor],
      );
    canvas.drawCircle(Offset(cx, cy), radius, highlightPaint);

    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    picture.dispose();
    return image;
  }
}
