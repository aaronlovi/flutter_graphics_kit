import 'package:flutter/material.dart';

/// Replicates vb_reference/Ch2/Rect.frm — draws nested rectangles alternating
/// between sharp and rounded corners, transitioning from wide-and-short to
/// narrow-and-tall.
class RectDemo extends StatelessWidget {
  static const _rectCount = 5;
  static const _initialWidthRatio = 0.5;
  static const _initialHeightRatio = 0.1;
  static const _widthStepRatio = -0.4 / _rectCount;
  static const _heightStepRatio = 0.4 / _rectCount;
  static const _cornerRadiusX = 25.0;
  static const _cornerRadiusY = 15.0;
  static const _strokeWidth = 1.5;

  const RectDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 2: Drawing - Rect'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: CustomPaint(
      size: Size.infinite,
      painter: _RectPainter(),
    ),
  );
}

class _RectPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    var halfW = size.width * RectDemo._initialWidthRatio;
    var halfH = size.height * RectDemo._initialHeightRatio;
    final dw = size.width * RectDemo._widthStepRatio;
    final dh = size.height * RectDemo._heightStepRatio;

    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = RectDemo._strokeWidth;

    var rounded = false;
    for (var i = 0; i < RectDemo._rectCount; i++) {
      final rect = Rect.fromLTRB(cx - halfW, cy - halfH, cx + halfW, cy + halfH);

      if (rounded) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect,
            const Radius.elliptical(
              RectDemo._cornerRadiusX,
              RectDemo._cornerRadiusY,
            ),
          ),
          paint,
        );
      } else {
        canvas.drawRect(rect, paint);
      }

      rounded = !rounded;
      halfW += dw;
      halfH += dh;
    }
  }

  @override
  bool shouldRepaint(covariant _RectPainter oldDelegate) => false;
}
