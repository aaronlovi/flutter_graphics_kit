/// Replicates vb_reference/Ch18/Temporal.frm — animated 3D surface where
/// the height function varies over time, producing a rippling "splash" effect.
///
/// The VB6 original pre-renders 20 frames of the surface Y(x,z,t) =
/// 0.25 * cos(3 * sqrt(x^2 + z^2) - t * pi/10), then plays them back in a
/// loop. This Flutter port drives the animation with a [Ticker] for smooth
/// real-time rendering, with adjustable speed and interactive camera control.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Animated temporal surface demo with interactive camera.
class TemporalDemo extends StatefulWidget {
  const TemporalDemo({super.key});

  static const _title = 'Chapter 18: Beyond 3D - Temporal Surface';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _dTheta = pi / 20;
  static const _dPhi = pi / 20;
  static const _dR = 1.0;
  static const _dragSensitivity = 0.005;

  // --- Grid generation ---
  static const _xMin = -5.0;
  static const _zMin = -5.0;
  static const _dx = 0.3;
  static const _dz = 0.3;
  static const _numX = 34; // -2 * xMin / dx ≈ 33.3, VB6 uses 34
  static const _numZ = 34;

  // --- Surface function constants (from VB6) ---
  static const _amplitude = 0.25;
  static const _spatialFrequency = 3.0;
  static const _temporalDivisor = 10.0;

  // --- Animation ---
  static const _defaultSpeed = 1.0;
  static const _minSpeed = 0.1;
  static const _maxSpeed = 5.0;
  static const _numFrames = 20;

  // --- Drawing ---
  static const _wireframeStrokeWidth = 1.0;
  static const _wireframeMarginFraction = 0.05;
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _frameLabelFontSize = 13.0;

  @override
  State<TemporalDemo> createState() => _TemporalDemoState();
}

