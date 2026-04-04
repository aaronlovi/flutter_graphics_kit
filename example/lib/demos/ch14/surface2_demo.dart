import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/Surface2.frm — renders 14 mathematical surface
/// types as wireframe grids with perspective projection and interactive camera
/// rotation via arrow keys and drag gestures.
class Surface2Demo extends StatefulWidget {
  const Surface2Demo({super.key});

  static const _title = 'Chapter 14: Surfaces - Surface Gallery';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _eyeRStep = 1.0;
  static const _dragSensitivity = 0.005;

  // --- Surface domain ---
  static const _domainMin = -5.0;
  static const _majorStep = 0.6;
  static const _subdivisions = 3;

  // --- Surface function constants ---
  static const _splashCosMultiplier = 3.0;
  static const _splashAmplitude = 0.25;
  static const _moundsAmplitude = 0.25;
  static const _moundsPeriod = 2 * pi / 4;
  static const _bowlScale = 0.2;
  static const _bowlOffset = -5.0;
  static const _ridgesAmplitude1 = 1.0;
  static const _ridgesAmplitude2 = 2.0;
  static const _ridgesPeriod1 = 2 * pi / 16;
  static const _ridgesPeriod2 = 2 * pi / 4;
  static const _ridgesDampDivisor = 3.0;
  static const _randomRidgesNoiseAmplitude = 0.25;
  static const _hemisphereMarginSteps = 3;
  static const _holesAmplitude = 2.0;
  static const _holesDomainHalfOffset = -2.5; // domainMin / 2
  static const _holesSingularityGuard = 0.1;
  static const _coneAmplitude = 2.0;
  static const _coneFloor = -2.0; // -_coneAmplitude
  static const _saddleDivisor = 10.0;
  static const _monkeySaddleInputScale = 1.5;
  static const _monkeySaddleDivisor = 50.0;
  static const _monkeySaddleCubicDiv = 3.0;
  static const _hillHoleNumerator = -5.0;
  static const _canyonsXFrequency = 1.5;
  static const _canyonsDivisor = 30.0;
  static const _pitOffset = -3.0;
  static const _pitQuadScale = 0.1; // 1/10
  static const _pitSinMultiplier = 2.0;
  static const _pitSinAmplitude = 0.5;
  static const _volcanoDivisor = 10.0;
  static const _volcanoRadiusSq = 9.0;

  // --- Drawing constants ---
  static const _wireframeStrokeWidth = 1.0;
  static const _wireframeMarginFraction = 0.05;
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<Surface2Demo> createState() => _Surface2DemoState();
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

class _Surface2DemoState extends State<Surface2Demo> {
  _SurfaceType _selectedSurface = _SurfaceType.splash;
  double _eyeR = Surface2Demo._defaultEyeR;
  double _eyeTheta = Surface2Demo._defaultEyeTheta;
  double _eyePhi = Surface2Demo._defaultEyePhi;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Surface2Demo._title)),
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

  Widget _buildControlPanel() => SizedBox(
    width: Surface2Demo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: CompactRadioGroup<_SurfaceType>(
        label: 'Surface',
        value: _selectedSurface,
        items: _SurfaceType.values,
        nameOf: (s) => s.label,
        onChanged: (s) => setState(() => _selectedSurface = s),
      ),
    ),
  );

  Widget _buildCanvas() => KeyInterceptor(
    keys: {
      ...KeyInterceptor.arrowKeys,
      LogicalKeyboardKey.equal,
      LogicalKeyboardKey.minus,
      LogicalKeyboardKey.numpadAdd,
      LogicalKeyboardKey.numpadSubtract,
    },
    onKey: _onKey,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _SurfacePainter(
            surfaceType: _selectedSurface,
            eyeR: _eyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
          ),
        ),
      ),
    ),
  );

  void _onKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= Surface2Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += Surface2Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= Surface2Demo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += Surface2Demo._keyRotateStep;
        case LogicalKeyboardKey.equal || LogicalKeyboardKey.numpadAdd:
          _eyeR += Surface2Demo._eyeRStep;
        case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
          _eyeR -= Surface2Demo._eyeRStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * Surface2Demo._dragSensitivity;
      _eyePhi -= details.delta.dy * Surface2Demo._dragSensitivity;
    });
  }

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate. +/- to zoom.',
      style: const TextStyle(
        fontSize: Surface2Demo._hintFontSize,
        color: Surface2Demo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );
}

// ---------------------------------------------------------------------------
// Surface data generation
// ---------------------------------------------------------------------------

