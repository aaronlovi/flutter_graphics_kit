import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';


import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch13/Clip.frm — 3D wireframe cubes with
/// perspective projection and optional z-clipping. Arrow keys rotate
/// the viewpoint; a slider controls the eye distance; a checkbox
/// toggles clipping of segments behind the center of projection.
///
/// Eight small cubes at the corners of a larger cube, viewed through a
/// perspective projection with interactive rotation and z-clipping.
class ClipDemo extends StatefulWidget {
  const ClipDemo({super.key});

  // -- title --
  static const title = 'Chapter 13: 3D Transformations - Clip';

  // -- geometry --
  /// Half-width of each small cube.
  static const double _cubeHalfWidth = 1.0;

  /// Coordinates where cube centres are placed (-2 and +2 on each axis).
  static const double _cubeOffset = 2.0;

  /// Step between cube-centre positions (only -2 and +2).
  static const double _cubeStep = 4.0;

  // -- camera defaults --
  // VB6 default was 10, but clipping is only visible when the eye is close
  // enough that some cubes fall behind the camera. Start at 4 so the
  // clipping effect is immediately demonstrable.
  static const double _defaultEyeR = 4.0;
  static const double _initialTheta = pi * 0.2;
  static const double _initialPhi = pi * 0.05;
  static const double _dTheta = pi / 20;
  static const double _dPhi = pi / 20;

  // -- slider range --
  static const double _minEyeR = 3.0;
  static const double _maxEyeR = 30.0;
  static const int _eyeRDivisions = 270;

  // -- rendering --
  static const double _strokeWidth = 1.5;
  static const double _viewportScale = 7.0;

  // -- focus point --
  static const double _focusX = 0.0;
  static const double _focusY = 0.0;
  static const double _focusZ = 0.0;

  @override
  State<ClipDemo> createState() => _ClipDemoState();
}

class _ClipDemoState extends State<ClipDemo> {
  double _eyeR = ClipDemo._defaultEyeR;
  double _eyeTheta = ClipDemo._initialTheta;
  double _eyePhi = ClipDemo._initialPhi;
  bool _clipEnabled = true;

  late final List<Segment3D> _segments;