class _TemporalDemoState extends State<TemporalDemo>
    with SingleTickerProviderStateMixin {
  double _eyeR = TemporalDemo._defaultEyeR;
  double _eyeTheta = TemporalDemo._defaultEyeTheta;
  double _eyePhi = TemporalDemo._defaultEyePhi;
  double _speed = TemporalDemo._defaultSpeed;
  bool _isPlaying = true;

  late final Ticker _ticker;
  double _t = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(TemporalDemo._title)),
        body: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  _buildControlPanel(),
                  Expanded(child: _buildCanvas()),
                ],
              ),
            ),
            _buildHint(),
          ],
        ),
      );

  // ---------------------------------------------------------------------------
  // UI builders
  // ---------------------------------------------------------------------------

  Widget _buildControlPanel() => SizedBox(
        width: TemporalDemo._controlPanelWidth,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPlayButton(),
              const SizedBox(height: 8),
              SliderControl(
                label: 'Speed',
                value: _speed,
                min: TemporalDemo._minSpeed,
                max: TemporalDemo._maxSpeed,
                displayValue: _speed.toStringAsFixed(1),
                onChanged: (v) => setState(() => _speed = v),
              ),
              const SizedBox(height: 8),
              Text(
                'Frame ${_currentFrame + 1} / ${TemporalDemo._numFrames}',
                style: const TextStyle(
                  fontSize: TemporalDemo._frameLabelFontSize,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildPlayButton() => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _togglePlayback,
          child: Text(_isPlaying ? 'Stop' : 'Play'),
        ),
      );

  Widget _buildCanvas() => KeyInterceptor(
        keys: {
          ...KeyInterceptor.arrowKeys,
          LogicalKeyboardKey.equal,
          LogicalKeyboardKey.add,
          LogicalKeyboardKey.minus,
          LogicalKeyboardKey.numpadSubtract,
        },
        onKey: _onKey,
        child: GestureDetector(
          onPanUpdate: _onPanUpdate,
          child: CustomPaint(
            painter: WireframePainter(
              projected: _buildProjectedSegments(),
              color: Colors.black,
              strokeWidth: TemporalDemo._wireframeStrokeWidth,
              marginFraction: TemporalDemo._wireframeMarginFraction,
            ),
            size: Size.infinite,
          ),
        ),
      );

  Widget _buildHint() => const Padding(
        padding: EdgeInsets.all(4),
        child: Text(
          'Arrow keys: rotate  |  +/-: zoom  |  Drag: rotate',
          style: TextStyle(
            fontSize: TemporalDemo._hintFontSize,
            color: TemporalDemo._hintColor,
          ),
        ),
      );

  // ---------------------------------------------------------------------------
  // Animation
  // ---------------------------------------------------------------------------

  int get _currentFrame =>
      (_t % TemporalDemo._numFrames).floor() % TemporalDemo._numFrames;

  void _onTick(Duration elapsed) {
    if (!_isPlaying) return;
    setState(() {
      // Advance t so that at speed=1.0 we cycle through numFrames frames
      // at roughly the VB6 rate (50 ms per frame = 20 fps).
      _t += _speed;
    });
  }

  void _togglePlayback() {
    setState(() {
      _isPlaying = !_isPlaying;
    });
  }

  // ---------------------------------------------------------------------------
  // Input handling
  // ---------------------------------------------------------------------------

  void _onPanUpdate(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * TemporalDemo._dragSensitivity;
      _eyePhi -= d.delta.dy * TemporalDemo._dragSensitivity;
    });
  }

  void _onKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= TemporalDemo._dTheta;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += TemporalDemo._dTheta;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= TemporalDemo._dPhi;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += TemporalDemo._dPhi;
        case LogicalKeyboardKey.equal || LogicalKeyboardKey.add:
          _eyeR += TemporalDemo._dR;
        case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
          _eyeR -= TemporalDemo._dR;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Surface generation & projection
  // ---------------------------------------------------------------------------

  List<Segment2D> _buildProjectedSegments() {
    final segments = _generateGridSegments();
    final projector = Matrix4x4.project(
      r: _eyeR,
      phi: _eyePhi,
      theta: _eyeTheta,
    );
    return projectSegments(segments, projector);
  }

  List<Segment3D> _generateGridSegments() {
    const nx = TemporalDemo._numX;
    const nz = TemporalDemo._numZ;
    final t = _currentFrame.toDouble();

    // Build the Y-value grid.
    final grid = List.generate(nx, (_) => List.filled(nz, 0.0));
    for (var i = 0; i < nx; i++) {
      final x = TemporalDemo._xMin + i * TemporalDemo._dx;
      for (var j = 0; j < nz; j++) {
        final z = TemporalDemo._zMin + j * TemporalDemo._dz;
        grid[i][j] = _yValue(x, z, t);
      }
    }

    // Convert grid to 3D line segments (horizontal and vertical grid lines).
    final segments = <Segment3D>[];
    for (var i = 0; i < nx; i++) {
      final x = TemporalDemo._xMin + i * TemporalDemo._dx;
      for (var j = 0; j < nz - 1; j++) {
        final z0 = TemporalDemo._zMin + j * TemporalDemo._dz;
        final z1 = z0 + TemporalDemo._dz;
        segments.add(Segment3D(x, grid[i][j], z0, x, grid[i][j + 1], z1));
      }
    }
    for (var j = 0; j < nz; j++) {
      final z = TemporalDemo._zMin + j * TemporalDemo._dz;
      for (var i = 0; i < nx - 1; i++) {
        final x0 = TemporalDemo._xMin + i * TemporalDemo._dx;
        final x1 = x0 + TemporalDemo._dx;
        segments.add(Segment3D(x0, grid[i][j], z, x1, grid[i + 1][j], z));
      }
    }
    return segments;
  }

  /// Computes Y = amplitude * cos(spatialFrequency * sqrt(x^2 + z^2) - t * pi / temporalDivisor)
  double _yValue(double x, double z, double t) =>
      TemporalDemo._amplitude *
      cos(
        TemporalDemo._spatialFrequency * sqrt(x * x + z * z) -
            t * pi / TemporalDemo._temporalDivisor,
      );
}
