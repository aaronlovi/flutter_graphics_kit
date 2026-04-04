import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/compact_radio_group.dart';

/// Replicates vb_reference/Ch14/HiLo.frm — 3D surface rendering with the
/// Hi-Lo hidden-surface removal algorithm. A grid of height values is projected
/// in perspective and drawn front-to-back, tracking per-column high/low pixel
/// bounds to clip lines that would be occluded by nearer geometry.
class HiLoDemo extends StatefulWidget {
  const HiLoDemo({super.key});

  static const _title = 'Chapter 14: Surfaces - Hi-Lo';

  // --- Eye / camera defaults ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.1;
  static const _keyRotateStep = pi / 20;
  static const _dragSensitivity = 0.005;
  static const _zoomStep = 1.0;

  // --- Grid geometry ---
  static const _gridMin = -5.0;
  static const _gridStep = 0.3;
  static const _gridCount = 34; // -2 * _gridMin / _gridStep ≈ 33.3

  // --- Surface function constants ---
  static const _splashAmplitude = 0.25;
  static const _splashFrequency = 3.0;
  static const _moundsPeriod = 2 * pi / 4;
  static const _bowlScale = 0.2;
  static const _bowlOffset = -5.0;
  static const _ridgesAmplitude1 = 1.0;
  static const _ridgesAmplitude2 = 2.0;
  static const _ridgesPeriod = 2 * pi / 16;
  static const _ridgesDampDiv = 3.0;
  static const _randomRidgesNoise = 0.25;
  static const _holesSingularityEpsilon = 0.1;
  static const _coneFactor = 2.0;
  static const _coneAmplitude = 2.0;
  static const _saddleDiv = 10.0;
  static const _monkeyScale = 1.5;
  static const _monkeyDiv = 50.0;
  static const _monkeyCubicDiv = 3.0;
  static const _hillHoleNumerator = -5.0;
  static const _canyonXFrequency = 1.5;
  static const _canyonZCubeDiv = 30.0;
  static const _pitOffset = -3.0;
  static const _pitQuadDiv = 10.0;
  static const _pitSinFrequency = 2.0;
  static const _pitSinAmplitudeDiv = 2.0;
  static const _volcanoThreshold = 9.0;
  static const _volcanoDiv = 10.0;

  // --- Projection / drawing ---
  static const _projScaleX = 35.0;
  static const _projScaleY = -35.0;
  static const _projTransX = 230.0;
  static const _projTransY = 175.0;
  static const _strokeWidth = 1.0;
  static const _controlPanelWidth = 180.0;
  static const _hintFontSize = 12.0;
  static const _checkboxFontSize = 13.0;
  static const _hintColor = Color(0xFF666666);

  @override
  State<HiLoDemo> createState() => _HiLoDemoState();
}

enum _SurfaceType {
  splash('Splash'),
  mounds('Mounds'),
  bowl('Bowl'),
  ridges('Ridges'),
  randomRidges('Randomized Ridges'),
  hemisphere('Hemisphere'),
  holes('Holes'),
  cone('Cone'),
  saddle('Saddle'),
  monkeySaddle('Monkey Saddle'),
  hillAndHole('Hill and Hole'),
  canyons('Canyons'),
  pit('Pit'),
  volcano('Volcano');

  const _SurfaceType(this.label);
  final String label;
}

