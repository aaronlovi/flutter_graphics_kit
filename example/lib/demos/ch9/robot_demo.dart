/// Replicates vb_reference/Ch9/Robot.frm — a stick-figure robot animation
/// editor. Users drag joints (head, elbows, hands, knees, feet) to pose the
/// robot across keyframes, then play back the animation with tweened
/// interpolation between frames. Supports one-time, looping, and reversing
/// playback modes.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Interactive robot keyframe animation demo.
class RobotDemo extends StatefulWidget {
  static const _title = 'Chapter 9: Image Transitions - Robot';
  static const _canvasSize = 350.0;
  static const _controlPanelWidth = 220.0;

  // Robot body dimensions (from VB6 Class_Initialize).
  static const _upperArmLength = 60.0;
  static const _lowerArmLength = 60.0;
  static const _upperLegLength = 60.0;
  static const _lowerLegLength = 60.0;
  static const _neckLength = 15.0;
  static const _trunkMultiplier = 1.1;
  static const _headRadiusDivisor = 2.0;
  static const _bodyStrokeWidth = 2.5;
  static const _handleRadius = 5.0;
  static const _handleStrokeWidth = 1.5;
  static const _grabDistance = 15.0;

  // Tweening.
  static const _tweenFramesPerSegment = 10;

  // Playback.
  static const _defaultFps = 20.0;
  static const _minFps = 1.0;
  static const _maxFps = 60.0;
  static const _msPerSecond = 1000;

  // Derived dimensions.
  static double get trunkLength => _upperArmLength * _trunkMultiplier;
  static double get bodyLength => _neckLength + trunkLength;
  static double get headRadius =>
      (_upperArmLength - _neckLength) / _headRadiusDivisor;
  static double get maxHeight =>
      trunkLength +
      _upperArmLength +
      _lowerArmLength +
      _upperLegLength +
      _lowerLegLength;
  static double get headRoom =>
      (_upperArmLength + _lowerArmLength) -
      (2 * headRadius + _neckLength);

  static const _degToRad = pi / 180;

  // Default pose angles (degrees from VB6 Form_Load).
  static const _defaultLShoulderDeg = 210.0;
  static const _defaultRShoulderDeg = -30.0;
  static const _defaultLElbowDeg = 150.0;
  static const _defaultRElbowDeg = 30.0;
  static const _defaultLHipDeg = 240.0;
  static const _defaultRHipDeg = -60.0;
  static const _defaultLKneeDeg = 255.0;
  static const _defaultRKneeDeg = -75.0;

  // Colors.
  static const _bodyColor = Color(0xFF333333);
  static const _handleColor = Color(0xFF2196F3);
  static const _handleFillColor = Color(0x442196F3);
  static const _frameLabelFontSize = 13.0;

  const RobotDemo({super.key});

  @override
  State<RobotDemo> createState() => _RobotDemoState();
}

/// Pose of a robot stick figure: head position + 8 joint angles.
class _RobotPose {
  double cx;
  double cy;
  double lShoulderAngle;
  double rShoulderAngle;
  double lElbowAngle;
  double rElbowAngle;
  double lHipAngle;
  double rHipAngle;
  double lKneeAngle;
  double rKneeAngle;

  _RobotPose({
    required this.cx,
    required this.cy,
    required this.lShoulderAngle,
    required this.rShoulderAngle,
    required this.lElbowAngle,
    required this.rElbowAngle,
    required this.lHipAngle,
    required this.rHipAngle,
    required this.lKneeAngle,
    required this.rKneeAngle,
  });

  _RobotPose.copy(_RobotPose other)
      : cx = other.cx,
        cy = other.cy,
        lShoulderAngle = other.lShoulderAngle,
        rShoulderAngle = other.rShoulderAngle,
        lElbowAngle = other.lElbowAngle,
        rElbowAngle = other.rElbowAngle,
        lHipAngle = other.lHipAngle,
        rHipAngle = other.rHipAngle,
        lKneeAngle = other.lKneeAngle,
        rKneeAngle = other.rKneeAngle;

