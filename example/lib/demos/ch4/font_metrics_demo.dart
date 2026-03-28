import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch4/FMetrics.frm — visualizes font metrics
/// (ascent, descent, baseline, leading) with annotated horizontal lines
/// on a large text sample.
class FontMetricsDemo extends StatefulWidget {
  static const _defaultFontSize = 96.0;
  static const _minFontSize = 24.0;
  static const _maxFontSize = 200.0;
  static const _sampleText = 'Mg';

  const FontMetricsDemo({super.key});

  @override
  State<FontMetricsDemo> createState() => _FontMetricsDemoState();
}

class _FontMetricsDemoState extends State<FontMetricsDemo> {
  String _fontFamily = fontFamilies.first;
  double _fontSize = FontMetricsDemo._defaultFontSize;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 4: Text - Font Metrics'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Column(
    children: [
      _buildControls(),
      const Divider(height: 1),
      Expanded(child: _buildMetricsDisplay()),
    ],
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: CompactRadioGroup<String>(
            label: 'Font Family',
            value: _fontFamily,
            items: fontFamilies,
            nameOf: (f) => f,
            onChanged: (v) => setState(() => _fontFamily = v),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: SliderControl(
            label: 'Size',
            value: _fontSize,
            min: FontMetricsDemo._minFontSize,
            max: FontMetricsDemo._maxFontSize,
            displayValue: '${_fontSize.round()}',
            onChanged: (v) => setState(() => _fontSize = v),
          ),
        ),
      ],
    ),
  );

  Widget _buildMetricsDisplay() => CustomPaint(
    size: Size.infinite,
    painter: _FontMetricsPainter(
      text: FontMetricsDemo._sampleText,
      fontFamily: _fontFamily,
      fontSize: _fontSize,
    ),
  );
}

class _FontMetricsPainter extends CustomPainter {
  static const _textLeftMargin = 120.0;
  static const _textTopMargin = 40.0;
  static const _labelFontSize = 12.0;
  static const _labelOffset = 8.0;
  static const _guideLineExtension = 60.0;
  static const _metricLineStrokeWidth = 2.0;
  static const _boxStrokeWidth = 1.5;
  static const _labelGap = 2.0;
  static const _dimensionLabelWidth = 200.0;
  static const _bracketOffset = 20.0;
  static const _bracketTickWidth = 6.0;
  static const _bracketStrokeWidth = 1.5;

  final String text;
  final String fontFamily;
  final double fontSize;

  _FontMetricsPainter({
    required this.text,
    required this.fontFamily,
    required this.fontSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // White background so lines are visible.
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);

    // Measure the text.
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: fontSize,
          color: Colors.black,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final metrics = painter.computeLineMetrics();
    if (metrics.isEmpty) return;

    final lineMetrics = metrics.first;
    final textX = _textLeftMargin;
    final textY = _textTopMargin;

    // Draw the text.
    painter.paint(canvas, Offset(textX, textY));

    // Draw bounding box.
    final boxRect = Rect.fromLTWH(textX, textY, painter.width, painter.height);
    canvas.drawRect(
      boxRect,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = _boxStrokeWidth,
    );

    // Metric lines and labels.
    final baseline = lineMetrics.baseline;
    final ascent = lineMetrics.ascent;
    final descent = lineMetrics.descent;
    final lineLeft = textX - _guideLineExtension;
    final lineRight = textX + painter.width + _guideLineExtension;

    // Ascent line (baseline - ascent).
    _drawMetricLine(
      canvas,
      y: textY + baseline - ascent,
      left: lineLeft, right: lineRight,
      color: Colors.green,
      labelText: 'Ascent',
    );

    // Baseline.
    _drawMetricLine(
      canvas,
      y: textY + baseline,
      left: lineLeft, right: lineRight,
      color: Colors.blue,
      labelText: 'Baseline',
    );

    // Descent line (baseline + descent).
    _drawMetricLine(
      canvas,
      y: textY + baseline + descent,
      left: lineLeft, right: lineRight,
      color: Colors.red,
      labelText: 'Descent',
    );

    // Height line (full line height) — label below to avoid Descent overlap.
    _drawMetricLine(
      canvas,
      y: textY + painter.height,
      left: lineLeft, right: lineRight,
      color: Colors.purple,
      labelText: 'Height = ${painter.height.toStringAsFixed(1)}',
      labelBelow: true,
    );

    // Draw vertical dimension brackets on the right side.
    final bracketX = lineRight + _bracketOffset;
    _drawDimensionBracket(
      canvas,
      'ascent = ${ascent.toStringAsFixed(1)}',
      x: bracketX,
      y1: textY + baseline - ascent,
      y2: textY + baseline,
      color: Colors.green,
    );
    _drawDimensionBracket(
      canvas,
      'descent = ${descent.toStringAsFixed(1)}',
      x: bracketX,
      y1: textY + baseline,
      y2: textY + baseline + descent,
      color: Colors.red,
    );
  }

  void _drawMetricLine(
    Canvas canvas, {
    required double y,
    required double left,
    required double right,
    required Color color,
    required String labelText,
    bool labelBelow = false,
  }) {
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _metricLineStrokeWidth;

    final linePath = Path()
      ..moveTo(left, y)
      ..lineTo(right, y);
    canvas.drawPath(linePath.dashed(DashPattern.dash), linePaint);

    final labelY = labelBelow
        ? y + _labelGap
        : y - _labelFontSize - _labelGap;

    canvas.drawText(
      labelText,
      offset: Offset(left, labelY),
      width: _textLeftMargin - _guideLineExtension,
      textAlign: TextAlign.left,
      fontSize: _labelFontSize,
      color: color,
    );
  }

  void _drawDimensionBracket(
    Canvas canvas,
    String label, {
    required double x,
    required double y1,
    required double y2,
    required Color color,
  }) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _bracketStrokeWidth;

    // Vertical line.
    canvas.drawLine(Offset(x, y1), Offset(x, y2), paint);

    // Top and bottom ticks.
    canvas.drawLine(
      Offset(x - _bracketTickWidth / 2, y1),
      Offset(x + _bracketTickWidth / 2, y1),
      paint,
    );
    canvas.drawLine(
      Offset(x - _bracketTickWidth / 2, y2),
      Offset(x + _bracketTickWidth / 2, y2),
      paint,
    );

    // Label centered vertically next to the bracket.
    final labelX = x + _bracketTickWidth / 2 + _labelOffset;
    final midY = (y1 + y2) / 2;
    canvas.drawText(
      label,
      offset: Offset(labelX, midY - _labelFontSize / 2),
      width: _dimensionLabelWidth,
      textAlign: TextAlign.left,
      fontSize: _labelFontSize,
      color: color,
    );
  }

  @override
  bool shouldRepaint(covariant _FontMetricsPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.fontFamily != fontFamily ||
      oldDelegate.fontSize != fontSize;
}

