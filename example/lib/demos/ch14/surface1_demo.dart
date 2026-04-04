import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/Surface1.frm — renders 14 mathematical
/// surfaces as 3D wireframe grids with perspective projection and interactive
/// camera rotation via arrow keys, +/-, and drag gestures.
class Surface1Demo extends StatefulWidget {
  const Surface1Demo({super.key});

  static const _title = 'Chapter 14: Surfaces - Surface Viewer';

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
  static const _numX = 34; // -2 * xMin / dx ≈ 33.3, VB6 rounds to 34
  static const _numZ = 34;

  // --- Surface function constants ---
  static const _amplitude1 = 0.25;
  static const _period1 = 2 * pi / 4;
  static const _amplitude2 = 1.0;
  static const _period2 = 2 * pi / 16;
  static const _amplitude3 = 2.0;
  static const _bowlScale = 0.2;
  static const _bowlOffset = -5.0;
  static const _ridgeDampDiv = 3.0;
  static const _holeSingularityGuard = 0.1;
  static const _coneClampFactor = 2.0;
  static const _saddleDiv = 10.0;
  static const _monkeyScale = 1.5;
  static const _monkeyDiv = 50.0;
  static const _monkeyCubicDiv = 3.0;
  static const _hillHoleFactor = -5.0;
  static const _canyonXFreq = 1.5;
  static const _canyonZCubeDiv = 30.0;
  static const _pitOffset = -3.0;
  static const _pitQuadScale = 10.0;
  static const _pitSinFreq = 2.0;
  static const _pitSinDiv = 2.0;
  static const _volcanoRadiusSq = 9.0;
  static const _volcanoDiv = 10.0;
  static const _sphereRadiusInset = 3; // number of grid steps inset
  static const _splashCosFreq = 3.0;
  static const _holeOffsetFactor = 0.5; // xMin / 2

  // --- Projection / pixel scaling (matching VB6 DrawData) ---
  static const _pixelScaleX = 35.0;
  static const _pixelScaleY = -35.0;
  static const _pixelTranslateX = 230.0;
  static const _pixelTranslateY = 175.0;

  // --- Drawing ---
  static const _wireframeStrokeWidth = 1.0;
  static const _wireframeMarginFraction = 0.05;
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<Surface1Demo> createState() => _Surface1DemoState();
}

enum _SurfaceType {
  splash('Splash'),
  mounds('Mounds'),
  bowl('Bowl'),
  ridges('Ridges'),
  randomRidges('Randomized Ridges'),
  hemisphere('Hemisphere'),
  holes('Holes'),
  cone('Cone'),
  saddle('Saddle'),
  monkeySaddle('Monkey Saddle'),
  hillAndHole('Hill and Hole'),
  canyons('Canyons'),
  pit('Pit'),
  volcano('Volcano');

  const _SurfaceType(this.label);
  final String label;
}

