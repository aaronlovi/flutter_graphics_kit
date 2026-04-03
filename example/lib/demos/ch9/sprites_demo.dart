import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch9/Sprites.frm — animated sprites of three types
/// (circles, rotating rectangles, rotating triangles) bouncing off the walls
/// over a random rectangle background. Uses a Ticker for frame pacing.
class SpritesDemo extends StatefulWidget {
  static const title = 'Chapter 9: Image Transitions - Sprites';

  static const _defaultNumSprites = 20;
  static const _minSprites = 1;
  static const _maxSprites = 100;
  static const _defaultFps = 30;
  static const _minFps = 1;
  static const _maxFps = 60;
  static const _controlPanelWidth = 220.0;
  static const _fpsDisplayFontSize = 12.0;
  static const _fpsDecimalPlaces = 1;
  static const _fpsUpdateInterval = Duration(seconds: 1);
  static const _backgroundColor = Color(0xFFFFFFFF);
  static const _backgroundRectCount = 10;
  static const _backgroundMinDimension = 10.0;
  static const _backgroundDimensionFraction = 1.0 / 3.0;
  static const _spriteTypeCount = 3;
  static const _maxVelocity = 5;
  static const _velocityRange = _maxVelocity * 2 + 1;

  // Ball sprite constants.
  static const _ballMinRadius = 5.0;
  static const _ballRadiusRange = 15.0;

  // Rectangle sprite constants.
  static const _rectMinDimension = 10.0;
  static const _rectDimensionRange = 20.0;
  static const _perpendicularAngle = pi / 2;
  static const _rectMaxInitialAngle = pi / 2;
  static const _rectMaxAngularVelocity = pi / 8;

  // Triangle sprite constants.
  static const _triangleMinRadius = 10.0;
  static const _triangleRadiusRange = 15.0;
  static const _triangleVertexCount = 3;
  static const _triangleThirdCircle = 2 * pi / 3;
  static const _triangleMaxAngularVelocity = pi / 8;

  const SpritesDemo({super.key});

  @override
  State<SpritesDemo> createState() => _SpritesDemoState();
}

/// Base class for all sprite types.
sealed class _Sprite {
  double cx;
  double cy;
  double dx;
  double dy;
  final Color color;

  _Sprite({
    required this.cx,
    required this.cy,
    required this.dx,
    required this.dy,
    required this.color,
  });

  /// Move the sprite, bouncing off the walls.
  void move(double width, double height) {
    cx += dx;
    if (cx < 0) {
      cx = -cx;
      dx = -dx;
    } else if (cx > width) {
      cx = 2 * width - cx;
      dx = -dx;
    }

    cy += dy;
    if (cy < 0) {
      cy = -cy;
      dy = -dy;
    } else if (cy > height) {
      cy = 2 * height - cy;
      dy = -dy;
    }
  }

  /// Draw the sprite on the canvas.
  void draw(Canvas canvas);
}

class _BallSprite extends _Sprite {
  final double radius;

  _BallSprite({
    required super.cx,
    required super.cy,
    required super.dx,
    required super.dy,
    required super.color,
    required this.radius,
  });

  @override
  void draw(Canvas canvas) {
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()..color = color,
    );
  }
}

class _RectangleSprite extends _Sprite {
  final double width;
  final double height;
  double theta;
  final double angularVelocity;

  _RectangleSprite({
    required super.cx,
    required super.cy,
    required super.dx,
    required super.dy,
    required super.color,
    required this.width,
    required this.height,
    required this.theta,
    required this.angularVelocity,
  });

  @override
  void move(double courtWidth, double courtHeight) {
    super.move(courtWidth, courtHeight);
    theta += angularVelocity;
  }

