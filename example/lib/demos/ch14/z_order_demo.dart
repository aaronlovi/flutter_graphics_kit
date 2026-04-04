import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/ZOrder.frm — 3D surface plotting with z-order
/// hidden surface removal. Draws a grid of quadrilateral facets back-to-front
/// so nearer surfaces occlude farther ones. Supports 14 mathematical surfaces
/// with interactive camera rotation via arrow keys and drag gestures.
class ZOrderDemo extends StatefulWidget {
  const ZOrderDemo({super.key});

  static const _title = 'Chapter 14: Surface Rendering - Z-Order';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;

  // --- Grid constants ---
  static const _gridMin = -5.0;
  static const _gridStep = 0.3;
  static const _gridCount = 33; // -2 * _gridMin / _gridStep ≈ 33.33

  // --- Drawing constants ---
  static const _wireframeStrokeWidth = 1.0;
  static const _controlPanelWidth = 180.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);
  static const _facetFillColor = Color(0xFFFFFFFF);
  static const _facetStrokeColor = Color(0xFF000000);

  @override
  State<ZOrderDemo> createState() => _ZOrderDemoState();
}

class _ZOrderDemoState extends State<ZOrderDemo> {
  final double _eyeR = ZOrderDemo._defaultEyeR;
  double _eyeTheta = ZOrderDemo._defaultEyeTheta;
  double _eyePhi = ZOrderDemo._defaultEyePhi;
  SurfaceType _surface = SurfaceType.splash;
  bool _removeHidden = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ZOrderDemo._title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  // ---------------------------------------------------------------------------
  // Controls
  // ---------------------------------------------------------------------------

  Widget _buildControlPanel() => SizedBox(
    width: ZOrderDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHiddenCheckbox(),
          const SizedBox(height: 8),
          CompactRadioGroup<SurfaceType>(
            label: 'Surface',
            value: _surface,
            items: SurfaceType.values,
            nameOf: (s) => s.label,
            onChanged: (s) => setState(() => _surface = s),
          ),
          const SizedBox(height: 12),
          _buildHint(),
        ],
      ),
    ),
  );

  Widget _buildHiddenCheckbox() => Row(
    children: [
      SizedBox(
        width: CompactRadioGroup.defaultIconSize,
        height: CompactRadioGroup.defaultIconSize,
        child: Checkbox(
          value: _removeHidden,
          onChanged: (v) => setState(() => _removeHidden = v ?? false),
        ),
      ),
      const SizedBox(width: 6),
      const Text(
        'Remove Hidden',
        style: TextStyle(fontSize: CompactRadioGroup.defaultItemFontSize),
      ),
    ],
  );

  Widget _buildHint() => const Text(
    'Arrow keys rotate.\nDrag to orbit.',
    style: TextStyle(
      fontSize: ZOrderDemo._hintFontSize,
      color: ZOrderDemo._hintColor,
    ),
  );

  // ---------------------------------------------------------------------------
  // Canvas
  // ---------------------------------------------------------------------------

  Widget _buildCanvas() => KeyInterceptor(
    keys: KeyInterceptor.arrowKeys,
    onKey: _handleKey,
    child: GestureDetector(
      onPanUpdate: _handleDrag,
      child: CustomPaint(
        painter: _ZOrderSurfacePainter(
          surface: _surface,
          eyeR: _eyeR,
          eyeTheta: _eyeTheta,
          eyePhi: _eyePhi,
          removeHidden: _removeHidden,
        ),
        size: Size.infinite,
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Interaction
  // ---------------------------------------------------------------------------

  void _handleKey(LogicalKeyboardKey key) {
    setState(() {
      if (key == LogicalKeyboardKey.arrowLeft) {
        _eyeTheta -= ZOrderDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _eyeTheta += ZOrderDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _eyePhi -= ZOrderDemo._keyRotateStep;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _eyePhi += ZOrderDemo._keyRotateStep;
      }
    });
  }

  void _handleDrag(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * ZOrderDemo._dragSensitivity;
      _eyePhi -= d.delta.dy * ZOrderDemo._dragSensitivity;
    });
  }
}

// =============================================================================
// Painter
// =============================================================================

class _ZOrderSurfacePainter extends CustomPainter {
  final SurfaceType surface;
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final bool removeHidden;

