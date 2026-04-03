import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch9/TweenSmo.frm — a keyframe animation editor
/// that lets users draw polylines on multiple keyframes, then generates smooth
/// in-between frames using cubic Hermite interpolation. Supports animated
/// playback with configurable FPS and three playback modes (once, looping,
/// reversing).
class TweenSmoDemo extends StatefulWidget {
  static const _title = 'Chapter 9: Image Transitions - Smooth Tweening';
  static const _canvasSize = 400.0;
  static const _defaultNumTweens = 4;
  static const _minTweens = 1;
  static const _maxTweens = 10;
  static const _defaultFps = 15.0;
  static const _minFps = 1.0;
  static const _maxFps = 30.0;
  static const _controlsPanelWidth = 220.0;
  static const _frameLabelFontSize = 13.0;
  static const _strokeWidth = 2.0;
  static const _keyframeStrokeWidth = 2.5;
  static const _keyframeColor = Color(0xFF000000);
  static const _tweenColor = Color(0xFF2196F3);
  static const _drawingColor = Color(0xFFFF5722);
  static const _canvasBorderColor = Color(0xFFBDBDBD);
  static const _canvasBorderWidth = 1.0;
  static const _minPolylinePoints = 2;
  static const _minFramesForPlayback = 2;
  static const _minKeyframesToKeep = 1;
  static const _msPerSecond = 1000;

  const TweenSmoDemo({super.key});

  @override
  State<TweenSmoDemo> createState() => _TweenSmoDemoState();
}

class _TweenSmoDemoState extends State<TweenSmoDemo> {
  /// Each frame is a list of polylines; each polyline is a list of points.
  List<List<List<Offset>>> _frames = [[[]]];
  int _selectedFrame = 0;
  int _numTweens = TweenSmoDemo._defaultNumTweens;
  double _fps = TweenSmoDemo._defaultFps;
  PlaybackMode _playbackMode = PlaybackMode.oneTime;
  bool _playing = false;
  Timer? _timer;

  /// Tracks whether the user is currently drawing a polyline.
  bool _drawing = false;

  /// The current in-progress point (follows mouse during drawing).
  Offset? _currentPoint;

  /// Indices of frames that are original keyframes (not tweens).
  Set<int> _keyframeIndices = {0};

  /// Direction of playback: 1 for forward, -1 for reverse.
  int _playDirection = 1;

  bool get _isKeyframe => _keyframeIndices.contains(_selectedFrame);

