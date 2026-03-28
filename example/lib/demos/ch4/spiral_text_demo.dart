import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch4/Spiral.frm — draws text along a spiral path,
/// with each character rotated to follow the curve's tangent.
class SpiralTextDemo extends StatefulWidget {
  static const _defaultFontSize = 20.0;
  static const _minFontSize = 10.0;
  static const _maxFontSize = 36.0;
  static const _sampleText =
      'Rotated fonts usually give the best results on a smooth '
      'curve drawn in a relatively large, bold font.';

  const SpiralTextDemo({super.key});

  @override
  State<SpiralTextDemo> createState() => _SpiralTextDemoState();
}

class _SpiralTextDemoState extends State<SpiralTextDemo> {
  double _fontSize = SpiralTextDemo._defaultFontSize;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 4: Text - Spiral Text'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Column(
    children: [
      _buildControls(),
      const Divider(height: 1),
      Expanded(child: _buildCanvas()),
    ],
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: SliderControl(
      label: 'Font size',
      value: _fontSize,
      min: SpiralTextDemo._minFontSize,
      max: SpiralTextDemo._maxFontSize,
      displayValue: '${_fontSize.round()}',
      onChanged: (v) => setState(() => _fontSize = v),
    ),
  );

  Widget _buildCanvas() => CustomPaint(
    size: Size.infinite,
    painter: _SpiralTextPainter(
      text: SpiralTextDemo._sampleText,
      fontSize: _fontSize,
    ),
  );
}

class _SpiralTextPainter extends CustomPainter {
  static const _spiralPoints = 200;
  static const _spiralTurns = 3.0;
  static const _spiralStartRadius = 30.0;
  static const _spiralGrowth = 0.6;
  static const _pathStrokeWidth = 0.5;
  static const _pathColor = Color(0xFFCCCCCC);
  static const _fontFamily = 'Times New Roman';

  final String text;
  final double fontSize;

  _SpiralTextPainter({required this.text, required this.fontSize});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Build the spiral path.
    final spiralPath = _buildSpiralPath(cx, cy);

    // Draw the path as a faint guide line.
    canvas.drawPath(
      spiralPath,
      Paint()
        ..color = _pathColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = _pathStrokeWidth,
    );

    // Draw text along the path.
    canvas.drawTextOnPath(
      text,
      spiralPath,
      fontSize: fontSize,
      fontFamily: _fontFamily,
      fontWeight: FontWeight.bold,
      above: false,
    );
  }

  Path _buildSpiralPath(double cx, double cy) {
    final path = Path();
    final dtheta = 2 * pi * _spiralTurns / _spiralPoints;

    for (var i = 0; i < _spiralPoints; i++) {
      final theta = i * dtheta;
      final radius = _spiralStartRadius + i * _spiralGrowth;
      final x = cx + radius * cos(theta);
      final y = cy + radius * sin(theta);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _SpiralTextPainter oldDelegate) =>
      oldDelegate.text != text || oldDelegate.fontSize != fontSize;
}
