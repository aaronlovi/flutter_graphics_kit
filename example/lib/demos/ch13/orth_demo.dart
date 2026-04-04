import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch13/Orth.frm — displays a 3D wireframe L-shaped
/// solid from four viewpoints: perspective, top, front, and side using
/// orthographic projections.
class OrthDemo extends StatelessWidget {
  static const title = 'Chapter 13: 3D Graphics - Orthographic Projections';

  static const _panelSpacing = 4.0;
  static const _labelFontSize = 13.0;
  static const _strokeWidth = 1.5;
  static const _lineColor = Color(0xFF000000);
  static const _panelBackground = Color(0xFFFFFFFF);
  static const _panelBorderColor = Color(0xFF999999);
  static const _panelBorderWidth = 1.0;

  // Eye position in spherical coordinates for the perspective view.
  static const _eyeR = 3.0;
  static const _eyeThetaFraction = 0.37;
  static const _eyePhiFraction = 0.1;

  // Fit margin fraction — padding around the wireframe within each panel.
  static const _fitMarginFraction = 0.1;

  const OrthDemo({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(title)),
    body: Padding(
      padding: const EdgeInsets.all(8.0),
      child: _buildGrid(),
    ),
  );

  Widget _buildGrid() {
    final segments = _createSegments();
    final perspectiveMatrix = Matrix4x4.project(
      r: _eyeR,
      phi: pi * _eyePhiFraction,
      theta: pi * _eyeThetaFraction,
    );

    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _buildPanel('Top', segments, Matrix4x4.orthoTop()),
              ),
              const SizedBox(width: _panelSpacing),
              Expanded(
                child: _buildPanel('Side', segments, Matrix4x4.orthoSide()),
              ),
            ],
          ),
        ),
        const SizedBox(height: _panelSpacing),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _buildPanel('Front', segments, Matrix4x4.orthoFront()),
              ),
              const SizedBox(width: _panelSpacing),
              Expanded(
                child: _buildPanel(
                  'Perspective',
                  segments,
                  perspectiveMatrix,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPanel(
    String label,
    List<_Segment3D> segments,
    Matrix4x4 matrix,
  ) {
    final projected = _projectSegments(segments, matrix);
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: _labelFontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: _panelBackground,
              border: Border.all(
                color: _panelBorderColor,
                width: _panelBorderWidth,
              ),
            ),
            child: CustomPaint(
              painter: _WireframePainter(
                projected: projected,
                color: _lineColor,
                strokeWidth: _strokeWidth,
                marginFraction: _fitMarginFraction,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3D segment data
// ---------------------------------------------------------------------------

class _Segment3D {
  final double x1, y1, z1;
  final double x2, y2, z2;

  const _Segment3D(this.x1, this.y1, this.z1, this.x2, this.y2, this.z2);
}

class _Segment2D {
  final double x1, y1;
  final double x2, y2;

  const _Segment2D(this.x1, this.y1, this.x2, this.y2);
}

/// Creates the L-shaped 3D wireframe object from the VB6 source.
List<_Segment3D> _createSegments() => const [
  // Face 1 (XY plane, z=0) — L-shaped profile.
  _Segment3D(2, 0, 0, 2, 1, 0),
  _Segment3D(2, 1, 0, 1, 1, 0),
  _Segment3D(1, 1, 0, 1, 2, 0),
  _Segment3D(1, 2, 0, 0, 2, 0),

  // Face 2 (YZ plane, x=0) — L-shaped profile.
  _Segment3D(0, 0, 2, 0, 1, 2),
  _Segment3D(0, 1, 2, 0, 1, 1),
  _Segment3D(0, 1, 1, 0, 2, 1),
  _Segment3D(0, 2, 1, 0, 2, 0),

  // Face 3 (XZ plane, y=0) — L-shaped profile.
  _Segment3D(2, 0, 0, 2, 0, 1),
  _Segment3D(2, 0, 1, 1, 0, 1),
  _Segment3D(1, 0, 1, 1, 0, 2),
  _Segment3D(1, 0, 2, 0, 0, 2),

  // Interior edges connecting the three faces.
  _Segment3D(0, 1, 1, 2, 1, 1),
  _Segment3D(1, 0, 1, 1, 2, 1),
  _Segment3D(1, 1, 0, 1, 1, 2),
  _Segment3D(2, 1, 0, 2, 1, 1),
  _Segment3D(2, 1, 1, 2, 0, 1),
  _Segment3D(0, 2, 1, 1, 2, 1),
  _Segment3D(1, 2, 1, 1, 2, 0),
  _Segment3D(0, 1, 2, 1, 1, 2),
  _Segment3D(1, 1, 2, 1, 0, 2),
];

// ---------------------------------------------------------------------------
// Projection of 3D segments to 2D
// ---------------------------------------------------------------------------

List<_Segment2D> _projectSegments(
  List<_Segment3D> segments,
  Matrix4x4 matrix,
) => segments.map((s) {
  final (x1, y1) = matrix.apply(s.x1, s.y1, s.z1);
  final (x2, y2) = matrix.apply(s.x2, s.y2, s.z2);
  return _Segment2D(x1, y1, x2, y2);
}).toList();

// ---------------------------------------------------------------------------
// CustomPainter
// ---------------------------------------------------------------------------

class _WireframePainter extends CustomPainter {
  final List<_Segment2D> projected;
  final Color color;
  final double strokeWidth;
  final double marginFraction;

  const _WireframePainter({
    required this.projected,
    required this.color,
    required this.strokeWidth,
    required this.marginFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (projected.isEmpty) return;

    // Find bounding box of projected segments.
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final s in projected) {
      minX = min(minX, min(s.x1, s.x2));
      minY = min(minY, min(s.y1, s.y2));
      maxX = max(maxX, max(s.x1, s.x2));
      maxY = max(maxY, max(s.y1, s.y2));
    }

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;
    if (dataWidth == 0 && dataHeight == 0) return;

    // Compute uniform scale to fit data into the panel with margin.
    final margin = min(size.width, size.height) * marginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataWidth == 0)
        ? availH / dataHeight
        : (dataHeight == 0)
            ? availW / dataWidth
            : min(availW / dataWidth, availH / dataHeight);

    // Centre the data.
    final offsetX = (size.width - dataWidth * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataHeight * scale) / 2 - minY * scale;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    for (final s in projected) {
      // Flip Y so positive Y points up (matching VB6 coordinate system).
      canvas.drawLine(
        Offset(
          s.x1 * scale + offsetX,
          size.height - (s.y1 * scale + offsetY),
        ),
        Offset(
          s.x2 * scale + offsetX,
          size.height - (s.y2 * scale + offsetY),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WireframePainter oldDelegate) =>
      oldDelegate.projected != projected ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
