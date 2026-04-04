import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch11/Hermite.frm -- interactive Hermite curve
/// editor with draggable endpoints and adjustable tangent vectors.
class HermiteDemo extends StatefulWidget {
  /// Title shown in the app bar.
  static const title = 'Chapter 11: Curves - Hermite';

  /// Half-size of the square drawn at each control point.
  static const double controlPointRadius = 5.0;

  /// Hit-test radius for picking a control point on touch/mouse down.
  static const double hitTestRadius = 12.0;

  /// Stroke width for the curve.
  static const double curveStrokeWidth = 2.0;

  /// Stroke width for the tangent indicator lines.
  static const double tangentStrokeWidth = 1.0;

  /// Divisor for displaying tangent vectors as visual lines from endpoints.
  static const double tangentDisplayScale = 5.0;

  /// Step size for parametric evaluation of the curve.
  static const double defaultDt = 0.01;

  /// Minimum tangent vector component value.
  static const double tangentMin = -1000.0;

  /// Maximum tangent vector component value.
  static const double tangentMax = 1000.0;

  /// Number of slider divisions for tangent controls.
  static const int tangentDivisions = 200;

  /// Default tangent vector at endpoint 1.
  static const Offset defaultV1 = Offset(-500, -500);

  /// Default tangent vector at endpoint 2.
  static const Offset defaultV2 = Offset(-500, 500);

  /// Initial position of endpoint 1 as fraction of canvas size.
  static const double p1XFraction = 0.5;

  /// Initial position of endpoint 1 as fraction of canvas size.
  static const double p1YFraction = 0.7;

  /// Initial position of endpoint 2 as fraction of canvas size.
  static const double p2XFraction = 0.8;

  /// Initial position of endpoint 2 as fraction of canvas size.
  static const double p2YFraction = 0.5;

  /// Color of the Hermite curve.
  static const Color curveColor = Color(0xFF2196F3);

  /// Color of the control point markers.
  static const Color controlPointColor = Color(0xFF000000);

  /// Color of the tangent indicator lines.
  static const Color tangentColor = Color(0xFF888888);

  /// Sentinel value indicating no point is being dragged.
  static const int noDrag = -1;

  /// Dash pattern for tangent indicator lines.
  static const List<double> tangentDash = [4.0, 4.0];

  /// Number of decimal places shown for tangent slider values.
  static const int tangentDisplayPrecision = 0;

  /// Multiplier to convert radius to diameter for control point squares.
  static const double diameterMultiplier = 2.0;

  const HermiteDemo({super.key});

  @override
  State<HermiteDemo> createState() => _HermiteDemoState();
}

class _HermiteDemoState extends State<HermiteDemo> {
  /// The two endpoints of the Hermite curve.
  late List<Offset> _points;

  /// Tangent vector at endpoint 1.
  Offset _v1 = HermiteDemo.defaultV1;

  /// Tangent vector at endpoint 2.
  Offset _v2 = HermiteDemo.defaultV2;

  /// Whether to show control points and tangent lines.
  bool _showControlPoints = true;

  /// Index of the point currently being dragged, or [HermiteDemo.noDrag].
  int _dragIndex = HermiteDemo.noDrag;

