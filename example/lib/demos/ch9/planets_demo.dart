import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch9/Planets.frm — gravitational N-body simulation
/// with multiple preset planet configurations. Planets attract each other via
/// Newtonian gravity, producing orbital motion rendered over a starfield.
class PlanetsDemo extends StatefulWidget {
  static const title = 'Chapter 9: Animation - Planets';

  static const _controlPanelWidth = 220.0;
  static const _forceScale = 1000.0;
  static const _starCount = 100;
  static const _planetStrokeWidth = 1.5;
  static const _radiusMassOffset = 1.0;
  static const _defaultFps = 20;
  static const _minFps = 5;
  static const _maxFps = 60;
  static const _fpsDecimalPlaces = 1;
  static const _fpsDisplayFontSize = 13.0;
  static const _minDistanceSquared = 1.0;
  static const _fpsUpdateInterval = Duration(seconds: 1);
  static const _canvasReferenceWidth = 396.0;
  static const _canvasReferenceHeight = 346.0;

  /// Preset planet configurations from the VB6 .pla files.
  static const _presets = [
    PlanetPreset(
      name: 'Binary (equal)',
      planets: [
        PlanetData(cx: 100, cy: 175, vx: 0, vy: -8, mass: 20, colorValue: 0xFFC0FF00),
        PlanetData(cx: 300, cy: 175, vx: 0, vy: 8, mass: 20, colorValue: 0xFF00FFC0),
      ],
    ),
    PlanetPreset(
      name: 'Binary (unequal)',
      planets: [
        PlanetData(cx: 150, cy: 175, vx: 0, vy: -2, mass: 30, colorValue: 0xFFC0FF00),
        PlanetData(cx: 320, cy: 175, vx: 0, vy: 12, mass: 5, colorValue: 0xFF00FFC0),
      ],
    ),
    PlanetPreset(
      name: 'Three body',
      planets: [
        PlanetData(cx: 280, cy: 150, vx: 0, vy: -2, mass: 3, colorValue: 0xFF00FFC0),
        PlanetData(cx: 320, cy: 150, vx: 0, vy: 10, mass: 3, colorValue: 0xFFFFC000),
        PlanetData(cx: 100, cy: 150, vx: 0, vy: -4, mass: 6, colorValue: 0xFFC0FF00),
      ],
    ),
    PlanetPreset(
      name: 'Star + 2 planets',
      planets: [
        PlanetData(cx: 200, cy: 175, vx: 0, vy: -1.25, mass: 30, colorValue: 0xFFC0FF00),
        PlanetData(cx: 250, cy: 175, vx: 0, vy: 24, mass: 1, colorValue: 0xFF00FFC0),
        PlanetData(cx: 350, cy: 175, vx: 0, vy: 13.5, mass: 1, colorValue: 0xFF0000FF),
      ],
    ),
    PlanetPreset(
      name: 'Binary (heavy)',
      planets: [
        PlanetData(cx: 100, cy: 175, vx: 0, vy: -7, mass: 50, colorValue: 0xFFC0FF00),
        PlanetData(cx: 300, cy: 175, vx: 0, vy: 7, mass: 50, colorValue: 0xFF00C000),
      ],
    ),
  ];

  const PlanetsDemo({super.key});

  @override
  State<PlanetsDemo> createState() => _PlanetsDemoState();
}