  int get _totalFrames => _frames.length;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(TweenSmoDemo._title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCanvasArea(),
          const SizedBox(width: 16),
          SizedBox(
            width: TweenSmoDemo._controlsPanelWidth,
            child: _buildControls(),
          ),
        ],
      ),
    ),
  );

  // -- Canvas --

  Widget _buildCanvasArea() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildFrameLabel(),
      const SizedBox(height: 4),
      _buildCanvas(),
      const SizedBox(height: 4),
      _buildFrameSlider(),
    ],
  );

  Widget _buildFrameLabel() {
    final frameType = _isKeyframe ? 'keyframe' : 'tween';
    return Text(
      'Frame ${_selectedFrame + 1} / $_totalFrames ($frameType)',
      style: const TextStyle(fontSize: TweenSmoDemo._frameLabelFontSize),
    );
  }

  Widget _buildCanvas() => GestureDetector(
    onTapDown: _playing ? null : _onTapDown,
    onPanUpdate: _playing ? null : _onPanUpdate,
    onSecondaryTapDown: _playing ? null : _onSecondaryTap,
    child: MouseRegion(
      onHover: _drawing ? _onHover : null,
      child: Container(
        width: TweenSmoDemo._canvasSize,
        height: TweenSmoDemo._canvasSize,
        decoration: BoxDecoration(
          border: Border.all(
            color: TweenSmoDemo._canvasBorderColor,
            width: TweenSmoDemo._canvasBorderWidth,
          ),
          color: Colors.white,
        ),
        child: CustomPaint(
          painter: _TweenSmoPainter(
            polylines: _frames[_selectedFrame],
            isKeyframe: _isKeyframe,
            drawing: _drawing,
            currentPoint: _currentPoint,
          ),
        ),
      ),
    ),
  );

  Widget _buildFrameSlider() => SizedBox(
    width: TweenSmoDemo._canvasSize,
    child: Slider(
      value: _selectedFrame.toDouble(),
      min: 0,
      max: (_totalFrames - 1).toDouble(),
      divisions: max(1, _totalFrames - 1),
      onChanged: _playing
          ? null
          : (v) {
              _finishDrawing();
              setState(() => _selectedFrame = v.round());
            },
    ),
  );

  // -- Controls --

  Widget _buildControls() => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildKeyframeButtons(),
        const Divider(),
        _buildTweenControls(),
        const Divider(),
        _buildPlaybackControls(),
      ],
    ),
  );

  Widget _buildKeyframeButtons() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Keyframes',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: TweenSmoDemo._frameLabelFontSize,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          ElevatedButton(
            onPressed: _playing ? null : _addKeyframeAfter,
            child: const Text('Add After'),
          ),
          ElevatedButton(
            onPressed: _playing ? null : _addKeyframeBefore,
            child: const Text('Add Before'),
          ),
          ElevatedButton(
            onPressed: _playing || !_isKeyframe ? null : _clearFrame,
            child: const Text('Clear'),
          ),
          ElevatedButton(
            onPressed: _playing ||
                    _keyframeIndices.length <= TweenSmoDemo._minKeyframesToKeep ||
                    !_isKeyframe
                ? null
                : _deleteKeyframe,
            child: const Text('Delete'),
          ),
        ],
      ),
    ],
  );

  Widget _buildTweenControls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SliderControl(
        label: 'Tweens per gap',
        value: _numTweens.toDouble(),
        min: TweenSmoDemo._minTweens.toDouble(),
        max: TweenSmoDemo._maxTweens.toDouble(),
        divisions: TweenSmoDemo._maxTweens - TweenSmoDemo._minTweens,
        displayValue: '$_numTweens',
        onChanged: _playing
            ? null
            : (v) => setState(() => _numTweens = v.round()),
      ),
      const SizedBox(height: 4),
      ElevatedButton(
        onPressed: _playing ||
                _keyframeIndices.length < TweenSmoDemo._minFramesForPlayback
            ? null
            : _generateTweens,
        child: const Text('Generate Tweens'),
      ),
    ],
  );

  Widget _buildPlaybackControls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SliderControl(
        label: 'FPS',
        value: _fps,
        min: TweenSmoDemo._minFps,
        max: TweenSmoDemo._maxFps,
        divisions: (TweenSmoDemo._maxFps - TweenSmoDemo._minFps).round(),
        displayValue: '${_fps.round()}',
        onChanged: _playing
            ? null
            : (v) => setState(() => _fps = v),
      ),
      CompactRadioGroup<PlaybackMode>(
        label: 'Playback',
        value: _playbackMode,
        items: PlaybackMode.values,
        nameOf: (m) => m.label,
        onChanged: _playing
            ? (_) {}
            : (m) => setState(() => _playbackMode = m),
      ),
      const SizedBox(height: 8),
      _buildPlaybackButtons(),
    ],
  );

  Widget _buildPlaybackButtons() => Wrap(
    spacing: 8,
    children: [
      ElevatedButton(
        onPressed: _playing || _totalFrames < TweenSmoDemo._minFramesForPlayback
            ? null
            : _play,
        child: const Text('Play'),
      ),
      ElevatedButton(
        onPressed: _playing ? _stop : null,
        child: const Text('Stop'),
      ),
    ],
  );

  // -- Drawing interactions --

  void _onTapDown(TapDownDetails details) {
    if (!_isKeyframe) return;
    final pos = _clampToCanvas(details.localPosition);

    setState(() {
      final frame = _frames[_selectedFrame];
      if (!_drawing) {
        // Start a new polyline.
        frame.add([pos]);
        _drawing = true;
        _currentPoint = pos;
      } else {
        // Add point to the current polyline.
        frame.last.add(pos);
        _currentPoint = pos;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_drawing) return;
    setState(() => _currentPoint = _clampToCanvas(details.localPosition));
  }

  void _onHover(PointerHoverEvent event) {
    if (!_drawing) return;
    setState(() => _currentPoint = _clampToCanvas(event.localPosition));
  }

  void _onSecondaryTap(TapDownDetails details) {
    _finishDrawing();
  }

  void _finishDrawing() {
    if (!_drawing) return;
    setState(() {
      _drawing = false;
      _currentPoint = null;
      // Remove empty polylines.
      final frame = _frames[_selectedFrame];
      frame.removeWhere((p) => p.length < TweenSmoDemo._minPolylinePoints);
    });
  }

  Offset _clampToCanvas(Offset pos) => Offset(
    pos.dx.clamp(0, TweenSmoDemo._canvasSize),
    pos.dy.clamp(0, TweenSmoDemo._canvasSize),
  );

  // -- Keyframe management --

  void _addKeyframeAfter() {
    _finishDrawing();
    final insertIndex = _selectedFrame + 1;
    setState(() {
      _frames.insert(insertIndex, []);
      _keyframeIndices = _keyframeIndices
          .map((i) => i >= insertIndex ? i + 1 : i)
          .toSet()
        ..add(insertIndex);
      _selectedFrame = insertIndex;
    });
  }

  void _addKeyframeBefore() {
    _finishDrawing();
    final insertIndex = _selectedFrame;
    setState(() {
      _frames.insert(insertIndex, []);
      _keyframeIndices = _keyframeIndices
          .map((i) => i >= insertIndex ? i + 1 : i)
          .toSet()
        ..add(insertIndex);
    });
  }

  void _clearFrame() {
    _finishDrawing();
    setState(() {
      _frames[_selectedFrame] = [];
    });
  }

  void _deleteKeyframe() {
    _finishDrawing();
    setState(() {
      _frames.removeAt(_selectedFrame);
      final removed = _selectedFrame;
      _keyframeIndices.remove(removed);
      _keyframeIndices = _keyframeIndices
          .map((i) => i > removed ? i - 1 : i)
          .toSet();
      if (_selectedFrame >= _frames.length) {
        _selectedFrame = _frames.length - 1;
      }
    });
  }

  // -- Tweening --

  void _generateTweens() {
    _finishDrawing();
    final keyIndices = _keyframeIndices.toList()..sort();
    if (keyIndices.length < TweenSmoDemo._minFramesForPlayback) return;

    // Extract only the keyframes.
    final keyframes = keyIndices.map((i) => _frames[i]).toList();

    // Build new frame list: keyframes with tween frames between them.
    final newFrames = <List<List<Offset>>>[];
    final newKeyframeIndices = <int>{};

    for (var k = 0; k < keyframes.length; k++) {
      newKeyframeIndices.add(newFrames.length);
      newFrames.add(keyframes[k]);

      if (k < keyframes.length - 1) {
        // Generate tween frames between keyframes[k] and keyframes[k+1].
        final tweens = _computeHermiteTweens(
          keyframes: keyframes,
          keyIndex: k,
          numTweens: _numTweens,
        );
        newFrames.addAll(tweens);
      }
    }

    setState(() {
      _frames = newFrames;
      _keyframeIndices = newKeyframeIndices;
      // Select the keyframe closest to the old selection.
      _selectedFrame = newKeyframeIndices.first;
    });
  }

  /// Computes [numTweens] intermediate frames between keyframes[keyIndex]
  /// and keyframes[keyIndex + 1] using cubic Hermite interpolation.
  ///
  /// Uses the Catmull-Rom tangent estimation: the slope at a keyframe is
  /// derived from its neighbours, matching the VB6 MakeTweens approach.
  List<List<List<Offset>>> _computeHermiteTweens({
    required List<List<List<Offset>>> keyframes,
    required int keyIndex,
    required int numTweens,
  }) {
    final frame2 = keyframes[keyIndex];
    final frame3 = keyframes[keyIndex + 1];

    // Determine the number of polylines and points to interpolate.
    // Use the minimum to avoid index errors.
    final numPolylines = min(frame2.length, frame3.length);

    final tweens = List.generate(numTweens, (_) => <List<Offset>>[]);

    for (var pline = 0; pline < numPolylines; pline++) {
      final poly2 = frame2[pline];
      final poly3 = frame3[pline];
      final numPoints = min(poly2.length, poly3.length);

      // Create empty polylines in each tween frame.
      for (var tw = 0; tw < numTweens; tw++) {
        tweens[tw].add([]);
      }

      for (var pt = 0; pt < numPoints; pt++) {
        final p2 = poly2[pt];
        final p3 = poly3[pt];

        // Catmull-Rom tangent estimation from neighboring keyframes.
        final Offset p1;
        if (keyIndex > 0) {
          final prevFrame = keyframes[keyIndex - 1];
          p1 = _getPoint(prevFrame, pline, pt, p2);
        } else {
          p1 = p2;
        }

        final Offset p4;
        if (keyIndex + 2 < keyframes.length) {
          final nextFrame = keyframes[keyIndex + 2];
          p4 = _getPoint(nextFrame, pline, pt, p3);
        } else {
          p4 = p3;
        }

        // Tangent vectors (Catmull-Rom style, as in the VB6 code).
        final d1 = p3 - p1;
        final d2 = p4 - p2;

        // Compute Hermite-interpolated points for each tween.
        for (var tw = 0; tw < numTweens; tw++) {
          final t = (tw + 1) / (numTweens + 1);
          final t2 = t * t;
          final t3 = t * t2;

          // Hermite basis functions.
          final a = 2 * t3 - 3 * t2 + 1;
          final b = -2 * t3 + 3 * t2;
          final c = t3 - 2 * t2 + t;
          final d = t3 - t2;

          final x = p2.dx * a + p3.dx * b + d1.dx * c + d2.dx * d;
          final y = p2.dy * a + p3.dy * b + d1.dy * c + d2.dy * d;
          tweens[tw][pline].add(Offset(x, y));
        }
      }
    }

    return tweens;
  }

  /// Safely gets a point from a frame, falling back to [fallback] if the
  /// polyline or point index is out of range.
  Offset _getPoint(
    List<List<Offset>> frame,
    int polyline,
    int point,
    Offset fallback,
  ) {
    if (polyline >= frame.length) return fallback;
    if (point >= frame[polyline].length) return fallback;
    return frame[polyline][point];
  }

  // -- Playback --

  void _play() {
    if (_playing) return;
    _finishDrawing();
    setState(() {
      _playing = true;
      _selectedFrame = 0;
      _playDirection = 1;
    });
    final interval = Duration(
      milliseconds: (TweenSmoDemo._msPerSecond / _fps).round(),
    );
    _timer = Timer.periodic(interval, _onTimerTick);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    setState(() => _playing = false);
  }

  void _onTimerTick(Timer timer) {
    final nextFrame = _selectedFrame + _playDirection;

    if (nextFrame >= _totalFrames || nextFrame < 0) {
      switch (_playbackMode) {
        case PlaybackMode.oneTime:
          _stop();
          return;
        case PlaybackMode.looping:
          setState(() => _selectedFrame = 0);
          return;
        case PlaybackMode.reversing:
          _playDirection = -_playDirection;
          setState(() => _selectedFrame = _selectedFrame + _playDirection);
          return;
      }
    }

    setState(() => _selectedFrame = nextFrame);
  }
}

// -- Painter --

class _TweenSmoPainter extends CustomPainter {
  final List<List<Offset>> polylines;
  final bool isKeyframe;
  final bool drawing;
  final Offset? currentPoint;

  const _TweenSmoPainter({
    required this.polylines,
    required this.isKeyframe,
    required this.drawing,
    this.currentPoint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final color = isKeyframe
        ? TweenSmoDemo._keyframeColor
        : TweenSmoDemo._tweenColor;
    final strokeWidth = isKeyframe
        ? TweenSmoDemo._keyframeStrokeWidth
        : TweenSmoDemo._strokeWidth;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final polyline in polylines) {
      if (polyline.length < TweenSmoDemo._minPolylinePoints) continue;
      final path = Path()..moveTo(polyline.first.dx, polyline.first.dy);
      for (var i = 1; i < polyline.length; i++) {
        path.lineTo(polyline[i].dx, polyline[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    // Draw the in-progress line segment from the last point to the cursor.
    if (!drawing || currentPoint == null) return;
    if (polylines.isEmpty || polylines.last.isEmpty) return;
    final lastPoint = polylines.last.last;
    final drawingPaint = Paint()
      ..color = TweenSmoDemo._drawingColor
      ..strokeWidth = TweenSmoDemo._strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(lastPoint, currentPoint!, drawingPaint);
  }

  @override
  bool shouldRepaint(_TweenSmoPainter oldDelegate) =>
      polylines != oldDelegate.polylines ||
      isKeyframe != oldDelegate.isKeyframe ||
      drawing != oldDelegate.drawing ||
      currentPoint != oldDelegate.currentPoint;
}
