import 'dart:async';

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch8/Bounce1.frm — bouncing balls animation using
/// a simple full-redraw approach. Each frame clears the court and redraws all
/// background rectangles and balls. Uses [Timer.periodic] for frame timing,
/// mirroring the VB6 GetTickCount/WaitTill pattern.
class Bounce1Demo extends StatefulWidget {
  static const title = 'Chapter 8: Animation - Bounce (Full Redraw)';

  static const _defaultNumBalls = 20;
  static const _defaultFps = 20;
  static const _minBalls = 1;
  static const _maxBalls = 100;
  static const _minFps = 1;
  static const _maxFps = 60;
  static const _minBallRadius = 5.0;
  static const _maxBallRadius = 15.0;
  static const _maxInitialSpeed = 10;
  static const _velocityRange = 21;
  static const _backgroundRectCount = 10;
  static const _backgroundMinDimension = 10.0;
  static const _backgroundDimensionFraction = 1.0 / 3.0;
  static const _controlPanelWidth = 220.0;
  static const _fpsDisplayFontSize = 12.0;
  static const _fpsDecimalPlaces = 1;
  static const _grayColorIndex = 7;
  static const _qbColorCountExcludingGray = 15;
  static const _fpsUpdateIntervalMs = 1000;
  static const _backgroundColor = Color(0xFFFFFFFF);

  /// VB6 QBColor palette (0-15), excluding index 7 (light gray) to ensure
  /// ball visibility against the white background.
  static const _qbColors = [
    Color(0xFF000000), // 0 - black
    Color(0xFF000080), // 1 - dark blue
    Color(0xFF008000), // 2 - dark green
    Color(0xFF008080), // 3 - dark cyan
    Color(0xFF800000), // 4 - dark red
    Color(0xFF800080), // 5 - dark magenta
    Color(0xFF808000), // 6 - dark yellow
    // index 7 skipped (light gray)
    Color(0xFF808080), // 8 - dark gray
    Color(0xFF0000FF), // 9 - blue
    Color(0xFF00FF00), // 10 - green
    Color(0xFF00FFFF), // 11 - cyan
    Color(0xFFFF0000), // 12 - red
    Color(0xFFFF00FF), // 13 - magenta
    Color(0xFFFFFF00), // 14 - yellow
    Color(0xFFFFFFFF), // 15 - white
  ];

  const Bounce1Demo({super.key});

  @override
  State<Bounce1Demo> createState() => _Bounce1DemoState();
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

class _BackgroundRect {
  final Rect rect;
  final Color color;

