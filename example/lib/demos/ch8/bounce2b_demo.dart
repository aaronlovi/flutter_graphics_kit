import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch8/Bounce2b.frm — bouncing balls with a cached
/// background image. The VB6 original uses BitBlt to save and restore the
/// background behind each ball (sprite animation). The Flutter equivalent
/// pre-renders the background rectangles to a [ui.Image] so each frame only
/// draws that image plus the ball circles, avoiding per-rectangle repainting.
class Bounce2bDemo extends StatefulWidget {
  static const title = 'Chapter 8: Animation - Bounce (Cached BG)';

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
  static const _fpsUpdateInterval = Duration(seconds: 1);
  static const _microsecondsPerSecond = 1000000;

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

  const Bounce2bDemo({super.key});

  @override
  State<Bounce2bDemo> createState() => _Bounce2bDemoState();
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

class _Bounce2bDemoState extends State<Bounce2bDemo>
    with SingleTickerProviderStateMixin {
  int _numBalls = Bounce2bDemo._defaultNumBalls;
  int _targetFps = Bounce2bDemo._defaultFps;
  List<_Ball> _balls = [];
  ui.Image? _backgroundImage;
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
    _backgroundImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Bounce2bDemo.title)),
    body: Row(
      children: [
        Expanded(child: _buildCourt()),
        SizedBox(
          width: Bounce2bDemo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
      ],
    ),
  );

  Widget _buildCourt() => LayoutBuilder(
    builder: (context, constraints) {
      final newSize = Size(
        constraints.maxWidth,
        constraints.maxHeight,
      );
      if (!_playing) {
        _courtSize = newSize;
      }
      return ClipRect(
        child: CustomPaint(
          size: newSize,
          painter: _BouncePainter(
            balls: _balls,
            backgroundImage: _backgroundImage,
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
          min: Bounce2bDemo._minBalls.toDouble(),
          max: Bounce2bDemo._maxBalls.toDouble(),
          divisions: Bounce2bDemo._maxBalls - Bounce2bDemo._minBalls,
          displayValue: '$_numBalls',
          onChanged: (v) => setState(() => _numBalls = v.round()),
        ),
        const SizedBox(height: 8),
        SliderControl(
          label: 'Target FPS',
          value: _targetFps.toDouble(),
          min: Bounce2bDemo._minFps.toDouble(),
          max: Bounce2bDemo._maxFps.toDouble(),
          divisions: Bounce2bDemo._maxFps - Bounce2bDemo._minFps,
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
          style: const TextStyle(fontSize: Bounce2bDemo._fpsDisplayFontSize),
        ),
        Text(
          'Frames: $_frameCount',
          style: const TextStyle(fontSize: Bounce2bDemo._fpsDisplayFontSize),
        ),
        const SizedBox(height: 16),
        const Text(
          'Background is pre-rendered to a cached image '
          '(Flutter equivalent of VB6 BitBlt save/restore).',
          style: TextStyle(
            fontSize: Bounce2bDemo._fpsDisplayFontSize,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    ),
  );

  void _start() {
    _initBalls();
    _renderBackground();
  }

  void _stop() {
    _ticker.stop();
    setState(() => _playing = false);
  }

  void _initBalls() {
    final w = _courtSize.width;
    final h = _courtSize.height;
    _balls = List.generate(_numBalls, (_) {
      final radius = Bounce2bDemo._minBallRadius +
          rng.nextDouble() *
              (Bounce2bDemo._maxBallRadius - Bounce2bDemo._minBallRadius);
      return _Ball(
        x: radius +
            rng.nextDouble() * (w - radius * 2).clamp(0, double.infinity),
        y: radius +
            rng.nextDouble() * (h - radius * 2).clamp(0, double.infinity),
        dx: (rng.nextDouble() * 2 - 1) * Bounce2bDemo._maxInitialSpeed,
        dy: (rng.nextDouble() * 2 - 1) * Bounce2bDemo._maxInitialSpeed,
        radius: radius,
        color:
            Bounce2bDemo._qbColors[rng.nextInt(Bounce2bDemo._qbColors.length)],
      );
    });
  }

  /// Pre-renders the background rectangles to a [ui.Image], analogous to
  /// how Bounce2b.frm uses hidden PictureBoxes and BitBlt to cache the
  /// background behind each sprite.
  Future<void> _renderBackground() async {
    final w = _courtSize.width;
    final h = _courtSize.height;
    if (w <= 0 || h <= 0) return;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // White base.
    canvas.drawRect(
      Offset.zero & _courtSize,
      Paint()..color = const Color(0xFFFFFFFF),
    );

    // Random rectangles.
    final paint = Paint();
    for (var i = 0; i < Bounce2bDemo._backgroundRectCount; i++) {
      final rectW = Bounce2bDemo._backgroundMinDimension +
          rng.nextDouble() * w * Bounce2bDemo._backgroundDimensionFraction;
      final rectH = Bounce2bDemo._backgroundMinDimension +
          rng.nextDouble() * h * Bounce2bDemo._backgroundDimensionFraction;
      final x = rng.nextDouble() * w;
      final y = rng.nextDouble() * h;
      paint.color =
          Bounce2bDemo._qbColors[rng.nextInt(Bounce2bDemo._qbColors.length)];
      canvas.drawRect(Rect.fromLTWH(x, y, rectW, rectH), paint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(w.toInt(), h.toInt());
    picture.dispose();

    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _backgroundImage?.dispose();
      _backgroundImage = image;
      _playing = true;
      _frameCount = 0;
      _actualFps = 0;
      _framesSinceLastUpdate = 0;
      _lastFrameTime = Duration.zero;
      _lastFpsUpdate = Duration.zero;
    });
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    if (!_playing) return;

    final frameDuration = Duration(
      microseconds: (Bounce2bDemo._microsecondsPerSecond / _targetFps).round(),
    );
    if (elapsed - _lastFrameTime < frameDuration) return;

    _lastFrameTime = elapsed;
    _frameCount++;
    _framesSinceLastUpdate++;

    // Update FPS display every second.
    final sinceLastFpsUpdate = elapsed - _lastFpsUpdate;
    if (sinceLastFpsUpdate >= Bounce2bDemo._fpsUpdateInterval) {
      _actualFps = _framesSinceLastUpdate *
          Bounce2bDemo._microsecondsPerSecond /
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

      // Bounce off left/right walls (VB6 reflection formula).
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
  final ui.Image? backgroundImage;

  const _BouncePainter({
    required this.balls,
    required this.backgroundImage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw cached background image instead of re-rendering rectangles.
    final bg = backgroundImage;
    if (bg != null) {
      canvas.drawImage(bg, Offset.zero, Paint());
    } else {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }

    // Draw balls with fill and stroke (matching VB6 Circle with FillStyle=Solid).
    final fillPaint = Paint();
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Bounce2bDemo._ballStrokeWidth;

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
