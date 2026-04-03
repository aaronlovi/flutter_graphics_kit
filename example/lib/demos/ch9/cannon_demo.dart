import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch9/Cannon.frm — fires a projectile from a cannon
/// at a house target, demonstrating 2D projectile motion with gravity,
/// angle/speed controls, and simple hit detection.
class CannonDemo extends StatefulWidget {
  static const title = 'Chapter 9: Animation - Cannon';

  // Conversion.
  static const _degreesToRadians = pi / 180.0;

  // Physics constants.
  static const _gravity = 9.8;
  static const _distanceScale = 10.0;
  static const _cannonLength = 30.0;
  static const _cannonStrokeWidth = 4.0;
  static const _projectileRadius = 3.0;
  static const _msPerFrame = 16; // ~60fps

  // Angle and speed bounds.
  static const _minAngle = 5.0;
  static const _maxAngle = 85.0;
  static const _defaultAngle = 45.0;
  static const _minSpeed = 20.0;
  static const _maxSpeed = 200.0;
  static const _defaultSpeed = 100.0;
  static const _angleDivisions = 80;
  static const _speedDivisions = 180;

  // House dimensions (fraction of canvas).
  static const _houseWidthFraction = 0.06;
  static const _houseHeightFraction = 0.08;
  static const _houseRoofFraction = 0.04;
  static const _houseMinXFraction = 0.3;
  static const _houseMaxXFraction = 0.9;
  static const _houseDoorWidthFraction = 0.3;
  static const _houseDoorHeightFraction = 0.5;

  // Trail settings.
  static const _trailDotRadius = 1.5;
  static const _trailInterval = 3;

  // Layout.
  static const _controlPanelWidth = 220.0;
  static const _hitMessageFontSize = 18.0;
  static const _statusFontSize = 14.0;

  // Colors.
  static const _skyColor = Color(0xFFA8D8EA);
  static const _groundColor = Color(0xFF6B8E23);
  static const _cannonColor = Color(0xFF333333);
  static const _projectileColor = Color(0xFF1A237E);
  static const _houseWallColor = Color(0xFF8B4513);
  static const _houseRoofColor = Color(0xFFB22222);
  static const _houseDoorColor = Color(0xFF5D4037);
  static const _houseHitWallColor = Color(0xFF555555);
  static const _houseHitRoofColor = Color(0xFF777777);
  static const _trailColor = Color(0x88000000);
  static const _groundStrokeWidth = 2.0;

  const CannonDemo({super.key});

  @override
  State<CannonDemo> createState() => _CannonDemoState();
}

