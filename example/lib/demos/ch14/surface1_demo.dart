import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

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

class _Surface1DemoState extends State<Surface1Demo> {
  SurfaceType _surface = SurfaceType.splash;
  double _eyeR = Surface1Demo._defaultEyeR;
  double _eyeTheta = Surface1Demo._defaultEyeTheta;
  double _eyePhi = Surface1Demo._defaultEyePhi;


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
      child: CompactRadioGroup<SurfaceType>(
        label: 'Surface',
        value: _surface,
        items: SurfaceType.values,
        nameOf: (s) => s.label,
        onChanged: (s) => setState(() => _surface = s),
      ),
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

  void _onKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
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

    // Build the Y-value grid.
    final grid = List.generate(nx, (_) => List.filled(nz, 0.0));
    for (var i = 0; i < nx; i++) {
      final x = Surface1Demo._xMin + i * Surface1Demo._dx;
      for (var j = 0; j < nz; j++) {
        final z = Surface1Demo._zMin + j * Surface1Demo._dz;
        grid[i][j] = evaluateSurface(_surface, x, z);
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
}
