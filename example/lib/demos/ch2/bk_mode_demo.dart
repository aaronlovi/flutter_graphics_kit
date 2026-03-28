import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch2/BkMode.frm — demonstrates transparent vs
/// opaque background modes for hatch fill patterns. Two ellipses with
/// diagonal cross fill are drawn over a checkerboard background.
class BkModeDemo extends StatelessWidget {
  const BkModeDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 2: Drawing - Background Mode'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      children: [
        Expanded(child: _buildPanel('Transparent', false)),
        const SizedBox(width: 16),
        Expanded(child: _buildPanel('Opaque', true)),
      ],
    ),
  );

  Widget _buildPanel(String label, bool opaque) => Column(
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _BkModePainter(opaque: opaque),
        ),
      ),
    ],
  );
}

class _BkModePainter extends CustomPainter {
  static const _checkerSize = 20.0;
  static const _checkerColor = Color(0xFF808080);
  static const _inset = 10.0;
  static const _ellipseStrokeWidth = 2.0;

  final bool opaque;

  _BkModePainter({required this.opaque});

  @override
  void paint(Canvas canvas, Size size) {
    _drawCheckerboard(canvas, size);
    _drawFilledEllipse(canvas, size);
  }

  void _drawCheckerboard(Canvas canvas, Size size) {
    canvas.drawCheckerboard(
      Offset.zero & size,
      cellSize: _checkerSize,
      color: _checkerColor,
    );
  }

  void _drawFilledEllipse(Canvas canvas, Size size) {
    final bounds = Rect.fromLTRB(
      _inset, _inset, size.width - _inset, size.height - _inset,
    );

    canvas.drawFilledPath(
      Path()..addOval(bounds),
      pattern: FillPattern.diagonalCross,
      fillPaint: Paint()..color = Colors.black,
      strokePaint: Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = _ellipseStrokeWidth,
      backgroundColor: opaque ? Colors.white : null,
    );
  }

  @override
  bool shouldRepaint(covariant _BkModePainter oldDelegate) =>
      oldDelegate.opaque != opaque;
}
