import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch18/Animated.frm -- animated 4D hypercube
/// (tesseract) with configurable pre-rotations in the XY, XZ, YZ planes and
/// post-rotations in the XW, YW, ZW planes, projected via 4D perspective.
class AnimatedDemo extends StatefulWidget {
  const AnimatedDemo({super.key});

  static const _title = 'Chapter 18: Higher Dimensions - Animated Hypercube';

  // --- Animation timing ---
  static const _frameIntervalMs = 50;
  static const _dTheta = pi / 40;

  // --- Projection defaults ---
  static const _defaultD = 3.0;
  static const _minD = 1.0;
  static const _maxD = 10.0;
  static const _dDivisions = 90;

  // --- Post-rotation defaults ---
  static const _defaultXwRot = 0.2;
  static const _defaultYwRot = 0.1;
  static const _defaultZwRot = 0.0;
  static const _minPostRot = -1.0;
  static const _maxPostRot = 1.0;
  static const _postRotDivisions = 200;

  // --- Drawing constants ---
  static const _wireframeStrokeWidth = 1.5;
  static const _wireframeMarginFraction = 0.08;
  static const _controlPanelWidth = 220.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<AnimatedDemo> createState() => _AnimatedDemoState();
}

class _AnimatedDemoState extends State<AnimatedDemo> {
  // Pre-rotation toggles (animated planes).
  bool _animateXY = true;
  bool _animateXZ = false;
  bool _animateYZ = false;

  // Post-rotation angles (static offsets applied after animation).
  double _xwRot = AnimatedDemo._defaultXwRot;
  double _ywRot = AnimatedDemo._defaultYwRot;
  double _zwRot = AnimatedDemo._defaultZwRot;

  // Perspective distance.
  double _d = AnimatedDemo._defaultD;

  // Current animation angles.
  double _xyAngle = 0;
  double _xzAngle = 0;
  double _yzAngle = 0;

  bool _running = false;
  Timer? _timer;

