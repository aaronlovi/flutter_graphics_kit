import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch8/Stocks2b.frm — scrolling stock ticker
/// with configurable number of stocks and frame rate. Multiple stock
/// lines scroll leftward with random trend-based value updates.
class Stocks2bDemo extends StatefulWidget {
  static const _title = 'Chapter 8: Animation - Scrolling Stocks';
  static const _defaultNumStocks = 5;
  static const _minStocks = 1;
  static const _maxStocks = 15;
  static const _defaultFps = 20.0;
  static const _minFps = 1.0;
  static const _maxFps = 60.0;
  static const _scrollStep = 5.0;
  static const _initialValueMinFraction = 0.3;
  static const _initialValueRangeFraction = 0.4;
  static const _upperBoundFraction = 0.7;
  static const _lowerBoundFraction = 0.3;
  static const _initialTrendRange = 6;
  static const _initialTrendOffset = 3;
  static const _trendChangeRange = 5;
  static const _trendChangeAboveBias = 3;
  static const _trendChangeBelowBias = 1;
  static const _trendChangeNormalBias = 2;
  static const _maxTrend = 10;
  static const _stockStrokeWidth = 2.0;
  static const _fallbackHeight = 400.0;
  static const _controlPanelHeight = 200.0;
  static const _msPerSecond = 1000;

  /// Colors for stock lines, cycling through for each stock index.
  static const _stockColors = [
    Color(0xFFF44336), // red
    Color(0xFF2196F3), // blue
    Color(0xFF4CAF50), // green
    Color(0xFFFF9800), // orange
    Color(0xFF9C27B0), // purple
    Color(0xFF00BCD4), // cyan
    Color(0xFFFFEB3B), // yellow
    Color(0xFFE91E63), // pink
    Color(0xFF795548), // brown
    Color(0xFF607D8B), // blue grey
    Color(0xFF8BC34A), // light green
    Color(0xFF3F51B5), // indigo
    Color(0xFFFF5722), // deep orange
    Color(0xFF009688), // teal
    Color(0xFF673AB7), // deep purple
  ];

  const Stocks2bDemo({super.key});

  @override
  State<Stocks2bDemo> createState() => _Stocks2bDemoState();
}

