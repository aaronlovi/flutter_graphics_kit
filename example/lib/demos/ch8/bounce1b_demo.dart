import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch8/Bounce1b.frm — bouncing balls animation that
/// pre-renders the background to a [ui.Image] and blits it each frame instead
/// of re-drawing individual rectangles. This mirrors the VB6 approach of
/// saving/restoring raw bitmap bytes via GetBitmapBits/SetBitmapBits.
class Bounce1bDemo extends StatefulWidget {
  static const _title = 'Chapter 8: Animation - Bounce (Bitmap)';
  static const _defaultBallCount = 20;
  static const _minBallCount = 1;
  static const _maxBallCount = 100;
  static const _defaultFps = 20;
  static const _minFps = 1;
  static const _maxFps = 60;
  static const _minBallRadius = 5.0;
  static const _maxBallRadius = 15.0;
  static const _maxVelocity = 10;
  static const _velocityRange = 21;
  static const _backgroundRectCount = 10;
  static const _minBackgroundRectSize = 10.0;
  static const _backgroundRectSizeFraction = 1.0 / 3.0;
  static const _grayColorIndex = 7;
  static const _qbColorCount = 15;
  static const _fpsDisplayFontSize = 13.0;
  static const _fpsDecimalPlaces = 1;

  const Bounce1bDemo({super.key});

  @override
  State<Bounce1bDemo> createState() => _Bounce1bDemoState();
}

class _Bounce1bDemoState extends State<Bounce1bDemo> {
  int _ballCount = Bounce1bDemo._defaultBallCount;
  int _targetFps = Bounce1bDemo._defaultFps;
  bool _playing = false;
  int _frameCount = 0;
  double _actualFps = 0;

  List<_Ball> _balls = [];
  Timer? _timer;
  DateTime? _startTime;
  Size _courtSize = Size.zero;

  /// Pre-rendered background image (the VB6 "saved bitmap bytes").
  ui.Image? _backgroundImage;

  /// QBColor palette (VB6 standard 16 colors).
  static const _qbColors = [
    Color(0xFF000000), // 0 - black
    Color(0xFF000080), // 1 - dark blue
    Color(0xFF008000), // 2 - dark green
    Color(0xFF008080), // 3 - dark cyan
    Color(0xFF800000), // 4 - dark red
    Color(0xFF800080), // 5 - dark magenta
    Color(0xFF808000), // 6 - dark yellow / olive
    Color(0xFFC0C0C0), // 7 - light gray (skipped for ball colors)
    Color(0xFF808080), // 8 - dark gray
    Color(0xFF0000FF), // 9 - blue
    Color(0xFF00FF00), // 10 - green
    Color(0xFF00FFFF), // 11 - cyan
    Color(0xFFFF0000), // 12 - red
    Color(0xFFFF00FF), // 13 - magenta
    Color(0xFFFFFF00), // 14 - yellow
    Color(0xFFFFFFFF), // 15 - white
  ];

