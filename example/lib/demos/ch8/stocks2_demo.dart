// Replicates vb_reference/Ch8/Stocks2.frm — scrolling stock ticker animation
// using Timer.periodic. Multiple stock lines perform a random walk with trend
// drift, scrolling left each frame as new data appears on the right edge.
//
// Stocks2 uses PaintPicture (high-level blit) in VB6; this Flutter version
// uses Timer.periodic for the frame loop, contrasting with Stocks2b which
// uses a Ticker.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';
import 'scrolling_stock.dart';

/// Scrolling stock ticker using Timer.periodic for frame pacing.
class Stocks2Demo extends StatefulWidget {
  static const _title = 'Chapter 8: Animation - Scrolling Stock Ticker';

  const Stocks2Demo({super.key});

  @override
  State<Stocks2Demo> createState() => _Stocks2DemoState();
}

class _Stocks2DemoState extends State<Stocks2Demo> {
  int _numStocks = ScrollingStockDefaults.defaultNumStocks;
  int _fps = ScrollingStockDefaults.defaultFps;
  bool _playing = false;

  final _sim = ScrollingStockSimulation();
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
          displayValue: '$_numStocks',
          onChanged: _playing
              ? (_) {}
              : (v) => setState(() => _numStocks = v.round()),
        ),
        SliderControl(
          label: 'Frames per second',
          value: _fps.toDouble(),
          min: ScrollingStockDefaults.minFps.toDouble(),
          max: ScrollingStockDefaults.maxFps.toDouble(),
          divisions:
              ScrollingStockDefaults.maxFps - ScrollingStockDefaults.minFps,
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
    _sim.init(_numStocks, _estimatedChartHeight);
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

  void _tick() {
    if (!_playing || !mounted) {
      _timer?.cancel();
      return;
    }

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final chartWidth = renderBox.size.width;
    final chartHeight =
        renderBox.size.height - ScrollingStockDefaults.controlPanelHeight;

    if (_sim.advance(chartWidth: chartWidth, chartHeight: chartHeight)) {
      setState(() {});
    }
  }

  double get _estimatedChartHeight {
    final box = context.findRenderObject() as RenderBox?;
    return (box?.size.height ?? ScrollingStockDefaults.fallbackHeight) -
        ScrollingStockDefaults.controlPanelHeight;
  }
}