class _Surface1DemoState extends State<Surface1Demo> {
  _SurfaceType _surface = _SurfaceType.splash;
  double _eyeR = Surface1Demo._defaultEyeR;
  double _eyeTheta = Surface1Demo._defaultEyeTheta;
  double _eyePhi = Surface1Demo._defaultEyePhi;

  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Surface1Demo._title)),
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
    width: Surface1Demo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: CompactRadioGroup<_SurfaceType>(
        label: 'Surface',
        value: _surface,
        items: _SurfaceType.values,
        nameOf: (s) => s.label,
        onChanged: (s) => setState(() => _surface = s),
      ),
    ),
  );

  Widget _buildCanvas() => GestureDetector(
    onPanUpdate: _onPanUpdate,
    child: KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: CustomPaint(
        painter: WireframePainter(
          projected: _buildProjectedSegments(),
          color: Colors.black,
          strokeWidth: Surface1Demo._wireframeStrokeWidth,
          marginFraction: Surface1Demo._wireframeMarginFraction,
        ),
        size: Size.infinite,
      ),
    ),
  );

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.all(4),
    child: Text(
      'Arrow keys: rotate  |  +/-: zoom  |  Drag: rotate',
      style: TextStyle(
        fontSize: Surface1Demo._hintFontSize,
        color: Surface1Demo._hintColor,
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Input handling
  // ---------------------------------------------------------------------------

  void _onPanUpdate(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * Surface1Demo._dragSensitivity;
      _eyePhi -= d.delta.dy * Surface1Demo._dragSensitivity;
    });
  }

  void _onKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    setState(() {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= Surface1Demo._dTheta;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += Surface1Demo._dTheta;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= Surface1Demo._dPhi;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += Surface1Demo._dPhi;
        case LogicalKeyboardKey.equal || LogicalKeyboardKey.add:
          _eyeR += Surface1Demo._dR;
        case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
          _eyeR -= Surface1Demo._dR;
        default:
          return;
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

    // Scale and translate to pixel-like coordinates (matching VB6 DrawData).
    final scaleM = Matrix4x4.scale(
      Surface1Demo._pixelScaleX,
      Surface1Demo._pixelScaleY,
      1,
    );
    final translateM = Matrix4x4.translate(
      Surface1Demo._pixelTranslateX,
      Surface1Demo._pixelTranslateY,
      0,
    );
    final combined = projector * scaleM * translateM;

    return projectSegments(segments, combined);
  }

  List<Segment3D> _generateGridSegments() {
    const nx = Surface1Demo._numX;
    const nz = Surface1Demo._numZ;

    // Compute sphere radius for hemisphere surface.
    final sphereRadius = (Surface1Demo._xMin +
            Surface1Demo._sphereRadiusInset * Surface1Demo._dx) *
        (Surface1Demo._xMin +
            Surface1Demo._sphereRadiusInset * Surface1Demo._dx);

    // Build the Y-value grid.
    final grid = List.generate(nx, (_) => List.filled(nz, 0.0));
    for (var i = 0; i < nx; i++) {
      final x = Surface1Demo._xMin + i * Surface1Demo._dx;
      for (var j = 0; j < nz; j++) {
        final z = Surface1Demo._zMin + j * Surface1Demo._dz;
        grid[i][j] = _yValue(x, z, sphereRadius);
      }
    }

    // Convert grid to 3D line segments (horizontal and vertical grid lines).
    final segments = <Segment3D>[];
    for (var i = 0; i < nx; i++) {
      final x = Surface1Demo._xMin + i * Surface1Demo._dx;
      for (var j = 0; j < nz - 1; j++) {
        final z0 = Surface1Demo._zMin + j * Surface1Demo._dz;
        final z1 = z0 + Surface1Demo._dz;
        segments.add(Segment3D(x, grid[i][j], z0, x, grid[i][j + 1], z1));
      }
    }
    for (var j = 0; j < nz; j++) {
      final z = Surface1Demo._zMin + j * Surface1Demo._dz;
      for (var i = 0; i < nx - 1; i++) {
        final x0 = Surface1Demo._xMin + i * Surface1Demo._dx;
        final x1 = x0 + Surface1Demo._dx;
        segments.add(Segment3D(x0, grid[i][j], z, x1, grid[i + 1][j], z));
      }
    }
    return segments;
  }

  double _yValue(double x, double z, double sphereRadius) {
    switch (_surface) {
      case _SurfaceType.splash:
        final d = sqrt(x * x + z * z);
        return Surface1Demo._amplitude1 *
            cos(Surface1Demo._splashCosFreq * d);

      case _SurfaceType.mounds:
        return Surface1Demo._amplitude1 *
            (cos(Surface1Demo._period1 * x) +
                cos(Surface1Demo._period1 * z));

      case _SurfaceType.bowl:
        return Surface1Demo._bowlScale * (x * x + z * z) +
            Surface1Demo._bowlOffset;

      case _SurfaceType.ridges:
        return Surface1Demo._amplitude2 *
                cos(Surface1Demo._period2 * x) +
            Surface1Demo._amplitude3 *
                cos(Surface1Demo._period1 * z) /
                (z.abs() / Surface1Demo._ridgeDampDiv + 1);

      case _SurfaceType.randomRidges:
        return Surface1Demo._amplitude2 *
                cos(Surface1Demo._period2 * x) +
            Surface1Demo._amplitude3 *
                cos(Surface1Demo._period1 * z) /
                (z.abs() / Surface1Demo._ridgeDampDiv + 1) +
            Surface1Demo._amplitude1 * rng.nextDouble();

      case _SurfaceType.hemisphere:
        final d = x * x + z * z;
        if (d >= sphereRadius) return 0;
        return sqrt(sphereRadius - d);

      case _SurfaceType.holes:
        final x1 = x + Surface1Demo._xMin * Surface1Demo._holeOffsetFactor;
        final z1 = z + Surface1Demo._zMin * Surface1Demo._holeOffsetFactor;
        final x2 = x - Surface1Demo._xMin * Surface1Demo._holeOffsetFactor;
        final z2 = z - Surface1Demo._zMin * Surface1Demo._holeOffsetFactor;
        return Surface1Demo._amplitude3 -
            1 / (x1 * x1 + z1 * z1 + Surface1Demo._holeSingularityGuard) -
            1 / (x2 * x2 + z1 * z1 + Surface1Demo._holeSingularityGuard) -
            1 / (x1 * x1 + z2 * z2 + Surface1Demo._holeSingularityGuard) -
            1 / (x2 * x2 + z2 * z2 + Surface1Demo._holeSingularityGuard);

      case _SurfaceType.cone:
        var d = Surface1Demo._coneClampFactor *
            (Surface1Demo._amplitude3 - sqrt(x * x + z * z));
        if (d < -Surface1Demo._amplitude3) d = -Surface1Demo._amplitude3;
        return d;

      case _SurfaceType.saddle:
        return (x * x - z * z) / Surface1Demo._saddleDiv;

      case _SurfaceType.monkeySaddle:
        final x1 = Surface1Demo._monkeyScale * x;
        final z1 = Surface1Demo._monkeyScale * z;
        return (x1 * x1 * x1 / Surface1Demo._monkeyCubicDiv - x1 * z1 * z1) /
            Surface1Demo._monkeyDiv;

      case _SurfaceType.hillAndHole:
        return Surface1Demo._hillHoleFactor * x /
            (x * x + z * z + 1);

      case _SurfaceType.canyons:
        return sin(x * Surface1Demo._canyonXFreq) * z * z * z /
            Surface1Demo._canyonZCubeDiv;

      case _SurfaceType.pit:
        return Surface1Demo._pitOffset +
            (x * x + z * z) / Surface1Demo._pitQuadScale +
            sin(Surface1Demo._pitSinFreq * sqrt(x * x + z * z)) /
                Surface1Demo._pitSinDiv;

      case _SurfaceType.volcano:
        return -(x * x + z * z - Surface1Demo._volcanoRadiusSq).abs() /
            Surface1Demo._volcanoDiv;
    }
  }
}
