import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch14/Altitude.frm — fractal terrain surface with
/// altitude-based coloring (green-to-red gradient per quad), perspective
/// projection, optional hidden-surface removal, and interactive camera via
/// arrow keys, +/-, and drag gestures.
class AltitudeDemo extends StatefulWidget {
  const AltitudeDemo({super.key});

  static const _title = 'Chapter 14: Surfaces - Altitude';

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

  // --- Color gradient (VB6: MinColor=vbGreen, MaxColor=vbRed) ---
  static const _minColor = Color(0xFF00FF00); // green
  static const _maxColor = Color(0xFFFF0000); // red

  // --- Drawing constants ---
  static const _strokeWidth = 0.8;
  static const _strokeColor = Color(0xFF000000);
  static const _controlPanelWidth = 200.0;
  static const _hintFontSize = 12.0;
  static const _hintColor = Color(0xFF666666);

  // --- Projection scale and translate (VB6 values) ---
  static const _projScaleX = 35.0;
  static const _projScaleY = -35.0;
  static const _projTranslateX = 230.0;
  static const _projTranslateY = 175.0;

  // --- Quad averaging divisor ---
  static const _quadCornerCount = 4.0;

  @override
  State<AltitudeDemo> createState() => _AltitudeDemoState();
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

/// Holds a projected quad and its average altitude for coloring.
class _ColoredQuad {
  final List<Offset> vertices;
  final double altitude;

  const _ColoredQuad(this.vertices, this.altitude);
}

class _AltitudeDemoState extends State<AltitudeDemo> {
  double _eyeR = AltitudeDemo._defaultEyeR;
  double _eyeTheta = AltitudeDemo._defaultEyeTheta;
  double _eyePhi = AltitudeDemo._defaultEyePhi;
  _SurfaceType _surfaceType = _SurfaceType.mountain;
  int _level = AltitudeDemo._defaultLevel;
  double _dy = AltitudeDemo._defaultDy;
  bool _removeHidden = true;

  // Grid data: list of rows, each row is list of (x, y, z).
  List<List<(double, double, double)>> _grid = [];

