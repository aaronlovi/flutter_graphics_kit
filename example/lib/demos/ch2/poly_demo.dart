import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch2/Poly.frm — demonstrates four ways to draw
/// connected points: Polyline (open), Polygon (closed+filled),
/// PolyPolyline (multiple open), PolyPolygon (multiple closed+filled).
/// In Flutter, all map to Path with sub-paths.
class PolyDemo extends StatelessWidget {
  static const _logicalWidth = 160.0;
  static const _logicalHeight = 110.0;

  const PolyDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 2: Drawing - Poly'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        Expanded(child: _buildRow(_topPanels)),
        const SizedBox(height: 16),
        Expanded(child: _buildRow(_bottomPanels)),
      ],
    ),
  );

  Widget _buildRow(List<_PanelDef> panels) => Row(
    children: [
      for (var i = 0; i < panels.length; i++) ...[
        if (i > 0) const SizedBox(width: 16),
        Expanded(child: _buildPanel(panels[i])),
      ],
    ],
  );

  Widget _buildPanel(_PanelDef panel) => Column(
    children: [
      Text(panel.label, style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _PolyPainter(
            shapes: panel.shapes,
            filled: panel.filled,
          ),
        ),
      ),
    ],
  );
}

class _PolyPainter extends CustomPainter {
  static const _strokeWidth = 1.5;

  final List<List<Offset>> shapes;
  final bool filled;

  _PolyPainter({required this.shapes, required this.filled});

  @override
  void paint(Canvas canvas, Size size) {
    final xMapper = RangeMapper(
      inputMin: 0,
      inputMax: PolyDemo._logicalWidth,
      outputMin: 0,
      outputMax: size.width,
    );
    final yMapper = RangeMapper(
      inputMin: 0,
      inputMax: PolyDemo._logicalHeight,
      outputMin: 0,
      outputMax: size.height,
    );

    final path = Path();
    for (final shape in shapes) {
      for (var i = 0; i < shape.length; i++) {
        final x = xMapper.map(shape[i].dx);
        final y = yMapper.map(shape[i].dy);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      if (filled) path.close();
    }

    if (filled) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawFillPattern(
        Offset.zero & size,
        FillPattern.diagonalCross,
        paint: Paint()..color = Colors.black,
      );
      canvas.restore();
    }

    final strokePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _PolyPainter oldDelegate) => false;
}

class _PanelDef {
  final String label;
  final List<List<Offset>> shapes;
  final bool filled;

  const _PanelDef({
    required this.label,
    required this.shapes,
    this.filled = false,
  });
}

// Data from vb_reference/Ch2/Poly.frm

final _topPanels = [
  _PanelDef(
    label: 'Polyline',
    shapes: [_spiralPoints],
  ),
  _PanelDef(
    label: 'Polygon',
    shapes: [_polygonPoints],
    filled: true,
  ),
];

final _bottomPanels = [
  _PanelDef(
    label: 'PolyPolyline',
    shapes: _polyPolylinePoints,
  ),
  _PanelDef(
    label: 'PolyPolygon',
    shapes: _polyPolygonPoints,
    filled: true,
  ),
];

const _spiralPoints = [
  Offset(96, 60), Offset(84, 71), Offset(66, 71), Offset(60, 48),
  Offset(82, 35), Offset(112, 42), Offset(114, 63), Offset(106, 78),
  Offset(85, 86), Offset(51, 86), Offset(36, 64), Offset(44, 35),
  Offset(70, 17), Offset(108, 17), Offset(126, 32), Offset(139, 60),
  Offset(134, 87), Offset(115, 99), Offset(86, 104), Offset(40, 102),
  Offset(19, 79), Offset(13, 46), Offset(25, 16),
];

const _polygonPoints = [
  Offset(66, 20), Offset(53, 50), Offset(110, 52), Offset(105, 22),
  Offset(144, 26), Offset(123, 81), Offset(38, 83), Offset(11, 13),
];

const _polyPolylinePoints = [
  [Offset(14, 31), Offset(26, 42), Offset(16, 58), Offset(29, 73), Offset(19, 96)],
  [Offset(34, 28), Offset(51, 40), Offset(39, 56), Offset(52, 75), Offset(43, 93)],
  [Offset(50, 26), Offset(74, 40), Offset(59, 55), Offset(68, 73), Offset(60, 98)],
  [Offset(71, 24), Offset(82, 42), Offset(74, 60), Offset(81, 78), Offset(72, 97)],
  [Offset(87, 25), Offset(99, 41), Offset(93, 56), Offset(98, 75), Offset(87, 95)],
  [Offset(101, 25), Offset(112, 42), Offset(104, 58), Offset(108, 77), Offset(100, 97)],
  [Offset(115, 24), Offset(125, 44), Offset(118, 59), Offset(123, 81), Offset(114, 95)],
  [Offset(127, 25), Offset(142, 43), Offset(131, 58), Offset(133, 77), Offset(126, 94)],
];

const _polyPolygonPoints = [
  [Offset(15, 33), Offset(21, 47), Offset(51, 48), Offset(64, 19), Offset(46, 7)],
  [
    Offset(80, 29), Offset(75, 17), Offset(95, 6), Offset(144, 11),
    Offset(152, 82), Offset(138, 100), Offset(63, 103), Offset(49, 91),
    Offset(59, 80), Offset(72, 88), Offset(127, 84), Offset(139, 72),
    Offset(131, 20), Offset(101, 16),
  ],
  [
    Offset(36, 93), Offset(23, 103), Offset(7, 92), Offset(9, 72),
    Offset(32, 57), Offset(78, 57), Offset(103, 49), Offset(102, 37),
    Offset(108, 28), Offset(121, 28), Offset(128, 42), Offset(126, 58),
    Offset(110, 66), Offset(86, 70), Offset(43, 70),
  ],
];
