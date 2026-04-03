import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch8/Bounce2.frm — bouncing balls animation with
/// configurable ball count and frame rate. Balls bounce off the walls of the
/// court area over a random rectangle background.
class Bounce2Demo extends StatefulWidget {
  static const title = 'Chapter 8: Animation - Bounce';

  static const _defaultNumBalls = 20;
  static const _defaultFps = 30;
  static const _minBalls = 1;
  static const _maxBalls = 100;
  static const _minFps = 1;
  static const _maxFps = 60;
  static const _minBallRadius = 5.0;
  static const _maxBallRadius = 15.0;
  static const _maxInitialSpeed = 10.0;
  static const _backgroundRectCount = 10;
  static const _backgroundMinDimension = 10.0;
  static const _backgroundDimensionFraction = 1.0 / 3.0;
  static const _controlPanelWidth = 220.0;
  static const _fpsDisplayFontSize = 12.0;
  static const _ballStrokeWidth = 1.5;
  static const _microsecondsPerSecond = 1000000;
  static const _backgroundColor = Color(0xFFFFFFFF);

  /// VB6 QBColor palette (0-15), excluding index 7 (light gray, used as
  /// background in VB6) to ensure ball visibility.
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

  const Bounce2Demo({super.key});

  @override
  State<Bounce2Demo> createState() => _Bounce2DemoState();
}