  @override
  void draw(Canvas canvas) {
    // Compute rotated rectangle corners using width/height vectors.
    final wx = width * cos(theta);
    final wy = width * sin(theta);
    final perpAngle = theta + SpritesDemo._perpendicularAngle;
    final hx = height * cos(perpAngle);
    final hy = height * sin(perpAngle);

    final path = Path()
      ..moveTo(cx + (wx + hx) / 2, cy + (wy + hy) / 2)
      ..lineTo(cx + (wx - hx) / 2, cy + (wy - hy) / 2)
      ..lineTo(cx - (wx + hx) / 2, cy - (wy + hy) / 2)
      ..lineTo(cx - (wx - hx) / 2, cy - (wy - hy) / 2)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }
}

class _TriangleSprite extends _Sprite {
  /// Radii and base angles for each vertex (polar coords from center).
  final List<double> radii;
  final List<double> baseAngles;
  double theta;
  final double angularVelocity;

  _TriangleSprite({
    required super.cx,
    required super.cy,
    required super.dx,
    required super.dy,
    required super.color,
    required this.radii,
    required this.baseAngles,
    required this.theta,
    required this.angularVelocity,
  });

  @override
  void move(double courtWidth, double courtHeight) {
    super.move(courtWidth, courtHeight);
    theta += angularVelocity;
  }

