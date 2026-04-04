import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch18/Persp.frm — renders a 4D hypercube (tesseract)
/// projected to 2D via perspective projection along the W axis. The user can
/// adjust six pre-rotation angles (XW, YW, ZW, XY, XZ, YZ), three
/// post-rotation angles (XW, YW, ZW applied after the perspective step), and
/// the perspective distance D to explore the 4D shape.
class PerspDemo extends StatefulWidget {
  const PerspDemo({super.key});

  /// Title displayed in the app bar.
  static const title =
      'Chapter 18: Higher Dimensions - Perspective Projection';

  // --- Pre-rotation defaults (radians, matching VB6 text-box defaults) ---
  static const _defaultPreXw = 0.0;
  static const _defaultPreYw = 0.0;
  static const _defaultPreZw = 0.0;
  static const _defaultPreXy = 0.0;
  static const _defaultPreXz = 0.0;
  static const _defaultPreYz = 0.0;

  // --- Post-rotation defaults (matching VB6 text-box defaults) ---
  static const _defaultPostXw = 0.2;
  static const _defaultPostYw = 0.1;
  static const _defaultPostZw = 0.0;

  // --- Perspective distance default ---
  static const _defaultDistance = 3.0;

  // --- Slider ranges ---
  static const _rotationMin = -3.14;
  static const _rotationMax = 3.14;
  static const _rotationDivisions = 200;
  static const _distanceMin = 0.5;
  static const _distanceMax = 10.0;
  static const _distanceDivisions = 190;

  // --- Drawing ---
  static const _strokeWidth = 1.5;
  static const _lineColor = Color(0xFF1565C0);
  static const _backgroundColor = Color(0xFFF5F5F5);
  static const _projectionScale = 75.0;
  static const _unitScale = 1.0;
  static const _labelFontSize = 11.0;
  static const _displayPrecision = 2;

  @override
  State<PerspDemo> createState() => _PerspDemoState();
}

class _PerspDemoState extends State<PerspDemo> {
  // Pre-rotation angles.
  double _preXw = PerspDemo._defaultPreXw;
  double _preYw = PerspDemo._defaultPreYw;
  double _preZw = PerspDemo._defaultPreZw;
  double _preXy = PerspDemo._defaultPreXy;
  double _preXz = PerspDemo._defaultPreXz;
  double _preYz = PerspDemo._defaultPreYz;

  // Post-rotation angles.
  double _postXw = PerspDemo._defaultPostXw;
  double _postYw = PerspDemo._defaultPostYw;
  double _postZw = PerspDemo._defaultPostZw;

