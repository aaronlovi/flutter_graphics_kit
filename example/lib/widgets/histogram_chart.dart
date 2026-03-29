import 'package:flutter/material.dart';

/// A small bar chart widget displaying a histogram (256-entry count array).
class HistogramChart extends StatelessWidget {
  static const _defaultWidth = 200.0;
  static const _defaultHeight = 80.0;
  static const _defaultBackground = Color(0xFFF5F5F5);

  final List<int> counts;
  final Color barColor;
  final double width;
  final double height;
  final Color backgroundColor;

  const HistogramChart({
    super.key,
    required this.counts,
    required this.barColor,
    this.width = _defaultWidth,
    this.height = _defaultHeight,
    this.backgroundColor = _defaultBackground,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    color: backgroundColor,
    child: CustomPaint(
      size: Size(width, height),
      painter: _HistogramPainter(counts: counts, barColor: barColor),
    ),
  );
}

class _HistogramPainter extends CustomPainter {
  static const _startIndex = 1;

  final List<int> counts;
  final Color barColor;

  const _HistogramPainter({required this.counts, required this.barColor});

  @override
  void paint(Canvas canvas, Size size) {
    var maxCount = 0;
    for (var i = _startIndex; i < counts.length; i++) {
      if (counts[i] > maxCount) maxCount = counts[i];
    }
    if (maxCount == 0) return;

    final barWidth = size.width / counts.length;
    final paint = Paint()..color = barColor;

    for (var i = 0; i < counts.length; i++) {
      if (counts[i] == 0) continue;
      final barHeight = (counts[i] / maxCount) * size.height;
      canvas.drawRect(
        Rect.fromLTWH(
          i * barWidth,
          size.height - barHeight,
          barWidth,
          barHeight,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HistogramPainter oldDelegate) =>
      counts != oldDelegate.counts || barColor != oldDelegate.barColor;
}