/// Computes Y value for given (x, z) coordinates based on surface type.
double _yValue(double x, double z, _SurfaceType type, double sphereRadius) {
  switch (type) {
    case _SurfaceType.splash:
      final d = sqrt(x * x + z * z);
      return Surface2Demo._splashAmplitude *
          cos(Surface2Demo._splashCosMultiplier * d);

    case _SurfaceType.mounds:
      return Surface2Demo._moundsAmplitude *
          (cos(Surface2Demo._moundsPeriod * x) +
              cos(Surface2Demo._moundsPeriod * z));

    case _SurfaceType.bowl:
      return Surface2Demo._bowlScale * (x * x + z * z) +
          Surface2Demo._bowlOffset;

    case _SurfaceType.ridges:
      return Surface2Demo._ridgesAmplitude1 *
              cos(Surface2Demo._ridgesPeriod1 * x) +
          Surface2Demo._ridgesAmplitude2 *
              cos(Surface2Demo._ridgesPeriod2 * z) /
              (z.abs() / Surface2Demo._ridgesDampDivisor + 1);

    case _SurfaceType.randomRidges:
      return Surface2Demo._ridgesAmplitude1 *
              cos(Surface2Demo._ridgesPeriod1 * x) +
          Surface2Demo._ridgesAmplitude2 *
              cos(Surface2Demo._ridgesPeriod2 * z) /
              (z.abs() / Surface2Demo._ridgesDampDivisor + 1) +
          Surface2Demo._randomRidgesNoiseAmplitude * rng.nextDouble();

    case _SurfaceType.hemisphere:
      final d = x * x + z * z;
      if (d >= sphereRadius) return 0;
      return sqrt(sphereRadius - d);

    case _SurfaceType.holes:
      final x1 = x + Surface2Demo._holesDomainHalfOffset;
      final z1 = z + Surface2Demo._holesDomainHalfOffset;
      final x2 = x - Surface2Demo._holesDomainHalfOffset;
      final z2 = z - Surface2Demo._holesDomainHalfOffset;
      return Surface2Demo._holesAmplitude -
          1 / (x1 * x1 + z1 * z1 + Surface2Demo._holesSingularityGuard) -
          1 / (x2 * x2 + z1 * z1 + Surface2Demo._holesSingularityGuard) -
          1 / (x1 * x1 + z2 * z2 + Surface2Demo._holesSingularityGuard) -
          1 / (x2 * x2 + z2 * z2 + Surface2Demo._holesSingularityGuard);

    case _SurfaceType.cone:
      final d = Surface2Demo._coneAmplitude *
          (Surface2Demo._coneAmplitude - sqrt(x * x + z * z));
      return max(d, Surface2Demo._coneFloor);

    case _SurfaceType.saddle:
      return (x * x - z * z) / Surface2Demo._saddleDivisor;

    case _SurfaceType.monkeySaddle:
      final sx = Surface2Demo._monkeySaddleInputScale * x;
      final sz = Surface2Demo._monkeySaddleInputScale * z;
      return (sx * sx * sx / Surface2Demo._monkeySaddleCubicDiv -
              sx * sz * sz) /
          Surface2Demo._monkeySaddleDivisor;

    case _SurfaceType.hillAndHole:
      return Surface2Demo._hillHoleNumerator * x / (x * x + z * z + 1);

    case _SurfaceType.canyons:
      return sin(x * Surface2Demo._canyonsXFrequency) * z * z * z /
          Surface2Demo._canyonsDivisor;

    case _SurfaceType.pit:
      return Surface2Demo._pitOffset +
          (x * x + z * z) * Surface2Demo._pitQuadScale +
          sin(Surface2Demo._pitSinMultiplier * sqrt(x * x + z * z)) *
              Surface2Demo._pitSinAmplitude;

    case _SurfaceType.volcano:
      return -(x * x + z * z - Surface2Demo._volcanoRadiusSq).abs() /
          Surface2Demo._volcanoDivisor;
  }
}

/// Builds the wireframe grid for the surface, matching the VB6 RefinedGrid3d
/// approach: polylines parallel to X axis, then polylines parallel to Z axis.
List<Segment3D> _buildSurfaceSegments(_SurfaceType type) {
  const xMin = Surface2Demo._domainMin;
  const zMin = Surface2Demo._domainMin;
  const majorDx = Surface2Demo._majorStep;
  const majorDz = Surface2Demo._majorStep;
  const subs = Surface2Demo._subdivisions;
  final minorDx = majorDx / subs;
  final minorDz = majorDz / subs;
  // Domain spans from domainMin to -domainMin (symmetric about origin).
  final numX = (-xMin - xMin) ~/ majorDx;
  final numZ = (-zMin - zMin) ~/ majorDz;

  // Compute sphere radius for hemisphere surface.
  final sphereRadius = (xMin + Surface2Demo._hemisphereMarginSteps * majorDx) *
      (xMin + Surface2Demo._hemisphereMarginSteps * majorDx);

  final segments = <Segment3D>[];

  // Polylines parallel to X axis (varying Z).
  var x = xMin;
  for (var i = 0; i < numX; i++) {
    var z1 = zMin;
    var y1 = _yValue(x, z1, type, sphereRadius);
    for (var j = 0; j < numZ - 1; j++) {
      for (var k = 0; k < subs; k++) {
        final z2 = z1 + minorDz;
        final y2 = _yValue(x, z2, type, sphereRadius);
        segments.add(Segment3D(x, y1, z1, x, y2, z2));
        y1 = y2;
        z1 = z2;
      }
    }
    x += majorDx;
  }

  // Polylines parallel to Z axis (varying X).
  var z = zMin;
  for (var i = 0; i < numZ; i++) {
    var x1 = xMin;
    var y1 = _yValue(x1, z, type, sphereRadius);
    for (var j = 0; j < numX - 1; j++) {
      for (var k = 0; k < subs; k++) {
        final x2 = x1 + minorDx;
        final y2 = _yValue(x2, z, type, sphereRadius);
        segments.add(Segment3D(x1, y1, z, x2, y2, z));
        y1 = y2;
        x1 = x2;
      }
    }
    z += majorDz;
  }

  return segments;
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _SurfacePainter extends CustomPainter {
  final _SurfaceType surfaceType;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;

  const _SurfacePainter({
    required this.surfaceType,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final segments3d = _buildSurfaceSegments(surfaceType);

    final proj = Matrix4x4.project(
      r: eyeR,
      theta: eyeTheta,
      phi: eyePhi,
    );

    final projected = projectSegments(segments3d, proj);

    WireframePainter(
      projected: projected,
      color: Colors.black,
      strokeWidth: Surface2Demo._wireframeStrokeWidth,
      marginFraction: Surface2Demo._wireframeMarginFraction,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_SurfacePainter oldDelegate) =>
      surfaceType != oldDelegate.surfaceType ||
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi;
}