class _Ball {
  double x;
  double y;
  double dx;
  double dy;
  double radius;
  Color color;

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

class _Bounce2DemoState extends State<Bounce2Demo>
    with SingleTickerProviderStateMixin {
  int _numBalls = Bounce2Demo._defaultNumBalls;
  int _targetFps = Bounce2Demo._defaultFps;
  List<_Ball> _balls = [];
  List<_BackgroundRect> _backgroundRects = [];
  late Ticker _ticker;
  bool _playing = false;
  int _frameCount = 0;
  double _actualFps = 0;
  Duration _lastFrameTime = Duration.zero;
  Duration _lastFpsUpdate = Duration.zero;
  int _framesSinceLastUpdate = 0;
  Size _courtSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Bounce2Demo.title)),
    body: Row(
      children: [
        Expanded(child: _buildCourt()),
        SizedBox(
          width: Bounce2Demo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
      ],
    ),
  );

  Widget _buildCourt() => LayoutBuilder(
    builder: (context, constraints) {
      _courtSize = constraints.biggest;
      return ClipRect(
        child: CustomPaint(
          size: _courtSize,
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
          min: Bounce2Demo._minBalls.toDouble(),
          max: Bounce2Demo._maxBalls.toDouble(),
          divisions: Bounce2Demo._maxBalls - Bounce2Demo._minBalls,
          displayValue: '$_numBalls',
          onChanged: (v) => setState(() => _numBalls = v.round()),
        ),
        const SizedBox(height: 8),
        SliderControl(
          label: 'Target FPS',
          value: _targetFps.toDouble(),
          min: Bounce2Demo._minFps.toDouble(),
          max: Bounce2Demo._maxFps.toDouble(),
          divisions: Bounce2Demo._maxFps - Bounce2Demo._minFps,
          displayValue: '$_targetFps',
          onChanged: (v) => setState(() => _targetFps = v.round()),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _playing ? _stop : _start,
          child: Text(_playing ? 'Stop' : 'Start'),
        ),
        const SizedBox(height: 16),
        Text(
          'Actual FPS: ${_actualFps.toStringAsFixed(1)}',
          style: const TextStyle(fontSize: Bounce2Demo._fpsDisplayFontSize),
        ),
        Text(
          'Frames: $_frameCount',
          style: const TextStyle(fontSize: Bounce2Demo._fpsDisplayFontSize),
        ),
      ],
    ),
  );

  void _start() {
    _initBalls();
    _initBackground();
    _frameCount = 0;
    _actualFps = 0;
    _framesSinceLastUpdate = 0;
    _lastFrameTime = Duration.zero;
    _lastFpsUpdate = Duration.zero;
    setState(() => _playing = true);
    _ticker.start();
  }

  void _stop() {
    _ticker.stop();
    setState(() => _playing = false);
  }

  void _initBalls() {
    final w = _courtSize.width;
    final h = _courtSize.height;
    _balls = List.generate(_numBalls, (_) {
      final radius = Bounce2Demo._minBallRadius +
          rng.nextDouble() *
              (Bounce2Demo._maxBallRadius - Bounce2Demo._minBallRadius);
      return _Ball(
        x: radius + rng.nextDouble() * (w - radius * 2).clamp(0, double.infinity),
        y: radius + rng.nextDouble() * (h - radius * 2).clamp(0, double.infinity),
        dx: (rng.nextDouble() * 2 - 1) * Bounce2Demo._maxInitialSpeed,
        dy: (rng.nextDouble() * 2 - 1) * Bounce2Demo._maxInitialSpeed,
        radius: radius,
        color: Bounce2Demo._qbColors[rng.nextInt(Bounce2Demo._qbColors.length)],
      );
    });
  }

  void _initBackground() {
    final w = _courtSize.width;
    final h = _courtSize.height;
    _backgroundRects = List.generate(Bounce2Demo._backgroundRectCount, (_) {
      final rectW = Bounce2Demo._backgroundMinDimension +
          rng.nextDouble() * w * Bounce2Demo._backgroundDimensionFraction;
      final rectH = Bounce2Demo._backgroundMinDimension +
          rng.nextDouble() * h * Bounce2Demo._backgroundDimensionFraction;
      final x = rng.nextDouble() * w;
      final y = rng.nextDouble() * h;
      return _BackgroundRect(
        Rect.fromLTWH(x, y, rectW, rectH),
        Bounce2Demo._qbColors[rng.nextInt(Bounce2Demo._qbColors.length)],
      );
    });
  }

  void _onTick(Duration elapsed) {
    if (!_playing) return;

    final frameDuration = Duration(
      microseconds: (Bounce2Demo._microsecondsPerSecond / _targetFps).round(),
    );
    if (elapsed - _lastFrameTime < frameDuration) return;

    _lastFrameTime = elapsed;
    _frameCount++;
    _framesSinceLastUpdate++;

    // Update FPS every second.
    final sinceLastFpsUpdate = elapsed - _lastFpsUpdate;
    if (sinceLastFpsUpdate >= const Duration(seconds: 1)) {
      _actualFps = _framesSinceLastUpdate *
          Bounce2Demo._microsecondsPerSecond /
          sinceLastFpsUpdate.inMicroseconds;
      _framesSinceLastUpdate = 0;
      _lastFpsUpdate = elapsed;
    }

    _updateBalls();
    setState(() {});
  }

  void _updateBalls() {
    final w = _courtSize.width;
    final h = _courtSize.height;

    for (final ball in _balls) {
      ball.x += ball.dx;
      ball.y += ball.dy;

      // Bounce off left/right walls.
      if (ball.x < ball.radius) {
        ball.x = 2 * ball.radius - ball.x;
        ball.dx = -ball.dx;
      } else if (ball.x > w - ball.radius) {
        ball.x = 2 * (w - ball.radius) - ball.x;
        ball.dx = -ball.dx;
      }

      // Bounce off top/bottom walls.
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
    // Draw white background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Bounce2Demo._backgroundColor,
    );

    // Draw background rectangles.
    final bgPaint = Paint();
    for (final bg in backgroundRects) {
      bgPaint.color = bg.color;
      canvas.drawRect(bg.rect, bgPaint);
    }

    // Draw balls.
    final fillPaint = Paint();
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Bounce2Demo._ballStrokeWidth;

    for (final ball in balls) {
      final center = Offset(ball.x, ball.y);
      fillPaint.color = ball.color;
      strokePaint.color = ball.color;
      canvas.drawCircle(center, ball.radius, fillPaint);
      canvas.drawCircle(center, ball.radius, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BouncePainter oldDelegate) => true;
}