class _HiLoDemoState extends State<HiLoDemo> {
  double _eyeR = HiLoDemo._defaultEyeR;
  double _eyeTheta = HiLoDemo._defaultEyeTheta;
  double _eyePhi = HiLoDemo._defaultEyePhi;
  _SurfaceType _surface = _SurfaceType.splash;
  bool _removeHidden = false;

  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(HiLoDemo._title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  // ---------------------------------------------------------------------------
  // Private build helpers
  // ---------------------------------------------------------------------------

  Widget _buildControlPanel() => SizedBox(
    width: HiLoDemo._controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHiddenCheckbox(),
          const SizedBox(height: 8),
          CompactRadioGroup<_SurfaceType>(
            label: 'Surface',
            value: _surface,
            items: _SurfaceType.values,
            nameOf: (s) => s.label,
            onChanged: (s) => setState(() => _surface = s),
          ),
          const SizedBox(height: 12),
          _buildHintText(),
        ],
      ),
    ),
  );

  Widget _buildHiddenCheckbox() => Row(
    children: [
      Checkbox(
        value: _removeHidden,
        onChanged: (v) => setState(() => _removeHidden = v ?? false),
      ),
      const Text('Remove Hidden', style: TextStyle(fontSize: HiLoDemo._checkboxFontSize)),
    ],
  );

  Widget _buildHintText() => const Text(
    'Arrow keys: rotate\n+/- keys: zoom',
    style: TextStyle(
      fontSize: HiLoDemo._hintFontSize,
      color: HiLoDemo._hintColor,
    ),
  );

  Widget _buildCanvas() => KeyboardListener(
    focusNode: _focusNode,
    autofocus: true,
    onKeyEvent: _onKeyEvent,
    child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      child: ClipRect(
        child: CustomPaint(
          painter: _HiLoPainter(
            eyeR: _eyeR,
            eyeTheta: _eyeTheta,
            eyePhi: _eyePhi,
            surface: _surface,
            removeHidden: _removeHidden,
          ),
          size: Size.infinite,
        ),
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Input handlers
  // ---------------------------------------------------------------------------

  void _onKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    setState(() {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
          _eyeTheta -= HiLoDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowRight:
          _eyeTheta += HiLoDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowUp:
          _eyePhi -= HiLoDemo._keyRotateStep;
        case LogicalKeyboardKey.arrowDown:
          _eyePhi += HiLoDemo._keyRotateStep;
        case LogicalKeyboardKey.equal || LogicalKeyboardKey.add ||
             LogicalKeyboardKey.numpadAdd:
          _eyeR += HiLoDemo._zoomStep;
        case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
          _eyeR -= HiLoDemo._zoomStep;
        default:
          return;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails d) {
    setState(() {
      _eyeTheta += d.delta.dx * HiLoDemo._dragSensitivity;
      _eyePhi -= d.delta.dy * HiLoDemo._dragSensitivity;
    });
  }
}

// =============================================================================
// Painter
// =============================================================================

class _HiLoPainter extends CustomPainter {
  final double eyeR;
  final double eyeTheta;
  final double eyePhi;
  final _SurfaceType surface;
  final bool removeHidden;

  // VB6: SphereRadius = (Xmin + 3 * Dx)^2 = (-5 + 0.9)^2 = 16.81
  static const _sphereRadiusSqr = 16.81;

  // Hash constants for deterministic pseudo-random in randomized ridges.
  static const _hashScaleX = 73.856;
  static const _hashScaleZ = 19.258;
  static const _hashMask = 0xFFFF;

  const _HiLoPainter({
    required this.eyeR,
    required this.eyeTheta,
    required this.eyePhi,
    required this.surface,
    required this.removeHidden,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Build the grid of 3D points.
    final numX = HiLoDemo._gridCount;
    final numZ = HiLoDemo._gridCount;
    final points = _buildGrid(numX, numZ);

    // Build the combined projection + scale + translate matrix.
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );
    final scaleM = Matrix4x4.scale(
      HiLoDemo._projScaleX,
      HiLoDemo._projScaleY,
      1,
    );
    final translateM = Matrix4x4.translate(
      HiLoDemo._projTransX,
      HiLoDemo._projTransY,
      0,
    );
    final combined = projector * scaleM * translateM;

    // Project all points to 2D.
    final projected = List.generate(
      numX,
      (i) => List.generate(numZ, (j) {
        final p = points[i][j];
        return combined.apply(p.$1, p.$2, p.$3);
      }),
    );

    // Auto-fit the projected points into the canvas.
    final (offsetX, offsetY, fitScale) = _computeFit(projected, numX, numZ, size);

    if (removeHidden) {
      _drawWithHiddenRemoval(canvas, projected, numX, numZ, offsetX, offsetY, fitScale);
    } else {
      _drawAllLines(canvas, projected, numX, numZ, offsetX, offsetY, fitScale);
    }
  }

  // ---------------------------------------------------------------------------
  // Grid construction
  // ---------------------------------------------------------------------------

  List<List<(double, double, double)>> _buildGrid(int numX, int numZ) {
    final grid = <List<(double, double, double)>>[];
    var x = HiLoDemo._gridMin;
    for (var i = 0; i < numX; i++) {
      final row = <(double, double, double)>[];
      var z = HiLoDemo._gridMin;
      for (var j = 0; j < numZ; j++) {
        row.add((x, _yValue(x, z), z));
        z += HiLoDemo._gridStep;
      }
      grid.add(row);
      x += HiLoDemo._gridStep;
    }
    return grid;
  }

  double _yValue(double x, double z) {
    switch (surface) {
      case _SurfaceType.splash:
        final d = sqrt(x * x + z * z);
        return HiLoDemo._splashAmplitude * cos(HiLoDemo._splashFrequency * d);

      case _SurfaceType.mounds:
        return HiLoDemo._splashAmplitude *
            (cos(HiLoDemo._moundsPeriod * x) + cos(HiLoDemo._moundsPeriod * z));

      case _SurfaceType.bowl:
        return HiLoDemo._bowlScale * (x * x + z * z) + HiLoDemo._bowlOffset;

      case _SurfaceType.ridges:
        return HiLoDemo._ridgesAmplitude1 * cos(HiLoDemo._ridgesPeriod * x) +
            HiLoDemo._ridgesAmplitude2 *
                cos(HiLoDemo._moundsPeriod * z) /
                (z.abs() / HiLoDemo._ridgesDampDiv + 1);

      case _SurfaceType.randomRidges:
        return HiLoDemo._ridgesAmplitude1 * cos(HiLoDemo._ridgesPeriod * x) +
            HiLoDemo._ridgesAmplitude2 *
                cos(HiLoDemo._moundsPeriod * z) /
                (z.abs() / HiLoDemo._ridgesDampDiv + 1) +
            HiLoDemo._randomRidgesNoise * _pseudoRandom(x, z);

      case _SurfaceType.hemisphere:
        final d = x * x + z * z;
        if (d >= _sphereRadiusSqr) return 0;
        return sqrt(_sphereRadiusSqr - d);

      case _SurfaceType.holes:
        final halfMin = HiLoDemo._gridMin / 2;
        final x1 = x + halfMin;
        final z1 = z + halfMin;
        final x2 = x - halfMin;
        final z2 = z - halfMin;
        return HiLoDemo._ridgesAmplitude2 -
            1 / (x1 * x1 + z1 * z1 + HiLoDemo._holesSingularityEpsilon) -
            1 / (x2 * x2 + z1 * z1 + HiLoDemo._holesSingularityEpsilon) -
            1 / (x1 * x1 + z2 * z2 + HiLoDemo._holesSingularityEpsilon) -
            1 / (x2 * x2 + z2 * z2 + HiLoDemo._holesSingularityEpsilon);

      case _SurfaceType.cone:
        final d = HiLoDemo._coneFactor * (HiLoDemo._coneAmplitude - sqrt(x * x + z * z));
        return max(d, -HiLoDemo._coneAmplitude);

      case _SurfaceType.saddle:
        return (x * x - z * z) / HiLoDemo._saddleDiv;

      case _SurfaceType.monkeySaddle:
        final x1 = HiLoDemo._monkeyScale * x;
        final z1 = HiLoDemo._monkeyScale * z;
        return (x1 * x1 * x1 / HiLoDemo._monkeyCubicDiv - x1 * z1 * z1) /
            HiLoDemo._monkeyDiv;

      case _SurfaceType.hillAndHole:
        return HiLoDemo._hillHoleNumerator * x / (x * x + z * z + 1);

      case _SurfaceType.canyons:
        return sin(x * HiLoDemo._canyonXFrequency) *
            z * z * z /
            HiLoDemo._canyonZCubeDiv;

      case _SurfaceType.pit:
        final r = sqrt(x * x + z * z);
        return HiLoDemo._pitOffset +
            (x * x + z * z) / HiLoDemo._pitQuadDiv +
            sin(HiLoDemo._pitSinFrequency * r) / HiLoDemo._pitSinAmplitudeDiv;

      case _SurfaceType.volcano:
        return -(x * x + z * z - HiLoDemo._volcanoThreshold).abs() /
            HiLoDemo._volcanoDiv;
    }
  }

  /// Deterministic pseudo-random for the randomized ridges surface, so the
  /// surface does not flicker on repaint.
  double _pseudoRandom(double x, double z) {
    final hash = (x * _hashScaleX + z * _hashScaleZ).hashCode;
    return (hash & _hashMask) / _hashMask;
  }

  // ---------------------------------------------------------------------------
  // Auto-fit
  // ---------------------------------------------------------------------------

  static const _marginFraction = 0.05;

  (double offsetX, double offsetY, double scale) _computeFit(
    List<List<(double, double)>> projected,
    int numX,
    int numZ,
    Size size,
  ) {
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < numX; i++) {
      for (var j = 0; j < numZ; j++) {
        final (px, py) = projected[i][j];
        if (px.isFinite && py.isFinite) {
          minX = min(minX, px);
          minY = min(minY, py);
          maxX = max(maxX, px);
          maxY = max(maxY, py);
        }
      }
    }

    if (!minX.isFinite) return (0, 0, 1);

    final dataW = maxX - minX;
    final dataH = maxY - minY;
    if (dataW == 0 && dataH == 0) return (0, 0, 1);

    final marginPx = min(size.width, size.height) * _marginFraction;
    final availW = size.width - marginPx * 2;
    final availH = size.height - marginPx * 2;
    final scale = (dataW == 0)
        ? availH / dataH
        : (dataH == 0)
            ? availW / dataW
            : min(availW / dataW, availH / dataH);

    final offsetX = (size.width - dataW * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataH * scale) / 2 - minY * scale;
    return (offsetX, offsetY, scale);
  }

  Offset _mapPoint(
    double px, double py,
    double offsetX, double offsetY, double scale,
  ) =>
      Offset(px * scale + offsetX, py * scale + offsetY);

  // ---------------------------------------------------------------------------
  // Draw without hidden removal (wireframe)
  // ---------------------------------------------------------------------------

  void _drawAllLines(
    Canvas canvas,
    List<List<(double, double)>> projected,
    int numX,
    int numZ,
    double offsetX,
    double offsetY,
    double scale,
  ) {
    final paint = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = HiLoDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    // Lines parallel to X axis.
    for (var i = 0; i < numX; i++) {
      for (var j = 1; j < numZ; j++) {
        final (x1, y1) = projected[i][j - 1];
        final (x2, y2) = projected[i][j];
        if (!x1.isFinite || !y1.isFinite || !x2.isFinite || !y2.isFinite) {
          continue;
        }
        canvas.drawLine(
          _mapPoint(x1, y1, offsetX, offsetY, scale),
          _mapPoint(x2, y2, offsetX, offsetY, scale),
          paint,
        );
      }
    }

    // Lines parallel to Z axis.
    for (var j = 0; j < numZ; j++) {
      for (var i = 1; i < numX; i++) {
        final (x1, y1) = projected[i - 1][j];
        final (x2, y2) = projected[i][j];
        if (!x1.isFinite || !y1.isFinite || !x2.isFinite || !y2.isFinite) {
          continue;
        }
        canvas.drawLine(
          _mapPoint(x1, y1, offsetX, offsetY, scale),
          _mapPoint(x2, y2, offsetX, offsetY, scale),
          paint,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Draw with Hi-Lo hidden surface removal
  // ---------------------------------------------------------------------------

  void _drawWithHiddenRemoval(
    Canvas canvas,
    List<List<(double, double)>> projected,
    int numX,
    int numZ,
    double offsetX,
    double offsetY,
    double scale,
  ) {
    final paint = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = HiLoDemo._strokeWidth
      ..style = PaintingStyle.stroke;

    // Map all projected points to pixel coordinates.
    final px = List.generate(
      numX,
      (i) => List.generate(numZ, (j) {
        final (x, y) = projected[i][j];
        return _mapPoint(x, y, offsetX, offsetY, scale);
      }),
    );

    // Find X pixel bounds across all mapped points.
    var pixMinX = double.infinity;
    var pixMaxX = double.negativeInfinity;
    for (var i = 0; i < numX; i++) {
      for (var j = 0; j < numZ; j++) {
        final x = px[i][j].dx;
        if (x.isFinite) {
          pixMinX = min(pixMinX, x);
          pixMaxX = max(pixMaxX, x);
        }
      }
    }
    if (!pixMinX.isFinite) return;

    final ixMin = pixMinX.floor();
    final ixMax = pixMaxX.ceil();
    final range = ixMax - ixMin + 1;
    if (range <= 0) return;

    // Hi and Lo arrays indexed by pixel column.
    final hi = List.filled(range, double.negativeInfinity);
    final lo = List.filled(range, double.infinity);

    // Draw and set front edges (last row of X, last row of Z).
    for (var i = 1; i < numX; i++) {
      _drawAndSetLine(canvas, paint, px[i - 1][numZ - 1], px[i][numZ - 1],
          hi, lo, ixMin);
    }
    for (var j = 1; j < numZ; j++) {
      _drawAndSetLine(canvas, paint, px[numX - 1][j - 1], px[numX - 1][j],
          hi, lo, ixMin);
    }

    // Draw the interior rectangles back to front.
    for (var i = numX - 2; i >= 0; i--) {
      for (var j = numZ - 2; j >= 0; j--) {
        if (px[i + 1][j].dx >= px[i][j].dx) {
          _drawLine(canvas, paint, px[i][j], px[i][j + 1], hi, lo, ixMin);
          _drawLine(canvas, paint, px[i][j], px[i + 1][j], hi, lo, ixMin);
        } else {
          _drawLine(canvas, paint, px[i][j], px[i + 1][j], hi, lo, ixMin);
          _drawLine(canvas, paint, px[i][j], px[i][j + 1], hi, lo, ixMin);
        }
      }
    }
  }

  /// Draws a line and sets (overwrites) the hi/lo arrays for the columns it
  /// covers. Used for the front edges.
  void _drawAndSetLine(
    Canvas canvas,
    Paint paint,
    Offset p1,
    Offset p2,
    List<double> hi,
    List<double> lo,
    int ixMin,
  ) {
    if (!p1.dx.isFinite || !p2.dx.isFinite) return;

    canvas.drawLine(p1, p2, paint);

    var x1 = p1.dx.roundToDouble();
    var y1 = p1.dy.roundToDouble();
    var x2 = p2.dx.roundToDouble();
    var y2 = p2.dy.roundToDouble();

    // Make x1 <= x2.
    if (x2 < x1) {
      var tmp = x1; x1 = x2; x2 = tmp;
      tmp = y1; y1 = y2; y2 = tmp;
    }

    final ix1 = x1.toInt();
    final ix2 = x2.toInt();

    if (ix1 == ix2) {
      final idx = ix1 - ixMin;
      if (idx >= 0 && idx < hi.length) {
        hi[idx] = max(hi[idx], max(y1, y2));
        lo[idx] = min(lo[idx], min(y1, y2));
      }
      return;
    }

    final dy = (y2 - y1) / (ix2 - ix1);
    var y = y1;
    for (var ix = ix1; ix <= ix2; ix++) {
      final idx = ix - ixMin;
      if (idx >= 0 && idx < hi.length) {
        hi[idx] = y;
        lo[idx] = y;
      }
      y += dy;
    }
  }

  /// Draws a line, clipping segments that fall between hi and lo, and updates
  /// the hi/lo arrays.
  void _drawLine(
    Canvas canvas,
    Paint paint,
    Offset p1,
    Offset p2,
    List<double> hi,
    List<double> lo,
    int ixMin,
  ) {
    if (!p1.dx.isFinite || !p2.dx.isFinite) return;

    var x1 = p1.dx.roundToDouble();
    var y1 = p1.dy.roundToDouble();
    var x2 = p2.dx.roundToDouble();
    var y2 = p2.dy.roundToDouble();

    // Make x1 <= x2.
    if (x2 < x1) {
      var tmp = x1; x1 = x2; x2 = tmp;
      tmp = y1; y1 = y2; y2 = tmp;
    }

    final ix1 = x1.toInt();
    final ix2 = x2.toInt();

    // Handle vertical lines.
    if (ix1 == ix2) {
      final idx = ix1 - ixMin;
      if (idx < 0 || idx >= hi.length) return;
      final yLo = min(y1, y2);
      final yHi = max(y1, y2);
      if (yLo <= lo[idx]) {
        canvas.drawLine(
          Offset(x1, yLo),
          Offset(x1, min(yHi, lo[idx])),
          paint,
        );
        lo[idx] = yLo;
      }
      if (yHi >= hi[idx]) {
        canvas.drawLine(
          Offset(x1, max(yLo, hi[idx])),
          Offset(x1, yHi),
          paint,
        );
        hi[idx] = yHi;
      }
      return;
    }

    // Non-vertical lines: scan from x1 to x2.
    final dy = (y2 - y1) / (ix2 - ix1);
    var y = y1;
    var skipping = true;
    var above = false;
    var firstX = 0.0;
    var firstY = 0.0;

    for (var ix = ix1; ix <= ix2; ix++) {
      final idx = ix - ixMin;
      final iy = y.roundToDouble();

      if (idx >= 0 && idx < hi.length) {
        if (iy <= lo[idx]) {
          // Visible below.
          if (skipping) {
            skipping = false;
            above = false;
            firstX = ix.toDouble();
            firstY = lo[idx];
          }
        } else if (iy >= hi[idx]) {
          // Visible above.
          if (skipping) {
            skipping = false;
            above = true;
            firstX = ix.toDouble();
            firstY = hi[idx];
          }
        } else {
          // Hidden.
          if (!skipping) {
            final endY = above ? hi[idx] : lo[idx];
            canvas.drawLine(
              Offset(firstX, firstY),
              Offset(ix.toDouble(), endY),
              paint,
            );
            skipping = true;
          }
        }

        if (iy < lo[idx]) lo[idx] = iy;
        if (iy > hi[idx]) hi[idx] = iy;
      }

      y += dy;
    }

    // Draw to the last point if we were not skipping.
    if (!skipping) {
      canvas.drawLine(
        Offset(firstX, firstY),
        Offset(x2, y2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HiLoPainter old) =>
      old.eyeR != eyeR ||
      old.eyeTheta != eyeTheta ||
      old.eyePhi != eyePhi ||
      old.surface != surface ||
      old.removeHidden != removeHidden;
}
