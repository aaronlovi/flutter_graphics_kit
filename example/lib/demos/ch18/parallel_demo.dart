import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch18/Parallel.frm — renders a 4D hypercube
/// (tesseract) projected to 2D via parallel projection. The user can adjust
/// six rotation angles (one per 4D rotation plane: XW, YW, ZW, XY, XZ, YZ)
/// to explore the shape of the tesseract from different 4D orientations.
class ParallelDemo extends StatefulWidget {
  const ParallelDemo({super.key});

  /// Title displayed in the app bar.
  static const title = 'Chapter 18: Higher Dimensions - Parallel Projection';

  // --- Rotation defaults (radians, matching the VB6 text-box defaults) ---
  static const _defaultXw = 0.5;
  static const _defaultYw = 0.4;
  static const _defaultZw = 0.0;
  static const _defaultXy = 0.1;
  static const _defaultXz = 0.2;
  static const _defaultYz = 0.3;

  // --- Slider range ---
  static const _rotationMin = -3.14;
  static const _rotationMax = 3.14;
  static const _sliderDivisions = 200;

  // --- Drawing ---
  static const _strokeWidth = 1.5;
  static const _lineColor = Color(0xFF1565C0);
  static const _backgroundColor = Color(0xFFF5F5F5);
  // --- Projection scale (VB6 uses 75 pixels per unit) ---
  static const _projectionScale = 75.0;

  // --- Matrix dimension (5x5 homogeneous coordinates for 4D) ---
  static const _dim = 5;

  @override
  State<ParallelDemo> createState() => _ParallelDemoState();
}