  // Projected quads with altitude data for coloring.
  List<_ColoredQuad> _projectedQuads = [];
  double _yMin = 0;
  double _yMax = 1;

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
    appBar: AppBar(title: const Text(AltitudeDemo._title)),
    body: Row(
      children: [
        SizedBox(
          width: AltitudeDemo._controlPanelWidth,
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
          min: AltitudeDemo._minLevel.toDouble(),
          max: AltitudeDemo._maxLevel.toDouble(),
          divisions: AltitudeDemo._maxLevel - AltitudeDemo._minLevel,
          displayValue: '$_level',
          onChanged: (v) {
            setState(() => _level = v.round());
            _generateAndProject();
          },
        ),
        SliderControl(
          label: 'Dy',
          value: _dy,
          min: AltitudeDemo._minDy,
          max: AltitudeDemo._maxDy,
          divisions: AltitudeDemo._dyDivisions,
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
            fontSize: AltitudeDemo._hintFontSize,
            color: AltitudeDemo._hintColor,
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
        painter: _AltitudeTerrainPainter(
          quads: _projectedQuads,
          removeHidden: _removeHidden,
          minColor: AltitudeDemo._minColor,
          maxColor: AltitudeDemo._maxColor,
          strokeColor: AltitudeDemo._strokeColor,
          strokeWidth: AltitudeDemo._strokeWidth,
          yMin: _yMin,
          yMax: _yMax,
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
        _eyeTheta -= AltitudeDemo._keyRotateStep;
      case LogicalKeyboardKey.arrowRight:
        _eyeTheta += AltitudeDemo._keyRotateStep;
      case LogicalKeyboardKey.arrowUp:
        _eyePhi -= AltitudeDemo._keyRotateStep;
      case LogicalKeyboardKey.arrowDown:
        _eyePhi += AltitudeDemo._keyRotateStep;
      case LogicalKeyboardKey.equal || LogicalKeyboardKey.numpadAdd:
        _eyeR += AltitudeDemo._keyZoomStep;
      case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
        _eyeR -= AltitudeDemo._keyZoomStep;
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
    _eyeTheta += details.delta.dx * AltitudeDemo._dragSensitivity;
    _eyePhi -= details.delta.dy * AltitudeDemo._dragSensitivity;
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
        AltitudeDemo._valleyFloor,
        AltitudeDemo._valleyFlattenRange,
        AltitudeDemo._valleyFlattenFactor,
      );
    }
    _computeYRange();
    _projectGrid();
  }

  /// Find min/max Y across the grid for color mapping.
  void _computeYRange() {
    if (_grid.isEmpty) return;
    var yMin = _grid[0][0].$2;
    var yMax = yMin;
    for (final row in _grid) {
      for (final (_, y, _) in row) {
        if (y < yMin) yMin = y;
        if (y > yMax) yMax = y;
      }
    }
    _yMin = yMin;
    _yMax = yMax;
  }

  /// Build the base grid with Y values from the selected surface function.
  void _createSurfaceGrid() {
    final numX = AltitudeDemo._gridNumX;
    final numZ = AltitudeDemo._gridNumZ;

    final offset = AltitudeDemo._gridXMin +
        AltitudeDemo._hillSphereRadiusDxCount * AltitudeDemo._gridDx;
    final sphereRadius = offset * offset;

    _grid = List.generate(numX, (i) {
      final x = AltitudeDemo._gridXMin + i * AltitudeDemo._gridDx;
      return List.generate(numZ, (j) {
        final z = AltitudeDemo._gridZMin + j * AltitudeDemo._gridDz;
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
    final x1 = x + AltitudeDemo._mountainPeakOffset;
    var d = AltitudeDemo._ridgeAmplitude *
        (AltitudeDemo._mountainAmplitude - sqrt(x1 * x1 + z * z));
    final x2 = x - AltitudeDemo._mountainPeakOffset;
    final d2 = AltitudeDemo._ridgeAmplitude *
            (AltitudeDemo._mountainAmplitude - sqrt(x2 * x2 + z * z)) -
        AltitudeDemo._mountainSecondaryDrop;
    if (d < d2) d = d2;
    if (d < -AltitudeDemo._mountainAmplitude) {
      d = -AltitudeDemo._mountainAmplitude;
    }
    return d;
  }

  double _hillY(double x, double z, double sphereRadius) {
    final d = x * x + z * z;
    if (d >= sphereRadius) return 0;
    if (z < 0) return AltitudeDemo._hillScaleFactor * sqrt(sphereRadius - d);
    return AltitudeDemo._hillScaleFactor *
        sqrt(sphereRadius - d) *
        (AltitudeDemo._hillFalloffZ - z) /
        AltitudeDemo._hillFalloffZ;
  }

  double _ridgeY(double z) =>
      AltitudeDemo._ridgeAmplitude *
          cos(2 * pi / AltitudeDemo._ridgePeriod * z) *
          (AltitudeDemo._ridgeFalloffRange - z.abs()) /
          AltitudeDemo._ridgeFalloffRange +
      AltitudeDemo._ridgeRandomScale * rng.nextDouble();

  double _peakedRidgeY(double x, double z) =>
      AltitudeDemo._ridgeAmplitude *
          cos(2 * pi / AltitudeDemo._ridgePeriod * z) *
          (AltitudeDemo._ridgeFalloffRange - z.abs()) /
          AltitudeDemo._ridgeFalloffRange +
      AltitudeDemo._peakedSinAmplitude *
          sin(AltitudeDemo._peakedSinFrequency * x) +
      AltitudeDemo._peakedSinAmplitude * sin(x) +
      AltitudeDemo._ridgeRandomScale * rng.nextDouble();

  double _ruggedRidgeY(double z) =>
      AltitudeDemo._ridgeAmplitude *
          cos(2 * pi / AltitudeDemo._ridgePeriod * z) *
          (AltitudeDemo._ridgeFalloffRange - z.abs()) /
          AltitudeDemo._ridgeFalloffRange +
      rng.nextDouble();

  double _valleyY(double x, double z) {
    var y = -AltitudeDemo._ridgeAmplitude *
            cos(2 * pi / AltitudeDemo._ridgePeriod * z) *
            (AltitudeDemo._ridgeFalloffRange - z.abs()) /
            AltitudeDemo._ridgeFalloffRange +
        AltitudeDemo._peakedSinAmplitude *
            sin(AltitudeDemo._peakedSinFrequency * x) +
        AltitudeDemo._peakedSinAmplitude * sin(x) +
        AltitudeDemo._ridgeRandomScale * rng.nextDouble();
    if (y < AltitudeDemo._valleyFloor) y = AltitudeDemo._valleyFloor;
    return y;
  }

  // ---------------------------------------------------------------------------
  // Fractal subdivision (midpoint displacement)
  // ---------------------------------------------------------------------------

  void _applyFractalSubdivision() {
    if (_level <= 0) return;

    final factor = 1 << _level;
    final oldGrid = _grid;
    final oldNumX = oldGrid.length;
    final oldNumZ = oldGrid[0].length;
    final newNumX = (oldNumX - 1) * factor + 1;
    final newNumZ = (oldNumZ - 1) * factor + 1;

    final newDx = AltitudeDemo._gridDx / factor;
    final newDz = AltitudeDemo._gridDz / factor;

    _grid = List.generate(newNumX, (i) {
      final x = AltitudeDemo._gridXMin + i * newDx;
      return List.generate(newNumZ, (j) {
        final z = AltitudeDemo._gridZMin + j * newDz;
        return (x, 0.0, z);
      });
    });

    for (var i = 0; i < oldNumX; i++) {
      for (var j = 0; j < oldNumZ; j++) {
        final ni = i * factor;
        final nj = j * factor;
        _grid[ni][nj] = (_grid[ni][nj].$1, oldGrid[i][j].$2, _grid[ni][nj].$3);
      }
    }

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

    final projector = Matrix4x4.project(
      r: _eyeR,
      phi: _eyePhi,
      theta: _eyeTheta,
    );

    final scale = Matrix4x4.scale(
      AltitudeDemo._projScaleX,
      AltitudeDemo._projScaleY,
      1,
    );
    final translate = Matrix4x4.translate(
      AltitudeDemo._projTranslateX,
      AltitudeDemo._projTranslateY,
      0,
    );
    final combined = projector * scale * translate;

    final numX = _grid.length;
    final numZ = _grid[0].length;

    final projected = List.generate(
      numX,
      (i) => List.generate(numZ, (j) {
        final (x, y, z) = _grid[i][j];
        final (px, py) = combined.apply(x, y, z);
        return Offset(px, py);
      }),
    );

    _projectedQuads = [];
    for (var i = 0; i < numX - 1; i++) {
      for (var j = 0; j < numZ - 1; j++) {
        final avgY = (_grid[i][j].$2 +
                _grid[i + 1][j].$2 +
                _grid[i + 1][j + 1].$2 +
                _grid[i][j + 1].$2) /
            AltitudeDemo._quadCornerCount;
        _projectedQuads.add(_ColoredQuad(
          [
            projected[i][j],
            projected[i + 1][j],
            projected[i + 1][j + 1],
            projected[i][j + 1],
          ],
          avgY,
        ));
      }
    }
  }
}

// =============================================================================
// Custom painter
// =============================================================================

class _AltitudeTerrainPainter extends CustomPainter {
  final List<_ColoredQuad> quads;
  final bool removeHidden;
  final Color minColor;
  final Color maxColor;
  final Color strokeColor;
  final double strokeWidth;
  final double yMin;
  final double yMax;

  const _AltitudeTerrainPainter({
    required this.quads,
    required this.removeHidden,
    required this.minColor,
    required this.maxColor,
    required this.strokeColor,
    required this.strokeWidth,
    required this.yMin,
    required this.yMax,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (quads.isEmpty) return;

    final strokePaint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final yRange = yMax - yMin;

    for (final quad in quads) {
      final path = Path()
        ..moveTo(quad.vertices[0].dx, quad.vertices[0].dy)
        ..lineTo(quad.vertices[1].dx, quad.vertices[1].dy)
        ..lineTo(quad.vertices[2].dx, quad.vertices[2].dy)
        ..lineTo(quad.vertices[3].dx, quad.vertices[3].dy)
        ..close();

      if (removeHidden) {
        final fillColor = _altitudeColor(quad.altitude, yRange);
        canvas.drawPath(path, Paint()..color = fillColor);
      }
      canvas.drawPath(path, strokePaint);
    }
  }

  Color _altitudeColor(double altitude, double yRange) {
    if (yRange <= 0) return minColor;

    final t = ((altitude - yMin) / yRange).clamp(0.0, 1.0);
    return Color.lerp(minColor, maxColor, t)!;
  }

  @override
  bool shouldRepaint(covariant _AltitudeTerrainPainter oldDelegate) =>
      oldDelegate.quads != quads ||
      oldDelegate.removeHidden != removeHidden ||
      oldDelegate.minColor != minColor ||
      oldDelegate.maxColor != maxColor ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.yMin != yMin ||
      oldDelegate.yMax != yMax;
}
