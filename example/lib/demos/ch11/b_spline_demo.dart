import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/BSpline.frm — interactive B-spline curve
/// editor. Users click to place control points, then the curve is drawn
/// using the Cox-de Boor recursive blending function with a uniform knot
/// vector. The order (K), step size (dt), control point visibility, and
/// integer t-value crosshair markers are all adjustable.
class BSplineDemo extends StatefulWidget {
  static const title = 'Chapter 11: Curves - B-Spline';

  static const _controlPanelHeight = 140.0;
  static const _controlPointRadius = 4.0;
  static const _curveStrokeWidth = 2.0;
  static const _controlLineStrokeWidth = 1.0;
  static const _tMarkerHalfLength = 5.0;
  static const _tMarkerStrokeWidth = 2.0;
  static const _hitTestRadius = 8.0;
  static const _minOrder = 2;
  static const _maxOrder = 10;
  static const _defaultOrder = 3;
  static const _minDt = 0.01;
  static const _maxDt = 0.20;
  static const _defaultDt = 0.05;
  static const _dtDivisions = 19;
  static const _controlLineDashOn = 4.0;
  static const _controlLineDashOff = 4.0;
  static const _curveColor = Color(0xFF000000);
  static const _controlPointColor = Color(0xFF000000);
  static const _controlLineColor = Color(0xFF666666);
  static const _tMarkerColor = Color(0xFFFF0000);

  const BSplineDemo({super.key});

  @override
  State<BSplineDemo> createState() => _BSplineDemoState();
}

class _BSplineDemoState extends State<BSplineDemo> {
  final _points = <Offset>[];
  int _order = BSplineDemo._defaultOrder;
  double _dt = BSplineDemo._defaultDt;
  bool _showControlPoints = true;
  bool _showTValues = false;
  bool _isPlacing = true;
  int _draggingIndex = -1;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(BSplineDemo.title)),
    body: Column(
      children: [
        SizedBox(
          height: BSplineDemo._controlPanelHeight,
          child: _buildControlPanel(),
        ),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: SliderControl(
                label: 'Order (K)',
                value: _order.toDouble(),
                min: BSplineDemo._minOrder.toDouble(),
                max: BSplineDemo._maxOrder.toDouble(),
                divisions:
                    BSplineDemo._maxOrder - BSplineDemo._minOrder,
                displayValue: '$_order',
                onChanged: (v) => setState(() => _order = v.round()),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: SliderControl(
                label: 'Step (dt)',
                value: _dt,
                min: BSplineDemo._minDt,
                max: BSplineDemo._maxDt,
                divisions: BSplineDemo._dtDivisions,
                displayValue: _dt.toStringAsFixed(2),
                onChanged: (v) => setState(() => _dt = v),
              ),
            ),
          ],
        ),
        Row(
          children: [
            _buildCheckbox('Control Points', _showControlPoints, (v) {
              setState(() => _showControlPoints = v ?? _showControlPoints);
            }),
            _buildCheckbox('Show t Values', _showTValues, (v) {
              setState(() => _showTValues = v ?? _showTValues);
            }),
            const Spacer(),
            _buildActionButtons(),
          ],
        ),
      ],
    ),
  );

  Widget _buildCheckbox(
    String label,
    bool value,
    ValueChanged<bool?> onChanged,
  ) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Checkbox(value: value, onChanged: onChanged),
      Text(label),
    ],
  );

  Widget _buildActionButtons() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ElevatedButton(
        onPressed: _isPlacing && _points.length >= _order ? _onGo : null,
        child: const Text('Go'),
      ),
      const SizedBox(width: 8),
      ElevatedButton(
        onPressed: _isPlacing ? null : _onNew,
        child: const Text('New'),
      ),
    ],
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => GestureDetector(
      onPanStart: (details) => _onPointerDown(details.localPosition),
      onPanUpdate: (details) => _onPointerMove(details.localPosition),
      onPanEnd: (_) => _onPointerUp(),
      child: CustomPaint(
        size: Size(constraints.maxWidth, constraints.maxHeight),
        painter: _BSplinePainter(
          points: _points,
          order: _order,
          dt: _dt,
          showControlPoints: _showControlPoints && !_isPlacing,
          showTValues: _showTValues && !_isPlacing,
          isPlacing: _isPlacing,
        ),
      ),
    ),
  );

  void _onGo() {
    setState(() => _isPlacing = false);
  }

  void _onNew() {
    setState(() {
      _points.clear();
      _isPlacing = true;
    });
  }

  void _onPointerDown(Offset position) {
    if (_isPlacing) {
      setState(() => _points.add(position));
      return;
    }
    // Find closest point within hit radius.
    for (var i = 0; i < _points.length; i++) {
      if ((_points[i] - position).distance <= BSplineDemo._hitTestRadius) {
        _draggingIndex = i;
        return;
      }
    }
  }

  void _onPointerMove(Offset position) {
    if (_draggingIndex < 0) return;
    setState(() => _points[_draggingIndex] = position);
  }

  void _onPointerUp() {
    _draggingIndex = -1;
  }
}