  // Hypercube geometry (built once).
  late final List<Segment4D> _segments = _buildHypercubeSegments();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(AnimatedDemo._title)),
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
  // Control panel
  // ---------------------------------------------------------------------------

  Widget _buildControlPanel() => SizedBox(
    width: AnimatedDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPreRotationSection(),
          const SizedBox(height: 12),
          _buildPostRotationSection(),
          const SizedBox(height: 12),
          _buildDistanceSlider(),
          const SizedBox(height: 16),
          _buildGoButton(),
        ],
      ),
    ),
  );

  Widget _buildPreRotationSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Pre-Rotations',
          style: TextStyle(fontWeight: FontWeight.bold)),
      CheckboxListTile(
        title: const Text('XY Plane'),
        value: _animateXY,
        dense: true,
        onChanged: (v) => setState(() => _animateXY = v ?? false),
      ),
      CheckboxListTile(
        title: const Text('XZ Plane'),
        value: _animateXZ,
        dense: true,
        onChanged: (v) => setState(() => _animateXZ = v ?? false),
      ),
      CheckboxListTile(
        title: const Text('YZ Plane'),
        value: _animateYZ,
        dense: true,
        onChanged: (v) => setState(() => _animateYZ = v ?? false),
      ),
    ],
  );

  Widget _buildPostRotationSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Post-Rotations',
          style: TextStyle(fontWeight: FontWeight.bold)),
      SliderControl(
        label: 'XW',
        value: _xwRot,
        min: AnimatedDemo._minPostRot,
        max: AnimatedDemo._maxPostRot,
        divisions: AnimatedDemo._postRotDivisions,
        displayValue: _xwRot.toStringAsFixed(2),
        onChanged: (v) => setState(() => _xwRot = v),
      ),
      SliderControl(
        label: 'YW',
        value: _ywRot,
        min: AnimatedDemo._minPostRot,
        max: AnimatedDemo._maxPostRot,
        divisions: AnimatedDemo._postRotDivisions,
        displayValue: _ywRot.toStringAsFixed(2),
        onChanged: (v) => setState(() => _ywRot = v),
      ),
      SliderControl(
        label: 'ZW',
        value: _zwRot,
        min: AnimatedDemo._minPostRot,
        max: AnimatedDemo._maxPostRot,
        divisions: AnimatedDemo._postRotDivisions,
        displayValue: _zwRot.toStringAsFixed(2),
        onChanged: (v) => setState(() => _zwRot = v),
      ),
    ],
  );

  Widget _buildDistanceSlider() => SliderControl(
    label: 'D (perspective)',
    value: _d,
    min: AnimatedDemo._minD,
    max: AnimatedDemo._maxD,
    divisions: AnimatedDemo._dDivisions,
    displayValue: _d.toStringAsFixed(1),
    onChanged: (v) => setState(() => _d = v),
  );

  Widget _buildGoButton() => Center(
    child: ElevatedButton(
      onPressed: _toggleAnimation,
      child: Text(_running ? 'Stop' : 'Go'),
    ),
  );

  // ---------------------------------------------------------------------------
  // Canvas
  // ---------------------------------------------------------------------------

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => CustomPaint(
      size: Size(constraints.maxWidth, constraints.maxHeight),
      painter: WireframePainter(
        projected: _projectedSegments,
        color: Colors.black,
        strokeWidth: AnimatedDemo._wireframeStrokeWidth,
        marginFraction: AnimatedDemo._wireframeMarginFraction,
      ),
    ),
  );

  Widget _buildHint() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Toggle rotation planes and adjust post-rotation angles, '
      'then press Go to animate the 4D hypercube.',
      style: TextStyle(
        fontSize: AnimatedDemo._hintFontSize,
        color: AnimatedDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );

  // ---------------------------------------------------------------------------
  // Animation
  // ---------------------------------------------------------------------------

  void _toggleAnimation() {
    if (_running) {
      _timer?.cancel();
      _timer = null;
      setState(() => _running = false);
    } else {
      setState(() => _running = true);
      _timer = Timer.periodic(
        const Duration(milliseconds: AnimatedDemo._frameIntervalMs),
        (_) => _tick(),
      );
    }
  }

  void _tick() {
    setState(() {
      if (_animateXY) _xyAngle += AnimatedDemo._dTheta;
      if (_animateXZ) _xzAngle += AnimatedDemo._dTheta;
      if (_animateYZ) _yzAngle += AnimatedDemo._dTheta;
    });
  }

  // ---------------------------------------------------------------------------
  // Projection pipeline
  // ---------------------------------------------------------------------------

  List<Segment2D> get _projectedSegments {
    // Pre-rotations (animated).
    final xy = Matrix5x5.rotateXY(_xyAngle);
    final xz = Matrix5x5.rotateXZ(_xzAngle);
    final yz = Matrix5x5.rotateYZ(_yzAngle);

    // Post-rotations (user-set, static).
    final xw = Matrix5x5.rotateXW(_xwRot);
    final yw = Matrix5x5.rotateYW(_ywRot);
    final zw = Matrix5x5.rotateZW(_zwRot);

    // Perspective projection.
    final proj = Matrix5x5.perspectiveW(_d);

    // Combine: pre-rotations * perspective * post-rotations.
    // WireframePainter handles auto-fit scaling and centering.
    final preRot = xy * xz * yz;
    final postRot = xw * yw * zw;
    final projPost = proj * postRot;
    final pipeline = preRot * projPost;

    return projectSegments4D(_segments, pipeline);
  }
}

// ---------------------------------------------------------------------------
// Hypercube geometry
// ---------------------------------------------------------------------------

/// Builds the 32 edges of a 4D unit hypercube (tesseract) with vertices at
/// coordinates +/-1 in each dimension.
List<Segment4D> _buildHypercubeSegments() {
  final segments = <Segment4D>[];

  for (var x = -1; x <= 1; x += 2) {
    for (var y = -1; y <= 1; y += 2) {
      for (var z = -1; z <= 1; z += 2) {
        for (var w = -1; w <= 1; w += 2) {
          final fx = x.toDouble();
          final fy = y.toDouble();
          final fz = z.toDouble();
          final fw = w.toDouble();
          if (x == -1) segments.add(Segment4D(fx, fy, fz, fw, 1, fy, fz, fw));
          if (y == -1) segments.add(Segment4D(fx, fy, fz, fw, fx, 1, fz, fw));
          if (z == -1) segments.add(Segment4D(fx, fy, fz, fw, fx, fy, 1, fw));
          if (w == -1) segments.add(Segment4D(fx, fy, fz, fw, fx, fy, fz, 1));
        }
      }
    }
  }

  return segments;
}
