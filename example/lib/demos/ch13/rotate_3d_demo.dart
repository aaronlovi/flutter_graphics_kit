import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';


import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch13/Rotate.frm — demonstrates 3D rotation around
/// an arbitrary line by decomposing it into seven elementary transformations:
/// translate to origin, rotate line into Y-Z plane, rotate line onto Y axis,
/// rotate by desired angle, then reverse those three steps. Eight panels show
/// the cumulative effect of each transformation on a wireframe cube and axes.
class Rotate3dDemo extends StatefulWidget {
  const Rotate3dDemo({super.key});

  // --- Line of rotation (point + direction) ---
  static const _linePointX = 0.0;
  static const _linePointY = 3.0;
  static const _linePointZ = 0.0;
  static const _lineDirX = 1.0;
  static const _lineDirY = 1.0;
  static const _lineDirZ = 1.0;

  // --- Eye position (spherical coordinates) ---
  static const _defaultEyeR = 3.0;
  static const _defaultEyeThetaFraction = 0.4; // multiplied by pi
  static const _defaultEyePhiFraction = 0.1; // multiplied by pi

  // --- Focus point ---
  static const _focusX = 0.0;
  static const _focusY = 0.0;
  static const _focusZ = 0.0;

  // --- Rotation angle ---
  static const _rotationAngleFraction = 0.1; // multiplied by pi

  // --- Camera control ---
  static const _thetaMin = -1.0;
  static const _thetaMax = 1.0;
  static const _phiMin = -0.49;
  static const _phiMax = 0.49;
  static const _sliderDivisions = 200;
  static const _keyStepFraction = 0.05; // multiplied by pi

  // --- Axis length ---
  static const _axisLength = 5.0;

  // --- Drawing ---
  static const _normalStrokeWidth = 1.5;
  static const _boldStrokeWidth = 3.0;
  static const _gridColumns = 4;
  static const _gridRows = 2;
  static const _panelPadding = 4.0;
  static const _labelFontSize = 11.0;

  // --- World coordinate bounds ---
  static const _worldHalf = 4.0;

  // --- Colors ---
  static const _axisColor = Color(0xFF757575);
  static const _directionColor = Color(0xFFE53935);
  static const _cubeColor = Color(0xFF1565C0);
  static const _backgroundColor = Color(0xFFF5F5F5);

  // --- Cube vertices ---
  static const _cubeMin = 1.0;
  static const _cubeMax = 3.0;

  // --- Direction vector scale (line segment extends from point) ---
  static const _directionScale = 1.0;

  // --- Layout ---
  static const _controlsHeight = 100.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  // --- Conversion ---
  static const _degreesPerPiFraction = 180.0;

  // --- Segment indices ---
  static const _firstObjectSegment = 3; // direction vector is index 3

  @override
  State<Rotate3dDemo> createState() => _Rotate3dDemoState();
}

// A 3D line segment defined by two endpoints (x, y, z).
class _Segment3d {
  double fromX, fromY, fromZ;
  double toX, toY, toZ;
  double projFromX = 0, projFromY = 0;
  double projToX = 0, projToY = 0;

  _Segment3d(
    this.fromX,
    this.fromY,
    this.fromZ,
    this.toX,
    this.toY,
    this.toZ,
  );
}

