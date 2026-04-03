import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../widgets/slider_control.dart';
import 'bounce_ball.dart';

/// Replicates vb_reference/Ch8/Bounce2b.frm — bouncing balls with a cached
/// background image. The VB6 original uses BitBlt to save and restore the
/// background behind each ball (sprite animation). The Flutter equivalent
/// pre-renders the background rectangles to a [ui.Image] so each frame only
/// draws that image plus the ball circles, avoiding per-rectangle repainting.
class Bounce2bDemo extends StatefulWidget {
  static const title = 'Chapter 8: Animation - Bounce (Cached BG)';

  static const _defaultFps = 30;
  static const _ballStrokeWidth = 1.5;

  const Bounce2bDemo({super.key});

  @override
  State<Bounce2bDemo> createState() => _Bounce2bDemoState();
}

class _Bounce2bDemoState extends State<Bounce2bDemo>
    with SingleTickerProviderStateMixin {
  int _numBalls = BounceDefaults.defaultNumBalls;
  int _targetFps = Bounce2bDemo._defaultFps;
  List<BounceBall> _balls = [];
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
          width: BounceDefaults.controlPanelWidth,
          child: _buildControlPanel(),
        ),
      ],
    ),
  );

  Widget _buildCourt() => LayoutBuilder(
    builder: (context, constraints) {
      final newSize = constraints.biggest;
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
        const SizedBox(height: 16),
        const Text(
          'Background is pre-rendered to a cached image '
          '(Flutter equivalent of VB6 BitBlt save/restore).',
          style: TextStyle(
            fontSize: BounceDefaults.fpsDisplayFontSize,
            fontStyle: FontStyle.italic,
          ),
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

    _backgroundImage?.dispose();
    _backgroundImage = BounceDefaults.renderBackgroundImage(
      width: _courtSize.width,
      height: _courtSize.height,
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

    // Update FPS display every second.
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
        Paint()..color = BounceDefaults.backgroundColor,
      );
    }

    // Draw balls with fill and stroke (matching VB6 Circle with FillStyle=Solid).
    BounceDefaults.drawBallsWithStroke(
      canvas,
      balls,
      strokeWidth: Bounce2bDemo._ballStrokeWidth,
    );
  }

  @override
  bool shouldRepaint(covariant _BouncePainter oldDelegate) => true;
}
