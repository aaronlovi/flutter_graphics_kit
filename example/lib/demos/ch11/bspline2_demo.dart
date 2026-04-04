import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/BSpline2.frm — interactive periodic uniform
/// B-spline curve editor with draggable control points.
///
/// Users click to place control points, then the curve is drawn using the
/// Cox-de Boor recursive blending function with uniform integer knots. Control
/// points can be dragged to reshape the curve in real time. The order (K) and
/// parametric step size (dt) are adjustable via sliders.
class BSpline2Demo extends StatefulWidget {
  static const title = 'Chapter 11: Curves - B-Spline (Periodic)';

  static const _controlPanelWidth = 220.0;
  static const _defaultOrder = 3;
  static const _minOrder = 2;
  static const _maxOrder = 8;
  static const _defaultDt = 0.05;
  static const _minDt = 0.01;
  static const _maxDt = 0.20;
  static const _dtDivisions = 19;
  static const _controlPointRadius = 5.0;
  static const _controlPointHitRadius = 10.0;
  static const _curveStrokeWidth = 2.0;
  static const _controlLineStrokeWidth = 1.0;
  static const _tMarkerSize = 5.0;
  static const _tMarkerStrokeWidth = 1.5;
  static const _curveColor = Color(0xFF1565C0);
  static const _controlPointColor = Color(0xFF000000);
  static const _controlLineColor = Color(0xFF888888);
  static const _tMarkerColor = Color(0xFFE53935);
  static const _instructionFontSize = 12.0;
  static const _checkboxLabelFontSize = 13.0;
  static const _borderColor = Color(0xFFE0E0E0);
  static const _checkboxSize = 24.0;

  const BSpline2Demo({super.key});

  @override
  State<BSpline2Demo> createState() => _BSpline2DemoState();
}

class _BSpline2DemoState extends State<BSpline2Demo> {
  final List<Offset> _controlPoints = [];
  int _order = BSpline2Demo._defaultOrder;
  double _dt = BSpline2Demo._defaultDt;
  bool _showControlPoints = true;
  bool _showTValues = false;
  int _draggingIndex = -1;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(BSpline2Demo.title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: BSpline2Demo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInstructions(),
          const SizedBox(height: 16),
          SliderControl(
            label: 'Order (K)',
            value: _order.toDouble(),
            min: BSpline2Demo._minOrder.toDouble(),
            max: BSpline2Demo._maxOrder.toDouble(),
            divisions: BSpline2Demo._maxOrder - BSpline2Demo._minOrder,
            displayValue: '$_order',
            onChanged: (v) => setState(() => _order = v.round()),
          ),
          const SizedBox(height: 8),
          SliderControl(
            label: 'Step (dt)',
            value: _dt,
            min: BSpline2Demo._minDt,
            max: BSpline2Demo._maxDt,
            divisions: BSpline2Demo._dtDivisions,
            displayValue: _dt.toStringAsFixed(2),
            onChanged: (v) => setState(() => _dt = v),
          ),
          const SizedBox(height: 16),
          _buildCheckbox('Show Control Points', _showControlPoints, (v) {
            setState(() => _showControlPoints = v ?? _showControlPoints);
          }),
          _buildCheckbox('Show t Values', _showTValues, (v) {
            setState(() => _showTValues = v ?? _showTValues);
          }),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _controlPoints.isEmpty ? null : _clear,
            child: const Text('Clear'),
          ),
        ],
      ),
    ),
  );

  Widget _buildInstructions() => Text(
    'Click on the canvas to place control points. '
    'Drag existing points to reshape the curve.',
    style: TextStyle(
      fontSize: BSpline2Demo._instructionFontSize,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );

  Widget _buildCheckbox(
    String label,
    bool value,
    ValueChanged<bool?> onChanged,
  ) =>
      Row(
        children: [
          SizedBox(
            width: BSpline2Demo._checkboxSize,
            height: BSpline2Demo._checkboxSize,
            child: Checkbox(value: value, onChanged: onChanged),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: BSpline2Demo._checkboxLabelFontSize,
              ),
            ),
          ),
        ],
      );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => GestureDetector(
      onPanStart: (details) => _onPanStart(details.localPosition),
      onPanUpdate: (details) => _onPanUpdate(details.localPosition),
      onPanEnd: (_) => _onPanEnd(),
      onTapUp: (details) => _onTapUp(details.localPosition),
      child: CustomPaint(
        size: Size(constraints.maxWidth, constraints.maxHeight),
        painter: _BSplinePainter(
          controlPoints: _controlPoints,
          order: _effectiveOrder,
          dt: _dt,
          showControlPoints: _showControlPoints,
          showTValues: _showTValues,
        ),
      ),
    ),
  );

  int get _effectiveOrder => _controlPoints.length < BSpline2Demo._minOrder
      ? BSpline2Demo._minOrder
      : _order.clamp(BSpline2Demo._minOrder, _controlPoints.length);

  int _findClosestPoint(Offset position) {
    for (var i = 0; i < _controlPoints.length; i++) {
      if ((_controlPoints[i] - position).distance <=
          BSpline2Demo._controlPointHitRadius) {
        return i;
      }
    }
    return -1;
  }

  void _onTapUp(Offset position) {
    // Only add a point if we didn't just drag.
    if (_draggingIndex >= 0) return;
    final closest = _findClosestPoint(position);
    if (closest >= 0) return;
    setState(() => _controlPoints.add(position));
  }

  void _onPanStart(Offset position) {
    _draggingIndex = _findClosestPoint(position);
  }

  void _onPanUpdate(Offset position) {
    if (_draggingIndex < 0) return;
    setState(() => _controlPoints[_draggingIndex] = position);
  }

  void _onPanEnd() {
    _draggingIndex = -1;
  }

  void _clear() {
    setState(() => _controlPoints.clear());
  }
}

