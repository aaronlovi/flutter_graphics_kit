import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Bezier2.frm — interactive general-purpose
/// Bezier curve editor with N control points.
///
/// Users click to place control points, then the curve is drawn using
/// Bernstein polynomial blending. Control points can be dragged to reshape
/// the curve. A dt slider controls parametric sampling density, and control
/// point markers plus connecting lines can be toggled on/off.
class Bezier2Demo extends StatefulWidget {
  static const title = 'Chapter 11: Curves - Bezier Curves';

  static const _controlPanelWidth = 220.0;
  static const _defaultDt = 0.01;
  static const _minDt = 0.001;
  static const _maxDt = 0.1;
  static const _dtDivisions = 99;
  static const _controlPointRadius = 5.0;
  static const _hitTestRadius = 10.0;
  static const _curveStrokeWidth = 2.0;
  static const _controlLineStrokeWidth = 1.0;
  static const _controlPointStrokeWidth = 1.5;
  static const _curveColor = Color(0xFF1565C0);
  static const _controlPointColor = Color(0xFF000000);
  static const _controlLineColor = Color(0xFF888888);
  static const _minPointsForCurve = 3;
  static const _controlLineDashPattern = DashPattern.dot;
  static const _statusFontSize = 12.0;
  static const _statusTextAlpha = 178;

  const Bezier2Demo({super.key});

  @override
  State<Bezier2Demo> createState() => _Bezier2DemoState();
}

class _Bezier2DemoState extends State<Bezier2Demo> {
  final List<Offset> _controlPoints = [];
  double _dt = Bezier2Demo._defaultDt;
  bool _showControlPoints = true;
  bool _isPlacingPoints = true;
  int _draggingIndex = -1;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Bezier2Demo.title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: Bezier2Demo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SliderControl(
            label: 'dt',
            value: _dt,
            min: Bezier2Demo._minDt,
            max: Bezier2Demo._maxDt,
            divisions: Bezier2Demo._dtDivisions,
            displayValue: _dt.toStringAsFixed(3),
            onChanged: (v) => setState(() => _dt = v),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            title: const Text('Show Control Points'),
            value: _showControlPoints,
            contentPadding: EdgeInsets.zero,
            onChanged: (v) => setState(() => _showControlPoints = v!),
          ),
          const SizedBox(height: 12),
          _buildActionButtons(),
          const SizedBox(height: 16),
          _buildStatusText(),
        ],
      ),
    ),
  );

  Widget _buildActionButtons() => Row(
    children: [
      ElevatedButton(
        onPressed: _isPlacingPoints && _canDrawCurve ? _onGo : null,
        child: const Text('Go'),
      ),
      const SizedBox(width: 8),
      ElevatedButton(
        onPressed: _isPlacingPoints ? null : _onNew,
        child: const Text('New'),
      ),
    ],
  );

  Widget _buildStatusText() {
    final style = TextStyle(
      fontSize: Bezier2Demo._statusFontSize,
      color: Theme.of(context).colorScheme.onSurface.withAlpha(Bezier2Demo._statusTextAlpha),
    );
    if (_isPlacingPoints) {
      return Text(
        'Click to add control points.\n'
        '${_controlPoints.length} point${_controlPoints.length == 1 ? '' : 's'} placed.\n'
        'Need at least ${Bezier2Demo._minPointsForCurve} to draw.',
        style: style,
      );
    }
    return Text(
      '${_controlPoints.length} control points.\n'
      'Drag points to reshape.',
      style: style,
    );
  }

  bool get _canDrawCurve =>
      _controlPoints.length >= Bezier2Demo._minPointsForCurve;

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      onTapUp: _isPlacingPoints ? _onTapUp : null,
      child: CustomPaint(
        size: Size(constraints.maxWidth, constraints.maxHeight),
        painter: _BezierPainter(
          controlPoints: List.of(_controlPoints),
          dt: _dt,
          showControlPoints: _showControlPoints,
          isPlacingPoints: _isPlacingPoints,
        ),
      ),
    ),
  );

  void _onTapUp(TapUpDetails details) {
    setState(() => _controlPoints.add(details.localPosition));
  }

  void _onGo() {
    setState(() => _isPlacingPoints = false);
  }

  void _onNew() {
    setState(() {
      _controlPoints.clear();
      _isPlacingPoints = true;
      _draggingIndex = -1;
    });
  }

  void _onPanStart(DragStartDetails details) {
    if (_isPlacingPoints) return;
    final pos = details.localPosition;
    for (var i = 0; i < _controlPoints.length; i++) {
      if ((pos - _controlPoints[i]).distance <= Bezier2Demo._hitTestRadius) {
        _draggingIndex = i;
        return;
      }
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_draggingIndex < 0) return;
    setState(() => _controlPoints[_draggingIndex] = details.localPosition);
  }

  void _onPanEnd(DragEndDetails details) {
    _draggingIndex = -1;
  }
}

