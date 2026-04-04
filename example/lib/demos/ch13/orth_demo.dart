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
    List<Segment3D> segments,
    Matrix4x4 matrix,
  ) {
    final projected = projectSegments(segments, matrix);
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
              painter: WireframePainter(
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

/// Creates the L-shaped 3D wireframe object from the VB6 source.
List<Segment3D> _createSegments() => const [
  // Face 1 (XY plane, z=0) — L-shaped profile.
  Segment3D(2, 0, 0, 2, 1, 0),
  Segment3D(2, 1, 0, 1, 1, 0),
  Segment3D(1, 1, 0, 1, 2, 0),
  Segment3D(1, 2, 0, 0, 2, 0),

  // Face 2 (YZ plane, x=0) — L-shaped profile.
  Segment3D(0, 0, 2, 0, 1, 2),
  Segment3D(0, 1, 2, 0, 1, 1),
  Segment3D(0, 1, 1, 0, 2, 1),
  Segment3D(0, 2, 1, 0, 2, 0),

  // Face 3 (XZ plane, y=0) — L-shaped profile.
  Segment3D(2, 0, 0, 2, 0, 1),
  Segment3D(2, 0, 1, 1, 0, 1),
  Segment3D(1, 0, 1, 1, 0, 2),
  Segment3D(1, 0, 2, 0, 0, 2),

  // Interior edges connecting the three faces.
  Segment3D(0, 1, 1, 2, 1, 1),
  Segment3D(1, 0, 1, 1, 2, 1),
  Segment3D(1, 1, 0, 1, 1, 2),
  Segment3D(2, 1, 0, 2, 1, 1),
  Segment3D(2, 1, 1, 2, 0, 1),
  Segment3D(0, 2, 1, 1, 2, 1),
  Segment3D(1, 2, 1, 1, 2, 0),
  Segment3D(0, 1, 2, 1, 1, 2),
  Segment3D(1, 1, 2, 1, 0, 2),
];
