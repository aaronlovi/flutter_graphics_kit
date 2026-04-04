import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch18/Fold.frm — animates the folding of eight 3D
/// cubes arranged in a cross pattern into a 4D hypercube (tesseract). Each
/// cube is folded through a 90-degree rotation in 4D, one at a time. The
/// result is projected from 4D to 2D via perspective and post-rotation
/// parameters that the user can adjust.
class FoldDemo extends StatefulWidget {
  const FoldDemo({super.key});

  static const _title = 'Chapter 18: Higher Dimensions - Fold';

  // --- Cube layout (unfolded tesseract cross) ---
  static const _cubeSize = 2.0;
  static const _cubePositions = [
    (-5.0, -1.0, -1.0), // cube 1 (far left)
    (-3.0, -1.0, -1.0), // cube 2
    (-1.0, -1.0, -1.0), // cube 3 (centre)
    (1.0, -1.0, -1.0),  // cube 4 (right of centre)
    (-1.0, 1.0, -1.0),  // cube 5 (above)
    (-1.0, -1.0, -3.0), // cube 6 (behind)
    (-1.0, -3.0, -1.0), // cube 7 (below)
    (-1.0, -1.0, 1.0),  // cube 8 (in front)
  ];
  static const _cubeCount = 8;

  // --- Animation ---
  static const _framesPerFold = 20;
  static const _msPerFrame = 50;
  static const _foldAngle = pi / 2;

  // --- Default post-rotation values ---
  static const _defaultXwRotation = 0.2;
  static const _defaultYwRotation = 0.1;
  static const _defaultZwRotation = 0.0;
  static const _defaultDistance = 5.0;

  // --- Slider constraints ---
  static const _rotationMin = -1.0;
  static const _rotationMax = 1.0;
  static const _rotationDivisions = 200;
  static const _rotationDecimals = 2;
  static const _distanceMin = 1.0;
  static const _distanceMax = 20.0;
  static const _distanceDivisions = 190;
  static const _distanceDecimals = 1;

  // --- Projection ---
  static const _projectionScale = 25.0;

  // --- Drawing ---
  static const _wireframeStrokeWidth = 1.5;
  static const _wireframeMarginFraction = 0.05;
  static const _controlPanelWidth = 220.0;
  static const _wireframeColor = Color(0xFF1565C0);
  static const _statusFontSize = 13.0;

  @override
  State<FoldDemo> createState() => _FoldDemoState();
}

/// A mutable 4D point with original and transformed coordinates.
class _Point4D {
  double x, y, z, w;

  _Point4D(this.x, this.y, this.z, this.w);

  /// Applies an affine 5x5 transform in-place.
  void applyInPlace(Matrix5x5 mat) {
    final (nx, ny, nz, nw) = mat.apply(x, y, z, w);
    x = nx;
    y = ny;
    z = nz;
    w = nw;
  }
}

/// An edge connecting two point indices.
class _Edge {
  final int p1;
  final int p2;
  const _Edge(this.p1, this.p2);
}

/// A mutable cube defined by shared points and edges.
class _Cube4D {
  final List<int> pointIndices;
  final List<_Edge> edges;
  const _Cube4D(this.pointIndices, this.edges);
}

class _FoldDemoState extends State<FoldDemo> {
  double _xwRotation = FoldDemo._defaultXwRotation;
  double _ywRotation = FoldDemo._defaultYwRotation;
  double _zwRotation = FoldDemo._defaultZwRotation;
  double _distance = FoldDemo._defaultDistance;

  late List<_Point4D> _points;
  late List<_Cube4D> _cubes;
  List<Segment2D> _projected = [];

  bool _isAnimating = false;
  String _statusText = 'Ready';