  @override
  void dispose() {
    _timer?.cancel();
    _backgroundImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Bounce1bDemo._title)),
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
            min: Bounce1bDemo._minBallCount.toDouble(),
            max: Bounce1bDemo._maxBallCount.toDouble(),
            divisions: Bounce1bDemo._maxBallCount - Bounce1bDemo._minBallCount,
            displayValue: '$_ballCount',
            onChanged: (v) => setState(() => _ballCount = v.round()),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SliderControl(
            label: 'Target FPS',
            value: _targetFps.toDouble(),
            min: Bounce1bDemo._minFps.toDouble(),
            max: Bounce1bDemo._maxFps.toDouble(),
            divisions: Bounce1bDemo._maxFps - Bounce1bDemo._minFps,
            displayValue: '$_targetFps',
            onChanged: _onFpsChanged,
          ),
        ),
        const SizedBox(width: 8),
        if (_playing)
          Text(
            'FPS: ${_actualFps.toStringAsFixed(Bounce1bDemo._fpsDecimalPlaces)}',
            style: const TextStyle(fontSize: Bounce1bDemo._fpsDisplayFontSize),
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

    _renderBackground(_courtSize.width, _courtSize.height);
    _initBalls(_courtSize.width, _courtSize.height);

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

    _updateBalls();
    setState(() {});
  }

  /// Pre-renders the random rectangle background into a [ui.Image].
  /// This is the Flutter equivalent of the VB6 GetBitmapBits approach:
  /// paint once, then blit the saved image each frame.
  void _renderBackground(double width, double height) {
    _backgroundImage?.dispose();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // White background.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    // Random rectangles matching VB6 DrawBackground().
    final rectPaint = Paint();
    for (var i = 0; i < Bounce1bDemo._backgroundRectCount; i++) {
      final rectWidth =
          Bounce1bDemo._minBackgroundRectSize +
          rng.nextDouble() * width * Bounce1bDemo._backgroundRectSizeFraction;
      final rectHeight =
          Bounce1bDemo._minBackgroundRectSize +
          rng.nextDouble() *
              height *
              Bounce1bDemo._backgroundRectSizeFraction;
      final x = rng.nextDouble() * width;
      final y = rng.nextDouble() * height;
      final colorIndex = rng.nextInt(_qbColors.length);
      rectPaint.color = _qbColors[colorIndex];
      canvas.drawRect(Rect.fromLTWH(x, y, rectWidth, rectHeight), rectPaint);
    }

    final picture = recorder.endRecording();
    _backgroundImage = picture.toImageSync(width.toInt(), height.toInt());
    picture.dispose();
  }

  void _initBalls(double courtWidth, double courtHeight) {
    _balls = List.generate(_ballCount, (_) {
      final r =
          (Bounce1bDemo._minBallRadius +
                  rng.nextDouble() *
                      (Bounce1bDemo._maxBallRadius -
                          Bounce1bDemo._minBallRadius))
              .roundToDouble();
      final x = rng.nextDouble() * (courtWidth - r);
      final y = rng.nextDouble() * (courtHeight - r);
      final dx =
          (rng.nextInt(Bounce1bDemo._velocityRange) -
                  Bounce1bDemo._maxVelocity)
              .toDouble();
      final dy =
          (rng.nextInt(Bounce1bDemo._velocityRange) -
                  Bounce1bDemo._maxVelocity)
              .toDouble();

      // Pick a color, skipping index 7 (gray) like the VB6 code.
      var colorIndex = rng.nextInt(Bounce1bDemo._qbColorCount);
      if (colorIndex >= Bounce1bDemo._grayColorIndex) colorIndex++;

      return _Ball(
        x: x,
        y: y,
        dx: dx,
        dy: dy,
        radius: r,
        color: _qbColors[colorIndex],
      );
    });
  }

  void _updateBalls() {
    final xMax = _courtSize.width;
    final yMax = _courtSize.height;

    for (final ball in _balls) {
      ball.x += ball.dx;
      if (ball.x < ball.radius) {
        ball.x = 2 * ball.radius - ball.x;
        ball.dx = -ball.dx;
      } else if (ball.x > xMax - ball.radius) {
        ball.x = 2 * (xMax - ball.radius) - ball.x;
        ball.dx = -ball.dx;
      }

      ball.y += ball.dy;
      if (ball.y < ball.radius) {
        ball.y = 2 * ball.radius - ball.y;
        ball.dy = -ball.dy;
      } else if (ball.y > yMax - ball.radius) {
        ball.y = 2 * (yMax - ball.radius) - ball.y;
        ball.dy = -ball.dy;
      }
    }
  }
}

class _Ball {
  double x;
  double y;
  double dx;
  double dy;
  final double radius;
  final Color color;

  _Ball({
    required this.x,
    required this.y,
    required this.dx,
    required this.dy,
    required this.radius,
    required this.color,
  });
}

/// Paints balls over a pre-rendered background image.
/// Unlike `_BouncePainter` in bounce1_demo.dart which re-draws individual
/// background rectangles each frame, this painter blits a single cached
/// [ui.Image] — the Flutter equivalent of VB6's SetBitmapBits approach.
class _BounceBitmapPainter extends CustomPainter {
  final List<_Ball> balls;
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
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }

    // Draw balls on top.
    final ballPaint = Paint();
    for (final ball in balls) {
      ballPaint.color = ball.color;
      canvas.drawCircle(Offset(ball.x, ball.y), ball.radius, ballPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BounceBitmapPainter oldDelegate) => true;
}
