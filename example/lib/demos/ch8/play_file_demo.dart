import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch8/PlayFile.frm — frame-based animation playback
/// with configurable frame count, frames per second, and play mode (one-time,
/// reversing/ping-pong, looping). The VB6 original loads numbered BMP files
/// from disk; this port generates frames procedurally (a rotating gradient)
/// and plays them back with the same controls.
class PlayFileDemo extends StatefulWidget {
  static const _title = 'Chapter 8: Animation - Play File';
  static const _canvasSize = 250.0;
  static const _defaultFrameCount = 36;
  static const _defaultFps = 20;
  static const _minFrameCount = 4;
  static const _maxFrameCount = 120;
  static const _minFps = 1;
  static const _maxFps = 60;
  static const _gradientStrokeWidth = 2.0;
  static const _statusFontSize = 13.0;
  static const _controlsPanelWidth = 220.0;
  static const _frameCounterFontSize = 13.0;
  static const _degreesPerRevolution = 360.0;
  static const _statsPrecision = 2;

  const PlayFileDemo({super.key});

  @override
  State<PlayFileDemo> createState() => _PlayFileDemoState();
}

class _PlayFileDemoState extends State<PlayFileDemo> {
  int _frameCount = PlayFileDemo._defaultFrameCount;
  int _targetFps = PlayFileDemo._defaultFps;
  PlaybackMode _playMode = PlaybackMode.oneTime;
  bool _playing = false;
  bool _generating = false;

  List<ui.Image> _frames = [];
  int _currentFrame = 0;
  int _totalPlayed = 0;
  String _statusText = '';

  Timer? _timer;
  DateTime? _startTime;

