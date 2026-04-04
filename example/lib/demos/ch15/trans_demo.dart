import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';
import '../shared/sweep_presets.dart';

/// Replicates vb_reference/Ch15/Trans.frm — 3D surface of revolution with
/// hidden surface removal via back-face culling and the painter's algorithm.
/// Extends the Ch14 sweep-surface demo by generating triangular faces, culling
/// back-facing polygons, depth-sorting remaining faces, and rendering them as
/// filled polygons to achieve hidden surface removal.
class Ch15TransDemo extends StatefulWidget {
  const Ch15TransDemo({super.key});

  static const _title =
      'Chapter 15: Hidden Surfaces - Transform Sweep';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Drawing constants ---
  static const _wireframeStrokeWidth = 1.0;
  static const _marginFraction = 0.05;
  static const _controlPanelWidth = 220.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _fillColor = Color(0xFFC0FFC0);
  static const _outlineColor = Color(0xFF000000);
  static const _cullDotThreshold = -0.0001;

  @override
  State<Ch15TransDemo> createState() => _Ch15TransDemoState();
}

/// Available curve shapes for the sweep profile.
enum _CurveShape {
  triangle('Triangle'),
  square('Square'),
  offCenterSquare('Off Center Square'),
  circle('Circle'),
  offCenterCircle('Off Center Circle'),
  star('Star'),
  semicircle('Semicircle'),
  hexagon('Hexagon'),
  offCenterHexagon('Off Center Hexagon');

  const _CurveShape(this.label);
  final String label;
}

/// Available transformation sequences for the sweep operation.
enum _TransformType {
  upTwist('Up, Twist'),
  upShrink('Up, Shrink'),
  upShrinkTwist('Up, Shrink, Twist'),
  upShrinkGrow('Up, Shrink/Grow'),
  weird('Weird'),
  growRotate('Grow, Rotate'),
  xRotate('X Rotate'),
  yRotate('Y Rotate'),
  zRotate('Z Rotate');

  const _TransformType(this.label);
  final String label;
}

/// A triangular face in 3D with three vertices.
class _Face3D {
  final double x1, y1, z1;
  final double x2, y2, z2;
  final double x3, y3, z3;

  const _Face3D(
    this.x1, this.y1, this.z1,
    this.x2, this.y2, this.z2,
    this.x3, this.y3, this.z3,
  );

  /// Computes the face normal via cross product of two edge vectors.
  (double, double, double) get normal {
    final ax = x2 - x1;
    final ay = y2 - y1;
    final az = z2 - z1;
    final bx = x3 - x2;
    final by = y3 - y2;
    final bz = z3 - z2;
    return (ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx);
  }

  /// Returns true if this face should be culled (faces away from the eye).
  bool isCulledFrom(double eyeX, double eyeY, double eyeZ) {
    final (nx, ny, nz) = normal;
    final vx = x1 - eyeX;
    final vy = y1 - eyeY;
    final vz = z1 - eyeZ;
    return (vx * nx + vy * ny + vz * nz) > Ch15TransDemo._cullDotThreshold;
  }

  /// Maximum Z among the three transformed vertices (for depth sorting).
  double maxZ(Matrix4x4 viewMatrix) {
    final (_, _, tz1) = viewMatrix.apply3d(x1, y1, z1);
    final (_, _, tz2) = viewMatrix.apply3d(x2, y2, z2);
    final (_, _, tz3) = viewMatrix.apply3d(x3, y3, z3);
    return max(tz1, max(tz2, tz3));
  }
}

