import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch4/MkFonts.frm — demonstrates font weight
/// variations and rotated text. Width/height stretching from the VB
/// original is GDI-specific and not available in Flutter.
class MakeFontsDemo extends StatefulWidget {
  static const _defaultRotatedFontSize = 24.0;
  static const _minRotatedFontSize = 10.0;
  static const _maxRotatedFontSize = 48.0;

  const MakeFontsDemo({super.key});

  @override
  State<MakeFontsDemo> createState() => _MakeFontsDemoState();
}

class _MakeFontsDemoState extends State<MakeFontsDemo> {
  double _rotatedFontSize = MakeFontsDemo._defaultRotatedFontSize;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 4: Text - Make Fonts'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      children: [
        Expanded(child: _buildPanel('Weights', _MakeFontsMode.weights)),
        const SizedBox(width: 16),
        Expanded(child: _buildRotatedPanel()),
      ],
    ),
  );

  Widget _buildRotatedPanel() => Column(
    children: [
      const Text('Rotated', style: TextStyle(fontWeight: FontWeight.bold)),
      const Divider(),
      SliderControl(
        label: 'Font size',
        value: _rotatedFontSize,
        min: MakeFontsDemo._minRotatedFontSize,
        max: MakeFontsDemo._maxRotatedFontSize,
        displayValue: '${_rotatedFontSize.round()}',
        onChanged: (v) => setState(() => _rotatedFontSize = v),
      ),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _MakeFontsPainter(
            mode: _MakeFontsMode.rotated,
            rotatedFontSize: _rotatedFontSize,
          ),
        ),
      ),
    ],
  );

  Widget _buildPanel(String label, _MakeFontsMode mode) => Column(
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      const Divider(),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _MakeFontsPainter(
            mode: mode,
            rotatedFontSize: _rotatedFontSize,
          ),
        ),
      ),
    ],
  );
}

enum _MakeFontsMode { weights, rotated }

class _MakeFontsPainter extends CustomPainter {
  static const _weightFontSize = 16.0;
  static const _rotationSteps = 10;
  static const _rotatedLabelWidth = 300.0;
  static const _fontFamily = 'Times New Roman';

  final _MakeFontsMode mode;
  final double rotatedFontSize;

  _MakeFontsPainter({required this.mode, required this.rotatedFontSize});

  @override
  void paint(Canvas canvas, Size size) {
    switch (mode) {
      case _MakeFontsMode.weights:
        _paintWeights(canvas, size);
      case _MakeFontsMode.rotated:
        _paintRotated(canvas, size);
    }
  }

  void _paintWeights(Canvas canvas, Size size) {
    final weights = FontWeight.values;
    final lineHeight = size.height / weights.length;

    for (var i = 0; i < weights.length; i++) {
      canvas.drawText(
        'Weight ${weights[i].value}',
        offset: Offset(0, i * lineHeight),
        width: size.width,
        fontFamily: _fontFamily,
        fontWeight: weights[i],
        fontSize: _weightFontSize,
      );
    }
  }

  void _paintRotated(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;

    for (var i = 0; i < _rotationSteps; i++) {
      final angleDeg = 360.0 * i / _rotationSteps;
      final angleRad = angleDeg * pi / 180;

      canvas.save();
      canvas.translate(centerX, centerY);
      canvas.rotate(angleRad);
      canvas.drawText(
        '  Rotation ${angleDeg.round()}°',
        offset: Offset.zero,
        width: _rotatedLabelWidth,
        fontFamily: _fontFamily,
        fontSize: rotatedFontSize,
        textAlign: TextAlign.left,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _MakeFontsPainter oldDelegate) =>
      oldDelegate.mode != mode ||
      oldDelegate.rotatedFontSize != rotatedFontSize;
}