class _CannonDemoState extends State<CannonDemo>
    with SingleTickerProviderStateMixin {
  double _angle = CannonDemo._defaultAngle;
  double _speed = CannonDemo._defaultSpeed;

  // Projectile state.
  double _projX = 0;
  double _projY = 0;
  double _vx = 0;
  double _vy = 0;
  bool _firing = false;
  bool _hit = false;
  int _frameCount = 0;
  final List<Offset> _trail = [];

  // Target position (fraction of width).
  double _targetXFraction = CannonDemo._houseMinXFraction;

  late Ticker _ticker;
  Duration _lastFrameTime = Duration.zero;
  Size _canvasSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _resetTarget();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(CannonDemo.title)),
    body: Row(
      children: [
        Expanded(child: _buildCanvas()),
        SizedBox(
          width: CannonDemo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
      ],
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) {
      _canvasSize = constraints.biggest;
      return ClipRect(
        child: CustomPaint(
          size: _canvasSize,
          painter: _CannonPainter(
            angle: _angle,
            canvasSize: _canvasSize,
            projX: _projX,
            projY: _projY,
            firing: _firing,
            hit: _hit,
            targetXFraction: _targetXFraction,
            trail: _trail,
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
          label: 'Angle',
          value: _angle,
          min: CannonDemo._minAngle,
          max: CannonDemo._maxAngle,
          divisions: CannonDemo._angleDivisions,
          displayValue: '${_angle.toStringAsFixed(0)} deg',
          onChanged: _firing ? null : (v) => setState(() => _angle = v),
        ),
        const SizedBox(height: 8),
        SliderControl(
          label: 'Speed',
          value: _speed,
          min: CannonDemo._minSpeed,
          max: CannonDemo._maxSpeed,
          divisions: CannonDemo._speedDivisions,
          displayValue: _speed.toStringAsFixed(0),
          onChanged: _firing ? null : (v) => setState(() => _speed = v),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            ElevatedButton(
              onPressed: _firing ? null : _fire,
              child: const Text('Fire'),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _firing ? null : _resetTarget,
              child: const Text('Reset'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_hit)
          const Text(
            'HIT!',
            style: TextStyle(
              fontSize: CannonDemo._hitMessageFontSize,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
        if (!_firing && !_hit && _frameCount > 0)
          const Text(
            'Miss!',
            style: TextStyle(
              fontSize: CannonDemo._statusFontSize,
              color: Colors.grey,
            ),
          ),
      ],
    ),
  );

  void _fire() {
    if (_canvasSize == Size.zero) return;

    final angleRad = _angle * CannonDemo._degreesToRadians;
    _vx = cos(angleRad) * _speed / CannonDemo._distanceScale;
    _vy = -sin(angleRad) * _speed / CannonDemo._distanceScale;

    // Start projectile at end of cannon barrel.
    final dist = sqrt(_vx * _vx + _vy * _vy);
    _projX = _vx / dist * CannonDemo._cannonLength;
    _projY = _canvasSize.height + _vy / dist * CannonDemo._cannonLength;

    _hit = false;
    _frameCount = 0;
    _trail.clear();
    _lastFrameTime = Duration.zero;
    setState(() => _firing = true);
    _ticker.start();
  }

  void _resetTarget() {
    _targetXFraction = CannonDemo._houseMinXFraction +
        rng.nextDouble() *
            (CannonDemo._houseMaxXFraction - CannonDemo._houseMinXFraction);
    _hit = false;
    _frameCount = 0;
    _trail.clear();
    setState(() {});
  }

  void _onTick(Duration elapsed) {
    if (!_firing) return;

    final frameDuration = const Duration(
      milliseconds: CannonDemo._msPerFrame,
    );
    if (elapsed - _lastFrameTime < frameDuration) return;
    _lastFrameTime = elapsed;

    // Apply gravity.
    _vy += CannonDemo._gravity / CannonDemo._distanceScale;

    // Move projectile.
    _projX += _vx;
    _projY += _vy;
    _frameCount++;

    // Record trail point periodically.
    if (_frameCount % CannonDemo._trailInterval == 0) {
      _trail.add(Offset(_projX, _projY));
    }

    // Check for hit with house.
    if (!_hit) {
      _checkHit();
    }

    // Stop if projectile goes below ground.
    if (_projY >= _canvasSize.height) {
      _ticker.stop();
      setState(() => _firing = false);
      return;
    }

    // Stop if projectile goes off screen right.
    if (_projX > _canvasSize.width) {
      _ticker.stop();
      setState(() => _firing = false);
      return;
    }

    setState(() {});
  }

  void _checkHit() {
    final houseX = _targetXFraction * _canvasSize.width;
    final houseW = _canvasSize.width * CannonDemo._houseWidthFraction;
    final houseH = _canvasSize.height * CannonDemo._houseHeightFraction;
    final roofH = _canvasSize.height * CannonDemo._houseRoofFraction;
    final houseTop = _canvasSize.height - houseH - roofH;

    if (_projX >= houseX &&
        _projX <= houseX + houseW &&
        _projY >= houseTop &&
        _projY <= _canvasSize.height) {
      _hit = true;
    }
  }
}

class _CannonPainter extends CustomPainter {
  final double angle;
  final Size canvasSize;
  final double projX;
  final double projY;
  final bool firing;
  final bool hit;
  final double targetXFraction;
  final List<Offset> trail;

  const _CannonPainter({
    required this.angle,
    required this.canvasSize,
    required this.projX,
    required this.projY,
    required this.firing,
    required this.hit,
    required this.targetXFraction,
    required this.trail,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawSky(canvas, size);
    _drawGround(canvas, size);
    _drawHouse(canvas, size);
    _drawCannon(canvas, size);
    _drawTrail(canvas);
    if (firing) {
      _drawProjectile(canvas);
    }
  }

  void _drawSky(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = CannonDemo._skyColor,
    );
  }

  void _drawGround(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = CannonDemo._groundColor
        ..strokeWidth = CannonDemo._groundStrokeWidth
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawHouse(Canvas canvas, Size size) {
    final houseX = targetXFraction * size.width;
    final houseW = size.width * CannonDemo._houseWidthFraction;
    final houseH = size.height * CannonDemo._houseHeightFraction;
    final roofH = size.height * CannonDemo._houseRoofFraction;

    final wallColor =
        hit ? CannonDemo._houseHitWallColor : CannonDemo._houseWallColor;
    final roofColor =
        hit ? CannonDemo._houseHitRoofColor : CannonDemo._houseRoofColor;

    // Walls.
    final wallRect = Rect.fromLTWH(
      houseX,
      size.height - houseH,
      houseW,
      houseH,
    );
    canvas.drawRect(wallRect, Paint()..color = wallColor);

    // Roof (triangle).
    final roofPath = Path()
      ..moveTo(houseX, size.height - houseH)
      ..lineTo(houseX + houseW / 2, size.height - houseH - roofH)
      ..lineTo(houseX + houseW, size.height - houseH)
      ..close();
    canvas.drawPath(roofPath, Paint()..color = roofColor);

    // Door (only if not hit).
    if (!hit) {
      final doorW = houseW * CannonDemo._houseDoorWidthFraction;
      final doorH = houseH * CannonDemo._houseDoorHeightFraction;
      final doorRect = Rect.fromLTWH(
        houseX + (houseW - doorW) / 2,
        size.height - doorH,
        doorW,
        doorH,
      );
      canvas.drawRect(doorRect, Paint()..color = CannonDemo._houseDoorColor);
    }
  }

  void _drawCannon(Canvas canvas, Size size) {
    final angleRad = angle * CannonDemo._degreesToRadians;
    final endX = cos(angleRad) * CannonDemo._cannonLength;
    final endY = size.height - sin(angleRad) * CannonDemo._cannonLength;

    canvas.drawLine(
      Offset(0, size.height),
      Offset(endX, endY),
      Paint()
        ..color = CannonDemo._cannonColor
        ..strokeWidth = CannonDemo._cannonStrokeWidth
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawTrail(Canvas canvas) {
    final paint = Paint()..color = CannonDemo._trailColor;
    for (final point in trail) {
      canvas.drawCircle(point, CannonDemo._trailDotRadius, paint);
    }
  }

  void _drawProjectile(Canvas canvas) {
    canvas.drawCircle(
      Offset(projX, projY),
      CannonDemo._projectileRadius,
      Paint()..color = CannonDemo._projectileColor,
    );
  }

  @override
  bool shouldRepaint(covariant _CannonPainter oldDelegate) => true;
}