  /// Whether initial positions have been set based on canvas size.
  bool _initialized = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(HermiteDemo.title)),
    body: Column(
      children: [
        _buildControls(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControls() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: SliderControl(
                label: 'Vx1',
                value: _v1.dx,
                min: HermiteDemo.tangentMin,
                max: HermiteDemo.tangentMax,
                divisions: HermiteDemo.tangentDivisions,
                displayValue: _v1.dx.toStringAsFixed(HermiteDemo.tangentDisplayPrecision),
                onChanged: (v) => setState(() => _v1 = Offset(v, _v1.dy)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SliderControl(
                label: 'Vy1',
                value: _v1.dy,
                min: HermiteDemo.tangentMin,
                max: HermiteDemo.tangentMax,
                divisions: HermiteDemo.tangentDivisions,
                displayValue: _v1.dy.toStringAsFixed(HermiteDemo.tangentDisplayPrecision),
                onChanged: (v) => setState(() => _v1 = Offset(_v1.dx, v)),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: SliderControl(
                label: 'Vx2',
                value: _v2.dx,
                min: HermiteDemo.tangentMin,
                max: HermiteDemo.tangentMax,
                divisions: HermiteDemo.tangentDivisions,
                displayValue: _v2.dx.toStringAsFixed(HermiteDemo.tangentDisplayPrecision),
                onChanged: (v) => setState(() => _v2 = Offset(v, _v2.dy)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SliderControl(
                label: 'Vy2',
                value: _v2.dy,
                min: HermiteDemo.tangentMin,
                max: HermiteDemo.tangentMax,
                divisions: HermiteDemo.tangentDivisions,
                displayValue: _v2.dy.toStringAsFixed(HermiteDemo.tangentDisplayPrecision),
                onChanged: (v) => setState(() => _v2 = Offset(_v2.dx, v)),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Checkbox(
              value: _showControlPoints,
              onChanged: (v) => setState(() => _showControlPoints = v!),
            ),
            const Text('Draw Control Points'),
          ],
        ),
      ],
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) {
      _initializePoints(constraints.maxWidth, constraints.maxHeight);
      return GestureDetector(
        onPanStart: (d) => _onPanStart(d, constraints),
        onPanUpdate: (d) => _onPanUpdate(d, constraints),
        onPanEnd: (_) => _onPanEnd(),
        child: CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _HermitePainter(
            points: _points,
            v1: _v1,
            v2: _v2,
            showControlPoints: _showControlPoints,
          ),
        ),
      );
    },
  );

  void _initializePoints(double width, double height) {
    if (_initialized) return;
    _initialized = true;
    _points = [
      Offset(width * HermiteDemo.p1XFraction, height * HermiteDemo.p1YFraction),
      Offset(
        width * HermiteDemo.p2XFraction,
        height * HermiteDemo.p2YFraction,
      ),
    ];
  }

  void _onPanStart(DragStartDetails details, BoxConstraints constraints) {
    final pos = details.localPosition;
    for (var i = 0; i < _points.length; i++) {
      final dist = (pos - _points[i]).distance;
      if (dist > HermiteDemo.hitTestRadius) continue;
      _dragIndex = i;
      return;
    }
  }

  void _onPanUpdate(DragUpdateDetails details, BoxConstraints constraints) {
    if (_dragIndex == HermiteDemo.noDrag) return;
    final pos = details.localPosition;
    final clamped = Offset(
      pos.dx.clamp(0, constraints.maxWidth),
      pos.dy.clamp(0, constraints.maxHeight),
    );
    setState(() => _points[_dragIndex] = clamped);
  }

  void _onPanEnd() {
    _dragIndex = HermiteDemo.noDrag;
  }
}

class _HermitePainter extends CustomPainter {
  final List<Offset> points;
  final Offset v1;
  final Offset v2;
  final bool showControlPoints;

  const _HermitePainter({
    required this.points,
    required this.v1,
    required this.v2,
    required this.showControlPoints,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final curve = HermiteCurve.fromEndpoints(
      p1: points[0],
      p2: points[1],
      v1: v1,
      v2: v2,
    );

    _drawCurve(canvas, curve);

    if (!showControlPoints) return;
    _drawControlPoints(canvas);
    _drawTangentLines(canvas);
  }

  void _drawCurve(Canvas canvas, HermiteCurve curve) {
    final path = curve.toPath(dt: HermiteDemo.defaultDt);
    final paint = Paint()
      ..color = HermiteDemo.curveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = HermiteDemo.curveStrokeWidth;
    canvas.drawPath(path, paint);
  }

  void _drawControlPoints(Canvas canvas) {
    final paint = Paint()..color = HermiteDemo.controlPointColor;
    for (final pt in points) {
      canvas.drawRect(
        Rect.fromCenter(
          center: pt,
          width: HermiteDemo.controlPointRadius * HermiteDemo.diameterMultiplier,
          height: HermiteDemo.controlPointRadius * HermiteDemo.diameterMultiplier,
        ),
        paint,
      );
    }
  }

  void _drawTangentLines(Canvas canvas) {
    final paint = Paint()
      ..color = HermiteDemo.tangentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = HermiteDemo.tangentStrokeWidth;

    final tangentPath1 = Path()
      ..moveTo(points[0].dx, points[0].dy)
      ..lineTo(
        points[0].dx + v1.dx / HermiteDemo.tangentDisplayScale,
        points[0].dy + v1.dy / HermiteDemo.tangentDisplayScale,
      );
    canvas.drawPath(
      tangentPath1.dashed(HermiteDemo.tangentDash),
      paint,
    );

    final tangentPath2 = Path()
      ..moveTo(points[1].dx, points[1].dy)
      ..lineTo(
        points[1].dx + v2.dx / HermiteDemo.tangentDisplayScale,
        points[1].dy + v2.dy / HermiteDemo.tangentDisplayScale,
      );
    canvas.drawPath(
      tangentPath2.dashed(HermiteDemo.tangentDash),
      paint,
    );
  }

  @override
  bool shouldRepaint(_HermitePainter oldDelegate) =>
      points != oldDelegate.points ||
      v1 != oldDelegate.v1 ||
      v2 != oldDelegate.v2 ||
      showControlPoints != oldDelegate.showControlPoints;
}
