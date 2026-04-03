import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch8/Stocks1.frm — an animated stock ticker bar
/// chart. Ten stocks perform a random walk across 100 frames. Bars are green
/// above the midline and red below it, drawn over a two-tone background.
class Stocks1Demo extends StatefulWidget {
  static const _numStocks = 10;
  static const _numFrames = 100;
  static const _initialValueMin = 30;
  static const _initialValueRange = 41;
  static const _stepRange = 11;
  static const _stepOffset = 5;
  static const _clampMin = 0;
  static const _clampMax = 100;
  static const _clampLowReplace = 5;
  static const _clampHighReplace = 95;
  static const _midline = 50.0;
  static const _dataMax = 100.0;
  static const _barWidthFraction = 0.75;
  static const _defaultFps = 10.0;
  static const _minFps = 1.0;
  static const _maxFps = 30.0;
  static const _topBackgroundColor = Color(0xFF808080);
  static const _bottomBackgroundColor = Color(0xFFFFFFFF);
  static const _aboveMidlineColor = Color(0xFF4CAF50);
  static const _belowMidlineColor = Color(0xFFF44336);
  static const _midlineColor = Color(0xFF000000);
  static const _midlineStrokeWidth = 2.0;
  static const _dayLabelFontSize = 14.0;
  static const _millisPerSecond = 1000.0;
  static const _fpsDivisions = 29;
  static const _marginUnits = 2.0;
  static const _marginLeft = 1;

  const Stocks1Demo({super.key});

  @override
  State<Stocks1Demo> createState() => _Stocks1DemoState();
}

class _Stocks1DemoState extends State<Stocks1Demo> {
  late List<List<int>> _data;
  int _currentFrame = 0;
  bool _playing = false;
  double _fps = Stocks1Demo._defaultFps;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  // -- Private methods --

  void _initData() {
    _data = List.generate(Stocks1Demo._numFrames, (_) =>
        List.filled(Stocks1Demo._numStocks, 0));

    // Set initial values between 30 and 70.
    for (var s = 0; s < Stocks1Demo._numStocks; s++) {
      _data[0][s] = rng.nextInt(Stocks1Demo._initialValueRange) +
          Stocks1Demo._initialValueMin;
    }

    // Random walk: each value is up to +/- 5 from the previous frame.
    for (var f = 1; f < Stocks1Demo._numFrames; f++) {
      for (var s = 0; s < Stocks1Demo._numStocks; s++) {
        var value = _data[f - 1][s] +
            rng.nextInt(Stocks1Demo._stepRange) - Stocks1Demo._stepOffset;
        if (value < Stocks1Demo._clampMin) value = Stocks1Demo._clampLowReplace;
        if (value > Stocks1Demo._clampMax) {
          value = Stocks1Demo._clampHighReplace;
        }
        _data[f][s] = value;
      }
    }
  }

  void _togglePlayback() {
    if (_playing) {
      _stop();
    } else {
      _start();
    }
  }

  void _start() {
    _initData();
    setState(() {
      _currentFrame = 0;
      _playing = true;
    });
    _scheduleTimer();
  }

  void _stop() {
    _timer?.cancel();
    setState(() => _playing = false);
  }

  void _scheduleTimer() {
    _timer?.cancel();
    final interval = Duration(
      milliseconds: (Stocks1Demo._millisPerSecond / _fps).round(),
    );
    _timer = Timer.periodic(interval, (_) {
      if (!_playing) return;
      setState(() {
        _currentFrame++;
        if (_currentFrame >= Stocks1Demo._numFrames) {
          _playing = false;
          _timer?.cancel();
        }
      });
    });
  }

  void _onFpsChanged(double value) {
    setState(() => _fps = value);
    if (_playing) _scheduleTimer();
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 8: Animation - Stock Ticker'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Column(
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: CustomPaint(
            size: Size.infinite,
            painter: _StocksPainter(
              frameData: _currentFrame < Stocks1Demo._numFrames
                  ? _data[_currentFrame]
                  : _data[Stocks1Demo._numFrames - 1],
            ),
          ),
        ),
      ),
      _buildControls(),
    ],
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    child: Row(
      children: [
        ElevatedButton(
          onPressed: _togglePlayback,
          child: Text(_playing ? 'Stop' : 'Start'),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: SliderControl(
            label: 'Frames/sec',
            value: _fps,
            min: Stocks1Demo._minFps,
            max: Stocks1Demo._maxFps,
            divisions: Stocks1Demo._fpsDivisions,
            displayValue: _fps.round().toString(),
            onChanged: _onFpsChanged,
          ),
        ),
        const SizedBox(width: 16),
        Text(
          'Day: ${_currentFrame + 1}',
          style: const TextStyle(fontSize: Stocks1Demo._dayLabelFontSize),
        ),
      ],
    ),
  );
}

class _StocksPainter extends CustomPainter {
  static const _yPaddingFraction = 0.05;

  final List<int> frameData;

  _StocksPainter({required this.frameData});

  @override
  void paint(Canvas canvas, Size size) {
    final numStocks = frameData.length;
    final totalUnits = numStocks + Stocks1Demo._marginUnits;
    final barUnit = size.width / totalUnits;

    final yMapper = RangeMapper(
      inputMin: Stocks1Demo._clampMin.toDouble(),
      inputMax: Stocks1Demo._dataMax,
      outputMin: size.height * (1.0 - _yPaddingFraction),
      outputMax: size.height * _yPaddingFraction,
    );

    final midlineY = yMapper.map(Stocks1Demo._midline);

    // Draw two-tone background.
    canvas.drawRect(
      Rect.fromLTRB(0, 0, size.width, midlineY),
      Paint()..color = Stocks1Demo._topBackgroundColor,
    );
    canvas.drawRect(
      Rect.fromLTRB(0, midlineY, size.width, size.height),
      Paint()..color = Stocks1Demo._bottomBackgroundColor,
    );

    // Draw bars.
    final greenPaint = Paint()..color = Stocks1Demo._aboveMidlineColor;
    final redPaint = Paint()..color = Stocks1Demo._belowMidlineColor;

    for (var s = 0; s < numStocks; s++) {
      final value = frameData[s].toDouble();
      final barLeft = (s + Stocks1Demo._marginLeft) * barUnit;
      final barRight = barLeft + Stocks1Demo._barWidthFraction * barUnit;
      final valueY = yMapper.map(value);

      if (value > Stocks1Demo._midline) {
        // Red from top to midline, green from midline down to value.
        canvas.drawRect(
          Rect.fromLTRB(barLeft, yMapper.map(Stocks1Demo._dataMax), barRight, midlineY),
          redPaint,
        );
        canvas.drawRect(
          Rect.fromLTRB(barLeft, midlineY, barRight, valueY),
          greenPaint,
        );
      } else {
        // Red from top down to value.
        canvas.drawRect(
          Rect.fromLTRB(barLeft, yMapper.map(Stocks1Demo._dataMax), barRight, valueY),
          redPaint,
        );
      }
    }

    // Draw midline.
    final midlinePaint = Paint()
      ..color = Stocks1Demo._midlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = Stocks1Demo._midlineStrokeWidth;
    canvas.drawLine(Offset(0, midlineY), Offset(size.width, midlineY), midlinePaint);
  }

  @override
  bool shouldRepaint(covariant _StocksPainter oldDelegate) =>
      oldDelegate.frameData != frameData;
}