class _Ch15TransDemoState extends State<Ch15TransDemo> {
  _CurveShape _selectedCurve = _CurveShape.triangle;
  _TransformType _selectedTransform = _TransformType.upTwist;
  double _eyeTheta = Ch15TransDemo._defaultEyeTheta;
  double _eyePhi = Ch15TransDemo._defaultEyePhi;
  bool _hideSurfaces = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Ch15TransDemo._title)),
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
    width: Ch15TransDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompactRadioGroup<_CurveShape>(
            label: 'Curve',
            value: _selectedCurve,
            items: _CurveShape.values,
            nameOf: (c) => c.label,
            onChanged: (c) => setState(() => _selectedCurve = c),
          ),
          const SizedBox(height: 12),
          CompactRadioGroup<_TransformType>(
            label: 'Transformation',
            value: _selectedTransform,
            items: _TransformType.values,
            nameOf: (t) => t.label,
            onChanged: (t) => setState(() => _selectedTransform = t),
          ),
          const SizedBox(height: 12),
          _buildHideSurfacesCheckbox(),
        ],
      ),
    ),
  );

  Widget _buildHideSurfacesCheckbox() => Row(
    children: [
      Checkbox(
        value: _hideSurfaces,
        onChanged: (v) => setState(() => _hideSurfaces = v ?? false),
      ),
      const Text('Hide Surfaces'),
    ],
  );

  Widget _buildCanvas() => KeyInterceptor(
    keys: KeyInterceptor.arrowKeys,
    onKey: _onArrowKey,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final faces = _buildSurface();
          final projector = Matrix4x4.project(
            r: Ch15TransDemo._defaultEyeR,
            phi: _eyePhi,
            theta: _eyeTheta,
          );

          if (_hideSurfaces) {
            return CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _FilledSurfacePainter(
                faces: faces,
                projector: projector,
                eyeR: Ch15TransDemo._defaultEyeR,
                eyeTheta: _eyeTheta,
                eyePhi: _eyePhi,
                fillColor: Ch15TransDemo._fillColor,
                outlineColor: Ch15TransDemo._outlineColor,
                strokeWidth: Ch15TransDemo._wireframeStrokeWidth,
                marginFraction: Ch15TransDemo._marginFraction,
              ),
            );
          }

          // Wireframe mode: use library sweep.
          final segments = _buildWireframe();
          final projected = projectSegments(segments, projector);
          return CustomPaint(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: WireframePainter(
              projected: projected,
              color: Theme.of(context).colorScheme.primary,
              strokeWidth: Ch15TransDemo._wireframeStrokeWidth,
              marginFraction: Ch15TransDemo._marginFraction,
            ),
          );
        },
      ),
    ),
  );

  Widget _buildHint() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys or drag to rotate the view. Toggle "Hide Surfaces" for '
      'back-face culling with filled polygons.',
      style: TextStyle(
        fontSize: Ch15TransDemo._hintFontSize,
        color: Ch15TransDemo._hintColor,
      ),
    ),
  );

  void _onArrowKey(LogicalKeyboardKey key) {
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= Ch15TransDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += Ch15TransDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= Ch15TransDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += Ch15TransDemo._keyRotateStep;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _eyeTheta += details.delta.dx * Ch15TransDemo._dragSensitivity;
      _eyePhi -= details.delta.dy * Ch15TransDemo._dragSensitivity;
    });
  }

  // ---------------------------------------------------------------------------
  // Surface generation — produces triangular faces
  // ---------------------------------------------------------------------------

  /// Builds the surface as a list of triangular faces by sweeping the curve
  /// through the transformation sequence.
  List<_Face3D> _buildSurface() {
    final curvePoints = _createCurve();
    final transforms = _createTransformations();
    return _sweepToFaces(curvePoints, transforms);
  }

  /// Builds wireframe segments using the library's [sweepCurve].
  List<Segment3D> _buildWireframe() {
    final curvePoints = _createCurve();
    final transforms = _createTransformations();
    return sweepCurve(curve: curvePoints, transforms: transforms);
  }

  /// Sweeps the curve through transformations, generating two triangular faces
  /// per quad (matching the VB6 Transformed3d.Transform algorithm).
  List<_Face3D> _sweepToFaces(
    List<(double, double)> curvePoints,
    List<Matrix4x4> transforms,
  ) {
    if (curvePoints.length < 2) return [];

    final faces = <_Face3D>[];

    // Convert 2D curve to 3D points in the XZ plane.
    final curve3d = curvePoints.map((p) => (p.$1, 0.0, p.$2)).toList();

    // Start with the original curve positions.
    var prevPoints = List<(double, double, double)>.from(curve3d);

    for (final mat in transforms) {
      final newPoints = <(double, double, double)>[];
      for (final (ox, oy, oz) in curve3d) {
        newPoints.add(mat.apply3d(ox, oy, oz));
      }

      // For each pair of consecutive curve points, form a quad between
      // previous and current, then split into two triangles.
      for (var j = 0; j < curve3d.length - 1; j++) {
        final (x0, y0, z0) = prevPoints[j];
        final (x1, y1, z1) = newPoints[j];
        final (x2, y2, z2) = prevPoints[j + 1];
        final (x3, y3, z3) = newPoints[j + 1];

        // Triangle 1: prev[j], prev[j+1], new[j]
        faces.add(_Face3D(x0, y0, z0, x2, y2, z2, x1, y1, z1));
        // Triangle 2: prev[j+1], new[j+1], new[j]
        faces.add(_Face3D(x2, y2, z2, x3, y3, z3, x1, y1, z1));
      }

      prevPoints = newPoints;
    }

    return faces;
  }

  // ---------------------------------------------------------------------------
  // Curve creation
  // ---------------------------------------------------------------------------

  List<(double, double)> _createCurve() => switch (_selectedCurve) {
    _CurveShape.triangle => sweepTriangle(),
    _CurveShape.square => sweepSquare(),
    _CurveShape.offCenterSquare => sweepOffCenterSquare(),
    _CurveShape.circle => sweepCircle(),
    _CurveShape.offCenterCircle => sweepOffCenterCircle(),
    _CurveShape.star => sweepStar(),
    _CurveShape.semicircle => sweepSemicircle(),
    _CurveShape.hexagon => sweepHexagon(),
    _CurveShape.offCenterHexagon => sweepOffCenterHexagon(),
  };

  List<Matrix4x4> _createTransformations() => switch (_selectedTransform) {
    _TransformType.upTwist => sweepUpTwist(),
    _TransformType.upShrink => sweepUpShrink(),
    _TransformType.upShrinkTwist => sweepUpShrinkTwist(),
    _TransformType.upShrinkGrow => sweepUpShrinkGrow(),
    _TransformType.weird => sweepWeird(),
    _TransformType.growRotate => sweepGrowRotate(),
    _TransformType.xRotate => sweepAxisRotate(Matrix4x4.rotateX),
    _TransformType.yRotate => sweepAxisRotate(Matrix4x4.rotateY),
    _TransformType.zRotate => sweepAxisRotate(Matrix4x4.rotateZ),
  };
}

