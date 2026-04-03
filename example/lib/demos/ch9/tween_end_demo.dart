import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch9/TweenEnd.frm — polyline endpoint interpolation
/// tweening. The user draws polylines on keyframes, then generates in-between
/// frames by linearly interpolating all polyline endpoints between adjacent
/// keyframes. Supports animated playback with configurable FPS and three
/// playback modes (one-time, looping, reversing).
class TweenEndDemo extends StatefulWidget {
  static const _title = 'Chapter 9: Image Transitions - Tween Endpoints';
  static const _canvasSize = 400.0;
  static const _controlsPanelWidth = 220.0;
  static const _defaultNumTweens = 4;
  static const _minNumTweens = 1;
  static const _maxNumTweens = 20;
  static const _defaultFps = 20.0;
  static const _minFps = 1.0;
  static const _maxFps = 60.0;
  static const _strokeWidth = 2.0;
  static const _drawColor = Color(0xFF000000);
  static const _rubberBandColor = Color(0xFF999999);
  static const _keyframeBorderColor = Color(0xFFFF9800);
  static const _normalBorderColor = Color(0xFF9E9E9E);
  static const _borderWidth = 2.0;
  static const _frameLabelFontSize = 13.0;
  static const _instructionFontSize = 12.0;
  static const _sectionLabelFontSize = 13.0;
  static const _sectionLabelFontWeight = FontWeight.bold;
  static const _keyframeIndicatorSize = 10.0;
  static const _maxKeyframes = 10;
  static const _minKeyframesForTween = 2;
  static const _minPointsForLine = 2;
  static const _msPerSecond = 1000;
  static const _dimmedAlpha = 0.4;

  const TweenEndDemo({super.key});

  @override
  State<TweenEndDemo> createState() => _TweenEndDemoState();
}

/// A polyline is a series of connected points.
class _Polyline {
  final List<Offset> points;

  _Polyline([List<Offset>? points]) : points = points ?? [];

  _Polyline copy() => _Polyline(List<Offset>.from(points));
}

/// A frame contains zero or more polylines.
class _Frame {
  final List<_Polyline> polylines;
  final bool isKeyframe;

  _Frame({List<_Polyline>? polylines, this.isKeyframe = false})
      : polylines = polylines ?? [];

  _Frame copy({bool? isKeyframe}) => _Frame(
        polylines: polylines.map((p) => p.copy()).toList(),
        isKeyframe: isKeyframe ?? this.isKeyframe,
      );
}

class _TweenEndDemoState extends State<TweenEndDemo> {
  List<_Frame> _frames = [_Frame(isKeyframe: true)];
  int _selectedFrame = 0;
  int _numTweens = TweenEndDemo._defaultNumTweens;
  double _fps = TweenEndDemo._defaultFps;
  PlaybackMode _playbackMode = PlaybackMode.oneTime;
  bool _playing = false;
  Timer? _timer;

  // Drawing state
  bool _drawing = false;
  Offset? _lastPoint;
  Offset? _currentMouse;

