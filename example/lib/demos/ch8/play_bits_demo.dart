import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

enum _PlaybackMode { oneTime, reversing, looping }

/// Replicates vb_reference/Ch8/PlayBits.frm — frame-by-frame bitmap animation
/// player with configurable FPS and three playback modes (one-time, reversing,
/// looping). Generates frames procedurally (bouncing ball) since VB6's BMP file
/// loading is not applicable in Flutter.
class PlayBitsDemo extends StatefulWidget {
  static const title = 'Chapter 8: Bitmaps - Play Bits';
  static const frameSize = 250.0;
  static const defaultFrameCount = 60;
  static const defaultFps = 30.0;
  static const minFps = 1.0;
  static const maxFps = 60.0;
  static const fpsDivisions = 59;
  static const ballRadius = 20.0;
  static const ballStartX = 125.0;
  static const ballStartY = 50.0;
  static const ballVelocityX = 4.0;
  static const ballVelocityY = 3.0;
  static const ballColor = Color(0xFF2196F3);
  static const backgroundColor = Color(0xFFFFFFFF);
  static const controlPanelWidth = 220.0;
  static const statusFontSize = 13.0;
  static const frameCounterFontSize = 12.0;
  static const _millisPerSecond = 1000.0;
  static const _decimalPlaces = 2;

  const PlayBitsDemo({super.key});

  @override
  State<PlayBitsDemo> createState() => _PlayBitsDemoState();
}

