import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch14/Fractal.frm — fractal terrain surface generated
/// via recursive midpoint displacement, rendered with perspective projection and
/// optional hidden-surface removal using a back-to-front painter's algorithm.
class FractalDemo extends StatefulWidget {
  const FractalDemo({super.key});

  static const _title = 'Chapter 14: Surfaces - Fractal Terrain';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _keyZoomStep = 1.0;
  static const _dragSensitivity = 0.005;

  // --- Grid geometry ---
  static const _gridXMin = -5.0;
  static const _gridZMin = -5.0;
  static const _gridDx = 1.0;
  static const _gridDz = 1.0;
  static const _gridNumX = 10;
  static const _gridNumZ = 10;

  // --- Surface function constants ---
  static const _mountainAmplitude = 2.0;
  static const _mountainPeakOffset = 0.5;
  static const _mountainSecondaryDrop = 0.5;
  static const _hillScaleFactor = 0.75;
  static const _hillFalloffZ = 3.0;
  static const _ridgePeriod = 10.0;
  static const _ridgeAmplitude = 2.0;
  static const _ridgeFalloffRange = 5.0;
  static const _ridgeRandomScale = 0.5;
  static const _peakedSinAmplitude = 0.25;
  static const _peakedSinFrequency = 2.0;
  static const _valleyFloor = -1.0;
  static const _valleyFlattenRange = 0.25;
  static const _valleyFlattenFactor = 0.25;
  static const _hillSphereRadiusDxCount = 3.0;

  // --- Default parameters ---
  static const _defaultLevel = 3;
  static const _defaultDy = 0.25;
  static const _minLevel = 0;
  static const _maxLevel = 5;
  static const _minDy = 0.0;
  static const _maxDy = 1.0;
  static const _dyDivisions = 20;

  // --- Drawing constants ---
  static const _strokeWidth = 0.8;
  static const _fillColor = Color(0xFFFFFFFF);
  static const _strokeColor = Color(0xFF000000);
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  // --- Projection scale and translate (VB6 values) ---
  static const _projScaleX = 35.0;
  static const _projScaleY = -35.0;
  static const _projTranslateX = 230.0;
  static const _projTranslateY = 175.0;

  @override
  State<FractalDemo> createState() => _FractalDemoState();
}

enum _SurfaceType {
  mountain('Mountain'),
  hill('Hill'),
  ridge('Ridge'),
  peakedRidge('Peaked Ridge'),
  ruggedRidge('Rugged Ridge'),
  random('Random'),
  valley('Valley');

  const _SurfaceType(this.label);
  final String label;
}

class _FractalDemoState extends State<FractalDemo> {
  double _eyeR = FractalDemo._defaultEyeR;
  double _eyeTheta = FractalDemo._defaultEyeTheta;
  double _eyePhi = FractalDemo._defaultEyePhi;
  _SurfaceType _surfaceType = _SurfaceType.mountain;
  int _level = FractalDemo._defaultLevel;
  double _dy = FractalDemo._defaultDy;
  bool _removeHidden = true;

  // Grid data: list of rows, each row is list of (x, y, z).
  List<List<(double, double, double)>> _grid = [];

