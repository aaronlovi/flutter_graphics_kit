import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';
import 'bounce_ball.dart';

/// Replicates vb_reference/Ch8/Bounce1.frm — bouncing balls animation using
/// a simple full-redraw approach. Each frame clears the court and redraws all
/// background rectangles and balls. Uses [Timer.periodic] for frame timing,
/// mirroring the VB6 GetTickCount/WaitTill pattern.
class Bounce1Demo extends StatefulWidget {
  static const title = 'Chapter 8: Animation - Bounce (Full Redraw)';

  static const _defaultFps = 20;
  static const _fpsUpdateIntervalMs = 1000;

  const Bounce1Demo({super.key});

  @override
  State<Bounce1Demo> createState() => _Bounce1DemoState();
}

class _Bounce1DemoState extends State<Bounce1Demo> {
  int _numBalls = BounceDefaults.defaultNumBalls;
  int _targetFps = Bounce1Demo._defaultFps;
  List<BounceBall> _balls = [];
  List<ColoredRect> _backgroundRects = [];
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
          width: BounceDefaults.controlPanelWidth,
          child: _buildControlPanel(),
        ),
      ],
    ),
  );

  Widget _buildCourt() => LayoutBuilder(
    builder: (context, constraints) {
      final newSize = constraints.biggest;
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
          onChanged: _onFpsChanged,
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

  void _onFpsChanged(double v) {
    setState(() => _targetFps = v.round());
    if (!_playing) return;
    _timer?.cancel();
    _startTimer();
  }

  void _start() {
    _balls = BounceDefaults.createBalls(
      count: _numBalls,
      courtWidth: _courtSize.width,
      courtHeight: _courtSize.height,
      integerVelocity: true,
    );
    _backgroundRects = BounceDefaults.createBackgroundRects(
      courtWidth: _courtSize.width,
      courtHeight: _courtSize.height,
    );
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
    // Draw white background (full redraw every frame, like VB6 Bounce1's Cls).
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

    // Draw balls as filled circles.
    BounceDefaults.drawBalls(canvas, balls);
  }

  @override
  bool shouldRepaint(covariant _BouncePainter oldDelegate) => true;
}
