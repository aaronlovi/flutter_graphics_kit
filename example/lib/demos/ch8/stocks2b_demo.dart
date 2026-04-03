import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../widgets/slider_control.dart';
import 'scrolling_stock.dart';

/// Replicates vb_reference/Ch8/Stocks2b.frm — scrolling stock ticker
/// with configurable number of stocks and frame rate. Multiple stock
/// lines scroll leftward with random trend-based value updates.
///
/// Uses a [Ticker] for frame pacing, contrasting with Stocks2 which uses
/// Timer.periodic.
class Stocks2bDemo extends StatefulWidget {
  static const _title = 'Chapter 8: Animation - Scrolling Stocks';

  const Stocks2bDemo({super.key});

  @override
  State<Stocks2bDemo> createState() => _Stocks2bDemoState();
}

class _Stocks2bDemoState extends State<Stocks2bDemo>
    with SingleTickerProviderStateMixin {
  int _numStocks = ScrollingStockDefaults.defaultNumStocks;
  double _fps = ScrollingStockDefaults.defaultFps.toDouble();
  bool _playing = false;

  late Ticker _ticker;
  Duration _lastFrameTime = Duration.zero;

  final _sim = ScrollingStockSimulation();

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
                painter: ScrollingStockPainter(
                  stockPaths: _sim.stockPaths,
                  currentX: _sim.currentX,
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
          min: ScrollingStockDefaults.minStocks.toDouble(),
          max: ScrollingStockDefaults.maxStocks.toDouble(),
          divisions:
              ScrollingStockDefaults.maxStocks -
              ScrollingStockDefaults.minStocks,
          displayValue: _numStocks.toString(),
          onChanged: (v) {
            setState(() => _numStocks = v.round());
            if (_playing) _restart();
          },
        ),
        SliderControl(
          label: 'Frames per second',
          value: _fps,
          min: ScrollingStockDefaults.minFps.toDouble(),
          max: ScrollingStockDefaults.maxFps.toDouble(),
          divisions:
              ScrollingStockDefaults.maxFps - ScrollingStockDefaults.minFps,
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
    final height = context.size?.height ?? ScrollingStockDefaults.fallbackHeight;
    final chartHeight = height - ScrollingStockDefaults.controlPanelHeight;
    _sim.init(_numStocks, chartHeight);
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

  void _onTick(Duration elapsed) {
    if (!_playing) return;

    final frameDuration = Duration(
      milliseconds: (Duration.millisecondsPerSecond / _fps).round(),
    );
    if (elapsed - _lastFrameTime < frameDuration) return;
    _lastFrameTime = elapsed;

    _advanceFrame();
  }

  void _advanceFrame() {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final chartWidth = renderBox.size.width;
    final chartHeight =
        renderBox.size.height - ScrollingStockDefaults.controlPanelHeight;

    if (_sim.advance(chartWidth: chartWidth, chartHeight: chartHeight)) {
      setState(() {});
    }
  }
}
