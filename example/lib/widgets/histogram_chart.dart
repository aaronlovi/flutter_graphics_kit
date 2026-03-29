import 'package:flutter/material.dart';

/// A small bar chart widget displaying a histogram (256-entry count array).
///
/// Optionally shows a vertical marker line at [markerIndex] and reports tap
/// interactions via [onBinTapped] (the bin index under the pointer).
class HistogramChart extends StatelessWidget {
  static const _defaultWidth = 200.0;
  static const _defaultHeight = 80.0;
  static const _defaultBackground = Color(0xFFF5F5F5);
  static const _defaultMarkerWidth = 2.0;
  static const _binCount = 256;

  final List<int> counts;
  final Color barColor;
  final double width;
  final double height;
  final Color backgroundColor;

  /// If non-null, draws a vertical marker line at this bin index (0-255).
  final int? markerIndex;

  /// Color of the marker line. Defaults to red.
  final Color markerColor;

  /// Width of the marker line.
  final double markerWidth;

  /// Called with the bin index (0-255) when the user taps or drags on the chart.
  final ValueChanged<int>? onBinTapped;

  const HistogramChart({
    super.key,
    required this.counts,
    required this.barColor,
    this.width = _defaultWidth,
    this.height = _defaultHeight,
    this.backgroundColor = _defaultBackground,
    this.markerIndex,
    this.markerColor = const Color(0xFFFF0000),
    this.markerWidth = _defaultMarkerWidth,
    this.onBinTapped,
  });

  @override
  Widget build(BuildContext context) {
    final chart = Container(
      width: width,
      height: height,
      color: backgroundColor,
      child: CustomPaint(
        size: Size(width, height),
        painter: _HistogramPainter(
          counts: counts,
          barColor: barColor,
          markerIndex: markerIndex,
          markerColor: markerColor,
          markerWidth: markerWidth,
        ),
      ),
    );

    if (onBinTapped == null) return chart;

    return GestureDetector(
      onTapDown: (d) => _handlePointer(d.localPosition),
      onPanUpdate: (d) => _handlePointer(d.localPosition),
      child: chart,
    );
  }

  void _handlePointer(Offset local) {
    final bin = (local.dx / width * _binCount).floor().clamp(0, _binCount - 1);
    onBinTapped?.call(bin);
  }
}

class _HistogramPainter extends CustomPainter {
  static const _startIndex = 1;

  final List<int> counts;
  final Color barColor;
  final int? markerIndex;
  final Color markerColor;
  final double markerWidth;

  const _HistogramPainter({
    required this.counts,
    required this.barColor,
    this.markerIndex,
    required this.markerColor,
    required this.markerWidth,
  });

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

    if (markerIndex != null) {
      final x = (markerIndex! + 0.5) * barWidth;
      final markerPaint = Paint()
        ..color = markerColor
        ..strokeWidth = markerWidth
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), markerPaint);
    }
  }

  @override
  bool shouldRepaint(_HistogramPainter oldDelegate) =>
      counts != oldDelegate.counts ||
      barColor != oldDelegate.barColor ||
      markerIndex != oldDelegate.markerIndex ||
      markerColor != oldDelegate.markerColor;
}
