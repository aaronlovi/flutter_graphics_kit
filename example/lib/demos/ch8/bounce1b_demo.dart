import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';
import 'bounce_ball.dart';

/// Replicates vb_reference/Ch8/Bounce1b.frm — bouncing balls animation that
/// pre-renders the background to a [ui.Image] and blits it each frame instead
/// of re-drawing individual rectangles. This mirrors the VB6 approach of
/// saving/restoring raw bitmap bytes via GetBitmapBits/SetBitmapBits.
class Bounce1bDemo extends StatefulWidget {
  static const title = 'Chapter 8: Animation - Bounce (Bitmap)';

  static const _defaultFps = 20;

  const Bounce1bDemo({super.key});

  @override
  State<Bounce1bDemo> createState() => _Bounce1bDemoState();
}

class _Bounce1bDemoState extends State<Bounce1bDemo> {
  int _ballCount = BounceDefaults.defaultNumBalls;
  int _targetFps = Bounce1bDemo._defaultFps;
  bool _playing = false;
  int _frameCount = 0;
  double _actualFps = 0;

  List<BounceBall> _balls = [];
  Timer? _timer;
  DateTime? _startTime;
  Size _courtSize = Size.zero;

  /// Pre-rendered background image (the VB6 "saved bitmap bytes").
  ui.Image? _backgroundImage;

  @override
  void dispose() {
    _timer?.cancel();
    _backgroundImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Bounce1bDemo.title)),
    body: Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              _courtSize = Size(
                constraints.maxWidth,
                constraints.maxHeight,
              );
              return ClipRect(
                child: CustomPaint(
                  size: _courtSize,
                  painter: _BounceBitmapPainter(
                    balls: _balls,
                    backgroundImage: _backgroundImage,
                  ),
                ),
              );
            },
          ),
        ),
        _buildControls(),
      ],
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        Expanded(
          child: SliderControl(
            label: 'Balls',
            value: _ballCount.toDouble(),
            min: BounceDefaults.minBalls.toDouble(),
            max: BounceDefaults.maxBalls.toDouble(),
            divisions: BounceDefaults.maxBalls - BounceDefaults.minBalls,
            displayValue: '$_ballCount',
            onChanged: (v) => setState(() => _ballCount = v.round()),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SliderControl(
            label: 'Target FPS',
            value: _targetFps.toDouble(),
            min: BounceDefaults.minFps.toDouble(),
            max: BounceDefaults.maxFps.toDouble(),
            divisions: BounceDefaults.maxFps - BounceDefaults.minFps,
            displayValue: '$_targetFps',
            onChanged: _onFpsChanged,
          ),
        ),
        const SizedBox(width: 8),
        if (_playing)
          Text(
            'FPS: ${_actualFps.toStringAsFixed(BounceDefaults.fpsDecimalPlaces)}',
            style: const TextStyle(
              fontSize: BounceDefaults.fpsDisplayFontSize,
            ),
          ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: _playing ? _stop : _start,
          child: Text(_playing ? 'Stop' : 'Start'),
        ),
      ],
    ),
  );

  void _onFpsChanged(double v) {
    setState(() => _targetFps = v.round());
    if (!_playing) return;
    _timer?.cancel();
    _startTimer();
  }

  void _start() {
    if (_courtSize == Size.zero) return;

    _backgroundImage?.dispose();
    _backgroundImage = BounceDefaults.renderBackgroundImage(
      width: _courtSize.width,
      height: _courtSize.height,
    );
    _balls = BounceDefaults.createBalls(
      count: _ballCount,
      courtWidth: _courtSize.width,
      courtHeight: _courtSize.height,
      integerVelocity: true,
    );

    _frameCount = 0;
    _startTime = DateTime.now();
    _actualFps = 0;

    setState(() => _playing = true);
    _startTimer();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    setState(() => _playing = false);
  }

  void _startTimer() {
    final interval = Duration(
      milliseconds: (Duration.millisecondsPerSecond / _targetFps).round(),
    );
    _timer = Timer.periodic(interval, (_) => _tick());
  }

  void _tick() {
    if (!_playing) return;

    _frameCount++;
    final elapsed =
        DateTime.now().difference(_startTime!).inMilliseconds /
        Duration.millisecondsPerSecond;
    if (elapsed > 0) {
      _actualFps = _frameCount / elapsed;
    }

    BounceDefaults.updateBalls(
      _balls,
      courtWidth: _courtSize.width,
      courtHeight: _courtSize.height,
    );
    setState(() {});
  }
}

/// Paints balls over a pre-rendered background image.
/// Unlike `_BouncePainter` in bounce1_demo.dart which re-draws individual
/// background rectangles each frame, this painter blits a single cached
/// [ui.Image] — the Flutter equivalent of VB6's SetBitmapBits approach.
class _BounceBitmapPainter extends CustomPainter {
  final List<BounceBall> balls;
  final ui.Image? backgroundImage;

  const _BounceBitmapPainter({
    required this.balls,
    required this.backgroundImage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Blit the pre-rendered background image.
    if (backgroundImage != null) {
      canvas.drawImage(backgroundImage!, Offset.zero, Paint());
    } else {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = BounceDefaults.backgroundColor,
      );
    }

    // Draw balls on top.
    BounceDefaults.drawBalls(canvas, balls);
  }

  @override
  bool shouldRepaint(covariant _BounceBitmapPainter oldDelegate) => true;
}
