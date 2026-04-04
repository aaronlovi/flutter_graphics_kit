import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';
import 'world_viewport.dart';

/// Replicates vb_reference/Ch12/Viewport.frm — demonstrates world-to-viewport
/// coordinate mapping. Draws a smiley face in a world coordinate system (0-10)
/// and maps it to the screen viewport using [RangeMapper]. Scale controls
/// (from dlgScale.frm) let the user adjust horizontal and vertical scaling
/// independently, showing how world coordinates decouple drawing from pixels.
class ViewportDemo extends StatefulWidget {
  const ViewportDemo({super.key});

  static const _defaultScalePercent = 100.0;
  static const _minScalePercent = 10.0;
  static const _maxScalePercent = 300.0;
  static const _scaleDivisions = 290;
  static const _displayPrecision = 0;

  // World coordinate bounds (matching VB6 ScaleLeft/ScaleTop/ScaleWidth/ScaleHeight).
  static const _worldMin = 0.0;
  static const _worldMax = 10.0;

  @override
  State<ViewportDemo> createState() => _ViewportDemoState();
}

class _ViewportDemoState extends State<ViewportDemo> {
  double _scaleX = ViewportDemo._defaultScalePercent;
  double _scaleY = ViewportDemo._defaultScalePercent;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 12: Coordinate Systems - Viewport'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Column(
    children: [
      _buildControls(),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ViewportPainter(
            scaleX: _scaleX / ViewportDemo._defaultScalePercent,
            scaleY: _scaleY / ViewportDemo._defaultScalePercent,
          ),
        ),
      ),
    ],
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    child: Column(
      children: [
        SliderControl(
          label: 'Horizontal Scale',
          value: _scaleX,
          min: ViewportDemo._minScalePercent,
          max: ViewportDemo._maxScalePercent,
          divisions: ViewportDemo._scaleDivisions,
          displayValue:
              '${_scaleX.toStringAsFixed(ViewportDemo._displayPrecision)}%',
          onChanged: (v) => setState(() => _scaleX = v),
        ),
        SliderControl(
          label: 'Vertical Scale',
          value: _scaleY,
          min: ViewportDemo._minScalePercent,
          max: ViewportDemo._maxScalePercent,
          divisions: ViewportDemo._scaleDivisions,
          displayValue:
              '${_scaleY.toStringAsFixed(ViewportDemo._displayPrecision)}%',
          onChanged: (v) => setState(() => _scaleY = v),
        ),
      ],
    ),
  );
}

class _ViewportPainter extends CustomPainter {
  final double scaleX;
  final double scaleY;

  _ViewportPainter({required this.scaleX, required this.scaleY});

  // Smiley face geometry in world coordinates.
  static const _headCenter = 5.0;
  static const _headRadius = 4.0;

  static const _noseX = 5.0;
  static const _noseY = 4.5;
  static const _noseRadius = 1.0;
  static const _noseAspect = 1.5;

  static const _leftEyeX = 3.5;
  static const _rightEyeX = 6.5;
  static const _eyeY = 6.0;
  static const _eyeWhiteRadius = 0.75;
  static const _eyeAspect = 1.25;

  static const _leftPupilX = 3.7;
  static const _rightPupilX = 6.7;
  static const _pupilRadius = 0.5;

  static const _smileRadius = 2.75;
  static const _smileStartAngle = 1.15 * pi;
  static const _smileEndAngle = 1.8 * pi;

  static const _strokeWidth = 2.0;
  static const _borderPadding = 0.5;
  static const _borderStrokeWidth = 1.0;
  static const _borderDash = [6.0, 4.0];

  // Colors matching VB6 originals.
  static const _headColor = Color(0xFFFFFF00); // vbYellow
  static const _noseColor = Color(0xFF00FF80); // RGB(0, FF, 80)