  int get _numFrames => _frames.length;
  _Frame get _currentFrame => _frames[_selectedFrame];
  bool get _isCurrentKeyframe => _currentFrame.isKeyframe;
  int get _keyframeCount =>
      _frames.where((f) => f.isKeyframe).length;
  bool get _canAddKeyframe => _keyframeCount < TweenEndDemo._maxKeyframes;
  bool get _hasTweenFrames => _frames.any((f) => !f.isKeyframe);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(TweenEndDemo._title)),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCanvasColumn(),
              const SizedBox(width: 16),
              SizedBox(
                width: TweenEndDemo._controlsPanelWidth,
                child: _buildControls(),
              ),
              const SizedBox(width: 16),
              _buildInstructions(),
            ],
          ),
        ),
      );

  // --- Drawing interaction ---

  void _onPanStart(DragStartDetails details) {
    if (_playing || !_isCurrentKeyframe) return;
    final pos = _clampToCanvas(details.localPosition);

    if (_drawing) {
      // Continue the current polyline: finalize previous segment
      _currentFrame.polylines.last.points.add(pos);
      setState(() {
        _lastPoint = pos;
        _currentMouse = pos;
      });
    } else {
      // Start a new polyline
      _currentFrame.polylines.add(_Polyline([pos]));
      setState(() {
        _drawing = true;
        _lastPoint = pos;
        _currentMouse = pos;
      });
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_drawing) return;
    setState(() => _currentMouse = _clampToCanvas(details.localPosition));
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_drawing) return;
    final pos = _currentMouse ?? _lastPoint!;
    _currentFrame.polylines.last.points.add(pos);
    setState(() {
      _lastPoint = pos;
    });
  }

  void _finishPolyline() {
    if (!_drawing) return;
    setState(() {
      _drawing = false;
      _lastPoint = null;
      _currentMouse = null;
    });
  }

  void _onSecondaryTap(TapDownDetails details) {
    _finishPolyline();
  }

  Offset _clampToCanvas(Offset pos) => Offset(
        pos.dx.clamp(0, TweenEndDemo._canvasSize),
        pos.dy.clamp(0, TweenEndDemo._canvasSize),
      );

  // --- Frame management ---

  void _addKeyframeAfter() {
    if (!_canAddKeyframe) return;
    _finishPolyline();
    _clearTweenFrames();
    final newFrame = _Frame(isKeyframe: true);
    setState(() {
      _frames.insert(_selectedFrame + 1, newFrame);
      _selectedFrame = _selectedFrame + 1;
    });
  }

  void _addKeyframeBefore() {
    if (!_canAddKeyframe) return;
    _finishPolyline();
    _clearTweenFrames();
    final newFrame = _Frame(isKeyframe: true);
    setState(() {
      _frames.insert(_selectedFrame, newFrame);
      // _selectedFrame now points to the new frame
    });
  }

  void _clearCurrentFrame() {
    if (!_isCurrentKeyframe) return;
    _finishPolyline();
    setState(() {
      _frames[_selectedFrame] = _Frame(isKeyframe: true);
    });
  }

  void _deleteCurrentFrame() {
    if (!_isCurrentKeyframe || _keyframeCount <= 1) return;
    _finishPolyline();
    _clearTweenFrames();
    setState(() {
      _frames.removeAt(_selectedFrame);
      if (_selectedFrame >= _numFrames) {
        _selectedFrame = _numFrames - 1;
      }
    });
  }

  void _clearTweenFrames() {
    setState(() {
      _frames = _frames.where((f) => f.isKeyframe).toList();
      if (_selectedFrame >= _frames.length) {
        _selectedFrame = _frames.length - 1;
      }
    });
  }

  void _newProject() {
    _finishPolyline();
    _stop();
    setState(() {
      _frames = [_Frame(isKeyframe: true)];
      _selectedFrame = 0;
    });
  }

  // --- Tweening ---

  void _generateTweens() {
    _finishPolyline();
    // Remove any existing tween frames first
    final keyframes =
        _frames.where((f) => f.isKeyframe).map((f) => f.copy()).toList();
    if (keyframes.length < TweenEndDemo._minKeyframesForTween) return;

    final result = <_Frame>[];
    for (var i = 0; i < keyframes.length; i++) {
      result.add(keyframes[i].copy(isKeyframe: true));
      if (i < keyframes.length - 1) {
        final tweens =
            _interpolateFrames(keyframes[i], keyframes[i + 1], _numTweens);
        result.addAll(tweens);
      }
    }

    // Find which keyframe the user was on and map to new index
    final keyframeIndices = <int>[];
    for (var i = 0; i < result.length; i++) {
      if (result[i].isKeyframe) keyframeIndices.add(i);
    }
    final oldKeyframeIndex = _findCurrentKeyframeIndex();
    final newSelected = oldKeyframeIndex < keyframeIndices.length
        ? keyframeIndices[oldKeyframeIndex]
        : 0;

    setState(() {
      _frames = result;
      _selectedFrame = newSelected;
    });
  }

  int _findCurrentKeyframeIndex() {
    var keyIndex = 0;
    for (var i = 0; i < _frames.length; i++) {
      if (i == _selectedFrame) return keyIndex;
      if (_frames[i].isKeyframe) keyIndex++;
    }
    return 0;
  }

  /// Generates [count] interpolated frames between [f1] and [f2].
  List<_Frame> _interpolateFrames(_Frame f1, _Frame f2, int count) {
    final result = <_Frame>[];
    final numPolylines = min(f1.polylines.length, f2.polylines.length);

    for (var t = 1; t <= count; t++) {
      final frac2 = t / (count + 1);
      final frac1 = 1.0 - frac2;
      final tweenFrame = _Frame(isKeyframe: false);

      for (var p = 0; p < numPolylines; p++) {
        final poly1 = f1.polylines[p];
        final poly2 = f2.polylines[p];
        final numPoints = min(poly1.points.length, poly2.points.length);
        final tweenPoly = _Polyline();
        for (var i = 0; i < numPoints; i++) {
          tweenPoly.points.add(Offset(
            frac1 * poly1.points[i].dx + frac2 * poly2.points[i].dx,
            frac1 * poly1.points[i].dy + frac2 * poly2.points[i].dy,
          ));
        }
        tweenFrame.polylines.add(tweenPoly);
      }
      result.add(tweenFrame);
    }
    return result;
  }

  // --- Playback ---

  void _play() {
    if (_playing || _numFrames < TweenEndDemo._minKeyframesForTween) return;
    setState(() {
      _playing = true;
      _selectedFrame = 0;
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    final interval = Duration(milliseconds: (TweenEndDemo._msPerSecond / _fps).round());
    var direction = 1;
    _timer = Timer.periodic(interval, (_) {
      final nextFrame = _selectedFrame + direction;
      if (nextFrame >= _numFrames || nextFrame < 0) {
        switch (_playbackMode) {
          case PlaybackMode.oneTime:
            _stop();
            return;
          case PlaybackMode.looping:
            setState(() => _selectedFrame = 0);
            return;
          case PlaybackMode.reversing:
            direction = -direction;
            setState(
                () => _selectedFrame = (_selectedFrame + direction).clamp(0, _numFrames - 1));
            return;
        }
      }
      setState(() => _selectedFrame = nextFrame);
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    setState(() => _playing = false);
  }

  // --- UI building ---

  Widget _buildCanvasColumn() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFrameLabel(),
          const SizedBox(height: 4),
          _buildCanvasWithBorder(),
          const SizedBox(height: 8),
          _buildFrameSlider(),
        ],
      );

  Widget _buildFrameLabel() {
    final label =
        'Frame ${_selectedFrame + 1} / $_numFrames'
        '${_isCurrentKeyframe ? "  (keyframe)" : "  (tween)"}';
    return Text(
      label,
      style: const TextStyle(fontSize: TweenEndDemo._frameLabelFontSize),
    );
  }

  Widget _buildCanvasWithBorder() {
    final borderColor = _isCurrentKeyframe
        ? TweenEndDemo._keyframeBorderColor
        : TweenEndDemo._normalBorderColor;
    return GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      onSecondaryTapDown: _onSecondaryTap,
      child: Container(
        width: TweenEndDemo._canvasSize,
        height: TweenEndDemo._canvasSize,
        decoration: BoxDecoration(
          border: Border.all(
            color: borderColor,
            width: TweenEndDemo._borderWidth,
          ),
          color: Colors.white,
        ),
        child: CustomPaint(
          painter: _FramePainter(
            frame: _currentFrame,
            rubberBandStart: _drawing ? _lastPoint : null,
            rubberBandEnd: _drawing ? _currentMouse : null,
          ),
        ),
      ),
    );
  }

  Widget _buildFrameSlider() => SizedBox(
        width: TweenEndDemo._canvasSize,
        child: Slider(
          value: _selectedFrame.toDouble(),
          min: 0,
          max: (_numFrames - 1).toDouble(),
          divisions: max(1, _numFrames - 1),
          onChanged: _playing
              ? null
              : (v) {
                  _finishPolyline();
                  setState(() => _selectedFrame = v.round());
                },
        ),
      );

  Widget _buildControls() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDrawingSection(),
          const SizedBox(height: 16),
          _buildTweenSection(),
          const SizedBox(height: 16),
          _buildPlaybackSection(),
        ],
      );

  Widget _buildDrawingSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Keyframes',
            style: TextStyle(
              fontSize: TweenEndDemo._sectionLabelFontSize,
              fontWeight: TweenEndDemo._sectionLabelFontWeight,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ElevatedButton(
                onPressed: _playing || !_canAddKeyframe
                    ? null
                    : _addKeyframeBefore,
                child: const Text('Insert Before'),
              ),
              ElevatedButton(
                onPressed: _playing || !_canAddKeyframe
                    ? null
                    : _addKeyframeAfter,
                child: const Text('Insert After'),
              ),
              ElevatedButton(
                onPressed:
                    _playing || !_isCurrentKeyframe ? null : _clearCurrentFrame,
                child: const Text('Clear'),
              ),
              ElevatedButton(
                onPressed: _playing || !_isCurrentKeyframe || _keyframeCount <= 1
                    ? null
                    : _deleteCurrentFrame,
                child: const Text('Delete'),
              ),
              ElevatedButton(
                onPressed: _playing ? null : _newProject,
                child: const Text('New'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _buildKeyframeIndicators(),
        ],
      );

  Widget _buildKeyframeIndicators() {
    if (_numFrames <= 1) return const SizedBox.shrink();
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      runSpacing: 2,
      children: [
        const Text('Frames: ', style: TextStyle(fontSize: TweenEndDemo._instructionFontSize)),
        for (var i = 0; i < _numFrames; i++)
          Container(
            width: TweenEndDemo._keyframeIndicatorSize,
            height: TweenEndDemo._keyframeIndicatorSize,
            decoration: BoxDecoration(
              color: i == _selectedFrame
                  ? TweenEndDemo._keyframeBorderColor
                  : _frames[i].isKeyframe
                      ? TweenEndDemo._keyframeBorderColor.withValues(alpha: TweenEndDemo._dimmedAlpha)
                      : TweenEndDemo._normalBorderColor.withValues(alpha: TweenEndDemo._dimmedAlpha),
              shape: _frames[i].isKeyframe
                  ? BoxShape.rectangle
                  : BoxShape.circle,
            ),
          ),
      ],
    );
  }

  Widget _buildTweenSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tweening',
            style: TextStyle(
              fontSize: TweenEndDemo._sectionLabelFontSize,
              fontWeight: TweenEndDemo._sectionLabelFontWeight,
            ),
          ),
          SliderControl(
            label: 'Tweens between keys',
            value: _numTweens.toDouble(),
            min: TweenEndDemo._minNumTweens.toDouble(),
            max: TweenEndDemo._maxNumTweens.toDouble(),
            divisions:
                TweenEndDemo._maxNumTweens - TweenEndDemo._minNumTweens,
            displayValue: '$_numTweens',
            onChanged: _playing
                ? null
                : (v) => setState(() => _numTweens = v.round()),
          ),
          const SizedBox(height: 4),
          ElevatedButton(
            onPressed: _playing || _keyframeCount < TweenEndDemo._minKeyframesForTween
                ? null
                : _generateTweens,
            child: const Text('Generate Tweens'),
          ),
          if (_hasTweenFrames)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: ElevatedButton(
                onPressed: _playing ? null : _clearTweenFrames,
                child: const Text('Clear Tweens'),
              ),
            ),
        ],
      );

  Widget _buildPlaybackSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Playback',
            style: TextStyle(
              fontSize: TweenEndDemo._sectionLabelFontSize,
              fontWeight: TweenEndDemo._sectionLabelFontWeight,
            ),
          ),
          SliderControl(
            label: 'FPS',
            value: _fps,
            min: TweenEndDemo._minFps,
            max: TweenEndDemo._maxFps,
            divisions:
                (TweenEndDemo._maxFps - TweenEndDemo._minFps).round(),
            displayValue: '${_fps.round()}',
            onChanged:
                _playing ? null : (v) => setState(() => _fps = v),
          ),
          CompactRadioGroup<PlaybackMode>(
            label: 'Mode',
            value: _playbackMode,
            items: PlaybackMode.values,
            nameOf: (m) => m.label,
            onChanged: _playing
                ? (_) {}
                : (m) => setState(() => _playbackMode = m),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton(
                onPressed: _playing || _numFrames < TweenEndDemo._minKeyframesForTween ? null : _play,
                child: const Text('Play'),
              ),
              ElevatedButton(
                onPressed: _playing ? _stop : null,
                child: const Text('Stop'),
              ),
            ],
          ),
        ],
      );

  Widget _buildInstructions() => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How to use:',
            style: TextStyle(
              fontSize: TweenEndDemo._sectionLabelFontSize,
              fontWeight: TweenEndDemo._sectionLabelFontWeight,
            ),
          ),
          SizedBox(height: 4),
          Text(
            '1. Draw polylines on keyframe 1\n'
            '   (drag to draw segments)\n'
            '2. Insert a keyframe after\n'
            '3. Draw matching polylines\n'
            '   (same number, same point count)\n'
            '4. Click "Generate Tweens"\n'
            '5. Click "Play" to animate\n\n'
            'Right-click to finish a polyline.',
            style: TextStyle(fontSize: TweenEndDemo._instructionFontSize),
          ),
        ],
      );
}

