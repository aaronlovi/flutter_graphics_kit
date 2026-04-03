// Replicates vb_reference/Ch8/Stocks2.frm — scrolling stock ticker animation
// using Timer.periodic. Multiple stock lines perform a random walk with trend
// drift, scrolling left each frame as new data appears on the right edge.
//
// Stocks2 uses PaintPicture (high-level blit) in VB6; this Flutter version
// uses Timer.periodic for the frame loop, contrasting with Stocks2b which
// uses a Ticker.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Scrolling stock ticker using Timer.periodic for frame pacing.
class Stocks2Demo extends StatefulWidget {
  static const _title = 'Chapter 8: Animation - Scrolling Stock Ticker';

  /// Number of pixels the chart shifts left each frame.
  static const _scrollStep = 5.0;

  /// Maximum trend magnitude (clamped to +/- this value).
  static const _maxTrend = 10;

  /// Range of random trend adjustment each frame.
  static const _trendAdjustRange = 5;

  /// Trend bias when stock value is above the high threshold.
  static const _trendBiasHigh = -3;

  /// Trend bias when stock value is below the low threshold.
  static const _trendBiasLow = -1;

  /// Trend bias when stock value is in the normal range.
  static const _trendBiasNormal = -2;

  /// Range of initial random trend values.
  static const _initialTrendRange = 6;

  /// Offset subtracted from initial random trend to centre around zero.
  static const _initialTrendOffset = 3;

  /// Fraction of chart height for the initial value lower bound.
  static const _initialValueOffset = 0.3;

  /// Fraction of chart height for the initial value spread.
  static const _initialValueRange = 0.4;

  /// High threshold as a fraction of chart height.
  static const _highThreshold = 0.7;

  /// Low threshold as a fraction of chart height.
  static const _lowThreshold = 0.3;

  /// Stroke width for stock lines.
  static const _stockStrokeWidth = 2.0;

  /// Approximate height of the control panel for chart height estimation.
  static const _controlPanelHeight = 200.0;

  /// Default fallback for total widget height.
  static const _defaultHeight = 400.0;

  static const _minStocks = 1;
  static const _maxStocks = 15;
  static const _defaultStocks = 5;
  static const _minFps = 1;
  static const _maxFps = 60;
  static const _defaultFps = 20;

  /// Colors assigned to stock lines, cycling through this list.
  static const _stockColors = [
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

  const Stocks2Demo({super.key});

  @override
  State<Stocks2Demo> createState() => _Stocks2DemoState();
}

class _Stocks2DemoState extends State<Stocks2Demo> {
  int _numStocks = Stocks2Demo._defaultStocks;
  int _fps = Stocks2Demo._defaultFps;
  bool _playing = false;

  List<double> _stockValues = [];
  List<double> _stockTrends = [];

  /// Each stock's path as a list of (x, y) offsets in data coordinates.
  List<List<Offset>> _stockPaths = [];