class _PlanetsDemoState extends State<PlanetsDemo>
    with SingleTickerProviderStateMixin {
  int _presetIndex = 0;
  int _targetFps = PlanetsDemo._defaultFps;
  bool _playing = false;
  int _frameCount = 0;
  double _actualFps = 0;
  int _framesSinceLastUpdate = 0;
  Duration _lastFrameTime = Duration.zero;
  Duration _lastFpsUpdate = Duration.zero;
  Size _courtSize = Size.zero;

  late Ticker _ticker;

  // Simulation state — mutable copies of the preset data.
  List<double> _cx = [];
  List<double> _cy = [];
  List<double> _vx = [];
  List<double> _vy = [];
  List<double> _masses = [];
  List<double> _radii = [];
  List<Color> _colors = [];

  // Star positions generated once per preset load.
  List<Offset> _stars = [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _loadPreset();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(PlanetsDemo.title)),
    body: Row(
      children: [
        Expanded(child: _buildCanvas()),
        SizedBox(
          width: PlanetsDemo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
      ],
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) {
      _courtSize = constraints.biggest;
      return ClipRect(
        child: CustomPaint(
          size: _courtSize,
          painter: _PlanetsPainter(
            cx: _cx,
            cy: _cy,
            radii: _radii,
            colors: _colors,
            stars: _stars,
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
        CompactRadioGroup<int>(
          label: 'Preset',
          value: _presetIndex,
          items: List.generate(PlanetsDemo._presets.length, (i) => i),
          nameOf: (i) => PlanetsDemo._presets[i].name,
          onChanged: _onPresetChanged,
        ),
        const SizedBox(height: 12),
        SliderControl(
          label: 'Target FPS',
          value: _targetFps.toDouble(),
          min: PlanetsDemo._minFps.toDouble(),
          max: PlanetsDemo._maxFps.toDouble(),
          divisions: PlanetsDemo._maxFps - PlanetsDemo._minFps,
          displayValue: '$_targetFps',
          onChanged: (v) => setState(() => _targetFps = v.round()),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            ElevatedButton(
              onPressed: _playing ? _stop : _start,
              child: Text(_playing ? 'Stop' : 'Start'),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _playing ? null : _reset,
              child: const Text('Reset'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'FPS: ${_actualFps.toStringAsFixed(PlanetsDemo._fpsDecimalPlaces)}',
          style: const TextStyle(fontSize: PlanetsDemo._fpsDisplayFontSize),
        ),
        Text(
          'Frames: $_frameCount',
          style: const TextStyle(fontSize: PlanetsDemo._fpsDisplayFontSize),
        ),
      ],
    ),
  );

  void _onPresetChanged(int index) {
    if (_playing) _stop();
    setState(() {
      _presetIndex = index;
      _loadPreset();
    });
  }

  void _loadPreset() {
    final preset = PlanetsDemo._presets[_presetIndex];
    final n = preset.planets.length;
    _cx = List.generate(n, (i) => preset.planets[i].cx);
    _cy = List.generate(n, (i) => preset.planets[i].cy);
    _vx = List.generate(n, (i) => preset.planets[i].vx);
    _vy = List.generate(n, (i) => preset.planets[i].vy);
    _masses = List.generate(n, (i) => preset.planets[i].mass);
    _radii = List.generate(
      n,
      (i) => sqrt(preset.planets[i].mass) + PlanetsDemo._radiusMassOffset,
    );
    _colors = List.generate(n, (i) => Color(preset.planets[i].colorValue));
    _generateStars();
    _frameCount = 0;
    _actualFps = 0;
  }

  void _generateStars() {
    // Use a fixed canvas size for star placement; they'll be drawn in
    // absolute coordinates within the painter.
    _stars = List.generate(PlanetsDemo._starCount, (_) {
      // Use a large range; painter clips anyway.
      return Offset(
        rng.nextDouble() * PlanetsDemo._canvasReferenceWidth,
        rng.nextDouble() * PlanetsDemo._canvasReferenceHeight,
      );
    });
  }

  void _reset() {
    setState(_loadPreset);
  }

  void _start() {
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

    final sinceLastFpsUpdate = elapsed - _lastFpsUpdate;
    if (sinceLastFpsUpdate >= PlanetsDemo._fpsUpdateInterval) {
      _actualFps = _framesSinceLastUpdate *
          Duration.microsecondsPerSecond /
          sinceLastFpsUpdate.inMicroseconds;
      _framesSinceLastUpdate = 0;
      _lastFpsUpdate = elapsed;
    }

    _stepSimulation();
    setState(() {});
  }

  void _stepSimulation() {
    final n = _cx.length;

    // Calculate gravitational forces between all planet pairs.
    for (var i = 0; i < n - 1; i++) {
      for (var j = i + 1; j < n; j++) {
        final dx = _cx[i] - _cx[j];
        final dy = _cy[i] - _cy[j];
        var d2 = dx * dx + dy * dy;
        if (d2 < PlanetsDemo._minDistanceSquared) {
          d2 = PlanetsDemo._minDistanceSquared;
        }
        final f = PlanetsDemo._forceScale * _masses[i] * _masses[j] / d2;
        final d = sqrt(d2);

        final adI = f / _masses[i] / d;
        _vx[i] -= adI * dx;
        _vy[i] -= adI * dy;

        final adJ = f / _masses[j] / d;
        _vx[j] += adJ * dx;
        _vy[j] += adJ * dy;
      }
    }

    // Update positions.
    for (var i = 0; i < n; i++) {
      _cx[i] += _vx[i];
      _cy[i] += _vy[i];
    }
  }
}

class _PlanetsPainter extends CustomPainter {
  static const _starRadius = 1.0;
  static const _backgroundColor = Color(0xFF000000);
  static const _starColor = Color(0xFFFFFFFF);
  static const _strokeColor = Color(0xFFFFFFFF);

  final List<double> cx;
  final List<double> cy;
  final List<double> radii;
  final List<Color> colors;
  final List<Offset> stars;

  const _PlanetsPainter({
    required this.cx,
    required this.cy,
    required this.radii,
    required this.colors,
    required this.stars,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Black background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = _backgroundColor,
    );

    // Draw stars.
    final starPaint = Paint()..color = _starColor;
    for (final star in stars) {
      canvas.drawCircle(star, _starRadius, starPaint);
    }

    // Draw planets with fill and stroke.
    final fillPaint = Paint();
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = PlanetsDemo._planetStrokeWidth
      ..color = _strokeColor;

    for (var i = 0; i < cx.length; i++) {
      final center = Offset(cx[i], cy[i]);
      fillPaint.color = colors[i];
      canvas.drawCircle(center, radii[i], fillPaint);
      canvas.drawCircle(center, radii[i], strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PlanetsPainter oldDelegate) => true;
}

/// Data for a single planet: position, velocity, mass, and display color.
class PlanetData {
  final double cx;
  final double cy;
  final double vx;
  final double vy;
  final double mass;
  final int colorValue;

  const PlanetData({
    required this.cx,
    required this.cy,
    required this.vx,
    required this.vy,
    required this.mass,
    required this.colorValue,
  });
}

/// A named collection of planets for the preset selector.
class PlanetPreset {
  final String name;
  final List<PlanetData> planets;

  const PlanetPreset({required this.name, required this.planets});
}