  /// Creates a default pose centred in the given canvas dimensions.
  factory _RobotPose.defaultPose(double canvasWidth, double canvasHeight) {
    return _RobotPose(
      cx: canvasWidth / 2,
      cy: (canvasHeight - RobotDemo.maxHeight) / 2 + RobotDemo.headRoom,
      lShoulderAngle: RobotDemo._defaultLShoulderDeg * RobotDemo._degToRad,
      rShoulderAngle: RobotDemo._defaultRShoulderDeg * RobotDemo._degToRad,
      lElbowAngle: RobotDemo._defaultLElbowDeg * RobotDemo._degToRad,
      rElbowAngle: RobotDemo._defaultRElbowDeg * RobotDemo._degToRad,
      lHipAngle: RobotDemo._defaultLHipDeg * RobotDemo._degToRad,
      rHipAngle: RobotDemo._defaultRHipDeg * RobotDemo._degToRad,
      lKneeAngle: RobotDemo._defaultLKneeDeg * RobotDemo._degToRad,
      rKneeAngle: RobotDemo._defaultRKneeDeg * RobotDemo._degToRad,
    );
  }

  /// Tween between two poses. [t] ranges from 0 (= [a]) to 1 (= [b]).
  factory _RobotPose.tween(_RobotPose a, _RobotPose b, double t) {
    final s = 1.0 - t;
    return _RobotPose(
      cx: s * a.cx + t * b.cx,
      cy: s * a.cy + t * b.cy,
      lShoulderAngle: _combineAngle(a.lShoulderAngle, b.lShoulderAngle, s, t),
      rShoulderAngle: _combineAngle(a.rShoulderAngle, b.rShoulderAngle, s, t),
      lElbowAngle: _combineAngle(a.lElbowAngle, b.lElbowAngle, s, t),
      rElbowAngle: _combineAngle(a.rElbowAngle, b.rElbowAngle, s, t),
      lHipAngle: _combineAngle(a.lHipAngle, b.lHipAngle, s, t),
      rHipAngle: _combineAngle(a.rHipAngle, b.rHipAngle, s, t),
      lKneeAngle: _combineAngle(a.lKneeAngle, b.lKneeAngle, s, t),
      rKneeAngle: _combineAngle(a.rKneeAngle, b.rKneeAngle, s, t),
    );
  }

  /// Combine two angles, adjusting so they differ by at most pi to ensure
  /// shortest-arc interpolation (from VB6 CombinedAngle).
  static double _combineAngle(
    double a1,
    double a2,
    double f1,
    double f2,
  ) {
    var aa = a1;
    var bb = a2;
    if ((aa - bb).abs() > pi) {
      if (aa > bb) {
        while (aa > bb) {
          aa -= 2 * pi;
        }
      } else {
        while (bb > aa) {
          bb -= 2 * pi;
        }
      }
    }
    return f1 * aa + f2 * bb;
  }