/// Paints the polylines of a single frame.
class _FramePainter extends CustomPainter {
  final _Frame frame;
  final Offset? rubberBandStart;
  final Offset? rubberBandEnd;

  _FramePainter({
    required this.frame,
    this.rubberBandStart,
    this.rubberBandEnd,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TweenEndDemo._drawColor
      ..strokeWidth = TweenEndDemo._strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final polyline in frame.polylines) {
      if (polyline.points.length < TweenEndDemo._minPointsForLine) continue;
      final path = Path()..moveTo(polyline.points[0].dx, polyline.points[0].dy);
      for (var i = 1; i < polyline.points.length; i++) {
        path.lineTo(polyline.points[i].dx, polyline.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    // Draw rubber band line from last point to current mouse position
    if (rubberBandStart != null && rubberBandEnd != null) {
      final rubberPaint = Paint()
        ..color = TweenEndDemo._rubberBandColor
        ..strokeWidth = TweenEndDemo._strokeWidth
        ..style = PaintingStyle.stroke;
      canvas.drawLine(rubberBandStart!, rubberBandEnd!, rubberPaint);
    }
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) =>
      frame != oldDelegate.frame ||
      rubberBandStart != oldDelegate.rubberBandStart ||
      rubberBandEnd != oldDelegate.rubberBandEnd;
}
