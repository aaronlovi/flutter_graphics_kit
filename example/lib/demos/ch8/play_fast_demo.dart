import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Playback mode for the frame animation.
enum _PlayMode { oneTime, reversing, looping }

/// Replicates vb_reference/Ch8/PlayFast.frm — pre-renders animation frames
/// into memory, then plays them back as fast as possible using a Ticker,
/// measuring frames-per-second performance. Supports three playback modes:
/// one time, reversing (ping-pong), and looping.
class PlayFastDemo extends StatefulWidget {
  static const _canvasSize = 250.0;
  static const _defaultFrameCount = 50;
  static const _minFrameCount = 10;
  static const _maxFrameCount = 200;
  static const _ballRadius = 20.0;
  static const _ballBounceMargin = 20.0;
  static const _ballStrokeWidth = 3.0;
  static const _backgroundShapeCount = 8;
  static const _backgroundMinSize = 20.0;
  static const _backgroundMaxSize = 80.0;
  static const _statusFontSize = 13.0;
  static const _resultFontSize = 14.0;
  static const _controlsPanelWidth = 200.0;
  static const _ballFillColor = Color(0xFF2196F3);
  static const _ballOutlineColor = Color(0xFF000000);
  static const _backgroundColor = Color(0xFFFFFFFF);
  static const _xBounceMultiplier = 3.0;
  static const _yBounceMultiplier = 2.0;
  static const _yieldInterval = 5;

  const PlayFastDemo({super.key});

  @override
  State<PlayFastDemo> createState() => _PlayFastDemoState();
}