class _BSplinePainter extends CustomPainter {
  final List<Offset> points;
  final int order;
  final double dt;
  final bool showControlPoints;
  final bool showTValues;
  final bool isPlacing;

  _BSplinePainter({
    required this.points,
    required this.order,
    required this.dt,
    required this.showControlPoints,
    required this.showTValues,
    required this.isPlacing,
  });

  int get _maxPt => points.length - 1;
  double get _maxT => (_maxPt - order + 2).toDouble();

  @override
  void paint(Canvas canvas, Size size) {
    if (isPlacing) {
      _drawControlPoints(canvas);
      return;
    }
    if (points.length < order) return;

    _drawCurve(canvas);

    if (showControlPoints) {
      _drawControlLines(canvas);
      _drawControlPoints(canvas);
    }

    if (showTValues) {
      _drawTMarkers(canvas);
    }
  }

  void _drawCurve(Canvas canvas) {
    final paint = Paint()
      ..color = BSplineDemo._curveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = BSplineDemo._curveStrokeWidth;

    final path = Path();
    final startPt = _evaluate(0);
    path.moveTo(startPt.dx, startPt.dy);

    var t = dt;
    while (t < _maxT) {
      final pt = _evaluate(t);
      path.lineTo(pt.dx, pt.dy);
      t += dt;
    }
    final endPt = _evaluate(_maxT);
    path.lineTo(endPt.dx, endPt.dy);

    canvas.drawPath(path, paint);
  }

  void _drawControlPoints(Canvas canvas) {
    final paint = Paint()
      ..color = BSplineDemo._controlPointColor
      ..style = PaintingStyle.fill;
    for (final pt in points) {
      canvas.drawRect(
        Rect.fromCenter(
          center: pt,
          width: BSplineDemo._controlPointRadius * 2,
          height: BSplineDemo._controlPointRadius * 2,
        ),
        paint,
      );
    }
  }

  void _drawControlLines(Canvas canvas) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = BSplineDemo._controlLineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = BSplineDemo._controlLineStrokeWidth;

    final path = Path();
    path.moveTo(points[0].dx, points[0].dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    // Dash the control polygon line.
    final dashedPath = path.dashed([
      BSplineDemo._controlLineDashOn,
      BSplineDemo._controlLineDashOff,
    ]);
    canvas.drawPath(dashedPath, paint);
  }

  void _drawTMarkers(Canvas canvas) {
    final paint = Paint()
      ..color = BSplineDemo._tMarkerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = BSplineDemo._tMarkerStrokeWidth;
    for (var t = 0.0; t <= _maxT; t += 1.0) {
      final pt = _evaluate(t);
      // Draw a small crosshair at each integer t.
      canvas.drawLine(
        Offset(pt.dx, pt.dy - BSplineDemo._tMarkerHalfLength),
        Offset(pt.dx, pt.dy + BSplineDemo._tMarkerHalfLength),
        paint,
      );
      canvas.drawLine(
        Offset(pt.dx - BSplineDemo._tMarkerHalfLength, pt.dy),
        Offset(pt.dx + BSplineDemo._tMarkerHalfLength, pt.dy),
        paint,
      );
    }
  }

  /// Evaluate the B-spline at parameter [t].
  Offset _evaluate(double t) {
    var x = 0.0;
    var y = 0.0;
    for (var i = 0; i <= _maxPt; i++) {
      final b = _blend(i, order, t);
      x += points[i].dx * b;
      y += points[i].dy * b;
    }
    return Offset(x, y);
  }

  /// Cox-de Boor recursive blending function.
  double _blend(int i, int k, double t) {
    if (k == 1) {
      final ki = _knot(i);
      final ki1 = _knot(i + 1);
      if (ki <= t && t < ki1) return 1;
      if (t == _maxT && ki <= t && t <= ki1) return 1;
      return 0;
    }

    final denom1 = _knot(i + k - 1) - _knot(i);
    final value1 = denom1 == 0
        ? 0.0
        : (t - _knot(i)) * _blend(i, k - 1, t) / denom1;

    final denom2 = _knot(i + k) - _knot(i + 1);
    final value2 = denom2 == 0
        ? 0.0
        : (_knot(i + k) - t) * _blend(i + 1, k - 1, t) / denom2;

    return value1 + value2;
  }

  /// Uniform knot vector clamped at both ends (same as VB6 Knot function).
  int _knot(int i) {
    if (i < order) return 0;
    if (i <= _maxPt) return i - order + 1;
    return _maxPt - order + 2;
  }

  @override
  bool shouldRepaint(_BSplinePainter oldDelegate) =>
      points != oldDelegate.points ||
      order != oldDelegate.order ||
      dt != oldDelegate.dt ||
      showControlPoints != oldDelegate.showControlPoints ||
      showTValues != oldDelegate.showTValues ||
      isPlacing != oldDelegate.isPlacing;
}