  /// Returns the position of a robot part.
  Offset position(_RobotPart part) {
    final shouldersY = cy + 2 * RobotDemo.headRadius + RobotDemo._neckLength;
    final hipsY = cy + 2 * RobotDemo.headRadius + RobotDemo.bodyLength;

    return switch (part) {
      _RobotPart.head => Offset(cx, cy),
      _RobotPart.shoulders => Offset(cx, shouldersY),
      _RobotPart.hips => Offset(cx, hipsY),
      _RobotPart.lElbow => Offset(
          cx + RobotDemo._upperArmLength * cos(lShoulderAngle),
          shouldersY - RobotDemo._upperArmLength * sin(lShoulderAngle),
        ),
      _RobotPart.rElbow => Offset(
          cx + RobotDemo._upperArmLength * cos(rShoulderAngle),
          shouldersY - RobotDemo._upperArmLength * sin(rShoulderAngle),
        ),
      _RobotPart.lHand => Offset(
          cx +
              RobotDemo._upperArmLength * cos(lShoulderAngle) +
              RobotDemo._lowerArmLength * cos(lElbowAngle),
          shouldersY -
              RobotDemo._upperArmLength * sin(lShoulderAngle) -
              RobotDemo._lowerArmLength * sin(lElbowAngle),
        ),
      _RobotPart.rHand => Offset(
          cx +
              RobotDemo._upperArmLength * cos(rShoulderAngle) +
              RobotDemo._lowerArmLength * cos(rElbowAngle),
          shouldersY -
              RobotDemo._upperArmLength * sin(rShoulderAngle) -
              RobotDemo._lowerArmLength * sin(rElbowAngle),
        ),
      _RobotPart.lKnee => Offset(
          cx + RobotDemo._upperLegLength * cos(lHipAngle),
          hipsY - RobotDemo._upperLegLength * sin(lHipAngle),
        ),
      _RobotPart.rKnee => Offset(
          cx + RobotDemo._upperLegLength * cos(rHipAngle),
          hipsY - RobotDemo._upperLegLength * sin(rHipAngle),
        ),
      _RobotPart.lFoot => Offset(
          cx +
              RobotDemo._upperLegLength * cos(lHipAngle) +
              RobotDemo._lowerLegLength * cos(lKneeAngle),
          hipsY -
              RobotDemo._upperLegLength * sin(lHipAngle) -
              RobotDemo._lowerLegLength * sin(lKneeAngle),
        ),
      _RobotPart.rFoot => Offset(
          cx +
              RobotDemo._upperLegLength * cos(rHipAngle) +
              RobotDemo._lowerLegLength * cos(rKneeAngle),
          hipsY -
              RobotDemo._upperLegLength * sin(rHipAngle) -
              RobotDemo._lowerLegLength * sin(rKneeAngle),
        ),
    };
  }

  /// Move a control point given its anchor and new position.
  void moveControlPoint(_RobotPart part, Offset anchor, Offset pos) {
    switch (part) {
      case _RobotPart.head:
        cx = pos.dx;
        cy = pos.dy;
      case _RobotPart.lElbow:
        lShoulderAngle = atan2(anchor.dy - pos.dy, pos.dx - anchor.dx);
      case _RobotPart.rElbow:
        rShoulderAngle = atan2(anchor.dy - pos.dy, pos.dx - anchor.dx);
      case _RobotPart.lHand:
        lElbowAngle = atan2(anchor.dy - pos.dy, pos.dx - anchor.dx);
      case _RobotPart.rHand:
        rElbowAngle = atan2(anchor.dy - pos.dy, pos.dx - anchor.dx);
      case _RobotPart.lKnee:
        lHipAngle = atan2(anchor.dy - pos.dy, pos.dx - anchor.dx);
      case _RobotPart.rKnee:
        rHipAngle = atan2(anchor.dy - pos.dy, pos.dx - anchor.dx);
      case _RobotPart.lFoot:
        lKneeAngle = atan2(anchor.dy - pos.dy, pos.dx - anchor.dx);
      case _RobotPart.rFoot:
        rKneeAngle = atan2(anchor.dy - pos.dy, pos.dx - anchor.dx);
      case _RobotPart.shoulders:
      case _RobotPart.hips:
        break; // Not draggable.
    }
  }
}

/// Draggable robot parts (matches VB6 RobotPartEnum control points).
enum _RobotPart {
  head,
  lElbow,
  rElbow,
  lHand,
  rHand,
  lKnee,
  rKnee,
  lFoot,
  rFoot,
  // Non-draggable, used for anchor lookups only.
  shoulders,
  hips,
}

/// The draggable parts (excludes shoulders and hips).
const _draggableParts = [
  _RobotPart.head,
  _RobotPart.lElbow,
  _RobotPart.rElbow,
  _RobotPart.lHand,
  _RobotPart.rHand,
  _RobotPart.lKnee,
  _RobotPart.rKnee,
  _RobotPart.lFoot,
  _RobotPart.rFoot,
];

class _RobotDemoState extends State<RobotDemo> {
  late List<_RobotPose> _keyframes;
  int _selectedFrame = 0;
  PlaybackMode _mode = PlaybackMode.oneTime;
  double _fps = RobotDemo._defaultFps;
  bool _isPlaying = false;
  Timer? _timer;

