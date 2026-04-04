import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch12/Aspect.frm — demonstrates aspect-ratio-
/// constrained rubber band selection. The user drags to draw a rectangle
/// whose height/width ratio is locked to a configurable aspect ratio.
class AspectDemo extends StatefulWidget {
  static const _minRectSize = 1.0;
  static const _minAspect = 0.1;
  static const _maxAspect = 5.0;
  static const _defaultAspect = 1.0;
  static const _aspectDivisions = 49;
  static const _rubberBandStrokeWidth = 1.0;
  static const _outlineStrokeWidth = 1.0;
  static const _controlPanelWidth = 260.0;

  const AspectDemo({super.key});

  @override
  State<AspectDemo> createState() => _AspectDemoState();
}

class _AspectDemoState extends State<AspectDemo> {
  final List<ColoredRect> _rects = [];
  Rect? _rubberBand;
  Offset? _dragStart;
  double _aspectRatio = AspectDemo._defaultAspect;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 12: 2D Coordinates - Aspect Ratio'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildClearButton()],
  );

  Widget _buildClearButton() => IconButton(
    icon: const Icon(Icons.delete_outline),
    tooltip: 'Clear',
    onPressed: () => setState(() => _rects.clear()),
  );

  Widget _buildBody() => Row(
    children: [
      _buildControlPanel(),
      const VerticalDivider(width: 1),
      Expanded(child: _buildCanvas()),
    ],
  );

  Widget _buildControlPanel() => SizedBox(
    width: AspectDemo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: SliderControl(
        label: 'Aspect Ratio (H/W)',
        value: _aspectRatio,
        min: AspectDemo._minAspect,
        max: AspectDemo._maxAspect,
        divisions: AspectDemo._aspectDivisions,
        displayValue: _aspectRatio.toStringAsFixed(1),
        onChanged: (v) => setState(() => _aspectRatio = v),
      ),
    ),
  );

  Widget _buildCanvas() => GestureDetector(
    onPanStart: _onPanStart,
    onPanUpdate: _onPanUpdate,
    onPanEnd: _onPanEnd,
    child: CustomPaint(
      size: Size.infinite,
      painter: _AspectPainter(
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
    if (_dragStart == null) return;
    setState(() {
      _rubberBand = _adjustedRect(_dragStart!, details.localPosition);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final rb = _rubberBand;
    final isLargeEnough = rb != null &&
        rb.width > AspectDemo._minRectSize &&
        rb.height > AspectDemo._minRectSize;

    setState(() {
      if (isLargeEnough) {
        _rects.add(ColoredRect(rect: rb, color: randomColor()));
      }
      _rubberBand = null;
      _dragStart = null;
    });
  }

  /// Adjusts the rectangle from [start] to [end] so that its height/width
  /// ratio matches [_aspectRatio], following the VB6 AdjustAspect logic.
  Rect _adjustedRect(Offset start, Offset end) {
    var wid = end.dx - start.dx;
    var hgt = end.dy - start.dy;

    if (wid == 0 || hgt == 0 || _aspectRatio == 0) {
      return Rect.fromPoints(start, end);
    }

    final currentAspect = (hgt / wid).abs();
    final sign = (hgt / wid).sign;

    if (currentAspect > _aspectRatio) {
      // Too tall and thin — make it wider.
      wid = sign * hgt / _aspectRatio;
    } else {
      // Too short and wide — make it taller.
      hgt = sign * _aspectRatio * wid;
    }

    return Rect.fromPoints(start, Offset(start.dx + wid, start.dy + hgt));
  }
}

class _AspectPainter extends CustomPainter {
  final List<ColoredRect> rects;
  final Rect? rubberBand;

  _AspectPainter({required this.rects, required this.rubberBand});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    final outlinePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = AspectDemo._outlineStrokeWidth;

    for (final r in rects) {
      canvas.drawRect(r.rect, Paint()..color = r.color);
      canvas.drawRect(r.rect, outlinePaint);
    }

    if (rubberBand != null) {
      _drawRubberBand(canvas, rubberBand!);
    }
  }

  void _drawRubberBand(Canvas canvas, Rect rect) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = AspectDemo._rubberBandStrokeWidth;

    final path = Path()..addRect(rect);
    canvas.drawPath(path.dashed(rubberBandDash), paint);
  }

  @override
  bool shouldRepaint(covariant _AspectPainter oldDelegate) =>
      oldDelegate.rubberBand != rubberBand ||
      oldDelegate.rects.length != rects.length;
}
