import 'package:flutter/material.dart';

import '../../utils.dart';

/// Shared constants and helpers for the Ch8 scrolling stock demos
/// (Stocks2 and Stocks2b).
///
/// The two demos differ only in frame-pacing strategy (Timer.periodic vs
/// Ticker), so the simulation logic, data model, and painter live here.
abstract final class ScrollingStockDefaults {
  static const defaultNumStocks = 5;
  static const minStocks = 1;
  static const maxStocks = 15;
  static const defaultFps = 20;
  static const minFps = 1;
  static const maxFps = 60;

  /// Number of pixels the chart shifts left each frame.
  static const scrollStep = 5.0;

  /// Maximum trend magnitude (clamped to +/- this value).
  static const maxTrend = 10;

  /// Range of random trend adjustment each frame.
  static const trendAdjustRange = 5;

  /// Trend bias when stock value is above the high threshold.
  static const trendBiasAbove = 3;

  /// Trend bias when stock value is below the low threshold.
  static const trendBiasBelow = 1;

  /// Trend bias when stock value is in the normal range.
  static const trendBiasNormal = 2;

  /// Range of initial random trend values.
  static const initialTrendRange = 6;

  /// Offset subtracted from initial random trend to centre around zero.
  static const initialTrendOffset = 3;

  /// Fraction of chart height for the initial value lower bound.
  static const initialValueMinFraction = 0.3;

  /// Fraction of chart height for the initial value spread.
  static const initialValueRangeFraction = 0.4;

  /// High threshold as a fraction of chart height.
  static const upperBoundFraction = 0.7;

  /// Low threshold as a fraction of chart height.
  static const lowerBoundFraction = 0.3;

  /// Stroke width for stock lines.
  static const stockStrokeWidth = 2.0;

  /// Approximate height of the control panel for chart height estimation.
  static const controlPanelHeight = 200.0;

  /// Default fallback for total widget height.
  static const fallbackHeight = 400.0;

  /// Colors assigned to stock lines, cycling through this list.
  /// Provides 15 distinct colours matching the VB6 QBColor palette count.
  static const stockColors = [
    Color(0xFF2196F3), // blue
    Color(0xFFF44336), // red
    Color(0xFF4CAF50), // green
    Color(0xFFFF9800), // orange
    Color(0xFF9C27B0), // purple
    Color(0xFF00BCD4), // cyan
    Color(0xFFE91E63), // pink
    Color(0xFF8BC34A), // light green
    Color(0xFFFF5722), // deep orange
    Color(0xFF3F51B5), // indigo
    Color(0xFF009688), // teal
    Color(0xFFCDDC39), // lime
    Color(0xFF795548), // brown
    Color(0xFF607D8B), // blue grey
    Color(0xFFFFC107), // amber
  ];
}

/// Mutable simulation state for a scrolling stock chart.
///
/// Both Stocks2 (Timer) and Stocks2b (Ticker) hold an instance of this class
/// and delegate data initialisation, frame advancement, and new-value
/// computation to it.
class ScrollingStockSimulation {
  List<double> stockValues = [];
  List<double> stockTrends = [];

  /// Each stock's path as a list of (x, y) offsets in data coordinates.
  List<List<Offset>> stockPaths = [];

  /// Current x position in data coordinates.
  double currentX = 0;

  /// Initialises stock values and trends for [numStocks] lines, using
  /// [chartHeight] to scale initial positions.
  void init(int numStocks, double chartHeight) {
    stockValues = List.generate(
      numStocks,
      (_) =>
          chartHeight * ScrollingStockDefaults.initialValueMinFraction +
          rng.nextDouble() *
              chartHeight *
              ScrollingStockDefaults.initialValueRangeFraction,
    );
    stockTrends = List.generate(
      numStocks,
      (_) => (rng.nextInt(ScrollingStockDefaults.initialTrendRange) -
              ScrollingStockDefaults.initialTrendOffset)
          .toDouble(),
    );
    stockPaths =
        List.generate(numStocks, (i) => [Offset(0, stockValues[i])]);
    currentX = 0;
  }

  /// Advances the simulation by one frame given the visible chart dimensions.
  ///
  /// Returns `true` if the frame was advanced, `false` if [chartHeight] is
  /// non-positive.
  bool advance({required double chartWidth, required double chartHeight}) {
    if (chartHeight <= 0) return false;

    final bigValue = chartHeight * ScrollingStockDefaults.upperBoundFraction;
    final smallValue =
        chartHeight * ScrollingStockDefaults.lowerBoundFraction;

    currentX += ScrollingStockDefaults.scrollStep;

    for (var i = 0; i < stockValues.length; i++) {
      final newValue = _computeNewValue(i, bigValue, smallValue);
      stockValues[i] = newValue;
      stockPaths[i].add(Offset(currentX, newValue));
    }

    // Trim points that have scrolled off-screen.
    final leftEdge = currentX - chartWidth;
    for (var i = 0; i < stockPaths.length; i++) {
      while (stockPaths[i].length > 1 && stockPaths[i][1].dx < leftEdge) {
        stockPaths[i].removeAt(0);
      }
    }

    return true;
  }

  double _computeNewValue(
    int stockIndex,
    double bigValue,
    double smallValue,
  ) {
    final newValue = stockValues[stockIndex] + stockTrends[stockIndex];

    if (newValue > bigValue) {
      stockTrends[stockIndex] +=
          rng.nextInt(ScrollingStockDefaults.trendAdjustRange) -
              ScrollingStockDefaults.trendBiasAbove;
    } else if (newValue < smallValue) {
      stockTrends[stockIndex] +=
          rng.nextInt(ScrollingStockDefaults.trendAdjustRange) -
              ScrollingStockDefaults.trendBiasBelow;
    } else {
      stockTrends[stockIndex] +=
          rng.nextInt(ScrollingStockDefaults.trendAdjustRange) -
              ScrollingStockDefaults.trendBiasNormal;
    }

    stockTrends[stockIndex] = stockTrends[stockIndex].clamp(
      -ScrollingStockDefaults.maxTrend.toDouble(),
      ScrollingStockDefaults.maxTrend.toDouble(),
    );

    return newValue;
  }
}

/// Painter for a scrolling multi-line stock chart.
///
/// Shared between Stocks2 (Timer) and Stocks2b (Ticker) demos.
class ScrollingStockPainter extends CustomPainter {
  final List<List<Offset>> stockPaths;
  final double currentX;

  ScrollingStockPainter({
    required this.stockPaths,
    required this.currentX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (stockPaths.isEmpty) return;

    final offsetX = currentX - size.width;

    for (var i = 0; i < stockPaths.length; i++) {
      final path = stockPaths[i];
      if (path.length < 2) continue;

      final paint = Paint()
        ..color = ScrollingStockDefaults
            .stockColors[i % ScrollingStockDefaults.stockColors.length]
        ..strokeWidth = ScrollingStockDefaults.stockStrokeWidth
        ..style = PaintingStyle.stroke;

      final drawPath = Path()
        ..moveTo(path.first.dx - offsetX, path.first.dy);
      for (var j = 1; j < path.length; j++) {
        drawPath.lineTo(path[j].dx - offsetX, path[j].dy);
      }
      canvas.drawPath(drawPath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ScrollingStockPainter oldDelegate) =>
      currentX != oldDelegate.currentX;
}