  // Projected quads for painting (back-to-front order).
  List<List<Offset>> _projectedQuads = [];

  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _generateAndProject();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(FractalDemo._title)),
    body: Row(
      children: [
        SizedBox(
          width: FractalDemo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  // ---------------------------------------------------------------------------
  // Private build methods
  // ---------------------------------------------------------------------------

  Widget _buildControlPanel() => SingleChildScrollView(
    padding: const EdgeInsets.all(8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          title: const Text('Remove Hidden'),
          value: _removeHidden,
          dense: true,
          contentPadding: EdgeInsets.zero,
          onChanged: (v) {
            setState(() => _removeHidden = v ?? true);
            _generateAndProject();
          },
        ),
        SliderControl(
          label: 'Level',
          value: _level.toDouble(),
          min: FractalDemo._minLevel.toDouble(),
          max: FractalDemo._maxLevel.toDouble(),
          divisions: FractalDemo._maxLevel - FractalDemo._minLevel,
          displayValue: '$_level',
          onChanged: (v) {
            setState(() => _level = v.round());
            _generateAndProject();
          },
        ),
        SliderControl(
          label: 'Dy',
          value: _dy,
          min: FractalDemo._minDy,
          max: FractalDemo._maxDy,
          divisions: FractalDemo._dyDivisions,
          displayValue: _dy.toStringAsFixed(2),
          onChanged: (v) {
            setState(() => _dy = v);
            _generateAndProject();
          },
        ),
        const SizedBox(height: 8),
        CompactRadioGroup<_SurfaceType>(
          label: 'Surface',
          value: _surfaceType,
          items: _SurfaceType.values,
          nameOf: (s) => s.label,
          onChanged: (s) {
            setState(() => _surfaceType = s);
            _generateAndProject();
          },
        ),
        const SizedBox(height: 16),
        Text(
          'Arrow keys: rotate\n+/-: zoom',
          style: TextStyle(
            fontSize: FractalDemo._hintFontSize,
            color: FractalDemo._hintColor,
          ),
        ),
      ],
    ),
  );

  Widget _buildCanvas() => Focus(
    focusNode: _focusNode,
    autofocus: true,
    onKeyEvent: _handleKeyEvent,
    child: GestureDetector(
      onPanUpdate: _handleDrag,
      child: CustomPaint(
        painter: _FractalTerrainPainter(
          quads: _projectedQuads,
          removeHidden: _removeHidden,
          fillColor: FractalDemo._fillColor,
          strokeColor: FractalDemo._strokeColor,
          strokeWidth: FractalDemo._strokeWidth,
        ),
        size: Size.infinite,
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Event handlers
  // ---------------------------------------------------------------------------

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    var handled = true;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        _eyeTheta -= FractalDemo._keyRotateStep;
      case LogicalKeyboardKey.arrowRight:
        _eyeTheta += FractalDemo._keyRotateStep;
      case LogicalKeyboardKey.arrowUp:
        _eyePhi -= FractalDemo._keyRotateStep;
      case LogicalKeyboardKey.arrowDown:
        _eyePhi += FractalDemo._keyRotateStep;
      case LogicalKeyboardKey.equal || LogicalKeyboardKey.numpadAdd:
        _eyeR += FractalDemo._keyZoomStep;
      case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
        _eyeR -= FractalDemo._keyZoomStep;
      default:
        handled = false;
    }

    if (handled) {
      _projectGrid();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handleDrag(DragUpdateDetails details) {
    _eyeTheta += details.delta.dx * FractalDemo._dragSensitivity;
    _eyePhi -= details.delta.dy * FractalDemo._dragSensitivity;
    _projectGrid();
    setState(() {});
  }

  // ---------------------------------------------------------------------------
  // Surface generation
  // ---------------------------------------------------------------------------

  void _generateAndProject() {
    _createSurfaceGrid();
    _applyFractalSubdivision();
    if (_surfaceType == _SurfaceType.valley) {
      _flattenGrid(
        FractalDemo._valleyFloor,
        FractalDemo._valleyFlattenRange,
        FractalDemo._valleyFlattenFactor,
      );
    }
    _projectGrid();
  }

  /// Build the base grid with Y values from the selected surface function.
  void _createSurfaceGrid() {
    final numX = FractalDemo._gridNumX;
    final numZ = FractalDemo._gridNumZ;

    // Compute sphere radius for hill surface (VB6: SphereRadius = (Xmin + 3*Dx)^2).
    final offset = FractalDemo._gridXMin +
        FractalDemo._hillSphereRadiusDxCount * FractalDemo._gridDx;
    final sphereRadius = offset * offset;

    _grid = List.generate(numX, (i) {
      final x = FractalDemo._gridXMin + i * FractalDemo._gridDx;
      return List.generate(numZ, (j) {
        final z = FractalDemo._gridZMin + j * FractalDemo._gridDz;
        final y = _yValue(x, z, sphereRadius);
        return (x, y, z);
      });
    });
  }

  double _yValue(double x, double z, double sphereRadius) {
    switch (_surfaceType) {
      case _SurfaceType.mountain:
        return _mountainY(x, z);
      case _SurfaceType.hill:
        return _hillY(x, z, sphereRadius);
      case _SurfaceType.ridge:
        return _ridgeY(z);
      case _SurfaceType.peakedRidge:
        return _peakedRidgeY(x, z);
      case _SurfaceType.ruggedRidge:
        return _ruggedRidgeY(z);
      case _SurfaceType.random:
        return rng.nextDouble();
      case _SurfaceType.valley:
        return _valleyY(x, z);
    }
  }

  double _mountainY(double x, double z) {
    final x1 = x + FractalDemo._mountainPeakOffset;
    var d = FractalDemo._ridgeAmplitude *
        (FractalDemo._mountainAmplitude - sqrt(x1 * x1 + z * z));
    final x2 = x - FractalDemo._mountainPeakOffset;
    final d2 = FractalDemo._ridgeAmplitude *
            (FractalDemo._mountainAmplitude - sqrt(x2 * x2 + z * z)) -
        FractalDemo._mountainSecondaryDrop;
    if (d < d2) d = d2;
    if (d < -FractalDemo._mountainAmplitude) d = -FractalDemo._mountainAmplitude;
    return d;
  }

  double _hillY(double x, double z, double sphereRadius) {
    final d = x * x + z * z;
    if (d >= sphereRadius) return 0;
    if (z < 0) return FractalDemo._hillScaleFactor * sqrt(sphereRadius - d);
    return FractalDemo._hillScaleFactor *
        sqrt(sphereRadius - d) *
        (FractalDemo._hillFalloffZ - z) /
        FractalDemo._hillFalloffZ;
  }

  double _ridgeY(double z) =>
      FractalDemo._ridgeAmplitude *
          cos(2 * pi / FractalDemo._ridgePeriod * z) *
          (FractalDemo._ridgeFalloffRange - z.abs()) /
          FractalDemo._ridgeFalloffRange +
      FractalDemo._ridgeRandomScale * rng.nextDouble();

  double _peakedRidgeY(double x, double z) =>
      FractalDemo._ridgeAmplitude *
          cos(2 * pi / FractalDemo._ridgePeriod * z) *
          (FractalDemo._ridgeFalloffRange - z.abs()) /
          FractalDemo._ridgeFalloffRange +
      FractalDemo._peakedSinAmplitude * sin(FractalDemo._peakedSinFrequency * x) +
      FractalDemo._peakedSinAmplitude * sin(x) +
      FractalDemo._ridgeRandomScale * rng.nextDouble();

  double _ruggedRidgeY(double z) =>
      FractalDemo._ridgeAmplitude *
          cos(2 * pi / FractalDemo._ridgePeriod * z) *
          (FractalDemo._ridgeFalloffRange - z.abs()) /
          FractalDemo._ridgeFalloffRange +
      rng.nextDouble();

  double _valleyY(double x, double z) {
    var y = -FractalDemo._ridgeAmplitude *
            cos(2 * pi / FractalDemo._ridgePeriod * z) *
            (FractalDemo._ridgeFalloffRange - z.abs()) /
            FractalDemo._ridgeFalloffRange +
        FractalDemo._peakedSinAmplitude * sin(FractalDemo._peakedSinFrequency * x) +
        FractalDemo._peakedSinAmplitude * sin(x) +
        FractalDemo._ridgeRandomScale * rng.nextDouble();
    if (y < FractalDemo._valleyFloor) y = FractalDemo._valleyFloor;
    return y;
  }

  // ---------------------------------------------------------------------------
  // Fractal subdivision (midpoint displacement)
  // ---------------------------------------------------------------------------

  void _applyFractalSubdivision() {
    final level = _level;
    if (level <= 0) return;

    final factor = 1 << level; // 2^level
    final oldGrid = _grid;
    final oldNumX = oldGrid.length;
    final oldNumZ = oldGrid[0].length;
    final newNumX = (oldNumX - 1) * factor + 1;
    final newNumZ = (oldNumZ - 1) * factor + 1;

    // Compute new spacing.
    final newDx = FractalDemo._gridDx / factor;
    final newDz = FractalDemo._gridDz / factor;

    // Initialize new grid with interpolated X/Z and Y=0.
    _grid = List.generate(newNumX, (i) {
      final x = FractalDemo._gridXMin + i * newDx;
      return List.generate(newNumZ, (j) {
        final z = FractalDemo._gridZMin + j * newDz;
        return (x, 0.0, z);
      });
    });

    // Copy old data to new positions.
    for (var i = 0; i < oldNumX; i++) {
      for (var j = 0; j < oldNumZ; j++) {
        final ni = i * factor;
        final nj = j * factor;
        _grid[ni][nj] = (
          _grid[ni][nj].$1,
          oldGrid[i][j].$2,
          _grid[ni][nj].$3,
        );
      }
    }

    // Subdivide each cell.
    for (var i = 0; i < oldNumX - 1; i++) {
      for (var j = 0; j < oldNumZ - 1; j++) {
        _subdivide(
          i * factor,
          (i + 1) * factor,
          j * factor,
          (j + 1) * factor,
          _dy,
        );
      }
    }
  }

  void _subdivide(int i1, int i2, int j1, int j2, double dy) {
    if (i2 - i1 <= 1 || j2 - j1 <= 1) return;

    final y11 = _grid[i1][j1].$2;
    final y12 = _grid[i1][j2].$2;
    final y21 = _grid[i2][j1].$2;
    final y22 = _grid[i2][j2].$2;

    final imid = (i1 + i2) ~/ 2;
    final jmid = (j1 + j2) ~/ 2;

    _setY(i1, jmid, (y11 + y12) / 2 + _randomDisplacement(dy));
    _setY(i2, jmid, (y21 + y22) / 2 + _randomDisplacement(dy));
    _setY(imid, j1, (y11 + y21) / 2 + _randomDisplacement(dy));
    _setY(imid, j2, (y12 + y22) / 2 + _randomDisplacement(dy));
    _setY(imid, jmid, (y11 + y12 + y21 + y22) / 4 + _randomDisplacement(dy));

    final halfDy = dy / 2;
    _subdivide(i1, imid, j1, jmid, halfDy);
    _subdivide(imid, i2, j1, jmid, halfDy);
    _subdivide(i1, imid, jmid, j2, halfDy);
    _subdivide(imid, i2, jmid, j2, halfDy);
  }

  double _randomDisplacement(double dy) => 2 * dy * rng.nextDouble() - dy;

  void _setY(int i, int j, double y) {
    final old = _grid[i][j];
    _grid[i][j] = (old.$1, y, old.$3);
  }

  void _flattenGrid(double targetY, double range, double smoothFactor) {
    for (var i = 0; i < _grid.length; i++) {
      for (var j = 0; j < _grid[i].length; j++) {
        final y = _grid[i][j].$2;
        final diff = y - targetY;
        if (diff.abs() < range) {
          _setY(i, j, targetY + smoothFactor * diff);
        }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Projection
  // ---------------------------------------------------------------------------

  void _projectGrid() {
    if (_grid.isEmpty) return;

    // Build projection: perspective from spherical coordinates.
    final projector = Matrix4x4.project(
      r: _eyeR,
      phi: _eyePhi,
      theta: _eyeTheta,
    );

    // Scale and translate to pixel coordinates (matching VB6).
    final scale = Matrix4x4.scale(
      FractalDemo._projScaleX,
      FractalDemo._projScaleY,
      1,
    );
    final translate = Matrix4x4.translate(
      FractalDemo._projTranslateX,
      FractalDemo._projTranslateY,
      0,
    );
    final combined = projector * scale * translate;

    final numX = _grid.length;
    final numZ = _grid[0].length;

    // Project all points.
    final projected = List.generate(
      numX,
      (i) => List.generate(numZ, (j) {
        final (x, y, z) = _grid[i][j];
        final (px, py) = combined.apply(x, y, z);
        return Offset(px, py);
      }),
    );

    // Build quads in back-to-front order for painter's algorithm.
    // The VB6 code draws i=1..NumX-1, j=1..NumZ-1 in order.
    _projectedQuads = [];
    for (var i = 0; i < numX - 1; i++) {
      for (var j = 0; j < numZ - 1; j++) {
        _projectedQuads.add([
          projected[i][j],
          projected[i + 1][j],
          projected[i + 1][j + 1],
          projected[i][j + 1],
        ]);
      }
    }
  }
}

// =============================================================================
// Custom painter
// =============================================================================

class _FractalTerrainPainter extends CustomPainter {
  final List<List<Offset>> quads;
  final bool removeHidden;
  final Color fillColor;
  final Color strokeColor;
  final double strokeWidth;

  const _FractalTerrainPainter({
    required this.quads,
    required this.removeHidden,
    required this.fillColor,
    required this.strokeColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (quads.isEmpty) return;

    final strokePaint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    for (final quad in quads) {
      final path = Path()
        ..moveTo(quad[0].dx, quad[0].dy)
        ..lineTo(quad[1].dx, quad[1].dy)
        ..lineTo(quad[2].dx, quad[2].dy)
        ..lineTo(quad[3].dx, quad[3].dy)
        ..close();

      if (removeHidden) {
        canvas.drawPath(path, fillPaint);
      }
      canvas.drawPath(path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FractalTerrainPainter oldDelegate) =>
      oldDelegate.quads != quads ||
      oldDelegate.removeHidden != removeHidden ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.strokeWidth != strokeWidth;
}
