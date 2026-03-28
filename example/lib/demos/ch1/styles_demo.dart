import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch1/Styles.frm — interactive drawing tool
/// combining shape type, line style, fill pattern, colors, and stroke width.
/// Rubber band to place shapes on the canvas.
class StylesDemo extends StatefulWidget {
  const StylesDemo({super.key});

  @override
  State<StylesDemo> createState() => _StylesDemoState();
}

enum _ShapeType { line, box, circle, point }

class _DrawnShape {
  final _ShapeType type;
  final Rect bounds;
  final Color strokeColor;
  final Color fillColor;
  final FillPattern fillPattern;
  final List<double>? dashPattern;
  final double strokeWidth;

  const _DrawnShape({
    required this.type,
    required this.bounds,
    required this.strokeColor,
    required this.fillColor,
    required this.fillPattern,
    required this.dashPattern,
    required this.strokeWidth,
  });
}

class _StylesDemoState extends State<StylesDemo> {
  _ShapeType _shapeType = _ShapeType.line;
  Color _strokeColor = Colors.black;
  Color _fillColor = Colors.black;
  FillPattern _fillPattern = FillPattern.transparent;
  int _dashIndex = 0;
  double _strokeWidth = 1;

  final List<_DrawnShape> _shapes = [];
  Offset? _dragStart;
  Rect? _rubberBand;

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: _buildAppBar(context), body: _buildBody());
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Styles'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildClearButton()],
  );

  Widget _buildClearButton() => IconButton(
    icon: const Icon(Icons.delete_outline),
    tooltip: 'Clear',
    onPressed: () => setState(() => _shapes.clear()),
  );

  Widget _buildBody() => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _buildControls(),
      const VerticalDivider(width: 1),
      Expanded(child: _buildCanvas()),
    ],
  );

  Widget _buildControls() => SizedBox(
    width: 200,
    child: ListView(
      padding: const EdgeInsets.all(8),
      children: [
        _buildShapeSection(),
        const Divider(),
        _buildStrokeWidthSection(),
        const Divider(),
        _buildDrawStyleSection(),
        const Divider(),
        _buildFillStyleSection(),
        const Divider(),
        _buildColorSection('Stroke Color', _strokeColor, (c) {
          setState(() => _strokeColor = c);
        }),
        const Divider(),
        _buildColorSection('Fill Color', _fillColor, (c) {
          setState(() => _fillColor = c);
        }),
      ],
    ),
  );

  Widget _buildShapeSection() => CompactRadioGroup<_ShapeType>(
    label: 'Shape',
    value: _shapeType,
    items: _ShapeType.values,
    nameOf: (t) => t.name,
    onChanged: (v) => setState(() => _shapeType = v),
  );

  Widget _buildStrokeWidthSection() => SliderControl(
    label: 'Stroke Width',
    value: _strokeWidth,
    min: 1,
    max: 9,
    divisions: 8,
    displayValue: '${_strokeWidth.round()}',
    onChanged: (v) => setState(() => _strokeWidth = v),
  );

  Widget _buildDrawStyleSection() => CompactRadioGroup<int>(
    label: 'Draw Style',
    value: _dashIndex,
    items: List.generate(drawStyles.length, (i) => i),
    nameOf: (i) => drawStyles[i].name,
    onChanged: (v) => setState(() => _dashIndex = v),
  );

  Widget _buildFillStyleSection() => CompactRadioGroup<FillPattern>(
    label: 'Fill Style',
    value: _fillPattern,
    items: FillPattern.values,
    nameOf: (p) => p.name,
    onChanged: (v) => setState(() => _fillPattern = v),
  );

  Widget _buildColorSection(
    String label,
    Color current,
    ValueChanged<Color> onChanged,
  ) => CompactRadioGroup<Color>(
    label: label,
    value: current,
    items: colorChoices.map((c) => c.value).toList(),
    nameOf: (c) => colorChoices.firstWhere((ch) => ch.value == c).name,
    onChanged: onChanged,
  );

  Widget _buildCanvas() => GestureDetector(
    onPanStart: _onPanStart,
    onPanUpdate: _onPanUpdate,
    onPanEnd: _onPanEnd,
    child: CustomPaint(
      size: Size.infinite,
      painter: _StylesPainter(shapes: _shapes, rubberBand: _rubberBand),
    ),
  );

  List<double>? get _currentDashPattern => drawStyles[_dashIndex].pattern;

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _dragStart = details.localPosition;
      _rubberBand = Rect.fromPoints(_dragStart!, _dragStart!);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _rubberBand = Rect.fromPoints(_dragStart!, details.localPosition);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_rubberBand == null) return;

    setState(() {
      _shapes.add(
        _DrawnShape(
          type: _shapeType,
          bounds: _rubberBand!,
          strokeColor: _strokeColor,
          fillColor: _fillColor,
          fillPattern: _fillPattern,
          dashPattern: _currentDashPattern,
          strokeWidth: _strokeWidth,
        ),
      );
      _rubberBand = null;
      _dragStart = null;
    });
  }
}

