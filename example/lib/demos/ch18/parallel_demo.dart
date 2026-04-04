import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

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
  static const _displayPrecision = 2;

  // --- Drawing ---
  static const _strokeWidth = 1.5;
  static const _lineColor = Color(0xFF1565C0);
  static const _backgroundColor = Color(0xFFF5F5F5);
  // --- Projection scale (VB6 uses 75 pixels per unit) ---
  static const _projectionScale = 75.0;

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
                displayValue: _xwRot.toStringAsFixed(
                  ParallelDemo._displayPrecision,
                ),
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
                displayValue: _ywRot.toStringAsFixed(
                  ParallelDemo._displayPrecision,
                ),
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
                displayValue: _zwRot.toStringAsFixed(
                  ParallelDemo._displayPrecision,
                ),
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
                displayValue: _xyRot.toStringAsFixed(
                  ParallelDemo._displayPrecision,
                ),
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
                displayValue: _xzRot.toStringAsFixed(
                  ParallelDemo._displayPrecision,
                ),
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
                displayValue: _yzRot.toStringAsFixed(
                  ParallelDemo._displayPrecision,
                ),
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
    final segments = _buildHypercubeSegments();

    // Compose the combined transformation matrix:
    // XW * YW * ZW * XY * XZ * YZ * Scale * Translate
    final mXw = Matrix5x5.rotateXW(xwRot);
    final mYw = Matrix5x5.rotateYW(ywRot);
    final mZw = Matrix5x5.rotateZW(zwRot);
    final mXy = Matrix5x5.rotateXY(xyRot);
    final mXz = Matrix5x5.rotateXZ(xzRot);
    final mYz = Matrix5x5.rotateYZ(yzRot);
    final mScale = Matrix5x5.scale(
      ParallelDemo._projectionScale,
      -ParallelDemo._projectionScale,
      _unitScale,
      _unitScale,
    );
    final mTranslate = Matrix5x5.translate(
      size.width / 2,
      size.height / 2,
      0,
      0,
    );

    final m12 = mXw * mYw;
    final m34 = mZw * mXy;
    final m56 = mXz * mYz;
    final m78 = mScale * mTranslate;
    final m14 = m12 * m34;
    final m58 = m56 * m78;
    final combined = m14 * m58;

    // Project all segments using the library's projection helper.
    // For parallel projection (no perspective), applyFull still works
    // correctly — it just returns the affine result when h == 1.
    final projected = projectSegments4D(segments, combined);

    // Draw segments.
    final paint = Paint()
      ..color = ParallelDemo._lineColor
      ..strokeWidth = ParallelDemo._strokeWidth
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
  bool shouldRepaint(covariant _HypercubePainter oldDelegate) =>
      oldDelegate.xwRot != xwRot ||
      oldDelegate.ywRot != ywRot ||
      oldDelegate.zwRot != zwRot ||
      oldDelegate.xyRot != xyRot ||
      oldDelegate.xzRot != xzRot ||
      oldDelegate.yzRot != yzRot;
}
