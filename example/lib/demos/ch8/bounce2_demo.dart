import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';
import 'bounce_ball.dart';

/// Replicates vb_reference/Ch8/Bounce2.frm — bouncing balls animation with
/// configurable ball count and frame rate. Balls bounce off the walls of the
/// court area over a random rectangle background.
class Bounce2Demo extends StatefulWidget {
  static const title = 'Chapter 8: Animation - Bounce';

  static const _defaultFps = 30;
  static const _ballStrokeWidth = 1.5;

  const Bounce2Demo({super.key});

  @override
  State<Bounce2Demo> createState() => _Bounce2DemoState();
}

class _Bounce2DemoState extends State<Bounce2Demo>
    with SingleTickerProviderStateMixin {
  int _numBalls = BounceDefaults.defaultNumBalls;
  int _targetFps = Bounce2Demo._defaultFps;
  List<BounceBall> _balls = [];
  List<ColoredRect> _backgroundRects = [];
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
          width: BounceDefaults.controlPanelWidth,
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
          min: BounceDefaults.minBalls.toDouble(),
          max: BounceDefaults.maxBalls.toDouble(),
          divisions: BounceDefaults.maxBalls - BounceDefaults.minBalls,
          displayValue: '$_numBalls',
          onChanged: (v) => setState(() => _numBalls = v.round()),
        ),
        const SizedBox(height: 8),
        SliderControl(
          label: 'Target FPS',
          value: _targetFps.toDouble(),
          min: BounceDefaults.minFps.toDouble(),
          max: BounceDefaults.maxFps.toDouble(),
          divisions: BounceDefaults.maxFps - BounceDefaults.minFps,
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
          'Actual FPS: ${_actualFps.toStringAsFixed(BounceDefaults.fpsDecimalPlaces)}',
          style: const TextStyle(fontSize: BounceDefaults.fpsDisplayFontSize),
        ),
        Text(
          'Frames: $_frameCount',
          style: const TextStyle(fontSize: BounceDefaults.fpsDisplayFontSize),
        ),
      ],
    ),
  );

  void _start() {
    _balls = BounceDefaults.createBalls(
      count: _numBalls,
      courtWidth: _courtSize.width,
      courtHeight: _courtSize.height,
    );
    _backgroundRects = BounceDefaults.createBackgroundRects(
      courtWidth: _courtSize.width,
      courtHeight: _courtSize.height,
    );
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

  void _onTick(Duration elapsed) {
    if (!_playing) return;

    final frameDuration = Duration(
      microseconds: (Duration.microsecondsPerSecond / _targetFps).round(),
    );
    if (elapsed - _lastFrameTime < frameDuration) return;

    _lastFrameTime = elapsed;
    _frameCount++;
    _framesSinceLastUpdate++;

    // Update FPS every second.
    final sinceLastFpsUpdate = elapsed - _lastFpsUpdate;
    if (sinceLastFpsUpdate >= const Duration(seconds: 1)) {
      _actualFps = _framesSinceLastUpdate *
          Duration.microsecondsPerSecond /
          sinceLastFpsUpdate.inMicroseconds;
      _framesSinceLastUpdate = 0;
      _lastFpsUpdate = elapsed;
    }

    BounceDefaults.updateBalls(
      _balls,
      courtWidth: _courtSize.width,
      courtHeight: _courtSize.height,
    );
    setState(() {});
  }
}

class _BouncePainter extends CustomPainter {
  final List<BounceBall> balls;
  final List<ColoredRect> backgroundRects;

  const _BouncePainter({
    required this.balls,
    required this.backgroundRects,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw white background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = BounceDefaults.backgroundColor,
    );

    // Draw background rectangles.
    final bgPaint = Paint();
    for (final bg in backgroundRects) {
      bgPaint.color = bg.color;
      canvas.drawRect(bg.rect, bgPaint);
    }

    // Draw balls with fill and stroke.
    BounceDefaults.drawBallsWithStroke(
      canvas,
      balls,
      strokeWidth: Bounce2Demo._ballStrokeWidth,
    );
  }

  @override
  bool shouldRepaint(covariant _BouncePainter oldDelegate) => true;
}
