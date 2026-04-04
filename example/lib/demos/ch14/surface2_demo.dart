import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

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

  // --- Hemisphere sphere radius (non-default: majorStep=0.6) ---
  static const _sphereRadiusSq =
      (_domainMin + _subdivisions * _majorStep) *
      (_domainMin + _subdivisions * _majorStep);

  // --- Drawing constants ---
  static const _wireframeStrokeWidth = 1.0;
  static const _wireframeMarginFraction = 0.05;
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<Surface2Demo> createState() => _Surface2DemoState();
}

class _Surface2DemoState extends State<Surface2Demo> {
  SurfaceType _selectedSurface = SurfaceType.splash;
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
      child: CompactRadioGroup<SurfaceType>(
        label: 'Surface',
        value: _selectedSurface,
        items: SurfaceType.values,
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
          painter: _Surface2Painter(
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

/// Builds the wireframe grid for the surface, matching the VB6 RefinedGrid3d
/// approach: polylines parallel to X axis, then polylines parallel to Z axis.
List<Segment3D> _buildSurfaceSegments(SurfaceType type) {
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

  final segments = <Segment3D>[];

  // Polylines parallel to X axis (varying Z).
  var x = xMin;
  for (var i = 0; i < numX; i++) {
    var z1 = zMin;
    var y1 = evaluateSurface(type, x, z1,
        sphereRadiusSquared: Surface2Demo._sphereRadiusSq);
    for (var j = 0; j < numZ - 1; j++) {
      for (var k = 0; k < subs; k++) {
        final z2 = z1 + minorDz;
        final y2 = evaluateSurface(type, x, z2,
            sphereRadiusSquared: Surface2Demo._sphereRadiusSq);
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
    var y1 = evaluateSurface(type, x1, z,
        sphereRadiusSquared: Surface2Demo._sphereRadiusSq);
    for (var j = 0; j < numX - 1; j++) {
      for (var k = 0; k < subs; k++) {
        final x2 = x1 + minorDx;
        final y2 = evaluateSurface(type, x2, z,
            sphereRadiusSquared: Surface2Demo._sphereRadiusSq);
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

class _Surface2Painter extends CustomPainter {
  final SurfaceType surfaceType;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;

  const _Surface2Painter({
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
  bool shouldRepaint(_Surface2Painter oldDelegate) =>
      surfaceType != oldDelegate.surfaceType ||
      eyeR != oldDelegate.eyeR ||
      eyeTheta != oldDelegate.eyeTheta ||
      eyePhi != oldDelegate.eyePhi;
}