class _PlayBitsDemoState extends State<PlayBitsDemo> {
  List<ui.Image> _frames = [];
  int _currentFrame = 0;
  bool _isPlaying = false;
  bool _isGenerating = false;
  _PlaybackMode _playbackMode = _PlaybackMode.oneTime;
  double _fps = PlayBitsDemo.defaultFps;
  int _framesPlayed = 0;
  Duration _playbackDuration = Duration.zero;
  Timer? _playbackTimer;
  int _playDirection = 1;
  DateTime _playbackStartTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _generateFrames();
  }

  @override
  void dispose() {
    _stopPlayback();
    for (final frame in _frames) {
      frame.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(PlayBitsDemo.title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildControlPanel(), const SizedBox(width: 16), _buildCanvas()],
      ),
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: PlayBitsDemo.controlPanelWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFpsSlider(),
        const SizedBox(height: 12),
        _buildPlaybackModeGroup(),
        const SizedBox(height: 12),
        _buildPlayButton(),
        const SizedBox(height: 8),
        _buildRegenerateButton(),
        const SizedBox(height: 16),
        _buildFrameCounter(),
        const SizedBox(height: 8),
        _buildStatistics(),
      ],
    ),
  );

  Widget _buildFpsSlider() => SliderControl(
    label: 'Frames per second',
    value: _fps,
    min: PlayBitsDemo.minFps,
    max: PlayBitsDemo.maxFps,
    divisions: PlayBitsDemo.fpsDivisions,
    displayValue: _fps.round().toString(),
    onChanged: (v) => setState(() {
      _fps = v;
      if (_isPlaying) {
        _restartTimer();
      }
    }),
  );

  Widget _buildPlaybackModeGroup() => CompactRadioGroup<_PlaybackMode>(
    label: 'Playback Mode',
    value: _playbackMode,
    items: _PlaybackMode.values,
    nameOf: _playbackModeName,
    onChanged: (v) => setState(() => _playbackMode = v),
  );

  Widget _buildPlayButton() => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: _frames.isEmpty ? null : _togglePlayback,
      child: Text(_isPlaying ? 'Stop' : 'Start'),
    ),
  );

  Widget _buildRegenerateButton() => SizedBox(
    width: double.infinity,
    child: OutlinedButton(
      onPressed: _isPlaying || _isGenerating ? null : _generateFrames,
      child: Text(_isGenerating ? 'Generating...' : 'Regenerate'),
    ),
  );

  Widget _buildFrameCounter() {
    if (_frames.isEmpty) return const SizedBox.shrink();
    return Text(
      'Frame ${_currentFrame + 1} / ${_frames.length}',
      style: const TextStyle(fontSize: PlayBitsDemo.frameCounterFontSize),
    );
  }

  Widget _buildStatistics() {
    if (_framesPlayed == 0) return const SizedBox.shrink();
    final seconds = _playbackDuration.inMilliseconds / PlayBitsDemo._millisPerSecond;
    final actualFps = seconds > 0 ? _framesPlayed / seconds : 0.0;
    return Text(
      '$_framesPlayed frames / ${seconds.toStringAsFixed(PlayBitsDemo._decimalPlaces)} sec\n'
      '${actualFps.toStringAsFixed(PlayBitsDemo._decimalPlaces)} frames/sec',
      style: const TextStyle(fontSize: PlayBitsDemo.statusFontSize),
    );
  }

  Widget _buildCanvas() => Container(
    width: PlayBitsDemo.frameSize,
    height: PlayBitsDemo.frameSize,
    decoration: BoxDecoration(border: Border.all()),
    child: _frames.isEmpty
        ? const Center(child: CircularProgressIndicator())
        : RawImage(image: _frames[_currentFrame], fit: BoxFit.contain),
  );

  String _playbackModeName(_PlaybackMode mode) => switch (mode) {
    _PlaybackMode.oneTime => 'One time',
    _PlaybackMode.reversing => 'Reversing',
    _PlaybackMode.looping => 'Looping',
  };

  void _togglePlayback() {
    if (_isPlaying) {
      _stopPlayback();
    } else {
      _startPlayback();
    }
  }

  void _startPlayback() {
    setState(() {
      _isPlaying = true;
      _framesPlayed = 0;
      _playbackDuration = Duration.zero;
      _currentFrame = 0;
      _playDirection = 1;
    });
    _playbackStartTime = DateTime.now();
    _restartTimer();
  }

  void _restartTimer() {
    _playbackTimer?.cancel();
    final interval = Duration(milliseconds: (PlayBitsDemo._millisPerSecond / _fps).round());
    _playbackTimer = Timer.periodic(interval, _onTick);
  }

  void _onTick(Timer timer) {
    if (!_isPlaying || _frames.isEmpty) return;

    final nextFrame = _currentFrame + _playDirection;

    switch (_playbackMode) {
      case _PlaybackMode.oneTime:
        if (nextFrame >= _frames.length) {
          _stopPlayback();
          return;
        }
      case _PlaybackMode.reversing:
        if (nextFrame >= _frames.length || nextFrame < 0) {
          _playDirection = -_playDirection;
          _onTick(timer);
          return;
        }
      case _PlaybackMode.looping:
        // Handled by modulo below.
        break;
    }

    setState(() {
      if (_playbackMode == _PlaybackMode.looping) {
        _currentFrame = nextFrame % _frames.length;
      } else {
        _currentFrame = nextFrame;
      }
      _framesPlayed++;
      _playbackDuration = DateTime.now().difference(_playbackStartTime);
    });
  }

  void _stopPlayback() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
    if (_isPlaying) {
      _playbackDuration = DateTime.now().difference(_playbackStartTime);
    }
    setState(() => _isPlaying = false);
  }

  Future<void> _generateFrames() async {
    setState(() => _isGenerating = true);

    // Dispose old frames.
    for (final frame in _frames) {
      frame.dispose();
    }
    _frames = [];
    _currentFrame = 0;

    final newFrames = <ui.Image>[];
    var x = PlayBitsDemo.ballStartX;
    var y = PlayBitsDemo.ballStartY;
    var vx = PlayBitsDemo.ballVelocityX;
    var vy = PlayBitsDemo.ballVelocityY;
    final size = PlayBitsDemo.frameSize;
    final r = PlayBitsDemo.ballRadius;

    for (var i = 0; i < PlayBitsDemo.defaultFrameCount; i++) {
      // Bounce off walls.
      if (x - r <= 0 || x + r >= size) vx = -vx;
      if (y - r <= 0 || y + r >= size) vy = -vy;
      x += vx;
      y += vy;
      // Clamp to bounds.
      x = x.clamp(r, size - r);
      y = y.clamp(r, size - r);

      final image = await _renderFrame(x, y, size);
      if (!mounted) {
        image.dispose();
        for (final f in newFrames) {
          f.dispose();
        }
        return;
      }
      newFrames.add(image);
    }

    setState(() {
      _frames = newFrames;
      _isGenerating = false;
    });
  }

  Future<ui.Image> _renderFrame(double bx, double by, double size) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // White background.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size, size),
      Paint()..color = PlayBitsDemo.backgroundColor,
    );

    // Blue ball.
    canvas.drawCircle(
      Offset(bx, by),
      PlayBitsDemo.ballRadius,
      Paint()..color = PlayBitsDemo.ballColor,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    picture.dispose();
    return image;
  }
}