  /// Direction for reversing mode: 1 = forward, -1 = backward.
  int _direction = 1;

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
    appBar: AppBar(
      title: const Text(PlayFileDemo._title),
    ),
    body: Padding(
      padding: const EdgeInsets.all(12),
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

  Widget _buildCanvas() => Column(
    children: [
      Text(
        'Frame ${_frames.isEmpty ? 0 : _currentFrame + 1} / ${_frames.length}',
        style: const TextStyle(fontSize: PlayFileDemo._frameCounterFontSize),
      ),
      const SizedBox(height: 4),
      _buildCanvasBox(),
    ],
  );

  Widget _buildCanvasBox() => Container(
    width: PlayFileDemo._canvasSize,
    height: PlayFileDemo._canvasSize,
    decoration: BoxDecoration(border: Border.all()),
    child: _generating
        ? const Center(child: CircularProgressIndicator())
        : _frames.isEmpty
            ? const SizedBox.shrink()
            : RawImage(
                image: _frames[_currentFrame],
                fit: BoxFit.contain,
              ),
  );

  Widget _buildControls() => SizedBox(
    width: PlayFileDemo._controlsPanelWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SliderControl(
          label: 'Frames to load',
          value: _frameCount.toDouble(),
          min: PlayFileDemo._minFrameCount.toDouble(),
          max: PlayFileDemo._maxFrameCount.toDouble(),
          divisions:
              PlayFileDemo._maxFrameCount - PlayFileDemo._minFrameCount,
          displayValue: '$_frameCount',
          onChanged: _onFrameCountChanged,
        ),
        const SizedBox(height: 4),
        SliderControl(
          label: 'Frames per second',
          value: _targetFps.toDouble(),
          min: PlayFileDemo._minFps.toDouble(),
          max: PlayFileDemo._maxFps.toDouble(),
          divisions: PlayFileDemo._maxFps - PlayFileDemo._minFps,
          displayValue: '$_targetFps',
          onChanged: _onFpsChanged,
        ),
        const SizedBox(height: 8),
        CompactRadioGroup<PlaybackMode>(
          label: 'Play Mode',
          value: _playMode,
          items: PlaybackMode.values,
          nameOf: (m) => m.label,
          onChanged: (v) => setState(() => _playMode = v),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _generating ? null : (_playing ? _stop : _start),
          child: Text(_playing ? 'Stop' : 'Start'),
        ),
        const SizedBox(height: 8),
        if (_statusText.isNotEmpty)
          Text(
            _statusText,
            style: const TextStyle(
              fontSize: PlayFileDemo._statusFontSize,
            ),
          ),
      ],
    ),
  );

  void _onFrameCountChanged(double v) {
    final newCount = v.round();
    if (newCount == _frameCount) return;
    _stop();
    setState(() {
      _frameCount = newCount;
      _statusText = '';
    });
    _generateFrames();
  }

  void _onFpsChanged(double v) {
    setState(() => _targetFps = v.round());
    if (!_playing) return;
    _timer?.cancel();
    _startTimer();
  }

  Future<void> _generateFrames() async {
    final oldFrames = _frames;

    setState(() {
      _generating = true;
      _frames = [];
      _currentFrame = 0;
    });

    for (final frame in oldFrames) {
      frame.dispose();
    }

    final size = PlayFileDemo._canvasSize.toInt();
    final newFrames = <ui.Image>[];

    for (var i = 0; i < _frameCount; i++) {
      final angle = (i / _frameCount) * 2 * math.pi;
      final image = await _renderGradientFrame(size, angle);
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
      _generating = false;
    });
  }

  /// Renders a single frame: a rotating linear gradient sweep.
  Future<ui.Image> _renderGradientFrame(int size, double angle) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final center = Offset(size / 2, size / 2);
    final radius = size / 2;

    // Draw rotating gradient lines from center outward.
    final paint = Paint()
      ..strokeWidth = PlayFileDemo._gradientStrokeWidth
      ..style = PaintingStyle.stroke;

    final lineCount = size;
    for (var j = 0; j < lineCount; j++) {
      final t = j / lineCount;
      final lineAngle = angle + t * 2 * math.pi;
      final end = Offset(
        center.dx + radius * math.cos(lineAngle),
        center.dy + radius * math.sin(lineAngle),
      );
      // Color cycles through hue based on angle offset.
      final hue = (t * PlayFileDemo._degreesPerRevolution) %
          PlayFileDemo._degreesPerRevolution;
      paint.color = HSVColor.fromAHSV(1.0, hue, 1.0, 1.0).toColor();
      canvas.drawLine(center, end, paint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    picture.dispose();
    return image;
  }

  void _start() {
    if (_frames.isEmpty) return;

    _currentFrame = 0;
    _totalPlayed = 0;
    _direction = 1;
    _startTime = DateTime.now();

    setState(() {
      _playing = true;
      _statusText = '';
    });
    _startTimer();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    if (!_playing) return;

    final elapsed =
        DateTime.now().difference(_startTime!).inMilliseconds /
        Duration.millisecondsPerSecond;

    setState(() {
      _playing = false;
      if (elapsed > 0) {
        _statusText =
            '$_totalPlayed frames / ${elapsed.toStringAsFixed(PlayFileDemo._statsPrecision)} sec\n'
            '${(_totalPlayed / elapsed).toStringAsFixed(PlayFileDemo._statsPrecision)} frames/sec';
      }
    });
  }

  void _startTimer() {
    final interval = Duration(
      milliseconds: (Duration.millisecondsPerSecond / _targetFps).round(),
    );
    _timer = Timer.periodic(interval, (_) => _tick());
  }

  void _tick() {
    if (!_playing || _frames.isEmpty) return;

    _totalPlayed++;

    switch (_playMode) {
      case PlaybackMode.oneTime:
        _tickOneTime();
      case PlaybackMode.reversing:
        _tickReversing();
      case PlaybackMode.looping:
        _tickLooping();
    }

    setState(() {});
  }

  void _tickOneTime() {
    _currentFrame++;
    if (_currentFrame >= _frames.length) {
      _currentFrame = _frames.length - 1;
      _stop();
    }
  }

  void _tickLooping() {
    _currentFrame = (_currentFrame + 1) % _frames.length;
  }

  void _tickReversing() {
    _currentFrame += _direction;
    if (_currentFrame >= _frames.length) {
      _currentFrame = _frames.length - 2;
      _direction = -1;
    } else if (_currentFrame < 0) {
      _currentFrame = 1;
      _direction = 1;
    }
  }
}
