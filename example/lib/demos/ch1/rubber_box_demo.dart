import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';

/// Replicates vb_reference/Ch1/RubrBox.frm — click and drag to draw a
/// rubber band selection rectangle, which becomes a filled rectangle in a
/// random color on mouse up.
class RubberBoxDemo extends StatefulWidget {
  static const _minRectSize = 1.0;

  const RubberBoxDemo({super.key});

  @override
  State<RubberBoxDemo> createState() => _RubberBoxDemoState();
}

class _RubberBoxDemoState extends State<RubberBoxDemo> {
  final List<ColoredRect> _rects = [];
  Rect? _rubberBand;
  Offset? _dragStart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Rubber Box'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildClearButton()],
  );

  Widget _buildClearButton() => IconButton(
    icon: const Icon(Icons.delete_outline),
    tooltip: 'Clear',
    onPressed: () => setState(() => _rects.clear()),
  );

  Widget _buildBody() => GestureDetector(
    onPanStart: _onPanStart,
    onPanUpdate: _onPanUpdate,
    onPanEnd: _onPanEnd,
    child: CustomPaint(
      size: Size.infinite,
      painter: _RubberBoxPainter(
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
    if (_rubberBand != null &&
        _rubberBand!.width > RubberBoxDemo._minRectSize &&
        _rubberBand!.height > RubberBoxDemo._minRectSize) {
      setState(() {
        _rects.add(ColoredRect(rect: _rubberBand!, color: _randomColor()));
        _rubberBand = null;
        _dragStart = null;
      });
    } else {
      setState(() {
        _rubberBand = null;
        _dragStart = null;
      });
    }
  }

  Color _randomColor() => Color.fromARGB(
    255,
    rng.nextInt(256),
    rng.nextInt(256),
    rng.nextInt(256),
  );
}

class _RubberBoxPainter extends CustomPainter {
  static const _rubberBandDash = [4.0, 4.0];
  final List<ColoredRect> rects;
  final Rect? rubberBand;

  _RubberBoxPainter({required this.rects, required this.rubberBand});

  @override
  void paint(Canvas canvas, Size size) {
    // Draw white background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    // Draw completed rectangles.
    final outlinePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke;

    for (final r in rects) {
      canvas.drawRect(r.rect, Paint()..color = r.color);
      canvas.drawRect(r.rect, outlinePaint);
    }

    // Draw rubber band.
    if (rubberBand != null) {
      _drawRubberBand(canvas, rubberBand!);
    }
  }

  void _drawRubberBand(Canvas canvas, Rect rect) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final path = Path()..addRect(rect);
    canvas.drawPath(path.dashed(_rubberBandDash), paint);
  }

  @override
  bool shouldRepaint(covariant _RubberBoxPainter oldDelegate) =>
      oldDelegate.rubberBand != rubberBand ||
      oldDelegate.rects.length != rects.length;
}
