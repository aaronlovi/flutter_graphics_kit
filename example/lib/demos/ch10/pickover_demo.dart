import 'dart:math';
import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/Pickover.frm — Pickover strange attractor
/// visualization. Iterates a 3D dynamical system and plots the resulting
/// points projected onto a selected 2D plane (XY, XZ, or YZ).
class PickoverDemo extends StatefulWidget {
  static const title = 'Chapter 10: Fractals - Pickover Attractor';

  static const _controlPanelWidth = 200.0;
  static const _pointRadius = 0.5;
  static const _iterationsPerFrame = 200;
  static const _defaultA = 2.0;
  static const _defaultB = 0.5;
  static const _defaultC = -0.6;
  static const _defaultD = -2.5;
  static const _defaultE = 1.0;
  static const _defaultX0 = 0.0;
  static const _defaultY0 = 0.0;
  static const _defaultZ0 = 0.0;
  static const _xMin = -2.1;
  static const _xMax = 2.1;
  static const _yMin = -2.1;
  static const _yMax = 2.1;
  static const _zMin = -1.2;
  static const _zMax = 1.2;
  static const _paramMin = -5.0;
  static const _paramMax = 5.0;
  static const _paramDivisions = 200;
  static const _initialMin = -2.0;
  static const _initialMax = 2.0;
  static const _initialDivisions = 80;
  static const _pointColor = Color(0xFFFF0000);
  static const _backgroundColor = Color(0xFF000000);
  static const _statusFontSize = 12.0;
  static const _maxPoints = 200000;
  static const _paramDecimalPlaces = 1;
  static const _initialDecimalPlaces = 2;

  const PickoverDemo({super.key});

  @override
  State<PickoverDemo> createState() => _PickoverDemoState();
}

enum _Projection { xy, xz, yz }