  // Drag state.
  _RobotPart? _dragPart;
  Offset? _dragAnchor;

  // Playback state.
  int _playbackFrame = 0;
  int _totalPlaybackFrames = 0;
  bool _playForward = true;

  _RobotPose get _currentPose => _keyframes[_selectedFrame];

  @override
  void initState() {
    super.initState();
    _keyframes = [
      _RobotPose.defaultPose(RobotDemo._canvasSize, RobotDemo._canvasSize),
    ];
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(RobotDemo._title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCanvas(),
          const SizedBox(width: 16),
          SizedBox(width: RobotDemo._controlPanelWidth, child: _buildControls()),
        ],
      ),
    ),
  );

  Widget _buildCanvas() => Column(
    children: [
      GestureDetector(
        onPanStart: _isPlaying ? null : _onPanStart,
        onPanUpdate: _isPlaying ? null : _onPanUpdate,
        onPanEnd: _isPlaying ? null : _onPanEnd,
        child: Container(
          width: RobotDemo._canvasSize,
          height: RobotDemo._canvasSize,
          decoration: BoxDecoration(
            border: Border.all(),
            color: Colors.white,
          ),
          child: CustomPaint(
            painter: _RobotPainter(
              pose: _isPlaying ? _playbackPose : _currentPose,
              showHandles: !_isPlaying,
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      _buildFrameSlider(),
    ],
  );

  _RobotPose get _playbackPose {
    if (_keyframes.length < 2) return _currentPose;

    final framesPerSegment = RobotDemo._tweenFramesPerSegment;
    final segmentIndex = _playbackFrame ~/ framesPerSegment;
    final segmentT =
        (_playbackFrame % framesPerSegment) / framesPerSegment;
    final clampedIndex = segmentIndex.clamp(0, _keyframes.length - 2);
    return _RobotPose.tween(
      _keyframes[clampedIndex],
      _keyframes[clampedIndex + 1],
      segmentT,
    );
  }

  Widget _buildFrameSlider() {
    if (_keyframes.length <= 1) {
      return Text(
        'Frame: 1/1',
        style: const TextStyle(fontSize: RobotDemo._frameLabelFontSize),
      );
    }
    return SizedBox(
      width: RobotDemo._canvasSize,
      child: Row(
        children: [
          Text(
            'Frame: ${_selectedFrame + 1}/${_keyframes.length}',
            style: const TextStyle(fontSize: RobotDemo._frameLabelFontSize),
          ),
          Expanded(
            child: Slider(
              value: _selectedFrame.toDouble(),
              min: 0,
              max: (_keyframes.length - 1).toDouble(),
              divisions: _keyframes.length > 1 ? _keyframes.length - 1 : null,
              onChanged: _isPlaying
                  ? null
                  : (v) => setState(() => _selectedFrame = v.round()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFrameButtons(),
        const SizedBox(height: 12),
        CompactRadioGroup<PlaybackMode>(
          label: 'Playback Mode',
          value: _mode,
          items: PlaybackMode.values,
          nameOf: (m) => m.label,
          onChanged: (m) => setState(() => _mode = m),
        ),
        const SizedBox(height: 12),
        SliderControl(
          label: 'FPS',
          value: _fps,
          min: RobotDemo._minFps,
          max: RobotDemo._maxFps,
          divisions: (RobotDemo._maxFps - RobotDemo._minFps).round(),
          displayValue: _fps.round().toString(),
          onChanged: (v) => setState(() {
            _fps = v;
            if (_isPlaying) _restartTimer();
          }),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _keyframes.length < 2 && !_isPlaying ? null : _onPlayStop,
            child: Text(_isPlaying ? 'Stop' : 'Play'),
          ),
        ),
      ],
    ),
  );

  Widget _buildFrameButtons() => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      ElevatedButton(
        onPressed: _isPlaying ? null : _addFrameAfter,
        child: const Text('Add After'),
      ),
      ElevatedButton(
        onPressed: _isPlaying ? null : _addFrameBefore,
        child: const Text('Add Before'),
      ),
      ElevatedButton(
        onPressed: _isPlaying || _keyframes.length <= 1
            ? null
            : _deleteFrame,
        child: const Text('Delete'),
      ),
    ],
  );

  // -- Frame management --

  void _addFrameAfter() {
    setState(() {
      final copy = _RobotPose.copy(_currentPose);
      _keyframes.insert(_selectedFrame + 1, copy);
      _selectedFrame++;
    });
  }

  void _addFrameBefore() {
    setState(() {
      final copy = _RobotPose.copy(_currentPose);
      _keyframes.insert(_selectedFrame, copy);
    });
  }

  void _deleteFrame() {
    setState(() {
      _keyframes.removeAt(_selectedFrame);
      if (_selectedFrame >= _keyframes.length) {
        _selectedFrame = _keyframes.length - 1;
      }
    });
  }

  // -- Drag handling --

  void _onPanStart(DragStartDetails details) {
    final pos = details.localPosition;
    final pose = _currentPose;

    double bestDist = RobotDemo._grabDistance + 1;
    _RobotPart? bestPart;

    for (final part in _draggableParts) {
      final partPos = pose.position(part);
      final dist = (partPos - pos).distance;
      if (dist < bestDist) {
        bestDist = dist;
        bestPart = part;
      }
    }

    if (bestPart == null || bestDist > RobotDemo._grabDistance) return;

    _dragPart = bestPart;
    _dragAnchor = _anchorFor(bestPart, pose);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final part = _dragPart;
    if (part == null) return;

    final pos = details.localPosition;
    final adjusted = _adjustPoint(part, pos, _dragAnchor!);
    setState(() {
      _currentPose.moveControlPoint(part, _dragAnchor!, adjusted);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    _dragPart = null;
    _dragAnchor = null;
  }

  /// Returns the anchor point for a draggable part.
  Offset _anchorFor(_RobotPart part, _RobotPose pose) => switch (part) {
    _RobotPart.head => Offset.zero, // Head has no anchor.
    _RobotPart.lElbow || _RobotPart.rElbow =>
      pose.position(_RobotPart.shoulders),
    _RobotPart.lHand => pose.position(_RobotPart.lElbow),
    _RobotPart.rHand => pose.position(_RobotPart.rElbow),
    _RobotPart.lKnee || _RobotPart.rKnee =>
      pose.position(_RobotPart.hips),
    _RobotPart.lFoot => pose.position(_RobotPart.lKnee),
    _RobotPart.rFoot => pose.position(_RobotPart.rKnee),
    _ => Offset.zero,
  };

  /// Adjust the drag point to maintain correct limb segment length.
  Offset _adjustPoint(_RobotPart part, Offset pos, Offset anchor) {
    if (part == _RobotPart.head) return pos;

    final dx = pos.dx - anchor.dx;
    final dy = pos.dy - anchor.dy;
    final dist = sqrt(dx * dx + dy * dy);
    if (dist == 0) return pos;

    final targetLength = switch (part) {
      _RobotPart.lElbow || _RobotPart.rElbow => RobotDemo._upperArmLength,
      _RobotPart.lHand || _RobotPart.rHand => RobotDemo._lowerArmLength,
      _RobotPart.lKnee || _RobotPart.rKnee => RobotDemo._upperLegLength,
      _RobotPart.lFoot || _RobotPart.rFoot => RobotDemo._lowerLegLength,
      _ => dist,
    };

    final factor = targetLength / dist;
    return Offset(anchor.dx + dx * factor, anchor.dy + dy * factor);
  }

  // -- Playback --

  void _onPlayStop() {
    if (_isPlaying) {
      _stopPlayback();
    } else {
      _startPlayback();
    }
  }

  void _startPlayback() {
    if (_keyframes.length < 2) return;
    _totalPlaybackFrames =
        (_keyframes.length - 1) * RobotDemo._tweenFramesPerSegment;
    _playbackFrame = 0;
    _playForward = true;
    setState(() => _isPlaying = true);
    _restartTimer();
  }

  void _stopPlayback() {
    _timer?.cancel();
    _timer = null;
    setState(() => _isPlaying = false);
  }

  void _restartTimer() {
    _timer?.cancel();
    final interval = Duration(milliseconds: (RobotDemo._msPerSecond / _fps).round());
    _timer = Timer.periodic(interval, _onTick);
  }

  void _onTick(Timer timer) {
    setState(() {
      if (_playForward) {
        _playbackFrame++;
        if (_playbackFrame >= _totalPlaybackFrames) {
          switch (_mode) {
            case PlaybackMode.oneTime:
              _stopPlayback();
            case PlaybackMode.looping:
              _playbackFrame = 0;
            case PlaybackMode.reversing:
              _playForward = false;
          }
        }
      } else {
        _playbackFrame--;
        if (_playbackFrame <= 0) {
          _playbackFrame = 0;
          _playForward = true;
        }
      }
    });
  }
}

/// Custom painter that draws a robot stick figure from a [_RobotPose].
class _RobotPainter extends CustomPainter {
  final _RobotPose pose;
  final bool showHandles;

  const _RobotPainter({required this.pose, required this.showHandles});

  @override
  void paint(Canvas canvas, Size size) {
    final bodyPaint = Paint()
      ..color = RobotDemo._bodyColor
      ..strokeWidth = RobotDemo._bodyStrokeWidth
      ..style = PaintingStyle.stroke;

    final headCenter = Offset(pose.cx, pose.cy + RobotDemo.headRadius);
    canvas.drawCircle(headCenter, RobotDemo.headRadius, bodyPaint);

    // Body line (neck base to hips).
    final neckBase = Offset(pose.cx, pose.cy + 2 * RobotDemo.headRadius);
    final hips = pose.position(_RobotPart.hips);
    canvas.drawLine(neckBase, hips, bodyPaint);

    // Shoulders.
    final shoulders = pose.position(_RobotPart.shoulders);

    // Left arm.
    final lElbow = pose.position(_RobotPart.lElbow);
    final lHand = pose.position(_RobotPart.lHand);
    canvas.drawLine(shoulders, lElbow, bodyPaint);
    canvas.drawLine(lElbow, lHand, bodyPaint);

    // Right arm.
    final rElbow = pose.position(_RobotPart.rElbow);
    final rHand = pose.position(_RobotPart.rHand);
    canvas.drawLine(shoulders, rElbow, bodyPaint);
    canvas.drawLine(rElbow, rHand, bodyPaint);

    // Left leg.
    final lKnee = pose.position(_RobotPart.lKnee);
    final lFoot = pose.position(_RobotPart.lFoot);
    canvas.drawLine(hips, lKnee, bodyPaint);
    canvas.drawLine(lKnee, lFoot, bodyPaint);

    // Right leg.
    final rKnee = pose.position(_RobotPart.rKnee);
    final rFoot = pose.position(_RobotPart.rFoot);
    canvas.drawLine(hips, rKnee, bodyPaint);
    canvas.drawLine(rKnee, rFoot, bodyPaint);

    if (!showHandles) return;

    // Draw handles at draggable joints.
    _drawHandle(canvas, Offset(pose.cx, pose.cy)); // Head.
    _drawHandle(canvas, lElbow);
    _drawHandle(canvas, lHand);
    _drawHandle(canvas, rElbow);
    _drawHandle(canvas, rHand);
    _drawHandle(canvas, lKnee);
    _drawHandle(canvas, lFoot);
    _drawHandle(canvas, rKnee);
    _drawHandle(canvas, rFoot);
  }

  void _drawHandle(Canvas canvas, Offset center) {
    final fillPaint = Paint()..color = RobotDemo._handleFillColor;
    final strokePaint = Paint()
      ..color = RobotDemo._handleColor
      ..strokeWidth = RobotDemo._handleStrokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, RobotDemo._handleRadius, fillPaint);
    canvas.drawCircle(center, RobotDemo._handleRadius, strokePaint);
  }

  @override
  bool shouldRepaint(_RobotPainter oldDelegate) => true;
}
