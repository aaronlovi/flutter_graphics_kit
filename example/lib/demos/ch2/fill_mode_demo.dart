import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch2/FillMode.frm — demonstrates even-odd vs
/// winding fill rules using a star shape and a rectangle with different
/// winding orders.
class FillModeDemo extends StatelessWidget {
  static const _logicalWidth = 140.0;
  static const _logicalHeight = 125.0;
  static const _columnHeaderFontSize = 11.0;
  static const _rowLabelFontSize = 12.0;

  const FillModeDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 2: Drawing - Fill Mode'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        _buildHeaderRow(),
        const SizedBox(height: 8),
        Expanded(child: _buildEvenOddRow()),
        const SizedBox(height: 8),
        Expanded(child: _buildWindingRow()),
      ],
    ),
  );

  Widget _buildHeaderRow() => Row(
    children: [
      const Expanded(child: SizedBox()),
      _buildColumnHeader('Star Only'),
      _buildColumnHeader('Star + Rect\n(both CCW)'),
      _buildColumnHeader('Star + Rect\n(rect CW)'),
    ],
  );

  Widget _buildColumnHeader(String text) => Expanded(
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: _columnHeaderFontSize),
    ),
  );

  Widget _buildEvenOddRow() => Row(
    children: [
      _buildRowLabel('Even-Odd'),
      _buildPanel(PathFillType.evenOdd, includeRect: false),
      _buildPanel(PathFillType.evenOdd, includeRect: true, rectClockwise: false),
      _buildPanel(PathFillType.evenOdd, includeRect: true, rectClockwise: true),
    ],
  );

  Widget _buildWindingRow() => Row(
    children: [
      _buildRowLabel('Winding'),
      _buildPanel(PathFillType.nonZero, includeRect: false),
      _buildPanel(PathFillType.nonZero, includeRect: true, rectClockwise: false),
      _buildPanel(PathFillType.nonZero, includeRect: true, rectClockwise: true),
    ],
  );

  Widget _buildRowLabel(String text) => Expanded(
    child: RotatedBox(
      quarterTurns: 3,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: _rowLabelFontSize),
      ),
    ),
  );

  Widget _buildPanel(
    PathFillType fillType, {
    required bool includeRect,
    bool rectClockwise = false,
  }) => Expanded(
    flex: 2,
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: CustomPaint(
        size: Size.infinite,
        painter: _FillModePainter(
          fillType: fillType,
          includeRect: includeRect,
          rectClockwise: rectClockwise,
        ),
      ),
    ),
  );
}

class _FillModePainter extends CustomPainter {
  static const _strokeWidth = 1.5;
  static const _backgroundColor = Color(0xFFD0D0D0);

  final PathFillType fillType;
  final bool includeRect;
  final bool rectClockwise;

  _FillModePainter({
    required this.fillType,
    required this.includeRect,
    required this.rectClockwise,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final xMapper = RangeMapper(
      inputMin: 0,
      inputMax: FillModeDemo._logicalWidth,
      outputMin: 0,
      outputMax: size.width,
    );
    final yMapper = RangeMapper(
      inputMin: 0,
      inputMax: FillModeDemo._logicalHeight,
      outputMin: 0,
      outputMax: size.height,
    );

    // Grey background so white fill is visible.
    canvas.drawRect(Offset.zero & size, Paint()..color = _backgroundColor);

    final path = Path()..fillType = fillType;

    // Add counterclockwise star.
    _addStar(path, xMapper, yMapper);

    // Optionally add rectangle.
    if (includeRect) {
      _addRect(path, xMapper, yMapper);
    }

    // Fill and stroke.
    canvas.drawPath(path, Paint()..color = Colors.white);

    final strokePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;
    canvas.drawPath(path, strokePaint);
  }

  void _addStar(Path path, RangeMapper xMapper, RangeMapper yMapper) {
    // Counterclockwise star points from VB source.
    const starPoints = [
      Offset(72, 3),
      Offset(8, 119),
      Offset(133, 24),
      Offset(16, 37),
      Offset(120, 108),
    ];

    path.moveTo(xMapper.map(starPoints[0].dx), yMapper.map(starPoints[0].dy));
    for (var i = 1; i < starPoints.length; i++) {
      path.lineTo(
        xMapper.map(starPoints[i].dx),
        yMapper.map(starPoints[i].dy),
      );
    }
    path.close();
  }

  void _addRect(Path path, RangeMapper xMapper, RangeMapper yMapper) {
    // Rectangle points — order determines winding direction.
    final rectPoints = rectClockwise
        ? const [Offset(43, 16), Offset(108, 16), Offset(108, 110), Offset(43, 110)]
        : const [Offset(43, 110), Offset(108, 110), Offset(108, 16), Offset(43, 16)];

    path.moveTo(xMapper.map(rectPoints[0].dx), yMapper.map(rectPoints[0].dy));
    for (var i = 1; i < rectPoints.length; i++) {
      path.lineTo(
        xMapper.map(rectPoints[i].dx),
        yMapper.map(rectPoints[i].dy),
      );
    }
    path.close();
  }

  @override
  bool shouldRepaint(covariant _FillModePainter oldDelegate) =>
      oldDelegate.fillType != fillType ||
      oldDelegate.includeRect != includeRect ||
      oldDelegate.rectClockwise != rectClockwise;
}