class _PlayFastDemoState extends State<PlayFastDemo>
    with SingleTickerProviderStateMixin {
  int _frameCount = PlayFastDemo._defaultFrameCount;
  var _playMode = _PlayMode.oneTime;
  List<ui.Image>? _frames;
  int _currentFrame = 0;
  bool _playing = false;
  bool _generating = false;
  int _generatedCount = 0;
  int _direction = 1;

  // Performance tracking.
  int _framesPlayed = 0;
  DateTime? _playStartTime;
  String _resultText = '';

  Ticker? _ticker;

  @override
  void initState() {
    super.initState();
    _generateFrames();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _disposeFrames();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 8: Animation - Play Fast'),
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
    width: PlayFastDemo._controlsPanelWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFrameCountSlider(),
        const SizedBox(height: 12),
        _buildPlayModeRadio(),
        const SizedBox(height: 12),
        _buildButtons(),
        const SizedBox(height: 12),
        _buildStatus(),
      ],
    ),
  );

  Widget _buildFrameCountSlider() => SliderControl(
    label: 'Frames to generate',
    value: _frameCount.toDouble(),
    min: PlayFastDemo._minFrameCount.toDouble(),
    max: PlayFastDemo._maxFrameCount.toDouble(),
    divisions: PlayFastDemo._maxFrameCount - PlayFastDemo._minFrameCount,
    displayValue: '$_frameCount',
    onChanged: _playing || _generating
        ? (_) {}
        : (v) => setState(() => _frameCount = v.round()),
  );

  Widget _buildPlayModeRadio() => CompactRadioGroup<_PlayMode>(
    label: 'Playback Mode',
    value: _playMode,
    items: _PlayMode.values,
    nameOf: _playModeName,
    onChanged: _playing
        ? (_) {}
        : (v) => setState(() => _playMode = v),
  );

  Widget _buildButtons() => Row(
    children: [
      ElevatedButton(
        onPressed: _playing || _generating ? null : _generateFrames,
        child: const Text('Generate'),
      ),
      const SizedBox(width: 8),
      ElevatedButton(
        onPressed: _frames != null && !_generating
            ? (_playing ? _stop : _start)
            : null,
        child: Text(_playing ? 'Stop' : 'Start'),
      ),
    ],
  );

  Widget _buildStatus() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_generating)
        Text(
          'Generating frame $_generatedCount / $_frameCount...',
          style: const TextStyle(fontSize: PlayFastDemo._statusFontSize),
        ),
      if (_resultText.isNotEmpty)
        Text(
          _resultText,
          style: const TextStyle(fontSize: PlayFastDemo._resultFontSize),
        ),
    ],
  );

  Widget _buildCanvas() => Container(
    width: PlayFastDemo._canvasSize,
    height: PlayFastDemo._canvasSize,
    decoration: BoxDecoration(border: Border.all()),
    child: _frames != null && _frames!.isNotEmpty
        ? RawImage(
            image: _frames![_currentFrame],
            fit: BoxFit.contain,
          )
        : const SizedBox.shrink(),
  );

  String _playModeName(_PlayMode mode) => switch (mode) {
    _PlayMode.oneTime => 'One time',
    _PlayMode.reversing => 'Reversing',
    _PlayMode.looping => 'Looping',
  };

  void _disposeFrames() {
    if (_frames == null) return;
    for (final frame in _frames!) {
      frame.dispose();
    }
    _frames = null;
  }

  Future<void> _generateFrames() async {
    setState(() {
      _generating = true;
      _generatedCount = 0;
      _resultText = '';
    });
    _disposeFrames();

    final frames = <ui.Image>[];
    final size = PlayFastDemo._canvasSize.toInt();

    // Pre-generate random background shapes once.
    final backgroundShapes = _generateBackgroundShapes();

    for (var i = 0; i < _frameCount; i++) {
      final image = _renderFrame(i, size, backgroundShapes);
      if (!mounted) {
        image.dispose();
        for (final f in frames) {
          f.dispose();
        }
        return;
      }
      frames.add(image);
      _generatedCount = i + 1;

      // Yield every few frames so UI stays responsive.
      if (i % PlayFastDemo._yieldInterval == 0) {
        setState(() {});
        await Future<void>.delayed(Duration.zero);
        if (!mounted) {
          for (final f in frames) {
            f.dispose();
          }
          return;
        }
      }
    }

    setState(() {
      _frames = frames;
      _currentFrame = 0;
      _generating = false;
    });
  }

  List<_BackgroundShape> _generateBackgroundShapes() =>
      List.generate(PlayFastDemo._backgroundShapeCount, (_) {
        final x = rng.nextDouble() * PlayFastDemo._canvasSize;
        final y = rng.nextDouble() * PlayFastDemo._canvasSize;
        final w = PlayFastDemo._backgroundMinSize +
            rng.nextDouble() *
                (PlayFastDemo._backgroundMaxSize -
                    PlayFastDemo._backgroundMinSize);
        final h = PlayFastDemo._backgroundMinSize +
            rng.nextDouble() *
                (PlayFastDemo._backgroundMaxSize -
                    PlayFastDemo._backgroundMinSize);
        return _BackgroundShape(
          rect: Rect.fromLTWH(x, y, w, h),
          color: randomColor(),
          isCircle: rng.nextBool(),
        );
      });

  ui.Image _renderFrame(
    int frameIndex,
    int size,
    List<_BackgroundShape> background,
  ) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final sizeD = size.toDouble();

    // White background.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, sizeD, sizeD),
      Paint()..color = PlayFastDemo._backgroundColor,
    );

    // Background shapes.
    final shapePaint = Paint();
    for (final shape in background) {
      shapePaint.color = shape.color;
      if (shape.isCircle) {
        canvas.drawOval(shape.rect, shapePaint);
      } else {
        canvas.drawRect(shape.rect, shapePaint);
      }
    }

    // Bouncing ball: compute position based on frame index.
    final ballPos = _computeBallPosition(frameIndex, sizeD);
    final ballPaint = Paint()
      ..color = PlayFastDemo._ballFillColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(ballPos, PlayFastDemo._ballRadius, ballPaint);

    // Ball outline.
    final outlinePaint = Paint()
      ..color = PlayFastDemo._ballOutlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = PlayFastDemo._ballStrokeWidth;
    canvas.drawCircle(ballPos, PlayFastDemo._ballRadius, outlinePaint);

    final picture = recorder.endRecording();
    final image = picture.toImageSync(size, size);
    picture.dispose();
    return image;
  }

  Offset _computeBallPosition(int frameIndex, double canvasSize) {
    final margin = PlayFastDemo._ballBounceMargin + PlayFastDemo._ballRadius;
    final range = canvasSize - margin * 2;

    // Ball bounces back and forth along X and Y independently.
    final t = frameIndex / _frameCount;
    final x = _bounce(t * PlayFastDemo._xBounceMultiplier, range) + margin;
    final y = _bounce(t * PlayFastDemo._yBounceMultiplier, range) + margin;
    return Offset(x, y);
  }

  /// Returns a value in [0, range] that bounces back and forth.
  double _bounce(double t, double range) {
    // Normalize t into [0, 2] cycle.
    final cycle = t % 2.0;
    return cycle <= 1.0 ? cycle * range : (2.0 - cycle) * range;
  }

  void _start() {
    if (_frames == null || _frames!.isEmpty) return;

    setState(() {
      _playing = true;
      _currentFrame = 0;
      _direction = 1;
      _framesPlayed = 0;
      _resultText = '';
      _playStartTime = DateTime.now();
    });

    _ticker?.dispose();
    _ticker = createTicker(_onTick);
    _ticker!.start();
  }

  void _onTick(Duration elapsed) {
    if (!_playing || _frames == null) return;

    final totalFrames = _frames!.length;
    _framesPlayed++;

    switch (_playMode) {
      case _PlayMode.oneTime:
        _currentFrame++;
        if (_currentFrame >= totalFrames) {
          _finishPlayback();
          return;
        }

      case _PlayMode.reversing:
        _currentFrame += _direction;
        if (_currentFrame >= totalFrames) {
          _direction = -1;
          _currentFrame = totalFrames - 2;
        } else if (_currentFrame < 0) {
          _direction = 1;
          _currentFrame = 1;
        }

      case _PlayMode.looping:
        _currentFrame = (_currentFrame + 1) % totalFrames;
    }

    setState(() {});
  }

  void _stop() {
    _ticker?.stop();
    _ticker?.dispose();
    _ticker = null;

    _showResults();
    setState(() => _playing = false);
  }

  void _finishPlayback() {
    _ticker?.stop();
    _ticker?.dispose();
    _ticker = null;

    _showResults();
    setState(() => _playing = false);
  }

  void _showResults() {
    if (_playStartTime == null || _framesPlayed == 0) return;

    final elapsed = DateTime.now().difference(_playStartTime!);
    final seconds = elapsed.inMilliseconds / Duration.millisecondsPerSecond;
    if (seconds <= 0) return;

    final fps = _framesPlayed / seconds;
    setState(() {
      _resultText = '$_framesPlayed frames / '
          '${seconds.toStringAsFixed(2)} sec\n'
          '${fps.toStringAsFixed(1)} frames/sec';
    });
  }
}

class _BackgroundShape {
  final Rect rect;
  final Color color;
  final bool isCircle;

  const _BackgroundShape({
    required this.rect,
    required this.color,
    required this.isCircle,
  });
}