  @override
  void draw(Canvas canvas) {
    final path = Path();
    for (var i = 0; i < SpritesDemo._triangleVertexCount; i++) {
      final angle = baseAngles[i] + theta;
      final x = cx + radii[i] * cos(angle);
      final y = cy + radii[i] * sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }
}

class _SpritesDemoState extends State<SpritesDemo>
    with SingleTickerProviderStateMixin {
  int _numSprites = SpritesDemo._defaultNumSprites;
  int _targetFps = SpritesDemo._defaultFps;
  List<_Sprite> _sprites = [];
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
    appBar: AppBar(title: const Text(SpritesDemo.title)),
    body: Row(
      children: [
        Expanded(child: _buildCourt()),
        SizedBox(
          width: SpritesDemo._controlPanelWidth,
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
          painter: _SpritesPainter(
            sprites: _sprites,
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
          label: 'Sprites',
          value: _numSprites.toDouble(),
          min: SpritesDemo._minSprites.toDouble(),
          max: SpritesDemo._maxSprites.toDouble(),
          divisions: SpritesDemo._maxSprites - SpritesDemo._minSprites,
          displayValue: '$_numSprites',
          onChanged: (v) => setState(() => _numSprites = v.round()),
        ),
        const SizedBox(height: 8),
        SliderControl(
          label: 'Target FPS',
          value: _targetFps.toDouble(),
          min: SpritesDemo._minFps.toDouble(),
          max: SpritesDemo._maxFps.toDouble(),
          divisions: SpritesDemo._maxFps - SpritesDemo._minFps,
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
          'Actual FPS: ${_actualFps.toStringAsFixed(SpritesDemo._fpsDecimalPlaces)}',
          style: const TextStyle(fontSize: SpritesDemo._fpsDisplayFontSize),
        ),
        Text(
          'Frames: $_frameCount',
          style: const TextStyle(fontSize: SpritesDemo._fpsDisplayFontSize),
        ),
      ],
    ),
  );

  void _start() {
    _sprites = _createSprites();
    _backgroundRects = _createBackgroundRects();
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
    if (sinceLastFpsUpdate >= SpritesDemo._fpsUpdateInterval) {
      _actualFps = _framesSinceLastUpdate *
          Duration.microsecondsPerSecond /
          sinceLastFpsUpdate.inMicroseconds;
      _framesSinceLastUpdate = 0;
      _lastFpsUpdate = elapsed;
    }

    for (final sprite in _sprites) {
      sprite.move(_courtSize.width, _courtSize.height);
    }
    setState(() {});
  }

  List<_Sprite> _createSprites() => List.generate(_numSprites, (_) {
    final type = rng.nextInt(SpritesDemo._spriteTypeCount);
    final color = qbColors[rng.nextInt(qbColors.length)];
    final cx = rng.nextDouble() * _courtSize.width;
    final cy = rng.nextDouble() * _courtSize.height;
    final dx = (rng.nextInt(SpritesDemo._velocityRange) -
        SpritesDemo._maxVelocity)
        .toDouble();
    final dy = (rng.nextInt(SpritesDemo._velocityRange) -
        SpritesDemo._maxVelocity)
        .toDouble();

    switch (type) {
      case 0:
        return _BallSprite(
          cx: cx,
          cy: cy,
          dx: dx,
          dy: dy,
          color: color,
          radius: SpritesDemo._ballMinRadius +
              rng.nextDouble() * SpritesDemo._ballRadiusRange,
        );
      case 1:
        return _RectangleSprite(
          cx: cx,
          cy: cy,
          dx: dx,
          dy: dy,
          color: color,
          width: SpritesDemo._rectMinDimension +
              rng.nextDouble() * SpritesDemo._rectDimensionRange,
          height: SpritesDemo._rectMinDimension +
              rng.nextDouble() * SpritesDemo._rectDimensionRange,
          theta: rng.nextDouble() * SpritesDemo._rectMaxInitialAngle,
          angularVelocity: rng.nextDouble() *
              SpritesDemo._rectMaxAngularVelocity * 2 -
              SpritesDemo._rectMaxAngularVelocity,
        );
      default:
        return _createTriangle(cx, cy, dx, dy, color);
    }
  });

  _TriangleSprite _createTriangle(
    double cx,
    double cy,
    double dx,
    double dy,
    Color color,
  ) {
    final radii = List.generate(
      SpritesDemo._triangleVertexCount,
      (_) => SpritesDemo._triangleMinRadius +
          rng.nextDouble() * SpritesDemo._triangleRadiusRange,
    );
    final baseAngles = List.generate(
      SpritesDemo._triangleVertexCount,
      (i) => SpritesDemo._triangleThirdCircle * (i + rng.nextDouble()),
    );
    return _TriangleSprite(
      cx: cx,
      cy: cy,
      dx: dx,
      dy: dy,
      color: color,
      radii: radii,
      baseAngles: baseAngles,
      theta: 0,
      angularVelocity: rng.nextDouble() *
          SpritesDemo._triangleMaxAngularVelocity * 2 -
          SpritesDemo._triangleMaxAngularVelocity,
    );
  }

  List<ColoredRect> _createBackgroundRects() => List.generate(
    SpritesDemo._backgroundRectCount,
    (_) {
      final rectW = SpritesDemo._backgroundMinDimension +
          rng.nextDouble() *
              _courtSize.width *
              SpritesDemo._backgroundDimensionFraction;
      final rectH = SpritesDemo._backgroundMinDimension +
          rng.nextDouble() *
              _courtSize.height *
              SpritesDemo._backgroundDimensionFraction;
      final x = rng.nextDouble() * _courtSize.width;
      final y = rng.nextDouble() * _courtSize.height;
      return ColoredRect(
        rect: Rect.fromLTWH(x, y, rectW, rectH),
        color: qbColors[rng.nextInt(qbColors.length)],
      );
    },
  );
}

class _SpritesPainter extends CustomPainter {
  final List<_Sprite> sprites;
  final List<ColoredRect> backgroundRects;

  const _SpritesPainter({
    required this.sprites,
    required this.backgroundRects,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw white background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = SpritesDemo._backgroundColor,
    );

    // Draw background rectangles.
    final bgPaint = Paint();
    for (final bg in backgroundRects) {
      bgPaint.color = bg.color;
      canvas.drawRect(bg.rect, bgPaint);
    }

    // Draw all sprites.
    for (final sprite in sprites) {
      sprite.draw(canvas);
    }
  }

  @override
  bool shouldRepaint(covariant _SpritesPainter oldDelegate) => true;
}