  @override
  void initState() {
    super.initState();
    _createData();
    _updateProjection();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(FoldDemo._title)),
        body: Row(
          children: [
            Expanded(child: _buildCanvas()),
            SizedBox(width: FoldDemo._controlPanelWidth, child: _buildControls()),
          ],
        ),
      );

  @override
  void dispose() {
    _isAnimating = false;
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Data creation
  // ---------------------------------------------------------------------------

  void _createData() {
    _points = [];
    _cubes = [];

    for (var i = 0; i < FoldDemo._cubeCount; i++) {
      final (xMin, yMin, zMin) = FoldDemo._cubePositions[i];
      _cubes.add(_createCube(xMin, yMin, zMin));
    }
  }

  _Cube4D _createCube(double xMin, double yMin, double zMin) {
    final indices = <int>[];
    final edges = <_Edge>[];
    const s = FoldDemo._cubeSize;

    // Generate 8 vertices and 12 edges of a unit cube.
    for (var xi = 0; xi <= 1; xi++) {
      for (var yi = 0; yi <= 1; yi++) {
        for (var zi = 0; zi <= 1; zi++) {
          final x = xMin + xi * s;
          final y = yMin + yi * s;
          final z = zMin + zi * s;
          final idx = _addPoint(x, y, z, 0);
          indices.add(idx);

          // Edge along X (connect xi=0 to xi=1).
          if (xi == 0) {
            final otherIdx = _addPoint(x + s, y, z, 0);
            edges.add(_Edge(idx, otherIdx));
          }
          // Edge along Y (connect yi=0 to yi=1).
          if (yi == 0) {
            final otherIdx = _addPoint(x, y + s, z, 0);
            edges.add(_Edge(idx, otherIdx));
          }
          // Edge along Z (connect zi=0 to zi=1).
          if (zi == 0) {
            final otherIdx = _addPoint(x, y, z + s, 0);
            edges.add(_Edge(idx, otherIdx));
          }
        }
      }
    }

    return _Cube4D(indices, edges);
  }

  /// Adds a point or returns the index of an existing matching point.
  int _addPoint(double x, double y, double z, double w) {
    for (var i = 0; i < _points.length; i++) {
      final p = _points[i];
      if (p.x == x && p.y == y && p.z == z && p.w == w) return i;
    }
    _points.add(_Point4D(x, y, z, w));
    return _points.length - 1;
  }

  // ---------------------------------------------------------------------------
  // Projection
  // ---------------------------------------------------------------------------

  void _updateProjection() {
    // Build the projection pipeline:
    // PerspectiveW -> XW rotation -> YW rotation -> ZW rotation -> Scale -> Translate
    final perspective = Matrix5x5.perspectiveW(_distance);
    final xwRot = Matrix5x5.rotateXW(_xwRotation);
    final ywRot = Matrix5x5.rotateYW(_ywRotation);
    final zwRot = Matrix5x5.rotateZW(_zwRotation);
    final scale = Matrix5x5.scale(
      FoldDemo._projectionScale,
      -FoldDemo._projectionScale,
      1,
      1,
    );

    // Use a nominal canvas size for translation; WireframePainter handles
    // auto-fitting, so the absolute offset doesn't matter much.
    final projector = perspective * xwRot * ywRot * zwRot * scale;

    // Project all cube edges to 2D segments.
    final segments = <Segment2D>[];
    for (final cube in _cubes) {
      for (final edge in cube.edges) {
        final p1 = _points[edge.p1];
        final p2 = _points[edge.p2];
        final (x1, y1, _) = projector.applyFull(p1.x, p1.y, p1.z, p1.w);
        final (x2, y2, _) = projector.applyFull(p2.x, p2.y, p2.z, p2.w);
        segments.add(Segment2D(x1, y1, x2, y2));
      }
    }

    setState(() {
      _projected = segments;
    });
  }

  // ---------------------------------------------------------------------------
  // Folding animation
  // ---------------------------------------------------------------------------

  Future<void> _startAnimation() async {
    if (_isAnimating) {
      _isAnimating = false;
      return;
    }

    _isAnimating = true;
    _createData();
    _updateProjection();

    // Fold sequence matches VB6 exactly.
    final foldSteps = [
      ('Folding cube 5...', [4], _foldYW, 1.0, 0.0, FoldDemo._foldAngle),
      ('Folding cube 6...', [5], _foldZW, -1.0, 0.0, -FoldDemo._foldAngle),
      ('Folding cube 4...', [3], _foldXW, 1.0, 0.0, FoldDemo._foldAngle),
      ('Folding cube 7...', [6], _foldYW, -1.0, 0.0, -FoldDemo._foldAngle),
      ('Folding cube 8...', [7], _foldZW, 1.0, 0.0, FoldDemo._foldAngle),
      ('Folding cubes 2 & 1...', [0, 1], _foldXW, -1.0, 0.0, -FoldDemo._foldAngle),
      ('Finishing cube 1...', [0], _foldXW, -1.0, 2.0, -FoldDemo._foldAngle),
    ];

    for (final (status, cubeIndices, foldFn, coord, w, angle) in foldSteps) {
      if (!_isAnimating) break;
      setState(() { _statusText = status; });
      await foldFn(cubeIndices, coord, w, angle);
    }

    if (mounted) {
      setState(() {
        _isAnimating = false;
        _statusText = 'Done';
      });
    }
  }

  /// Fold cubes across the X=coord, W=w plane via YZ rotation.
  Future<void> _foldXW(
    List<int> cubeIndices, double coord, double w, double angle,
  ) =>
      _animateFold(
        cubeIndices,
        Matrix5x5.translate(-coord, 0, 0, -w),
        Matrix5x5.rotateYZ(angle / FoldDemo._framesPerFold),
        Matrix5x5.translate(coord, 0, 0, w),
      );

  /// Fold cubes across the Y=coord, W=w plane via XZ rotation.
  Future<void> _foldYW(
    List<int> cubeIndices, double coord, double w, double angle,
  ) =>
      _animateFold(
        cubeIndices,
        Matrix5x5.translate(0, -coord, 0, -w),
        Matrix5x5.rotateXZ(angle / FoldDemo._framesPerFold),
        Matrix5x5.translate(0, coord, 0, w),
      );

  /// Fold cubes across the Z=coord, W=w plane via XY rotation.
  Future<void> _foldZW(
    List<int> cubeIndices, double coord, double w, double angle,
  ) =>
      _animateFold(
        cubeIndices,
        Matrix5x5.translate(0, 0, -coord, -w),
        Matrix5x5.rotateXY(angle / FoldDemo._framesPerFold),
        Matrix5x5.translate(0, 0, coord, w),
      );

  Future<void> _animateFold(
    List<int> cubeIndices,
    Matrix5x5 translateTo,
    Matrix5x5 rotation,
    Matrix5x5 translateBack,
  ) async {
    // Compose: translate to origin -> rotate -> translate back.
    final transform = translateTo * rotation * translateBack;

    // Collect all unique point indices belonging to the specified cubes.
    final affectedPoints = <int>{};
    for (final ci in cubeIndices) {
      affectedPoints.addAll(_cubes[ci].pointIndices);
    }

    for (var frame = 0; frame < FoldDemo._framesPerFold; frame++) {
      if (!_isAnimating || !mounted) return;

      for (final pi in affectedPoints) {
        _points[pi].applyInPlace(transform);
      }

      _updateProjection();
      await Future<void>.delayed(
        const Duration(milliseconds: FoldDemo._msPerFrame),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // UI building
  // ---------------------------------------------------------------------------

  Widget _buildCanvas() => Container(
        color: Colors.white,
        child: CustomPaint(
          painter: WireframePainter(
            projected: _projected,
            color: FoldDemo._wireframeColor,
            strokeWidth: FoldDemo._wireframeStrokeWidth,
            marginFraction: FoldDemo._wireframeMarginFraction,
          ),
          child: const SizedBox.expand(),
        ),
      );

  Widget _buildControls() => Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Post-Rotations',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            SliderControl(
              label: 'XW',
              value: _xwRotation,
              min: FoldDemo._rotationMin,
              max: FoldDemo._rotationMax,
              divisions: FoldDemo._rotationDivisions,
              displayValue: _xwRotation.toStringAsFixed(FoldDemo._rotationDecimals),
              onChanged: _isAnimating ? null : _onXwChanged,
            ),
            SliderControl(
              label: 'YW',
              value: _ywRotation,
              min: FoldDemo._rotationMin,
              max: FoldDemo._rotationMax,
              divisions: FoldDemo._rotationDivisions,
              displayValue: _ywRotation.toStringAsFixed(FoldDemo._rotationDecimals),
              onChanged: _isAnimating ? null : _onYwChanged,
            ),
            SliderControl(
              label: 'ZW',
              value: _zwRotation,
              min: FoldDemo._rotationMin,
              max: FoldDemo._rotationMax,
              divisions: FoldDemo._rotationDivisions,
              displayValue: _zwRotation.toStringAsFixed(FoldDemo._rotationDecimals),
              onChanged: _isAnimating ? null : _onZwChanged,
            ),
            const Divider(),
            SliderControl(
              label: 'D',
              value: _distance,
              min: FoldDemo._distanceMin,
              max: FoldDemo._distanceMax,
              divisions: FoldDemo._distanceDivisions,
              displayValue: _distance.toStringAsFixed(FoldDemo._distanceDecimals),
              onChanged: _isAnimating ? null : _onDistanceChanged,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _startAnimation,
              child: Text(_isAnimating ? 'Stop' : 'Go'),
            ),
            const SizedBox(height: 8),
            Text(
              _statusText,
              style: const TextStyle(fontSize: FoldDemo._statusFontSize),
            ),
          ],
        ),
      );

  // ---------------------------------------------------------------------------
  // Slider callbacks
  // ---------------------------------------------------------------------------

  void _onXwChanged(double value) {
    _xwRotation = value;
    _updateProjection();
  }

  void _onYwChanged(double value) {
    _ywRotation = value;
    _updateProjection();
  }

  void _onZwChanged(double value) {
    _zwRotation = value;
    _updateProjection();
  }

  void _onDistanceChanged(double value) {
    _distance = value;
    _updateProjection();
  }
}
