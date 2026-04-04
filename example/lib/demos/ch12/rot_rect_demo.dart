import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch12/RotRect.frm — drag to draw rectangles that
/// are rotated around their centre by an adjustable angle, demonstrating 2D
/// rotation transformations.
class RotRectDemo extends StatefulWidget {
  static const _title = 'Chapter 12: 2-D Transformations - Rotated Rectangles';
  static const _minRectSize = 3.0;
  static const _defaultAngleDeg = 30.0;
  static const _minAngleDeg = 0.0;
  static const _maxAngleDeg = 360.0;
  static const _angleDivisions = 360;
  static const _outlineStrokeWidth = 1.5;
  static const _degreesToRadians = pi / 180;

  const RotRectDemo({super.key});

  @override
  State<RotRectDemo> createState() => _RotRectDemoState();
}

class _RotatedRect {
  final Rect rect;
  final double angleRadians;
  final Color color;

  const _RotatedRect({
    required this.rect,
    required this.angleRadians,
    required this.color,
  });
}

class _RotRectDemoState extends State<RotRectDemo> {
  final List<_RotatedRect> _rects = [];
  Rect? _rubberBand;
  Offset? _dragStart;
  double _angleDeg = RotRectDemo._defaultAngleDeg;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text(RotRectDemo._title),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildClearButton()],
  );

  Widget _buildClearButton() => IconButton(
    icon: const Icon(Icons.delete_outline),
    tooltip: 'Clear',
    onPressed: () => setState(() => _rects.clear()),
  );

  Widget _buildBody() => Column(
    children: [
      _buildAngleSlider(),
      Expanded(child: _buildCanvas()),
    ],
  );

  Widget _buildAngleSlider() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: SliderControl(
      label: 'Rotation angle',
      value: _angleDeg,
      min: RotRectDemo._minAngleDeg,
      max: RotRectDemo._maxAngleDeg,
      divisions: RotRectDemo._angleDivisions,
      displayValue: '${_angleDeg.round()}\u00B0',
      onChanged: (v) => setState(() => _angleDeg = v),
    ),
  );

  Widget _buildCanvas() => GestureDetector(
    onPanStart: _onPanStart,
    onPanUpdate: _onPanUpdate,
    onPanEnd: _onPanEnd,
    child: CustomPaint(
      size: Size.infinite,
      painter: _RotRectPainter(
        rects: _rects,
        rubberBand: _rubberBand,
      ),
    ),
  );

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
    final rb = _rubberBand;
    final isLargeEnough = rb != null &&
        rb.width > RotRectDemo._minRectSize &&
        rb.height > RotRectDemo._minRectSize;

    setState(() {
      if (isLargeEnough) {
        _rects.add(_RotatedRect(
          rect: rb,
          angleRadians: _angleDeg * RotRectDemo._degreesToRadians,
          color: randomColor(),
        ));
      }
      _rubberBand = null;
      _dragStart = null;
    });
  }
}

class _RotRectPainter extends CustomPainter {
  final List<_RotatedRect> rects;
  final Rect? rubberBand;

  _RotRectPainter({required this.rects, required this.rubberBand});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    final outlinePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = RotRectDemo._outlineStrokeWidth;

    for (final r in rects) {
      _drawRotatedRect(canvas, r, outlinePaint);
    }

    if (rubberBand != null) {
      _drawRubberBand(canvas, rubberBand!);
    }
  }

  void _drawRotatedRect(
    Canvas canvas,
    _RotatedRect r,
    Paint outlinePaint,
  ) {
    canvas.save();
    canvas.translate(r.rect.center.dx, r.rect.center.dy);
    canvas.rotate(r.angleRadians);

    final centred = Rect.fromCenter(
      center: Offset.zero,
      width: r.rect.width,
      height: r.rect.height,
    );

    canvas.drawRect(centred, Paint()..color = r.color);
    canvas.drawRect(centred, outlinePaint);
    canvas.restore();
  }

  void _drawRubberBand(Canvas canvas, Rect rect) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke;

    final path = Path()..addRect(rect);
    canvas.drawPath(path.dashed(rubberBandDash), paint);
  }

  @override
  bool shouldRepaint(covariant _RotRectPainter oldDelegate) =>
      oldDelegate.rubberBand != rubberBand ||
      oldDelegate.rects.length != rects.length;
}
