// Manual rendering script — run and inspect the output PNG.
// Run: flutter test test/golden/render_curve_text.dart
// Inspect: test/golden/curve_text_output.png

// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

const _w = 600.0;
const _h = 700.0;

const _sineWavePoints = 80;
const _sineAmplitude = 25.0;
const _sineCycles = 3.0;
const _sineFontSize = 20.0;
const _sinePadding = 20.0;

const _circleRadius = 90.0;
const _circleOuterFontSize = 20.0;
const _circleInnerFontSize = 17.0;
const _outerRadiusOffset = 0.85;

const _diamondHalfSize = 61.0;
const _diamondTextOffset = 16.0;
const _diamondFontSize = 14.0;

const _guideColor = Color(0xFFCCCCCC);
const _guideStroke = 0.5;
const _shapeGuideStroke = 1.0;
const _shapeGuideColor = Color(0xFF999999);

const _fontFamily = 'Times New Roman';
const _innerFontFamily = 'Courier New';
const _spacing = 1.2;

const _sineHeightRatio = 0.3;

void main() {
  test('render curve text to PNG', () async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(Rect.fromLTWH(0, 0, _w, _h), Paint()..color = Colors.white);

    final sineH = _h * _sineHeightRatio;
    _paintSineWave(canvas, _w, sineH);

    canvas.save();
    canvas.translate(0, sineH);
    _paintCircleAndDiamond(canvas, _w, _h - sineH);
    canvas.restore();

    final picture = recorder.endRecording();
    final image = await picture.toImage(_w.toInt(), _h.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('test/golden/curve_text_output.png')
        .writeAsBytes(byteData!.buffer.asUint8List());
    print('Rendered to test/golden/curve_text_output.png');
  });
}

void _paintSineWave(Canvas canvas, double w, double h) {
  final cy = h / 2;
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
  canvas.drawPath(path, Paint()..color = _guideColor..style = PaintingStyle.stroke..strokeWidth = _guideStroke);
  canvas.drawTextOnPath('Text looks best on smooth curves.', path,
      fontSize: _sineFontSize, fontFamily: _fontFamily, fontWeight: FontWeight.bold, spacing: _spacing, above: true);
  canvas.drawTextOnPath('Text looks best on smooth curves.', path,
      fontSize: _sineFontSize, fontFamily: _fontFamily, fontWeight: FontWeight.bold, spacing: _spacing, above: false);
}

void _paintCircleAndDiamond(Canvas canvas, double w, double h) {
  final cx = w / 2;
  final cy = h / 2;
  final shapePaint = Paint()..color = _shapeGuideColor..style = PaintingStyle.stroke..strokeWidth = _shapeGuideStroke;

  canvas.drawOval(Rect.fromCircle(center: Offset(cx, cy), radius: _circleRadius), shapePaint);

  final diamond = Path()
    ..moveTo(cx - _diamondHalfSize, cy)..lineTo(cx, cy - _diamondHalfSize)
    ..lineTo(cx + _diamondHalfSize, cy)..lineTo(cx, cy + _diamondHalfSize)..close();
  canvas.drawPath(diamond, shapePaint);

  final outerR = _circleRadius + _circleOuterFontSize * _outerRadiusOffset;

  // Top outer: -π → 0, characters upright.
  canvas.drawTextOnPath('Round and round the mulberry bush',
      arcPath(cx, cy, outerR, startAngle: -pi, endAngle: 0),
      fontSize: _circleOuterFontSize, fontFamily: _fontFamily, fontWeight: FontWeight.bold, spacing: _spacing, above: false);

  // Bottom outer: π → 2π, characters upside down (coin style).
  canvas.drawTextOnPath('The programmer chased the weasel',
      arcPath(cx, cy, outerR, startAngle: pi, endAngle: 2 * pi),
      fontSize: _circleOuterFontSize, fontFamily: _fontFamily, fontWeight: FontWeight.bold, spacing: _spacing, above: false);

  // Inner right: -π/2 → π/2, above=true pushes toward center.
  canvas.drawTextOnPath('CircleText can display text',
      arcPath(cx, cy, _circleRadius, startAngle: -pi / 2, endAngle: pi / 2),
      fontSize: _circleInnerFontSize, fontFamily: _innerFontFamily, fontWeight: FontWeight.bold, spacing: _spacing, above: true);

  // Inner left: -π/2 → -3π/2 (clockwise through left), above=true pushes toward center.
  canvas.drawTextOnPath('Inside or outside the circle',
      arcPath(cx, cy, _circleRadius, startAngle: -pi / 2, endAngle: -3 * pi / 2),
      fontSize: _circleInnerFontSize, fontFamily: _innerFontFamily, fontWeight: FontWeight.bold, spacing: _spacing, above: true);

  // Diamond text.
  final d = _diamondHalfSize + _diamondTextOffset;
  final dp = Path()..moveTo(cx - d, cy)..lineTo(cx, cy - d)..lineTo(cx + d, cy)..lineTo(cx, cy + d)..lineTo(cx - d, cy);
  canvas.drawTextOnPath('Sharp corners can cause gaps or overlap when text follows a path.', dp,
      fontSize: _diamondFontSize, fontFamily: _fontFamily, fontWeight: FontWeight.bold, spacing: _spacing, above: false);
}