  const _BackgroundRect(this.rect, this.color);
}

class _Bounce1DemoState extends State<Bounce1Demo> {
  int _numBalls = Bounce1Demo._defaultNumBalls;
  int _targetFps = Bounce1Demo._defaultFps;
  List<_Ball> _balls = [];
  List<_BackgroundRect> _backgroundRects = [];
  Timer? _timer;
  bool _playing = false;
  int _frameCount = 0;
  double _actualFps = 0;
  DateTime _startTime = DateTime.now();
  DateTime _lastFpsUpdate = DateTime.now();
  int _framesSinceLastUpdate = 0;
  Size _courtSize = Size.zero;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Bounce1Demo.title)),
    body: Row(
      children: [
        Expanded(child: _buildCourt()),
        SizedBox(
          width: Bounce1Demo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
      ],
    ),
  );

  Widget _buildCourt() => LayoutBuilder(
    builder: (context, constraints) {
      final newSize = Size(constraints.maxWidth, constraints.maxHeight);
      if (!_playing) _courtSize = newSize;
      return ClipRect(
        child: CustomPaint(
          size: newSize,
          painter: _BouncePainter(
            balls: _balls,
            backgroundRects: _backgroundRects,
          ),
        ),
      );
    },
  );

  Widget _buildControlPanel() => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SliderControl(
          label: 'Balls',
          value: _numBalls.toDouble(),
          min: Bounce1Demo._minBalls.toDouble(),
          max: Bounce1Demo._maxBalls.toDouble(),
          divisions: Bounce1Demo._maxBalls - Bounce1Demo._minBalls,
          displayValue: '$_numBalls',
          onChanged: (v) => setState(() => _numBalls = v.round()),
        ),
        const SizedBox(height: 8),
        SliderControl(
          label: 'Target FPS',
          value: _targetFps.toDouble(),
          min: Bounce1Demo._minFps.toDouble(),
          max: Bounce1Demo._maxFps.toDouble(),
          divisions: Bounce1Demo._maxFps - Bounce1Demo._minFps,
          displayValue: '$_targetFps',
          onChanged: _onFpsChanged,
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _playing ? _stop : _start,
          child: Text(_playing ? 'Stop' : 'Start'),
        ),
        const SizedBox(height: 16),
        Text(
          'Actual FPS: ${_actualFps.toStringAsFixed(Bounce1Demo._fpsDecimalPlaces)}',
          style: const TextStyle(fontSize: Bounce1Demo._fpsDisplayFontSize),
        ),
        Text(
          'Frames: $_frameCount',
          style: const TextStyle(fontSize: Bounce1Demo._fpsDisplayFontSize),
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
    _initBalls();
    _initBackground();
    _frameCount = 0;
    _actualFps = 0;
    _framesSinceLastUpdate = 0;
    _startTime = DateTime.now();
    _lastFpsUpdate = _startTime;
    setState(() => _playing = true);
    _startTimer();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    setState(() => _playing = false);
  }

  void _startTimer() {
    final intervalMs =
        (Duration.millisecondsPerSecond / _targetFps).round();
    _timer = Timer.periodic(
      Duration(milliseconds: intervalMs),
      (_) => _tick(),
    );
  }

  void _tick() {
    if (!_playing) return;

    _frameCount++;
    _framesSinceLastUpdate++;

    // Update FPS display once per second.
    final now = DateTime.now();
    final sinceLastUpdate =
        now.difference(_lastFpsUpdate).inMilliseconds;
    if (sinceLastUpdate >= Bounce1Demo._fpsUpdateIntervalMs) {
      _actualFps = _framesSinceLastUpdate *
          Duration.millisecondsPerSecond /
          sinceLastUpdate;
      _framesSinceLastUpdate = 0;
      _lastFpsUpdate = now;
    }

    _updateBalls();
    setState(() {});
  }

  void _initBalls() {
    final w = _courtSize.width;
    final h = _courtSize.height;
    _balls = List.generate(_numBalls, (_) {
      final radius = Bounce1Demo._minBallRadius +
          rng.nextDouble() *
              (Bounce1Demo._maxBallRadius - Bounce1Demo._minBallRadius);
      final x =
          radius +
          rng.nextDouble() * (w - radius * 2).clamp(0, double.infinity);
      final y =
          radius +
          rng.nextDouble() * (h - radius * 2).clamp(0, double.infinity);
      final dx =
          (rng.nextInt(Bounce1Demo._velocityRange) -
                  Bounce1Demo._maxInitialSpeed)
              .toDouble();
      final dy =
          (rng.nextInt(Bounce1Demo._velocityRange) -
                  Bounce1Demo._maxInitialSpeed)
              .toDouble();

      // Pick a color, skipping index 7 (gray) like the VB6 code.
      var colorIndex =
          rng.nextInt(Bounce1Demo._qbColorCountExcludingGray);
      if (colorIndex >= Bounce1Demo._grayColorIndex) colorIndex++;

      return _Ball(
        x: x,
        y: y,
        dx: dx,
        dy: dy,
        radius: radius,
        color: Bounce1Demo._qbColors[colorIndex],
      );
    });
  }

  void _initBackground() {
    final w = _courtSize.width;
    final h = _courtSize.height;
    _backgroundRects = List.generate(
      Bounce1Demo._backgroundRectCount,
      (_) {
        final rectW = Bounce1Demo._backgroundMinDimension +
            rng.nextDouble() * w * Bounce1Demo._backgroundDimensionFraction;
        final rectH = Bounce1Demo._backgroundMinDimension +
            rng.nextDouble() * h * Bounce1Demo._backgroundDimensionFraction;
        final x = rng.nextDouble() * w;
        final y = rng.nextDouble() * h;
        return _BackgroundRect(
          Rect.fromLTWH(x, y, rectW, rectH),
          Bounce1Demo._qbColors[rng.nextInt(Bounce1Demo._qbColors.length)],
        );
      },
    );
  }

  void _updateBalls() {
    final w = _courtSize.width;
    final h = _courtSize.height;

    for (final ball in _balls) {
      ball.x += ball.dx;
      if (ball.x < ball.radius) {
        ball.x = 2 * ball.radius - ball.x;
        ball.dx = -ball.dx;
      } else if (ball.x > w - ball.radius) {
        ball.x = 2 * (w - ball.radius) - ball.x;
        ball.dx = -ball.dx;
      }

      ball.y += ball.dy;
      if (ball.y < ball.radius) {
        ball.y = 2 * ball.radius - ball.y;
        ball.dy = -ball.dy;
      } else if (ball.y > h - ball.radius) {
        ball.y = 2 * (h - ball.radius) - ball.y;
        ball.dy = -ball.dy;
      }
    }
  }
}

class _BouncePainter extends CustomPainter {
  final List<_Ball> balls;
  final List<_BackgroundRect> backgroundRects;

  const _BouncePainter({
    required this.balls,
    required this.backgroundRects,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw white background (full redraw every frame, like VB6 Bounce1's Cls).
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Bounce1Demo._backgroundColor,
    );

    // Draw background rectangles.
    final bgPaint = Paint();
    for (final bg in backgroundRects) {
      bgPaint.color = bg.color;
      canvas.drawRect(bg.rect, bgPaint);
    }

    // Draw balls as filled circles.
    final fillPaint = Paint();
    for (final ball in balls) {
      fillPaint.color = ball.color;
      canvas.drawCircle(Offset(ball.x, ball.y), ball.radius, fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BouncePainter oldDelegate) => true;
}