  /// Current x position in data coordinates.
  double _currentX = 0;

  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Stocks2Demo._title)),
    body: Column(
      children: [
        Expanded(
          child: Container(
            color: Colors.white,
            child: ClipRect(
              child: CustomPaint(
                painter: _StockPainter(
                  stockPaths: _stockPaths,
                  currentX: _currentX,
                ),
                size: Size.infinite,
              ),
            ),
          ),
        ),
        _buildControls(),
      ],
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        SliderControl(
          label: 'Number of stocks',
          value: _numStocks.toDouble(),
          min: Stocks2Demo._minStocks.toDouble(),
          max: Stocks2Demo._maxStocks.toDouble(),
          divisions: Stocks2Demo._maxStocks - Stocks2Demo._minStocks,
          displayValue: '$_numStocks',
          onChanged: _playing
              ? (_) {}
              : (v) => setState(() => _numStocks = v.round()),
        ),
        SliderControl(
          label: 'Frames per second',
          value: _fps.toDouble(),
          min: Stocks2Demo._minFps.toDouble(),
          max: Stocks2Demo._maxFps.toDouble(),
          divisions: Stocks2Demo._maxFps - Stocks2Demo._minFps,
          displayValue: '$_fps',
          onChanged: (v) {
            setState(() => _fps = v.round());
            if (_playing) _restartTimer();
          },
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _togglePlayback,
          child: Text(_playing ? 'Stop' : 'Start'),
        ),
      ],
    ),
  );

  void _togglePlayback() {
    if (_playing) {
      _stop();
    } else {
      _start();
    }
  }

  void _start() {
    _initData();
    setState(() => _playing = true);
    _restartTimer();
  }

  void _stop() {
    _timer?.cancel();
    setState(() => _playing = false);
  }

  void _restartTimer() {
    _timer?.cancel();
    final interval = Duration(
      milliseconds: Duration.millisecondsPerSecond ~/ _fps,
    );
    _timer = Timer.periodic(interval, (_) => _tick());
  }

  void _initData() {
    final chartHeight = _estimatedChartHeight;

    _stockValues = List.generate(
      _numStocks,
      (_) =>
          chartHeight * Stocks2Demo._initialValueOffset +
          rng.nextDouble() * chartHeight * Stocks2Demo._initialValueRange,
    );
    _stockTrends = List.generate(
      _numStocks,
      (_) => (rng.nextInt(Stocks2Demo._initialTrendRange) -
              Stocks2Demo._initialTrendOffset)
          .toDouble(),
    );
    _stockPaths = List.generate(
      _numStocks,
      (i) => [Offset(0, _stockValues[i])],
    );
    _currentX = 0;
  }

  void _tick() {
    if (!_playing || !mounted) {
      _timer?.cancel();
      return;
    }

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final chartWidth = renderBox.size.width;
    final chartHeight =
        renderBox.size.height - Stocks2Demo._controlPanelHeight;
    if (chartHeight <= 0) return;

    final bigValue = chartHeight * Stocks2Demo._highThreshold;
    final smallValue = chartHeight * Stocks2Demo._lowThreshold;

    _currentX += Stocks2Demo._scrollStep;

    for (var i = 0; i < _numStocks; i++) {
      final newValue = _computeNewValue(i, bigValue, smallValue);
      _stockValues[i] = newValue;
      _stockPaths[i].add(Offset(_currentX, newValue));
    }

    // Trim points that have scrolled off-screen.
    final leftEdge = _currentX - chartWidth;
    for (var i = 0; i < _numStocks; i++) {
      while (_stockPaths[i].length > 1 && _stockPaths[i][1].dx < leftEdge) {
        _stockPaths[i].removeAt(0);
      }
    }

    setState(() {});
  }

  double _computeNewValue(
    int stockIndex,
    double bigValue,
    double smallValue,
  ) {
    final newValue = _stockValues[stockIndex] + _stockTrends[stockIndex];

    if (newValue > bigValue) {
      _stockTrends[stockIndex] +=
          rng.nextInt(Stocks2Demo._trendAdjustRange) +
              Stocks2Demo._trendBiasHigh;
    } else if (newValue < smallValue) {
      _stockTrends[stockIndex] +=
          rng.nextInt(Stocks2Demo._trendAdjustRange) +
              Stocks2Demo._trendBiasLow;
    } else {
      _stockTrends[stockIndex] +=
          rng.nextInt(Stocks2Demo._trendAdjustRange) +
              Stocks2Demo._trendBiasNormal;
    }

    _stockTrends[stockIndex] = _stockTrends[stockIndex].clamp(
      -Stocks2Demo._maxTrend.toDouble(),
      Stocks2Demo._maxTrend.toDouble(),
    );

    return newValue;
  }

  double get _estimatedChartHeight {
    final box = context.findRenderObject() as RenderBox?;
    return (box?.size.height ?? Stocks2Demo._defaultHeight) -
        Stocks2Demo._controlPanelHeight;
  }
}

class _StockPainter extends CustomPainter {
  final List<List<Offset>> stockPaths;
  final double currentX;

  _StockPainter({required this.stockPaths, required this.currentX});

  @override
  void paint(Canvas canvas, Size size) {
    if (stockPaths.isEmpty) return;

    final offsetX = currentX - size.width;

    for (var i = 0; i < stockPaths.length; i++) {
      final path = stockPaths[i];
      if (path.length < 2) continue;

      final paint = Paint()
        ..color =
            Stocks2Demo._stockColors[i % Stocks2Demo._stockColors.length]
        ..strokeWidth = Stocks2Demo._stockStrokeWidth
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
  bool shouldRepaint(covariant _StockPainter oldDelegate) =>
      currentX != oldDelegate.currentX;
}
