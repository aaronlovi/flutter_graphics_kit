import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';

/// Replicates vb_reference/Ch1/Bars.frm — a simple bar chart with random data
/// and VB-style fill patterns.
class BarChartDemo extends StatefulWidget {
  static const _numValues = 7;

  const BarChartDemo({super.key});

  @override
  State<BarChartDemo> createState() => _BarChartDemoState();
}

class _BarChartDemoState extends State<BarChartDemo> {
  late final List<int> _data;

  @override
  void initState() {
    super.initState();
    _data = List.generate(BarChartDemo._numValues, (_) => rng.nextInt(101));
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Bar Chart'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildRandomizeButton()],
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: CustomPaint(size: Size.infinite, painter: _BarChartPainter(_data)),
  );

  void _randomize() => setState(() {
    for (var i = 0; i < BarChartDemo._numValues; i++) {
      _data[i] = rng.nextInt(101);
    }
  });

  Widget _buildRandomizeButton() => IconButton(
    icon: const Icon(Icons.refresh),
    tooltip: 'Randomize',
    onPressed: _randomize,
  );
}

class _BarChartPainter extends CustomPainter {
  final List<int> data;

  _BarChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    // Map the VB custom coordinate system:
    //   ScaleLeft = 0, ScaleWidth = NUM_VALUES + 2
    //   ScaleTop = 110, ScaleHeight = -120  (Y goes up)
    // So X ranges [0, 9] and Y ranges [-10, 110].
    final numBars = data.length;
    final totalUnits = numBars + 2; // 1 unit margin on each side

    final xMapper = RangeMapper(
      inputMin: 0,
      inputMax: totalUnits.toDouble(),
      outputMin: 0,
      outputMax: size.width,
    );
    final yMapper = RangeMapper(
      inputMin: -10,
      inputMax: 110,
      outputMin: size.height,
      outputMax: 0,
    );

    final outlinePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final baselineY = yMapper.map(0);

    // Draw each bar with a different fill pattern, matching VB FillStyle.
    for (var i = 0; i < numBars; i++) {
      final x = xMapper.map((i + 1).toDouble());
      final topY = yMapper.map(data[i].toDouble());
      final nextX = xMapper.map((i + 2).toDouble());
      final rect = Rect.fromLTRB(x, topY, nextX, baselineY);

      // Fill with pattern.
      canvas.drawFillPattern(
        rect,
        FillPattern.values[i % FillPattern.values.length],
        paint: Paint()..color = Colors.black,
      );

      // Draw outline.
      canvas.drawRect(rect, outlinePaint);
    }

    // Draw baseline at Y=0.
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      outlinePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.data != data;
  }
}
