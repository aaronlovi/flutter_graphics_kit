import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch8/PlayBits.frm — frame-by-frame bitmap animation
/// player with configurable FPS and three playback modes (one-time, reversing,
/// looping). Generates frames procedurally (bouncing ball) since VB6's BMP file
/// loading is not applicable in Flutter.
class PlayBitsDemo extends StatefulWidget {
  static const _title = 'Chapter 8: Bitmaps - Play Bits';
  static const _frameSize = 250.0;
  static const _defaultFrameCount = 60;
  static const _defaultFps = 30.0;
  static const _minFps = 1.0;
  static const _maxFps = 60.0;
  static const _fpsDivisions = 59;
  static const _ballRadius = 20.0;
  static const _ballStartX = 125.0;
  static const _ballStartY = 50.0;
  static const _ballVelocityX = 4.0;
  static const _ballVelocityY = 3.0;
  static const _ballColor = Color(0xFF2196F3);
  static const _backgroundColor = Color(0xFFFFFFFF);
  static const _controlPanelWidth = 220.0;
  static const _statusFontSize = 13.0;
  static const _frameCounterFontSize = 12.0;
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
  PlaybackMode _playbackMode = PlaybackMode.oneTime;
  double _fps = PlayBitsDemo._defaultFps;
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
    appBar: AppBar(title: const Text(PlayBitsDemo._title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildControlPanel(), const SizedBox(width: 16), _buildCanvas()],
      ),
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: PlayBitsDemo._controlPanelWidth,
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
    min: PlayBitsDemo._minFps,
    max: PlayBitsDemo._maxFps,
    divisions: PlayBitsDemo._fpsDivisions,
    displayValue: _fps.round().toString(),
    onChanged: (v) => setState(() {
      _fps = v;
      if (_isPlaying) {
        _restartTimer();
      }
    }),
  );

  Widget _buildPlaybackModeGroup() => CompactRadioGroup<PlaybackMode>(
    label: 'Playback Mode',
    value: _playbackMode,
    items: PlaybackMode.values,
    nameOf: (m) => m.label,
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
      style: const TextStyle(fontSize: PlayBitsDemo._frameCounterFontSize),
    );
  }

  Widget _buildStatistics() {
    if (_framesPlayed == 0) return const SizedBox.shrink();
    final seconds = _playbackDuration.inMilliseconds / Duration.millisecondsPerSecond;
    final actualFps = seconds > 0 ? _framesPlayed / seconds : 0.0;
    return Text(
      '$_framesPlayed frames / ${seconds.toStringAsFixed(PlayBitsDemo._decimalPlaces)} sec\n'
      '${actualFps.toStringAsFixed(PlayBitsDemo._decimalPlaces)} frames/sec',
      style: const TextStyle(fontSize: PlayBitsDemo._statusFontSize),
    );
  }

  Widget _buildCanvas() => Container(
    width: PlayBitsDemo._frameSize,
    height: PlayBitsDemo._frameSize,
    decoration: BoxDecoration(border: Border.all()),
    child: _frames.isEmpty
        ? const Center(child: CircularProgressIndicator())
        : RawImage(image: _frames[_currentFrame], fit: BoxFit.contain),
  );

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
    final interval = Duration(milliseconds: (Duration.millisecondsPerSecond / _fps).round());
    _playbackTimer = Timer.periodic(interval, _onTick);
  }

  void _onTick(Timer timer) {
    if (!mounted || !_isPlaying || _frames.isEmpty) return;

    final nextFrame = _currentFrame + _playDirection;

    switch (_playbackMode) {
      case PlaybackMode.oneTime:
        if (nextFrame >= _frames.length) {
          _stopPlayback();
          return;
        }
      case PlaybackMode.reversing:
        if (nextFrame >= _frames.length || nextFrame < 0) {
          _playDirection = -_playDirection;
          _onTick(timer);
          return;
        }
      case PlaybackMode.looping:
        // Handled by modulo below.
        break;
    }

    setState(() {
      if (_playbackMode == PlaybackMode.looping) {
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
    _isPlaying = false;
    if (mounted) setState(() {});
  }

  Future<void> _generateFrames() async {
    final oldFrames = _frames;

    setState(() {
      _isGenerating = true;
      _frames = [];
      _currentFrame = 0;
    });

    for (final frame in oldFrames) {
      frame.dispose();
    }

    final newFrames = <ui.Image>[];
    var x = PlayBitsDemo._ballStartX;
    var y = PlayBitsDemo._ballStartY;
    var vx = PlayBitsDemo._ballVelocityX;
    var vy = PlayBitsDemo._ballVelocityY;
    final size = PlayBitsDemo._frameSize;
    final r = PlayBitsDemo._ballRadius;

    for (var i = 0; i < PlayBitsDemo._defaultFrameCount; i++) {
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
      Paint()..color = PlayBitsDemo._backgroundColor,
    );

    // Blue ball.
    canvas.drawCircle(
      Offset(bx, by),
      PlayBitsDemo._ballRadius,
      Paint()..color = PlayBitsDemo._ballColor,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    picture.dispose();
    return image;
  }
}