  @override
  void initState() {
    super.initState();
    _segments = _createSegments();
  }

  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ClipDemo.title)),
    body: KeyInterceptor(keys: KeyInterceptor.arrowKeys,
      onKey: _onArrowKey,
      child: Column(
        children: [
          _buildControls(),
          Expanded(child: _buildCanvas()),
          _buildHint(),
        ],
      ),
    ),
  );

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Eight cubes at the corners of a larger cube. Reduce the distance '
      'until some cubes fall behind the camera — without clipping they '
      'project as wild inverted shapes; with clipping enabled they '
      'are hidden. Arrow keys rotate the view.',
      style: const TextStyle(
        fontSize: _hintFontSize,
        color: _hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );

  // --------------- controls ---------------

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: SliderControl(
            label: 'Distance',
            value: _eyeR,
            min: ClipDemo._minEyeR,
            max: ClipDemo._maxEyeR,
            divisions: ClipDemo._eyeRDivisions,
            displayValue: _eyeR.toStringAsFixed(1),
            onChanged: (v) => setState(() => _eyeR = v),
          ),
        ),
        const SizedBox(width: 16),
        _buildClipCheckbox(),
      ],
    ),
  );

  Widget _buildClipCheckbox() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Checkbox(
        value: _clipEnabled,
        onChanged: (v) => setState(() => _clipEnabled = v ?? false),
      ),
      const Text('Clip'),
    ],
  );

  // --------------- canvas ---------------

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) {
      final projected = _projectSegments();
      return CustomPaint(
        size: Size(constraints.maxWidth, constraints.maxHeight),
        painter: _WireframePainter(
          segments: projected,
          clipEnabled: _clipEnabled,
          eyeR: _eyeR,
        ),
      );
    },
  );

  // --------------- keyboard ---------------

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= ClipDemo._dTheta;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += ClipDemo._dTheta;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= ClipDemo._dPhi;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += ClipDemo._dPhi;
      }
    });
  }

  // --------------- 3D data ---------------

  /// Creates the eight cubes' edge segments in world coordinates.
  List<Segment3D> _createSegments() {
    final segs = <Segment3D>[];
    const w = ClipDemo._cubeHalfWidth;
    for (var x = -ClipDemo._cubeOffset;
        x <= ClipDemo._cubeOffset;
        x += ClipDemo._cubeStep) {
      for (var y = -ClipDemo._cubeOffset;
          y <= ClipDemo._cubeOffset;
          y += ClipDemo._cubeStep) {
        for (var z = -ClipDemo._cubeOffset;
            z <= ClipDemo._cubeOffset;
            z += ClipDemo._cubeStep) {
          _addCubeEdges(segs, x, y, z, w);
        }
      }
    }
    return segs;
  }

  void _addCubeEdges(
    List<Segment3D> segs,
    double cx,
    double cy,
    double cz,
    double w,
  ) {
    void seg(
      double x1, double y1, double z1,
      double x2, double y2, double z2,
    ) {
      segs.add(Segment3D(x1, y1, z1, x2, y2, z2));
    }

    // Four edges on the -X face
    seg(cx - w, cy - w, cz - w, cx - w, cy - w, cz + w);
    seg(cx - w, cy - w, cz + w, cx - w, cy + w, cz + w);
    seg(cx - w, cy + w, cz + w, cx - w, cy + w, cz - w);
    seg(cx - w, cy + w, cz - w, cx - w, cy - w, cz - w);
    // Four edges on the +X face
    seg(cx + w, cy - w, cz - w, cx + w, cy - w, cz + w);
    seg(cx + w, cy - w, cz + w, cx + w, cy + w, cz + w);
    seg(cx + w, cy + w, cz + w, cx + w, cy + w, cz - w);
    seg(cx + w, cy + w, cz - w, cx + w, cy - w, cz - w);
    // Four connecting edges
    seg(cx - w, cy - w, cz - w, cx + w, cy - w, cz - w);
    seg(cx - w, cy - w, cz + w, cx + w, cy - w, cz + w);
    seg(cx - w, cy + w, cz + w, cx + w, cy + w, cz + w);
    seg(cx - w, cy + w, cz - w, cx + w, cy + w, cz - w);
  }

  // --------------- projection ---------------

  /// Projects all world-space segments through the perspective matrix,
  /// returning projected 2D coordinates and the pre-projection z value
  /// for clipping.
  List<_ProjectedSegment> _projectSegments() {
    final mat = Matrix4x4.project(
      r: _eyeR,
      phi: _eyePhi,
      theta: _eyeTheta,
      focusX: ClipDemo._focusX,
      focusY: ClipDemo._focusY,
      focusZ: ClipDemo._focusZ,
    );
    return [
      for (final s in _segments)
        _projectOne(s, mat),
    ];
  }

  _ProjectedSegment _projectOne(Segment3D s, Matrix4x4 mat) {
    final (x1, y1, z1) = _applyWithRawZ(s.x1, s.y1, s.z1, mat);
    final (x2, y2, z2) = _applyWithRawZ(s.x2, s.y2, s.z2, mat);
    return _ProjectedSegment(x1, y1, z1, x2, y2, z2);
  }

  /// Applies the projection matrix and returns (x/w, y/w, rawZ).
  ///
  /// The un-normalized Z is needed for clipping: segments with raw Z >= eyeR
  /// are behind the centre of projection and should be culled.
  static (double, double, double) _applyWithRawZ(
    double x, double y, double z, Matrix4x4 mat,
  ) {
    final m = mat.m;
    final rx = x * m[0][0] + y * m[1][0] + z * m[2][0] + m[3][0];
    final ry = x * m[0][1] + y * m[1][1] + z * m[2][1] + m[3][1];
    final rz = x * m[0][2] + y * m[1][2] + z * m[2][2] + m[3][2];
    final rw = x * m[0][3] + y * m[1][3] + z * m[2][3] + m[3][3];
    if (rw == 0) return (0, 0, double.infinity);
    return (rx / rw, ry / rw, rz);
  }
}

// --------------- data classes ---------------

class _ProjectedSegment {
  final double x1, y1, z1, x2, y2, z2;
  const _ProjectedSegment(
    this.x1, this.y1, this.z1,
    this.x2, this.y2, this.z2,
  );
}

// --------------- painter ---------------

class _WireframePainter extends CustomPainter {
  static const _lineColor = Color(0xFF000000);

  final List<_ProjectedSegment> segments;
  final bool clipEnabled;
  final double eyeR;

  const _WireframePainter({
    required this.segments,
    required this.clipEnabled,
    required this.eyeR,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _lineColor
      ..strokeWidth = ClipDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    // Map the VB6 coordinate system [-7, 7] in both axes to the canvas,
    // keeping aspect ratio 1:1 centred in the available space.
    final side = min(size.width, size.height);
    final scale = side / (ClipDemo._viewportScale * 2);
    final cx = size.width / 2;
    final cy = size.height / 2;

    for (final s in segments) {
      if (clipEnabled && (s.z1 >= eyeR || s.z2 >= eyeR)) continue;
      final px1 = cx + s.x1 * scale;
      final py1 = cy - s.y1 * scale; // Y flipped
      final px2 = cx + s.x2 * scale;
      final py2 = cy - s.y2 * scale;
      canvas.drawLine(Offset(px1, py1), Offset(px2, py2), paint);
    }
  }

  @override
  bool shouldRepaint(_WireframePainter oldDelegate) =>
      segments != oldDelegate.segments ||
      clipEnabled != oldDelegate.clipEnabled ||
      eyeR != oldDelegate.eyeR;
}