class _StylesPainter extends CustomPainter {
  final List<_DrawnShape> shapes;
  final Rect? rubberBand;

  _StylesPainter({required this.shapes, required this.rubberBand});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);

    for (final shape in shapes) {
      _drawShape(canvas, shape);
    }

    if (rubberBand != null) {
      _drawRubberBand(canvas, rubberBand!);
    }
  }

  void _drawShape(Canvas canvas, _DrawnShape shape) {
    final fillPaint = Paint()..color = shape.fillColor;
    final strokePaint = Paint()
      ..color = shape.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = shape.strokeWidth;

    // Draw fill if not transparent.
    if (shape.fillPattern != FillPattern.transparent) {
      switch (shape.type) {
        case _ShapeType.box:
          canvas.drawFillPattern(
            shape.bounds,
            shape.fillPattern,
            paint: fillPaint,
          );
        case _ShapeType.circle:
          canvas.save();
          final ovalPath = Path()..addOval(shape.bounds);
          canvas.clipPath(ovalPath);
          canvas.drawFillPattern(
            shape.bounds,
            shape.fillPattern,
            paint: fillPaint,
          );
          canvas.restore();
        case _ShapeType.line:
        case _ShapeType.point:
          break;
      }
    }

    // Draw stroke.
    final isInvisible = shape.dashPattern != null && shape.dashPattern!.isEmpty;
    if (isInvisible) return;

    switch (shape.type) {
      case _ShapeType.line:
        _drawStroke(
          canvas,
          strokePaint,
          shape.dashPattern,
          () => Path()
            ..moveTo(shape.bounds.left, shape.bounds.top)
            ..lineTo(shape.bounds.right, shape.bounds.bottom),
        );
      case _ShapeType.box:
        _drawStroke(
          canvas,
          strokePaint,
          shape.dashPattern,
          () => Path()..addRect(shape.bounds),
        );
      case _ShapeType.circle:
        _drawStroke(
          canvas,
          strokePaint,
          shape.dashPattern,
          () => Path()..addOval(shape.bounds),
        );
      case _ShapeType.point:
        canvas.drawCircle(
          shape.bounds.bottomRight,
          shape.strokeWidth,
          Paint()..color = shape.strokeColor,
        );
    }
  }

  void _drawStroke(
    Canvas canvas,
    Paint paint,
    List<double>? dashPattern,
    Path Function() pathBuilder,
  ) {
    final path = pathBuilder();
    if (dashPattern != null) {
      canvas.drawPath(path.dashed(dashPattern), paint);
    } else {
      canvas.drawPath(path, paint);
    }
  }

  void _drawRubberBand(Canvas canvas, Rect rect) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke;
    final path = Path()..addRect(rect);
    canvas.drawPath(path.dashed(rubberBandDash), paint);
  }

  @override
  bool shouldRepaint(covariant _StylesPainter oldDelegate) =>
      oldDelegate.rubberBand != rubberBand ||
      oldDelegate.shapes.length != shapes.length;
}