class _BSplinePainter extends CustomPainter {
  final List<Offset> controlPoints;
  final int order;
  final double dt;
  final bool showControlPoints;
  final bool showTValues;

  const _BSplinePainter({
    required this.controlPoints,
    required this.order,
    required this.dt,
    required this.showControlPoints,
    required this.showTValues,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw a border around the canvas area.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = BSpline2Demo._borderColor
        ..style = PaintingStyle.stroke,
    );

    if (controlPoints.length < 2) {
      _drawControlPointDots(canvas);
      return;
    }

    _drawCurve(canvas);

    if (showControlPoints) {
      _drawControlPolygon(canvas);
      _drawControlPointDots(canvas);
    }

    if (showTValues) {
      _drawTMarkers(canvas);
    }
  }

  void _drawCurve(Canvas canvas) {
    final points = bsplineCurve(controlPoints, order, dt);
    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = BSpline2Demo._curveColor
        ..strokeWidth = BSpline2Demo._curveStrokeWidth
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawControlPolygon(Canvas canvas) {
    if (controlPoints.isEmpty) return;

    final path = Path()
      ..moveTo(controlPoints.last.dx, controlPoints.last.dy);
    for (final pt in controlPoints) {
      path.lineTo(pt.dx, pt.dy);
    }

    final dashPattern = DashPattern.dot;
    canvas.drawPath(
      path.dashed(dashPattern),
      Paint()
        ..color = BSpline2Demo._controlLineColor
        ..strokeWidth = BSpline2Demo._controlLineStrokeWidth
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawControlPointDots(Canvas canvas) {
    final paint = Paint()..color = BSpline2Demo._controlPointColor;
    for (final pt in controlPoints) {
      canvas.drawRect(
        Rect.fromCenter(
          center: pt,
          width: BSpline2Demo._controlPointRadius * 2,
          height: BSpline2Demo._controlPointRadius * 2,
        ),
        paint,
      );
    }
  }

  void _drawTMarkers(Canvas canvas) {
    if (controlPoints.length < 2) return;

    final maxT = controlPoints.length.toDouble();
    final paint = Paint()
      ..color = BSpline2Demo._tMarkerColor
      ..strokeWidth = BSpline2Demo._tMarkerStrokeWidth
      ..style = PaintingStyle.stroke;

    for (var t = 0.0; t <= maxT; t += 1.0) {
      final pt = bsplinePoint(controlPoints, order, t.clamp(0, maxT));
      final s = BSpline2Demo._tMarkerSize;
      // Draw a small cross at integer t values.
      canvas.drawLine(Offset(pt.dx, pt.dy - s), Offset(pt.dx, pt.dy + s), paint);
      canvas.drawLine(Offset(pt.dx - s, pt.dy), Offset(pt.dx + s, pt.dy), paint);
    }
  }

  @override
  bool shouldRepaint(_BSplinePainter oldDelegate) =>
      controlPoints != oldDelegate.controlPoints ||
      order != oldDelegate.order ||
      dt != oldDelegate.dt ||
      showControlPoints != oldDelegate.showControlPoints ||
      showTValues != oldDelegate.showTValues;
}