// ---------------------------------------------------------------------------
// Filled surface painter — renders faces with back-face culling and
// painter's algorithm depth sorting.
// ---------------------------------------------------------------------------

class _FilledSurfacePainter extends CustomPainter {
  final List<_Face3D> faces;
  final Matrix4x4 projector;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final Color fillColor;
  final Color outlineColor;
  final double strokeWidth;
  final double marginFraction;

  const _FilledSurfacePainter({
    required this.faces,
    required this.projector,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.fillColor,
    required this.outlineColor,
    required this.strokeWidth,
    required this.marginFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (faces.isEmpty) return;

    // Compute eye position in Cartesian coordinates for culling.
    final cy = eyeR * sin(eyePhi);
    final r2 = eyeR * cos(eyePhi);
    final cx = r2 * cos(eyeTheta);
    final cz = r2 * sin(eyeTheta);

    // Cull back-facing triangles.
    final visible = faces
        .where((f) => !f.isCulledFrom(cx, cy, cz))
        .toList();

    if (visible.isEmpty) return;

    // Sort by maximum Z in view space (painter's algorithm: far faces first).
    visible.sort(
      (a, b) => b.maxZ(projector).compareTo(a.maxZ(projector)),
    );

    // Project all visible face vertices and compute bounding box.
    final projectedFaces = <List<Offset>>[];
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final f in visible) {
      final (px1, py1) = projector.apply(f.x1, f.y1, f.z1);
      final (px2, py2) = projector.apply(f.x2, f.y2, f.z2);
      final (px3, py3) = projector.apply(f.x3, f.y3, f.z3);
      projectedFaces.add([Offset(px1, py1), Offset(px2, py2), Offset(px3, py3)]);

      for (final px in [px1, px2, px3]) {
        if (px < minX) minX = px;
        if (px > maxX) maxX = px;
      }
      for (final py in [py1, py2, py3]) {
        if (py < minY) minY = py;
        if (py > maxY) maxY = py;
      }
    }

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;
    if (dataWidth == 0 && dataHeight == 0) return;

    // Auto-fit: same logic as WireframePainter.
    final margin = min(size.width, size.height) * marginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataWidth == 0)
        ? availH / dataHeight
        : (dataHeight == 0)
            ? availW / dataWidth
            : min(availW / dataWidth, availH / dataHeight);

    final offsetX = (size.width - dataWidth * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataHeight * scale) / 2 - minY * scale;

    Offset transform(Offset p) => Offset(
      p.dx * scale + offsetX,
      size.height - (p.dy * scale + offsetY),
    );

    final fillPaint = Paint()..color = fillColor;
    final strokePaint = Paint()
      ..color = outlineColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    // Draw faces back-to-front.
    for (final pts in projectedFaces) {
      final path = Path()
        ..moveTo(transform(pts[0]).dx, transform(pts[0]).dy)
        ..lineTo(transform(pts[1]).dx, transform(pts[1]).dy)
        ..lineTo(transform(pts[2]).dx, transform(pts[2]).dy)
        ..close();
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FilledSurfacePainter oldDelegate) =>
      oldDelegate.faces != faces ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.fillColor != fillColor;
}