  // Perspective distance.
  double _distance = PerspDemo._defaultDistance;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(PerspDemo.title)),
    body: Column(
      children: [
        Expanded(
          child: Container(
            color: PerspDemo._backgroundColor,
            child: LayoutBuilder(
              builder: (context, constraints) => CustomPaint(
                size: Size(constraints.maxWidth, constraints.maxHeight),
                painter: _PerspHypercubePainter(
                  preXw: _preXw,
                  preYw: _preYw,
                  preZw: _preZw,
                  preXy: _preXy,
                  preXz: _preXz,
                  preYz: _preYz,
                  postXw: _postXw,
                  postYw: _postYw,
                  postZw: _postZw,
                  distance: _distance,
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
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Column(
      children: [
        _buildPreRotationRow1(),
        _buildPreRotationRow2(),
        _buildPostRotationRow(),
        _buildDistanceRow(),
      ],
    ),
  );

  Widget _buildPreRotationRow1() => Row(
    children: [
      Expanded(
        child: SliderControl(
          label: 'Pre XW',
          value: _preXw,
          min: PerspDemo._rotationMin,
          max: PerspDemo._rotationMax,
          divisions: PerspDemo._rotationDivisions,
          displayValue: _preXw.toStringAsFixed(PerspDemo._displayPrecision),
          labelFontSize: PerspDemo._labelFontSize,
          onChanged: (v) => setState(() => _preXw = v),
        ),
      ),
      Expanded(
        child: SliderControl(
          label: 'Pre YW',
          value: _preYw,
          min: PerspDemo._rotationMin,
          max: PerspDemo._rotationMax,
          divisions: PerspDemo._rotationDivisions,
          displayValue: _preYw.toStringAsFixed(PerspDemo._displayPrecision),
          labelFontSize: PerspDemo._labelFontSize,
          onChanged: (v) => setState(() => _preYw = v),
        ),
      ),
      Expanded(
        child: SliderControl(
          label: 'Pre ZW',
          value: _preZw,
          min: PerspDemo._rotationMin,
          max: PerspDemo._rotationMax,
          divisions: PerspDemo._rotationDivisions,
          displayValue: _preZw.toStringAsFixed(PerspDemo._displayPrecision),
          labelFontSize: PerspDemo._labelFontSize,
          onChanged: (v) => setState(() => _preZw = v),
        ),
      ),
    ],
  );

  Widget _buildPreRotationRow2() => Row(
    children: [
      Expanded(
        child: SliderControl(
          label: 'Pre XY',
          value: _preXy,
          min: PerspDemo._rotationMin,
          max: PerspDemo._rotationMax,
          divisions: PerspDemo._rotationDivisions,
          displayValue: _preXy.toStringAsFixed(PerspDemo._displayPrecision),
          labelFontSize: PerspDemo._labelFontSize,
          onChanged: (v) => setState(() => _preXy = v),
        ),
      ),
      Expanded(
        child: SliderControl(
          label: 'Pre XZ',
          value: _preXz,
          min: PerspDemo._rotationMin,
          max: PerspDemo._rotationMax,
          divisions: PerspDemo._rotationDivisions,
          displayValue: _preXz.toStringAsFixed(PerspDemo._displayPrecision),
          labelFontSize: PerspDemo._labelFontSize,
          onChanged: (v) => setState(() => _preXz = v),
        ),
      ),
      Expanded(
        child: SliderControl(
          label: 'Pre YZ',
          value: _preYz,
          min: PerspDemo._rotationMin,
          max: PerspDemo._rotationMax,
          divisions: PerspDemo._rotationDivisions,
          displayValue: _preYz.toStringAsFixed(PerspDemo._displayPrecision),
          labelFontSize: PerspDemo._labelFontSize,
          onChanged: (v) => setState(() => _preYz = v),
        ),
      ),
    ],
  );

  Widget _buildPostRotationRow() => Row(
    children: [
      Expanded(
        child: SliderControl(
          label: 'Post XW',
          value: _postXw,
          min: PerspDemo._rotationMin,
          max: PerspDemo._rotationMax,
          divisions: PerspDemo._rotationDivisions,
          displayValue: _postXw.toStringAsFixed(PerspDemo._displayPrecision),
          labelFontSize: PerspDemo._labelFontSize,
          onChanged: (v) => setState(() => _postXw = v),
        ),
      ),
      Expanded(
        child: SliderControl(
          label: 'Post YW',
          value: _postYw,
          min: PerspDemo._rotationMin,
          max: PerspDemo._rotationMax,
          divisions: PerspDemo._rotationDivisions,
          displayValue: _postYw.toStringAsFixed(PerspDemo._displayPrecision),
          labelFontSize: PerspDemo._labelFontSize,
          onChanged: (v) => setState(() => _postYw = v),
        ),
      ),
      Expanded(
        child: SliderControl(
          label: 'Post ZW',
          value: _postZw,
          min: PerspDemo._rotationMin,
          max: PerspDemo._rotationMax,
          divisions: PerspDemo._rotationDivisions,
          displayValue: _postZw.toStringAsFixed(PerspDemo._displayPrecision),
          labelFontSize: PerspDemo._labelFontSize,
          onChanged: (v) => setState(() => _postZw = v),
        ),
      ),
    ],
  );

  Widget _buildDistanceRow() => SliderControl(
    label: 'Distance (D)',
    value: _distance,
    min: PerspDemo._distanceMin,
    max: PerspDemo._distanceMax,
    divisions: PerspDemo._distanceDivisions,
    displayValue: _distance.toStringAsFixed(PerspDemo._displayPrecision),
    labelFontSize: PerspDemo._labelFontSize,
    onChanged: (v) => setState(() => _distance = v),
  );
}

// ---------------------------------------------------------------------------
// Hypercube geometry builder
// ---------------------------------------------------------------------------

/// Builds the 4D hypercube (tesseract) as a list of [Segment4D] edges.
///
/// A hypercube has 16 vertices (all combinations of -1/+1 in four dimensions)
/// and 32 edges (each vertex connects to 4 neighbours that differ in exactly
/// one coordinate).
List<Segment4D> _buildHypercubeSegments() {
  final segments = <Segment4D>[];
  for (final x in [-1.0, 1.0]) {
    for (final y in [-1.0, 1.0]) {
      for (final z in [-1.0, 1.0]) {
        for (final w in [-1.0, 1.0]) {
          if (x == -1) segments.add(Segment4D(x, y, z, w, 1, y, z, w));
          if (y == -1) segments.add(Segment4D(x, y, z, w, x, 1, z, w));
          if (z == -1) segments.add(Segment4D(x, y, z, w, x, y, 1, w));
          if (w == -1) segments.add(Segment4D(x, y, z, w, x, y, z, 1));
        }
      }
    }
  }
  return segments;
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _PerspHypercubePainter extends CustomPainter {
  final double preXw;
  final double preYw;
  final double preZw;
  final double preXy;
  final double preXz;
  final double preYz;
  final double postXw;
  final double postYw;
  final double postZw;
  final double distance;

  const _PerspHypercubePainter({
    required this.preXw,
    required this.preYw,
    required this.preZw,
    required this.preXy,
    required this.preXz,
    required this.preYz,
    required this.postXw,
    required this.postYw,
    required this.postZw,
    required this.distance,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final segments = _buildHypercubeSegments();

    // Build the combined transformation matrix following the VB6 order:
    //   PreRotations * Perspective * PostRotations * Scale * Translate
    //
    // Pre-rotations: XW, YW, ZW, XY, XZ, YZ
    final mPreXw = Matrix5x5.rotateXW(preXw);
    final mPreYw = Matrix5x5.rotateYW(preYw);
    final mPreZw = Matrix5x5.rotateZW(preZw);
    final mPreXy = Matrix5x5.rotateXY(preXy);
    final mPreXz = Matrix5x5.rotateXZ(preXz);
    final mPreYz = Matrix5x5.rotateYZ(preYz);

    // Perspective projection along W.
    final mPersp = Matrix5x5.perspectiveW(distance);

    // Post-rotations: XW, YW, ZW
    final mPostXw = Matrix5x5.rotateXW(postXw);
    final mPostYw = Matrix5x5.rotateYW(postYw);
    final mPostZw = Matrix5x5.rotateZW(postZw);

    // Scale and translate to screen. Y is negated so positive Y points up.
    final mScale = Matrix5x5.scale(
      PerspDemo._projectionScale,
      -PerspDemo._projectionScale,
      PerspDemo._unitScale,
      PerspDemo._unitScale,
    );
    final mTranslate = Matrix5x5.translate(
      size.width / 2,
      size.height / 2,
      0,
      0,
    );

    // Compose in the same order as VB6 DrawData:
    // M12 = XW * YW
    // M34 = ZW * XY
    // M56 = XZ * YZ
    // M78 = P * PostXW  (full multiply because P has perspective column)
    // M1_4 = M12 * M34
    // M5_8 = M56 * M78  (full multiply)
    // M1_8 = M1_4 * M5_8  (full multiply)
    // M910 = PostYW * PostZW
    // M1112 = Scale * Translate
    // M9_12 = M910 * M1112
    // M_All = M1_8 * M9_12  (full multiply)
    //
    // Since Matrix5x5.operator* always does full 5x5 multiply, this matches
    // the VB6 m4MatMultiplyFull calls.
    final m12 = mPreXw * mPreYw;
    final m34 = mPreZw * mPreXy;
    final m56 = mPreXz * mPreYz;
    final m78 = mPersp * mPostXw;
    final m14 = m12 * m34;
    final m58 = m56 * m78;
    final m18 = m14 * m58;
    final m910 = mPostYw * mPostZw;
    final m1112 = mScale * mTranslate;
    final m912 = m910 * m1112;
    final combined = m18 * m912;

    // Project all segments and draw.
    final projected = projectSegments4D(segments, combined);

    final paint = Paint()
      ..color = PerspDemo._lineColor
      ..strokeWidth = PerspDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    for (final s in projected) {
      canvas.drawLine(
        Offset(s.x1, s.y1),
        Offset(s.x2, s.y2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PerspHypercubePainter oldDelegate) =>
      oldDelegate.preXw != preXw ||
      oldDelegate.preYw != preYw ||
      oldDelegate.preZw != preZw ||
      oldDelegate.preXy != preXy ||
      oldDelegate.preXz != preXz ||
      oldDelegate.preYz != preYz ||
      oldDelegate.postXw != postXw ||
      oldDelegate.postYw != postYw ||
      oldDelegate.postZw != postZw ||
      oldDelegate.distance != distance;
}