  @override
  void paint(Canvas canvas, Size size) {
    final worldCentre = ViewportDemo._worldMax / 2;
    final halfWorldW =
        (ViewportDemo._worldMax - ViewportDemo._worldMin) / 2 / scaleX;
    final halfWorldH =
        (ViewportDemo._worldMax - ViewportDemo._worldMin) / 2 / scaleY;
    final viewport = WorldViewport(
      Rect.fromLTRB(
        worldCentre - halfWorldW,
        worldCentre - halfWorldH,
        worldCentre + halfWorldW,
        worldCentre + halfWorldH,
      ),
    );
    final xMapper = viewport.xMapper(size);
    final yMapper = viewport.yMapper(size);

    final outlinePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;

    // -- Head --
    _drawEllipse(
      canvas, xMapper, yMapper,
      _headCenter, _headCenter, _headRadius, _headRadius,
      outlinePaint,
      fillColor: _headColor,
    );

    // -- Nose --
    _drawEllipse(
      canvas, xMapper, yMapper,
      _noseX, _noseY, _noseRadius, _noseRadius * _noseAspect,
      outlinePaint,
      fillColor: _noseColor,
    );

    // -- Eye whites --
    _drawEllipse(
      canvas, xMapper, yMapper,
      _leftEyeX, _eyeY, _eyeWhiteRadius, _eyeWhiteRadius * _eyeAspect,
      outlinePaint,
      fillColor: Colors.white,
    );
    _drawEllipse(
      canvas, xMapper, yMapper,
      _rightEyeX, _eyeY, _eyeWhiteRadius, _eyeWhiteRadius * _eyeAspect,
      outlinePaint,
      fillColor: Colors.white,
    );

    // -- Pupils --
    _drawEllipse(
      canvas, xMapper, yMapper,
      _leftPupilX, _eyeY, _pupilRadius, _pupilRadius * _eyeAspect,
      outlinePaint,
      fillColor: Colors.black,
    );
    _drawEllipse(
      canvas, xMapper, yMapper,
      _rightPupilX, _eyeY, _pupilRadius, _pupilRadius * _eyeAspect,
      outlinePaint,
      fillColor: Colors.black,
    );

    // -- Smile arc --
    _drawArc(
      canvas, xMapper, yMapper,
      _headCenter, _headCenter, _smileRadius,
      _smileStartAngle, _smileEndAngle,
      outlinePaint,
    );

    // -- World bounds indicator (dashed border) --
    _drawWorldBorder(canvas, xMapper, yMapper, size);
  }

  /// Draws a filled and stroked ellipse in world coordinates.
  void _drawEllipse(
    Canvas canvas,
    RangeMapper xMapper,
    RangeMapper yMapper,
    double cx,
    double cy,
    double rx,
    double ry,
    Paint outlinePaint, {
    Color? fillColor,
  }) {
    final screenCx = xMapper.map(cx);
    final screenCy = yMapper.map(cy);
    final screenRx = (xMapper.map(cx + rx) - xMapper.map(cx)).abs();
    final screenRy = (yMapper.map(cy + ry) - yMapper.map(cy)).abs();

    final rect = Rect.fromCenter(
      center: Offset(screenCx, screenCy),
      width: screenRx * 2,
      height: screenRy * 2,
    );

    if (fillColor != null) {
      canvas.drawOval(rect, Paint()..color = fillColor);
    }
    canvas.drawOval(rect, outlinePaint);
  }

  /// Draws an arc in world coordinates. The VB6 Circle angles are measured
  /// counter-clockwise from 3-o'clock. Flutter's drawArc uses the same
  /// convention but takes a sweep angle rather than an end angle, and measures
  /// clockwise on screen. Because our Y-mapper inverts the axis, we mirror the
  /// angles to keep the visual match.
  void _drawArc(
    Canvas canvas,
    RangeMapper xMapper,
    RangeMapper yMapper,
    double cx,
    double cy,
    double radius,
    double startAngle,
    double endAngle,
    Paint paint,
  ) {
    final screenCx = xMapper.map(cx);
    final screenCy = yMapper.map(cy);
    final screenRx = (xMapper.map(cx + radius) - xMapper.map(cx)).abs();
    final screenRy = (yMapper.map(cy + radius) - yMapper.map(cy)).abs();

    final rect = Rect.fromCenter(
      center: Offset(screenCx, screenCy),
      width: screenRx * 2,
      height: screenRy * 2,
    );

    // Mirror angles vertically because screen Y is inverted.
    final mirroredStart = -endAngle;
    final mirroredSweep = endAngle - startAngle;

    canvas.drawArc(rect, mirroredStart, mirroredSweep, false, paint);
  }

  /// Draws a dashed rectangle showing the original 0-10 world bounds.
  void _drawWorldBorder(
    Canvas canvas,
    RangeMapper xMapper,
    RangeMapper yMapper,
    Size size,
  ) {
    final left = xMapper.map(ViewportDemo._worldMin + _borderPadding);
    final right = xMapper.map(ViewportDemo._worldMax - _borderPadding);
    final top = yMapper.map(ViewportDemo._worldMax - _borderPadding);
    final bottom = yMapper.map(ViewportDemo._worldMin + _borderPadding);

    final borderRect = Rect.fromLTRB(left, top, right, bottom);
    final borderPath = Path()..addRect(borderRect);

    final dashedPath = borderPath.dashed(_borderDash);
    final borderPaint = Paint()
      ..color = Colors.grey
      ..style = PaintingStyle.stroke
      ..strokeWidth = _borderStrokeWidth;

    canvas.drawPath(dashedPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _ViewportPainter oldDelegate) =>
      oldDelegate.scaleX != scaleX || oldDelegate.scaleY != scaleY;
}