class _Rotate3dDemoState extends State<Rotate3dDemo> {
  // Camera angles as fractions of pi.
  double _thetaFraction = Rotate3dDemo._defaultEyeThetaFraction;
  double _phiFraction = Rotate3dDemo._defaultEyePhiFraction;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Chapter 13: 3D Transforms - Rotate Around Line'),
        ),
        body: KeyInterceptor(keys: KeyInterceptor.arrowKeys,
          onKey: _onArrowKey,
          child: Column(
            children: [
              Expanded(child: _buildGrid()),
              SizedBox(
                height: Rotate3dDemo._controlsHeight,
                child: _buildControls(),
              ),
              _buildHint(),
            ],
          ),
        ),
      );

  void _onArrowKey(LogicalKeyboardKey key) {
    const step = Rotate3dDemo._keyStepFraction;
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.arrowLeft:
          _thetaFraction = (_thetaFraction - step)
              .clamp(Rotate3dDemo._thetaMin, Rotate3dDemo._thetaMax);
        case LogicalKeyboardKey.arrowRight:
          _thetaFraction = (_thetaFraction + step)
              .clamp(Rotate3dDemo._thetaMin, Rotate3dDemo._thetaMax);
        case LogicalKeyboardKey.arrowUp:
          _phiFraction = (_phiFraction - step)
              .clamp(Rotate3dDemo._phiMin, Rotate3dDemo._phiMax);
        case LogicalKeyboardKey.arrowDown:
          _phiFraction = (_phiFraction + step)
              .clamp(Rotate3dDemo._phiMin, Rotate3dDemo._phiMax);
      }
    });
  }

  Widget _buildHint() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(
      'Arrow keys rotate the view.',
      style: const TextStyle(
        fontSize: Rotate3dDemo._hintFontSize,
        color: Rotate3dDemo._hintColor,
      ),
      textAlign: TextAlign.center,
    ),
  );

  Widget _buildControls() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: SliderControl(
                label: 'Theta',
                value: _thetaFraction,
                min: Rotate3dDemo._thetaMin,
                max: Rotate3dDemo._thetaMax,
                divisions: Rotate3dDemo._sliderDivisions,
                displayValue:
                    '${(_thetaFraction * Rotate3dDemo._degreesPerPiFraction).toStringAsFixed(0)} deg',
                onChanged: (v) => setState(() => _thetaFraction = v),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: SliderControl(
                label: 'Phi',
                value: _phiFraction,
                min: Rotate3dDemo._phiMin,
                max: Rotate3dDemo._phiMax,
                divisions: Rotate3dDemo._sliderDivisions,
                displayValue:
                    '${(_phiFraction * Rotate3dDemo._degreesPerPiFraction).toStringAsFixed(0)} deg',
                onChanged: (v) => setState(() => _phiFraction = v),
              ),
            ),
          ],
        ),
      );

  Widget _buildGrid() {
    final labels = [
      'Original picture',
      'Translate to origin',
      'Rotate into Y-Z plane',
      'Rotate into Y axis',
      'Rotate around line',
      'Reverse 2nd rotation',
      'Reverse 1st rotation',
      'Reverse translation',
    ];

    final matrices = _createMatrices();

    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = constraints.maxWidth / Rotate3dDemo._gridColumns;
        final cellHeight = constraints.maxHeight / Rotate3dDemo._gridRows;

        return Wrap(
          children: List.generate(
            labels.length,
            (i) => SizedBox(
              width: cellWidth,
              height: cellHeight,
              child: _buildPanel(labels[i], matrices, i),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPanel(
    String label,
    List<Matrix4x4> matrices,
    int stepIndex,
  ) {
    // Build segments, apply cumulative transformations through stepIndex,
    // then project.
    final segments = _createSegments();
    for (var i = 0; i <= stepIndex; i++) {
      _applyTransformToObjectSegments(segments, matrices[i]);
    }
    _projectSegments(segments);

    return Padding(
      padding: const EdgeInsets.all(Rotate3dDemo._panelPadding),
      child: Column(
        children: [
          Expanded(
            child: Container(
              color: Rotate3dDemo._backgroundColor,
              child: CustomPaint(
                painter: _WireframePainter(segments: segments),
                size: Size.infinite,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: Rotate3dDemo._labelFontSize),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // --- 3D math ---

  /// Creates the 8 transformation matrices (identity + 7 steps).
  ///
  /// Each matrix is one elementary step of the rotate-around-arbitrary-line
  /// decomposition, applied cumulatively per panel to show the effect of
  /// each step.
  List<Matrix4x4> _createMatrices() {
    const px = Rotate3dDemo._linePointX;
    const py = Rotate3dDemo._linePointY;
    const pz = Rotate3dDemo._linePointZ;
    const dx = Rotate3dDemo._lineDirX;
    const dy = Rotate3dDemo._lineDirY;
    const dz = Rotate3dDemo._lineDirZ;
    final theta = Rotate3dDemo._rotationAngleFraction * pi;

    // Step 0: Identity (original).
    final identity = Matrix4x4.identity();

    // Step 1: Translate line point to origin.
    final trans = Matrix4x4.translate(-px, -py, -pz);

    // Step 2: Rotate around Z-axis until line is in Y-Z plane.
    final dxy = sqrt(dx * dx + dy * dy);
    final rot1 = Matrix4x4.identity();
    rot1.m[0][0] = dy / dxy;
    rot1.m[0][1] = dx / dxy;
    rot1.m[1][0] = -rot1.m[0][1];
    rot1.m[1][1] = rot1.m[0][0];

    // Step 3: Rotate around X-axis until line lies along Y axis.
    final length = sqrt(dx * dx + dy * dy + dz * dz);
    final rot2 = Matrix4x4.identity();
    rot2.m[1][1] = dxy / length;
    rot2.m[1][2] = -dz / length;
    rot2.m[2][1] = dz / length;
    rot2.m[2][2] = dxy / length;

    // Step 4: Rotate around Y axis by theta.
    final rot3 = Matrix4x4.rotateY(theta);

    // Step 5: Reverse rot2.
    final rot2Inv = Matrix4x4.identity();
    rot2Inv.m[1][1] = rot2.m[1][1];
    rot2Inv.m[1][2] = -rot2.m[1][2];
    rot2Inv.m[2][1] = -rot2.m[2][1];
    rot2Inv.m[2][2] = rot2.m[2][2];

    // Step 6: Reverse rot1.
    final rot1Inv = Matrix4x4.identity();
    rot1Inv.m[0][0] = rot1.m[0][0];
    rot1Inv.m[0][1] = -rot1.m[0][1];
    rot1Inv.m[1][0] = -rot1.m[1][0];
    rot1Inv.m[1][1] = rot1.m[1][1];

    // Step 7: Reverse translation.
    final transInv = Matrix4x4.translate(px, py, pz);

    return [identity, trans, rot1, rot2, rot3, rot2Inv, rot1Inv, transInv];
  }

  /// Creates the scene segments: 3 axes, 1 direction vector, 12 cube edges.
  List<_Segment3d> _createSegments() {
    final segments = <_Segment3d>[];
    const a = Rotate3dDemo._axisLength;

    // Axes.
    segments.add(_Segment3d(0, 0, 0, a, 0, 0)); // X
    segments.add(_Segment3d(0, 0, 0, 0, a, 0)); // Y
    segments.add(_Segment3d(0, 0, 0, 0, 0, a)); // Z

    // Direction vector from line point.
    const px = Rotate3dDemo._linePointX;
    const py = Rotate3dDemo._linePointY;
    const pz = Rotate3dDemo._linePointZ;
    const vx = Rotate3dDemo._lineDirX;
    const vy = Rotate3dDemo._lineDirY;
    const vz = Rotate3dDemo._lineDirZ;
    segments.add(_Segment3d(
      px,
      py,
      pz,
      px + vx * Rotate3dDemo._directionScale,
      py + vy * Rotate3dDemo._directionScale,
      pz + vz * Rotate3dDemo._directionScale,
    ));

    // Cube edges (12 edges of a rectangular box).
    const lo = Rotate3dDemo._cubeMin;
    const hi = Rotate3dDemo._cubeMax;
    // Bottom face.
    segments.add(_Segment3d(lo, lo, lo, lo, lo, hi));
    segments.add(_Segment3d(lo, lo, hi, hi, lo, hi));
    segments.add(_Segment3d(hi, lo, hi, hi, lo, lo));
    segments.add(_Segment3d(hi, lo, lo, lo, lo, lo));
    // Top face.
    segments.add(_Segment3d(lo, hi, lo, lo, hi, hi));
    segments.add(_Segment3d(lo, hi, hi, hi, hi, hi));
    segments.add(_Segment3d(hi, hi, hi, hi, hi, lo));
    segments.add(_Segment3d(hi, hi, lo, lo, hi, lo));
    // Vertical edges.
    segments.add(_Segment3d(lo, lo, lo, lo, hi, lo));
    segments.add(_Segment3d(lo, lo, hi, lo, hi, hi));
    segments.add(_Segment3d(hi, lo, hi, hi, hi, hi));
    segments.add(_Segment3d(hi, lo, lo, hi, hi, lo));

    return segments;
  }

  /// Applies a 4x4 transformation matrix only to the object segments
  /// (index >= _firstObjectSegment, i.e. the direction vector and cube),
  /// updating their coordinates so the next step builds on top.
  void _applyTransformToObjectSegments(
    List<_Segment3d> segments,
    Matrix4x4 mat,
  ) {
    for (var i = Rotate3dDemo._firstObjectSegment; i < segments.length; i++) {
      final seg = segments[i];
      final (fx, fy, fz) = mat.apply3d(seg.fromX, seg.fromY, seg.fromZ);
      final (tx, ty, tz) = mat.apply3d(seg.toX, seg.toY, seg.toZ);
      seg.fromX = fx;
      seg.fromY = fy;
      seg.fromZ = fz;
      seg.toX = tx;
      seg.toY = ty;
      seg.toZ = tz;
    }
  }

  /// Projects all segments using a parallel projection based on the current
  /// camera spherical coordinates.
  void _projectSegments(List<_Segment3d> segments) {
    final projector = Matrix4x4.project(
      r: Rotate3dDemo._defaultEyeR,
      phi: _phiFraction * pi,
      theta: _thetaFraction * pi,
      focusX: Rotate3dDemo._focusX,
      focusY: Rotate3dDemo._focusY,
      focusZ: Rotate3dDemo._focusZ,
      perspective: false,
    );
    for (final seg in segments) {
      final (pfx, pfy) = projector.apply(seg.fromX, seg.fromY, seg.fromZ);
      final (ptx, pty) = projector.apply(seg.toX, seg.toY, seg.toZ);
      seg.projFromX = pfx;
      seg.projFromY = pfy;
      seg.projToX = ptx;
      seg.projToY = pty;
    }
  }
}

class _WireframePainter extends CustomPainter {
  static const _axisCount = 3;
  static const _directionIndex = 3;

  final List<_Segment3d> segments;

  const _WireframePainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final halfW = size.width / 2;
    final halfH = size.height / 2;
    final scale = min(halfW, halfH) / Rotate3dDemo._worldHalf;

    Offset toScreen(double px, double py) =>
        Offset(halfW + px * scale, halfH - py * scale);

    // Draw axes (gray, thin).
    final axisPaint = Paint()
      ..color = Rotate3dDemo._axisColor
      ..strokeWidth = Rotate3dDemo._normalStrokeWidth
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < _axisCount; i++) {
      final seg = segments[i];
      canvas.drawLine(
        toScreen(seg.projFromX, seg.projFromY),
        toScreen(seg.projToX, seg.projToY),
        axisPaint,
      );
    }

    // Draw direction vector (red, bold).
    final dirPaint = Paint()
      ..color = Rotate3dDemo._directionColor
      ..strokeWidth = Rotate3dDemo._boldStrokeWidth
      ..style = PaintingStyle.stroke;

    final dirSeg = segments[_directionIndex];
    canvas.drawLine(
      toScreen(dirSeg.projFromX, dirSeg.projFromY),
      toScreen(dirSeg.projToX, dirSeg.projToY),
      dirPaint,
    );

    // Draw cube edges (blue).
    final cubePaint = Paint()
      ..color = Rotate3dDemo._cubeColor
      ..strokeWidth = Rotate3dDemo._normalStrokeWidth
      ..style = PaintingStyle.stroke;

    for (var i = _directionIndex + 1; i < segments.length; i++) {
      final seg = segments[i];
      canvas.drawLine(
        toScreen(seg.projFromX, seg.projFromY),
        toScreen(seg.projToX, seg.projToY),
        cubePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_WireframePainter oldDelegate) => true;
}