class _Stocks2bDemoState extends State<Stocks2bDemo>
    with SingleTickerProviderStateMixin {
  int _numStocks = Stocks2bDemo._defaultNumStocks;
  double _fps = Stocks2bDemo._defaultFps;
  bool _playing = false;

  late Ticker _ticker;
  Duration _lastFrameTime = Duration.zero;

  List<double> _stockValues = [];
  List<double> _stockTrends = [];

  /// Accumulated line segments per stock, stored as (x, y) pairs.
  /// Each stock has a list of offsets representing its price path.
  List<List<Offset>> _stockPaths = [];
  double _currentX = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Stocks2bDemo._title)),
    body: Column(
      children: [
        Expanded(
          child: Container(
            color: Colors.white,
            child: ClipRect(
              child: CustomPaint(
                painter: _StocksPainter(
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
          min: Stocks2bDemo._minStocks.toDouble(),
          max: Stocks2bDemo._maxStocks.toDouble(),
          divisions:
              Stocks2bDemo._maxStocks - Stocks2bDemo._minStocks,
          displayValue: _numStocks.toString(),
          onChanged: (v) {
            setState(() => _numStocks = v.round());
            if (_playing) _restart();
          },
        ),
        SliderControl(
          label: 'Frames per second',
          value: _fps,
          min: Stocks2bDemo._minFps,
          max: Stocks2bDemo._maxFps,
          divisions: (Stocks2bDemo._maxFps - Stocks2bDemo._minFps).round(),
          displayValue: _fps.round().toString(),
          onChanged: (v) => setState(() => _fps = v),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _togglePlaying,
          child: Text(_playing ? 'Stop' : 'Start'),
        ),
      ],
    ),
  );

  void _togglePlaying() {
    if (_playing) {
      _stop();
    } else {
      _start();
    }
  }

  void _start() {
    _initData();
    setState(() => _playing = true);
    _lastFrameTime = Duration.zero;
    _ticker.start();
  }

  void _stop() {
    _ticker.stop();
    setState(() => _playing = false);
  }

  void _restart() {
    _stop();
    _start();
  }

  void _initData() {
    final height = context.size?.height ?? Stocks2bDemo._fallbackHeight;
    final chartHeight = height - Stocks2bDemo._controlPanelHeight;

    _stockValues = List.generate(
      _numStocks,
      (_) =>
          chartHeight * Stocks2bDemo._initialValueMinFraction +
          rng.nextDouble() * chartHeight * Stocks2bDemo._initialValueRangeFraction,
    );
    _stockTrends = List.generate(
      _numStocks,
      (_) =>
          (rng.nextInt(Stocks2bDemo._initialTrendRange) -
                  Stocks2bDemo._initialTrendOffset)
              .toDouble(),
    );
    _stockPaths = List.generate(_numStocks, (i) => [Offset(0, _stockValues[i])]);
    _currentX = 0;
  }

  void _onTick(Duration elapsed) {
    if (!_playing) return;

    final frameDuration = Duration(
      milliseconds: (Stocks2bDemo._msPerSecond / _fps).round(),
    );
    if (elapsed - _lastFrameTime < frameDuration) return;
    _lastFrameTime = elapsed;

    _advanceFrame();
  }

  void _advanceFrame() {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final chartWidth = renderBox.size.width;
    final chartHeight = renderBox.size.height - Stocks2bDemo._controlPanelHeight;
    if (chartHeight <= 0) return;

    final bigValue = chartHeight * Stocks2bDemo._upperBoundFraction;
    final smallValue = chartHeight * Stocks2bDemo._lowerBoundFraction;

    _currentX += Stocks2bDemo._scrollStep;

    for (var i = 0; i < _numStocks; i++) {
      final newValue = _computeNewValue(i, bigValue, smallValue);
      _stockValues[i] = newValue;
      _stockPaths[i].add(Offset(_currentX, newValue));
    }

    // Trim old points that have scrolled off screen.
    final leftEdge = _currentX - chartWidth;
    for (var i = 0; i < _numStocks; i++) {
      while (_stockPaths[i].length > 1 && _stockPaths[i][1].dx < leftEdge) {
        _stockPaths[i].removeAt(0);
      }
    }

    setState(() {});
  }

  double _computeNewValue(int stockIndex, double bigValue, double smallValue) {
    final oldValue = _stockValues[stockIndex];
    var trend = _stockTrends[stockIndex];
    final newValue = oldValue + trend;

    // Update the trend with a bias depending on position.
    if (newValue > bigValue) {
      trend += rng.nextInt(Stocks2bDemo._trendChangeRange) -
          Stocks2bDemo._trendChangeAboveBias;
    } else if (newValue < smallValue) {
      trend += rng.nextInt(Stocks2bDemo._trendChangeRange) -
          Stocks2bDemo._trendChangeBelowBias;
    } else {
      trend += rng.nextInt(Stocks2bDemo._trendChangeRange) -
          Stocks2bDemo._trendChangeNormalBias;
    }

    // Clamp trend.
    trend = trend.clamp(
      -Stocks2bDemo._maxTrend.toDouble(),
      Stocks2bDemo._maxTrend.toDouble(),
    );
    _stockTrends[stockIndex] = trend;

    return newValue;
  }
}

class _StocksPainter extends CustomPainter {
  final List<List<Offset>> stockPaths;
  final double currentX;

  _StocksPainter({required this.stockPaths, required this.currentX});

  @override
  void paint(Canvas canvas, Size size) {
    if (stockPaths.isEmpty) return;

    // The viewport shows [currentX - size.width, currentX].
    final offsetX = currentX - size.width;

    for (var i = 0; i < stockPaths.length; i++) {
      final path = stockPaths[i];
      if (path.length < 2) continue;

      final paint = Paint()
        ..color = Stocks2bDemo._stockColors[i % Stocks2bDemo._stockColors.length]
        ..strokeWidth = Stocks2bDemo._stockStrokeWidth
        ..style = PaintingStyle.stroke;

      final drawPath = Path();
      drawPath.moveTo(path.first.dx - offsetX, path.first.dy);
      for (var j = 1; j < path.length; j++) {
        drawPath.lineTo(path[j].dx - offsetX, path[j].dy);
      }
      canvas.drawPath(drawPath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StocksPainter oldDelegate) =>
      currentX != oldDelegate.currentX;
}