class _BezierPainter extends CustomPainter {
  final List<Offset> controlPoints;
  final double dt;
  final bool showControlPoints;
  final bool isPlacingPoints;

  _BezierPainter({
    required this.controlPoints,
    required this.dt,
    required this.showControlPoints,
    required this.isPlacingPoints,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (controlPoints.isEmpty) return;

    if (!isPlacingPoints && controlPoints.length >= Bezier2Demo._minPointsForCurve) {
      _drawCurve(canvas);
    }

    if (showControlPoints) {
      _drawControlLines(canvas);
      _drawControlPointMarkers(canvas);
    }
  }

  void _drawCurve(Canvas canvas) {
    final n = controlPoints.length - 1;
    final path = Path();
    final start = _evaluateBezier(n, 0.0);
    path.moveTo(start.dx, start.dy);

    var t = dt;
    while (t < 1.0) {
      final p = _evaluateBezier(n, t);
      path.lineTo(p.dx, p.dy);
      t += dt;
    }

    final end = _evaluateBezier(n, 1.0);
    path.lineTo(end.dx, end.dy);

    final paint = Paint()
      ..color = Bezier2Demo._curveColor
      ..strokeWidth = Bezier2Demo._curveStrokeWidth
      ..style = PaintingStyle.stroke
      ..strokeJoin = ui.StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  void _drawControlLines(Canvas canvas) {
    if (controlPoints.length < 2) return;

    final path = Path();
    path.moveTo(controlPoints[0].dx, controlPoints[0].dy);
    for (var i = 1; i < controlPoints.length; i++) {
      path.lineTo(controlPoints[i].dx, controlPoints[i].dy);
    }

    final dashedPath = path.dashed(Bezier2Demo._controlLineDashPattern);
    final paint = Paint()
      ..color = Bezier2Demo._controlLineColor
      ..strokeWidth = Bezier2Demo._controlLineStrokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawPath(dashedPath, paint);
  }

  void _drawControlPointMarkers(Canvas canvas) {
    final paint = Paint()
      ..color = Bezier2Demo._controlPointColor
      ..strokeWidth = Bezier2Demo._controlPointStrokeWidth
      ..style = PaintingStyle.stroke;

    for (final point in controlPoints) {
      canvas.drawRect(
        Rect.fromCenter(
          center: point,
          width: Bezier2Demo._controlPointRadius * 2,
          height: Bezier2Demo._controlPointRadius * 2,
        ),
        paint,
      );
    }
  }

  /// Evaluates the Bezier curve at parameter [t] using Bernstein polynomials.
  Offset _evaluateBezier(int n, double t) {
    var x = 0.0;
    var y = 0.0;
    for (var i = 0; i <= n; i++) {
      final b = _bernstein(i, n, t);
      x += controlPoints[i].dx * b;
      y += controlPoints[i].dy * b;
    }
    return Offset(x, y);
  }

  /// Bernstein basis polynomial: C(n,i) * t^i * (1-t)^(n-i).
  double _bernstein(int i, int n, double t) =>
      _binomialCoefficient(n, i) * pow(t, i) * pow(1 - t, n - i);

  /// Computes the binomial coefficient C(n, k) = n! / (k! * (n-k)!).
  double _binomialCoefficient(int n, int k) {
    if (k > n) return 0;
    if (k == 0 || k == n) return 1;
    var result = 1.0;
    for (var i = 0; i < k; i++) {
      result *= (n - i) / (i + 1);
    }
    return result;
  }

  @override
  bool shouldRepaint(_BezierPainter oldDelegate) =>
      oldDelegate.controlPoints != controlPoints ||
      oldDelegate.dt != dt ||
      oldDelegate.showControlPoints != showControlPoints ||
      oldDelegate.isPlacingPoints != isPlacingPoints;
}