class _ParallelDemoState extends State<ParallelDemo> {
  double _xwRot = ParallelDemo._defaultXw;
  double _ywRot = ParallelDemo._defaultYw;
  double _zwRot = ParallelDemo._defaultZw;
  double _xyRot = ParallelDemo._defaultXy;
  double _xzRot = ParallelDemo._defaultXz;
  double _yzRot = ParallelDemo._defaultYz;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ParallelDemo.title)),
    body: Column(
      children: [
        Expanded(
          child: Container(
            color: ParallelDemo._backgroundColor,
            child: LayoutBuilder(
              builder: (context, constraints) => CustomPaint(
                size: Size(constraints.maxWidth, constraints.maxHeight),
                painter: _HypercubePainter(
                  xwRot: _xwRot,
                  ywRot: _ywRot,
                  zwRot: _zwRot,
                  xyRot: _xyRot,
                  xzRot: _xzRot,
                  yzRot: _yzRot,
                ),
              ),
            ),
          ),
        ),
        _buildControls(),
      ],
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: SliderControl(
                label: 'XW',
                value: _xwRot,
                min: ParallelDemo._rotationMin,
                max: ParallelDemo._rotationMax,
                divisions: ParallelDemo._sliderDivisions,
                displayValue: _xwRot.toStringAsFixed(2),
                onChanged: (v) => setState(() => _xwRot = v),
              ),
            ),
            Expanded(
              child: SliderControl(
                label: 'YW',
                value: _ywRot,
                min: ParallelDemo._rotationMin,
                max: ParallelDemo._rotationMax,
                divisions: ParallelDemo._sliderDivisions,
                displayValue: _ywRot.toStringAsFixed(2),
                onChanged: (v) => setState(() => _ywRot = v),
              ),
            ),
            Expanded(
              child: SliderControl(
                label: 'ZW',
                value: _zwRot,
                min: ParallelDemo._rotationMin,
                max: ParallelDemo._rotationMax,
                divisions: ParallelDemo._sliderDivisions,
                displayValue: _zwRot.toStringAsFixed(2),
                onChanged: (v) => setState(() => _zwRot = v),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: SliderControl(
                label: 'XY',
                value: _xyRot,
                min: ParallelDemo._rotationMin,
                max: ParallelDemo._rotationMax,
                divisions: ParallelDemo._sliderDivisions,
                displayValue: _xyRot.toStringAsFixed(2),
                onChanged: (v) => setState(() => _xyRot = v),
              ),
            ),
            Expanded(
              child: SliderControl(
                label: 'XZ',
                value: _xzRot,
                min: ParallelDemo._rotationMin,
                max: ParallelDemo._rotationMax,
                divisions: ParallelDemo._sliderDivisions,
                displayValue: _xzRot.toStringAsFixed(2),
                onChanged: (v) => setState(() => _xzRot = v),
              ),
            ),
            Expanded(
              child: SliderControl(
                label: 'YZ',
                value: _yzRot,
                min: ParallelDemo._rotationMin,
                max: ParallelDemo._rotationMax,
                divisions: ParallelDemo._sliderDivisions,
                displayValue: _yzRot.toStringAsFixed(2),
                onChanged: (v) => setState(() => _yzRot = v),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// 4D hypercube geometry
// ---------------------------------------------------------------------------

/// A 4D point with original and transformed coordinates (homogeneous, 5D).
class _Point4D {
  final List<double> coord;
  List<double> trans;

  _Point4D(double x, double y, double z, double w)
      : coord = [x, y, z, w, 1.0],
        trans = List.filled(ParallelDemo._dim, 0.0);
}

/// A segment referencing two indices into a point list.
class _Segment4D {
  final int pt1;
  final int pt2;
  const _Segment4D(this.pt1, this.pt2);
}

// ---------------------------------------------------------------------------
// 5x5 matrix operations for 4D homogeneous transforms
// ---------------------------------------------------------------------------

List<List<double>> _identity5() =>
    List.generate(ParallelDemo._dim, (i) =>
        List.generate(ParallelDemo._dim, (j) => i == j ? 1.0 : 0.0));

List<List<double>> _multiply5(
    List<List<double>> a, List<List<double>> b) {
  const n = ParallelDemo._dim;
  final r = List.generate(n, (_) => List.filled(n, 0.0));
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < n; j++) {
      var sum = 0.0;
      for (var k = 0; k < n; k++) {
        sum += a[i][k] * b[k][j];
      }
      r[i][j] = sum;
    }
  }
  return r;
}

List<double> _apply5(List<double> v, List<List<double>> m) {
  const n = ParallelDemo._dim;
  final result = List.filled(n, 0.0);
  for (var i = 0; i < n; i++) {
    var sum = 0.0;
    for (var j = 0; j < n; j++) {
      sum += v[j] * m[j][i];
    }
    result[i] = sum;
  }
  return result;
}

/// Rotation in the XW plane (Y and Z stay fixed).
List<List<double>> _xwRotate(double theta) {
  final m = _identity5();
  final c = cos(theta);
  final s = sin(theta);
  m[1][1] = c;
  m[1][2] = s;
  m[2][1] = -s;
  m[2][2] = c;
  return m;
}

/// Rotation in the YW plane (X and Z stay fixed).
List<List<double>> _ywRotate(double theta) {
  final m = _identity5();
  final c = cos(theta);
  final s = sin(theta);
  m[0][0] = c;
  m[0][2] = -s;
  m[2][0] = s;
  m[2][2] = c;
  return m;
}

/// Rotation in the ZW plane (X and Y stay fixed).
List<List<double>> _zwRotate(double theta) {
  final m = _identity5();
  final c = cos(theta);
  final s = sin(theta);
  m[0][0] = c;
  m[0][1] = s;
  m[1][0] = -s;
  m[1][1] = c;
  return m;
}

/// Rotation in the XY plane (Z and W stay fixed).
List<List<double>> _xyRotate(double theta) {
  final m = _identity5();
  final c = cos(theta);
  final s = sin(theta);
  m[2][2] = c;
  m[2][3] = s;
  m[3][2] = -s;
  m[3][3] = c;
  return m;
}

/// Rotation in the XZ plane (Y and W stay fixed).
List<List<double>> _xzRotate(double theta) {
  final m = _identity5();
  final c = cos(theta);
  final s = sin(theta);
  m[1][1] = c;
  m[1][3] = s;
  m[3][1] = -s;
  m[3][3] = c;
  return m;
}

/// Rotation in the YZ plane (X and W stay fixed).
List<List<double>> _yzRotate(double theta) {
  final m = _identity5();
  final c = cos(theta);
  final s = sin(theta);
  m[0][0] = c;
  m[0][3] = s;
  m[3][0] = -s;
  m[3][3] = c;
  return m;
}

/// 4D scale.
List<List<double>> _scale4(double sx, double sy, double sz, double sw) {
  final m = _identity5();
  m[0][0] = sx;
  m[1][1] = sy;
  m[2][2] = sz;
  m[3][3] = sw;
  return m;
}

/// 4D translate (stored in row 4, 0-indexed).
List<List<double>> _translate4(double tx, double ty, double tz, double tw) {
  final m = _identity5();
  m[4][0] = tx;
  m[4][1] = ty;
  m[4][2] = tz;
  m[4][3] = tw;
  return m;
}

// ---------------------------------------------------------------------------
// Hypercube data builder
// ---------------------------------------------------------------------------

/// Builds the hypercube geometry: 16 vertices and 32 edges.
({List<_Point4D> points, List<_Segment4D> segments}) _createHypercube() {
  final points = <_Point4D>[];
  final segments = <_Segment4D>[];

  int findOrAdd(double x, double y, double z, double w) {
    for (var i = 0; i < points.length; i++) {
      final c = points[i].coord;
      if (c[0] == x && c[1] == y && c[2] == z && c[3] == w) return i;
    }
    points.add(_Point4D(x, y, z, w));
    return points.length - 1;
  }

  void addSegment(
      double x1, double y1, double z1, double w1,
      double x2, double y2, double z2, double w2) {
    final pt1 = findOrAdd(x1, y1, z1, w1);
    final pt2 = findOrAdd(x2, y2, z2, w2);
    segments.add(_Segment4D(pt1, pt2));
  }

  // Iterate over all vertices of a {-1, +1}^4 hypercube.
  for (final x in [-1.0, 1.0]) {
    for (final y in [-1.0, 1.0]) {
      for (final z in [-1.0, 1.0]) {
        for (final w in [-1.0, 1.0]) {
          if (x == -1) addSegment(x, y, z, w, 1, y, z, w);
          if (y == -1) addSegment(x, y, z, w, x, 1, z, w);
          if (z == -1) addSegment(x, y, z, w, x, y, 1, w);
          if (w == -1) addSegment(x, y, z, w, x, y, z, 1);
        }
      }
    }
  }

  return (points: points, segments: segments);
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _HypercubePainter extends CustomPainter {
  final double xwRot;
  final double ywRot;
  final double zwRot;
  final double xyRot;
  final double xzRot;
  final double yzRot;

  static const _unitScale = 1.0;

  const _HypercubePainter({
    required this.xwRot,
    required this.ywRot,
    required this.zwRot,
    required this.xyRot,
    required this.xzRot,
    required this.yzRot,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Build geometry.
    final (:points, :segments) = _createHypercube();

    // Compose the combined transformation matrix:
    // XW * YW * ZW * XY * XZ * YZ * Scale * Translate
    final mXw = _xwRotate(xwRot);
    final mYw = _ywRotate(ywRot);
    final mZw = _zwRotate(zwRot);
    final mXy = _xyRotate(xyRot);
    final mXz = _xzRotate(xzRot);
    final mYz = _yzRotate(yzRot);
    final mScale = _scale4(
      ParallelDemo._projectionScale,
      -ParallelDemo._projectionScale,
      _unitScale,
      _unitScale,
    );
    final mTranslate = _translate4(
      size.width / 2,
      size.height / 2,
      0,
      0,
    );

    final m12 = _multiply5(mXw, mYw);
    final m34 = _multiply5(mZw, mXy);
    final m56 = _multiply5(mXz, mYz);
    final m78 = _multiply5(mScale, mTranslate);
    final m14 = _multiply5(m12, m34);
    final m58 = _multiply5(m56, m78);
    final combined = _multiply5(m14, m58);

    // Transform all points.
    for (final pt in points) {
      pt.trans = _apply5(pt.coord, combined);
    }

    // Draw segments.
    final paint = Paint()
      ..color = ParallelDemo._lineColor
      ..strokeWidth = ParallelDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    for (final seg in segments) {
      final p1 = points[seg.pt1].trans;
      final p2 = points[seg.pt2].trans;
      canvas.drawLine(Offset(p1[0], p1[1]), Offset(p2[0], p2[1]), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HypercubePainter oldDelegate) =>
      oldDelegate.xwRot != xwRot ||
      oldDelegate.ywRot != ywRot ||
      oldDelegate.zwRot != zwRot ||
      oldDelegate.xyRot != xyRot ||
      oldDelegate.xzRot != xzRot ||
      oldDelegate.yzRot != yzRot;
}
