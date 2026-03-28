import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch4/CurveTxt.frm — demonstrates text drawn along
/// a sine wave path, and circular/diamond paths with text placed inside and
/// outside.
class CurveTextDemo extends StatelessWidget {
  const CurveTextDemo({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: CustomPaint(size: Size.infinite, painter: const _CurveTextPainter()),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 4: Text - Curve Text'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );
}

class _CurveTextPainter extends CustomPainter {
  // Sine wave constants.
  static const _sineWavePoints = 80;
  static const _sineAmplitude = 25.0;
  static const _sineCycles = 3.0;
  static const _sineFontSize = 20.0;
  static const _sinePadding = 20.0;

  // Circle constants.
  static const _circleRadiusRatio = 0.38;
  static const _circleOuterFontSize = 16.0;
  static const _circleInnerFontSize = 15.0;
  static const _outerRadiusOffset = 0.85;
  static const _innerRadiusRatio = 0.85;
  static const _outerSpacing = 1.6;
  static const _innerSpacing = 1.3;

  // Diamond constants (inside circle).
  static const _diamondRadiusRatio = 0.68;
  static const _diamondTextOffset = 14.0;
  static const _diamondFontSize = 13.0;

  // Guide line styling.
  static const _guideStrokeWidth = 0.5;
  static const _guideColor = Color(0xFFCCCCCC);
  static const _shapeGuideStrokeWidth = 1.0;
  static const _shapeGuideColor = Color(0xFF999999);

  // Layout constants.
  static const _sineHeightRatio = 0.2;
  static const _arcSegments = 80; // passed to arcPath

  // Font constants.
  static const _fontFamily = 'Times New Roman';
  static const _innerFontFamily = 'Courier New';
  static const _spacing = 1.2;

  // Text strings.
  static const _sineText = 'Text looks best on smooth curves.';
  static const _circleOuterTop = 'Round and round the mulberry bush';
  static const _circleOuterBottom = 'The programmer chased the weasel';
  static const _circleInnerRight = 'CircleText can display text';
  static const _circleInnerLeft = 'Inside or outside the circle';
  static const _diamondText =
      'Sharp corners can cause gaps or overlap when text follows a path.';

  const _CurveTextPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sineHeight = size.height * _sineHeightRatio;

    _paintSineWave(canvas, size.width, sineHeight);

    canvas.save();
    canvas.translate(0, sineHeight);
    _paintCircleAndDiamond(canvas, size.width, size.height - sineHeight);
    canvas.restore();
  }

  // ── Sine wave section ──

  void _paintSineWave(Canvas canvas, double w, double h) {
    final cy = h / 2;
    final path = _buildSinePath(w, cy);

    canvas.drawPath(path, _guidePaint);

    canvas.drawTextOnPath(_sineText, path,
        fontSize: _sineFontSize, fontFamily: _fontFamily,
        fontWeight: FontWeight.bold, spacing: _spacing, above: true);

    canvas.drawTextOnPath(_sineText, path,
        fontSize: _sineFontSize, fontFamily: _fontFamily,
        fontWeight: FontWeight.bold, spacing: _spacing, above: false);
  }

  // ── Circle + diamond section ──

  void _paintCircleAndDiamond(Canvas canvas, double w, double h) {
    final cx = w / 2;
    final cy = h / 2;
    final circleRadius = min(w, h) * _circleRadiusRatio;
    final diamondHalfSize = circleRadius * _diamondRadiusRatio;

    // Guide circle.
    canvas.drawOval(
      Rect.fromCircle(center: Offset(cx, cy), radius: circleRadius),
      _shapeGuidePaint,
    );

    // Guide diamond inside the circle.
    final diamond = Path()
      ..moveTo(cx - diamondHalfSize, cy)
      ..lineTo(cx, cy - diamondHalfSize)
      ..lineTo(cx + diamondHalfSize, cy)
      ..lineTo(cx, cy + diamondHalfSize)
      ..close();
    canvas.drawPath(diamond, _shapeGuidePaint);

    final outerR = circleRadius + _circleOuterFontSize * _outerRadiusOffset;

    // ── Outer circle text ──

    // Top: left-to-right, characters upright.
    // Arc from -π (left) to 0 (right) goes across the top in screen coords.
    canvas.drawTextOnPath(_circleOuterTop,
        arcPath(cx, cy, outerR, startAngle: -pi, endAngle: 0, segments: _arcSegments),
        fontSize: _circleOuterFontSize, fontFamily: _fontFamily,
        fontWeight: FontWeight.bold, spacing: _outerSpacing, above: false);

    // Bottom: left-to-right across bottom, characters UPSIDE DOWN (coin style).
    // Arc from π (left) to 2π (right) goes counterclockwise through the bottom.
    canvas.drawTextOnPath(_circleOuterBottom,
        arcPath(cx, cy, outerR, startAngle: pi, endAngle: 2 * pi, segments: _arcSegments),
        fontSize: _circleOuterFontSize, fontFamily: _fontFamily,
        fontWeight: FontWeight.bold, spacing: _outerSpacing, above: false);

    // ── Inner circle text ──

    final innerR = circleRadius * _innerRadiusRatio;

    // Right side: top-to-bottom, at inner radius.
    canvas.drawTextOnPath(_circleInnerRight,
        arcPath(cx, cy, innerR, startAngle: -pi / 2, endAngle: pi / 2, segments: _arcSegments),
        fontSize: _circleInnerFontSize, fontFamily: _innerFontFamily,
        fontWeight: FontWeight.bold, spacing: _innerSpacing, above: false);

    // Left side: top-to-bottom (clockwise through left), at inner radius.
    canvas.drawTextOnPath(_circleInnerLeft,
        arcPath(cx, cy, innerR, startAngle: -pi / 2, endAngle: -3 * pi / 2, segments: _arcSegments),
        fontSize: _circleInnerFontSize, fontFamily: _innerFontFamily,
        fontWeight: FontWeight.bold, spacing: _innerSpacing, above: false);

    // ── Diamond text (outside the diamond, inside the circle) ──

    final d = diamondHalfSize + _diamondTextOffset;
    final diamondTextPath = Path()
      ..moveTo(cx - d, cy)
      ..lineTo(cx, cy - d)
      ..lineTo(cx + d, cy)
      ..lineTo(cx, cy + d)
      ..lineTo(cx - d, cy);

    canvas.drawTextOnPath(_diamondText, diamondTextPath,
        fontSize: _diamondFontSize, fontFamily: _fontFamily,
        fontWeight: FontWeight.bold, spacing: _spacing, above: false);
  }

  // ── Path builders ──

  Path _buildSinePath(double w, double cy) {
    final path = Path();
    final dx = (w - _sinePadding * 2) / (_sineWavePoints - 1);
    for (var i = 0; i < _sineWavePoints; i++) {
      final x = _sinePadding + i * dx;
      final y = cy + _sineAmplitude * sin(_sineCycles * i * pi / (_sineWavePoints - 1));
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  // ── Paint helpers ──

  Paint get _guidePaint => Paint()
    ..color = _guideColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = _guideStrokeWidth;

  Paint get _shapeGuidePaint => Paint()
    ..color = _shapeGuideColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = _shapeGuideStrokeWidth;

  @override
  bool shouldRepaint(covariant _CurveTextPainter oldDelegate) => false;
}