  static const _pixelScaleX = 35.0;
  static const _pixelScaleY = -35.0;
  static const _pixelTranslateX = 230.0;
  static const _pixelTranslateY = 175.0;
  static const _marginFraction = 0.05;

  const _ZOrderSurfacePainter({
    required this.surface,
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.removeHidden,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final grid = _buildGrid();
    final projected = _projectGrid(grid);
    _drawFacets(canvas, size, projected);
  }

  // ---------------------------------------------------------------------------
  // Grid generation
  // ---------------------------------------------------------------------------

  /// Builds a 2D array of (x, y, z) world-space grid points.
  List<List<(double, double, double)>> _buildGrid() {
    final grid = <List<(double, double, double)>>[];

    var x = ZOrderDemo._gridMin;
    for (var i = 0; i < ZOrderDemo._gridCount; i++) {
      final row = <(double, double, double)>[];
      var z = ZOrderDemo._gridMin;
      for (var j = 0; j < ZOrderDemo._gridCount; j++) {
        final y = _yValue(x, z);
        row.add((x, y, z));
        z += ZOrderDemo._gridStep;
      }
      grid.add(row);
      x += ZOrderDemo._gridStep;
    }
    return grid;
  }

  /// Evaluates the surface height Y for given (x, z) coordinates.
  double _yValue(double x, double z) =>
      evaluateSurface(surface, x, z);

  // ---------------------------------------------------------------------------
  // Projection
  // ---------------------------------------------------------------------------

  /// Projects all grid points to 2D screen coordinates.
  List<List<(double, double)>> _projectGrid(
    List<List<(double, double, double)>> grid,
  ) {
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );

    // Scale and translate to pixel space (matching VB6).
    final scaleM = Matrix4x4.scale(
      _pixelScaleX,
      _pixelScaleY,
      1,
    );
    final translateM = Matrix4x4.translate(
      _pixelTranslateX,
      _pixelTranslateY,
      0,
    );
    final combined = projector * scaleM * translateM;

    return grid
        .map((row) => row.map((p) => combined.apply(p.$1, p.$2, p.$3)).toList())
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Rendering
  // ---------------------------------------------------------------------------

  void _drawFacets(
    Canvas canvas,
    Size size,
    List<List<(double, double)>> projected,
  ) {
    if (projected.length < 2 || projected[0].length < 2) return;

    // Compute bounding box for auto-fit.
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final row in projected) {
      for (final (px, py) in row) {
        if (px.isFinite && py.isFinite) {
          minX = min(minX, px);
          minY = min(minY, py);
          maxX = max(maxX, px);
          maxY = max(maxY, py);
        }
      }
    }

    final dataW = maxX - minX;
    final dataH = maxY - minY;
    if (dataW == 0 && dataH == 0) return;

    final margin = min(size.width, size.height) * _marginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataW == 0)
        ? availH / dataH
        : (dataH == 0)
            ? availW / dataW
            : min(availW / dataW, availH / dataH);
    final offsetX = (size.width - dataW * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataH * scale) / 2 - minY * scale;

    Offset toScreen(double px, double py) =>
        Offset(px * scale + offsetX, py * scale + offsetY);

    final fillPaint = Paint()
      ..color = ZOrderDemo._facetFillColor
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = ZOrderDemo._facetStrokeColor
      ..strokeWidth = ZOrderDemo._wireframeStrokeWidth
      ..style = PaintingStyle.stroke;

    final rows = projected.length;
    final cols = projected[0].length;

    for (var i = 0; i < rows - 1; i++) {
      for (var j = 0; j < cols - 1; j++) {
        final p0 = toScreen(projected[i][j].$1, projected[i][j].$2);
        final p1 = toScreen(projected[i + 1][j].$1, projected[i + 1][j].$2);
        final p2 =
            toScreen(projected[i + 1][j + 1].$1, projected[i + 1][j + 1].$2);
        final p3 = toScreen(projected[i][j + 1].$1, projected[i][j + 1].$2);

        final path = Path()
          ..moveTo(p0.dx, p0.dy)
          ..lineTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy)
          ..close();

        if (removeHidden) {
          canvas.drawPath(path, fillPaint);
        }
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ZOrderSurfacePainter oldDelegate) =>
      oldDelegate.surface != surface ||
      oldDelegate.eyeR != eyeR ||
      oldDelegate.eyeTheta != eyeTheta ||
      oldDelegate.eyePhi != eyePhi ||
      oldDelegate.removeHidden != removeHidden;
}