class _PickoverDemoState extends State<PickoverDemo>
    with SingleTickerProviderStateMixin {
  double _a = PickoverDemo._defaultA;
  double _b = PickoverDemo._defaultB;
  double _c = PickoverDemo._defaultC;
  double _d = PickoverDemo._defaultD;
  double _e = PickoverDemo._defaultE;
  double _x0 = PickoverDemo._defaultX0;
  double _y0 = PickoverDemo._defaultY0;
  double _z0 = PickoverDemo._defaultZ0;
  _Projection _projection = _Projection.xy;
  bool _running = false;

  // Current iteration state.
  double _x = 0;
  double _y = 0;
  double _z = 0;

  // Accumulated points to paint.
  List<Offset> _points = [];

  late Ticker _ticker;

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
    appBar: AppBar(title: const Text(PickoverDemo.title)),
    body: Row(
      children: [
        Expanded(child: _buildCanvas()),
        SizedBox(
          width: PickoverDemo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
      ],
    ),
  );

  Widget _buildCanvas() => ClipRect(
    child: CustomPaint(
      size: Size.infinite,
      painter: _PickoverPainter(points: _points),
    ),
  );

  Widget _buildControlPanel() => SingleChildScrollView(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildParamSlider('A', _a, (v) => _a = v),
        _buildParamSlider('B', _b, (v) => _b = v),
        _buildParamSlider('C', _c, (v) => _c = v),
        _buildParamSlider('D', _d, (v) => _d = v),
        _buildParamSlider('E', _e, (v) => _e = v),
        const SizedBox(height: 8),
        _buildInitialSlider('X0', _x0, (v) => _x0 = v),
        _buildInitialSlider('Y0', _y0, (v) => _y0 = v),
        _buildInitialSlider('Z0', _z0, (v) => _z0 = v),
        const SizedBox(height: 8),
        CompactRadioGroup<_Projection>(
          label: 'Projection',
          value: _projection,
          items: _Projection.values,
          nameOf: _projectionName,
          onChanged: (v) => setState(() => _projection = v),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton(
              onPressed: _running ? _stop : _start,
              child: Text(_running ? 'Stop' : 'Go'),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _running ? null : _clear,
              child: const Text('Clear'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Points: ${_points.length}',
          style: const TextStyle(fontSize: PickoverDemo._statusFontSize),
        ),
      ],
    ),
  );

  Widget _buildParamSlider(
    String label,
    double value,
    void Function(double) setter,
  ) => SliderControl(
    label: label,
    value: value,
    min: PickoverDemo._paramMin,
    max: PickoverDemo._paramMax,
    divisions: PickoverDemo._paramDivisions,
    displayValue: value.toStringAsFixed(PickoverDemo._paramDecimalPlaces),
    onChanged: _running ? null : (v) => setState(() => setter(v)),
  );

  Widget _buildInitialSlider(
    String label,
    double value,
    void Function(double) setter,
  ) => SliderControl(
    label: label,
    value: value,
    min: PickoverDemo._initialMin,
    max: PickoverDemo._initialMax,
    divisions: PickoverDemo._initialDivisions,
    displayValue: value.toStringAsFixed(PickoverDemo._initialDecimalPlaces),
    onChanged: _running ? null : (v) => setState(() => setter(v)),
  );

  String _projectionName(_Projection p) => switch (p) {
    _Projection.xy => 'XY',
    _Projection.xz => 'XZ',
    _Projection.yz => 'YZ',
  };

  void _start() {
    _x = _x0;
    _y = _y0;
    _z = _z0;
    _points = [];
    setState(() => _running = true);
    _ticker.start();
  }

  void _stop() {
    _ticker.stop();
    setState(() => _running = false);
  }

  void _clear() {
    setState(() => _points = []);
  }

  void _onTick(Duration elapsed) {
    if (!_running) return;
    if (_points.length >= PickoverDemo._maxPoints) {
      _stop();
      return;
    }

    final size = (context.findRenderObject() as RenderBox?)?.size;
    if (size == null) return;

    // Subtract control panel width to get canvas area.
    final canvasWidth = size.width - PickoverDemo._controlPanelWidth;
    final canvasHeight = size.height;
    if (canvasWidth <= 0 || canvasHeight <= 0) return;

    final newPoints = <Offset>[];
    final remaining = PickoverDemo._maxPoints - _points.length;
    final count = min(PickoverDemo._iterationsPerFrame, remaining);

    for (var i = 0; i < count; i++) {
      final x2 = sin(_a * _y) - _z * cos(_b * _x);
      final y2 = _z * sin(_c * _x) - cos(_d * _y);
      _z = _e * sin(_x);
      _x = x2;
      _y = y2;

      final offset = _projectPoint(
        _x, _y, _z,
        canvasWidth, canvasHeight,
      );
      newPoints.add(offset);
    }

    setState(() => _points = [..._points, ...newPoints]);
  }

  Offset _projectPoint(
    double x, double y, double z,
    double width, double height,
  ) {
    double hVal, vVal;
    double hMin, hMax, vMin, vMax;

    switch (_projection) {
      case _Projection.xy:
        hVal = x;
        vVal = y;
        hMin = PickoverDemo._xMin;
        hMax = PickoverDemo._xMax;
        vMin = PickoverDemo._yMin;
        vMax = PickoverDemo._yMax;
      case _Projection.xz:
        hVal = x;
        vVal = z;
        hMin = PickoverDemo._xMin;
        hMax = PickoverDemo._xMax;
        vMin = PickoverDemo._zMin;
        vMax = PickoverDemo._zMax;
      case _Projection.yz:
        hVal = y;
        vVal = z;
        hMin = PickoverDemo._yMin;
        hMax = PickoverDemo._yMax;
        vMin = PickoverDemo._zMin;
        vMax = PickoverDemo._zMax;
    }

    final px = (hVal - hMin) / (hMax - hMin) * width;
    final py = (vVal - vMin) / (vMax - vMin) * height;
    return Offset(px, py);
  }
}

class _PickoverPainter extends CustomPainter {
  final List<Offset> points;

  const _PickoverPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = PickoverDemo._backgroundColor,
    );

    if (points.isEmpty) return;

    final paint = Paint()
      ..color = PickoverDemo._pointColor
      ..strokeWidth = PickoverDemo._pointRadius
      ..strokeCap = StrokeCap.round;
    canvas.drawPoints(PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant _PickoverPainter oldDelegate) =>
      points.length != oldDelegate.points.length;
}
