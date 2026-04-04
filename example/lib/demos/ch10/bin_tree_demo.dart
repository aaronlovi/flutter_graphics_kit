import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/BinTree.frm — recursively draws a binary tree
/// fractal where each branch splits into two child branches at a fixed angle.
/// The user controls the recursion depth and branching angle.
class BinTreeDemo extends StatefulWidget {
  const BinTreeDemo({super.key});

  static const _defaultDepth = 5.0;
  static const _minDepth = 1.0;
  static const _maxDepth = 14.0;
  static const _defaultBranchAngle = pi / 5;
  static const _minBranchAngle = 0.05;
  static const _maxBranchAngle = pi / 2;
  static const _lengthScale = 0.75;
  static const _bottomMargin = 5.0;
  static const _strokeWidth = 1.5;
  static const _branchColor = Color(0xFF2E7D32);
  static const _initialAngle = -pi / 2;
  static const _degreesPerRadian = 180 / pi;
  static const _anglePrecision = 1;

  @override
  State<BinTreeDemo> createState() => _BinTreeDemoState();
}

class _BinTreeDemoState extends State<BinTreeDemo> {
  double _depth = BinTreeDemo._defaultDepth;
  double _branchAngle = BinTreeDemo._defaultBranchAngle;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 10: Recursion - Binary Tree'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        _buildControls(),
        const SizedBox(height: 16),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControls() => Row(
    children: [
      Expanded(
        child: SliderControl(
          label: 'Depth',
          value: _depth,
          min: BinTreeDemo._minDepth,
          max: BinTreeDemo._maxDepth,
          divisions: (BinTreeDemo._maxDepth - BinTreeDemo._minDepth).toInt(),
          displayValue: _depth.toInt().toString(),
          onChanged: (v) => setState(() => _depth = v),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: SliderControl(
          label: 'Branch Angle',
          value: _branchAngle,
          min: BinTreeDemo._minBranchAngle,
          max: BinTreeDemo._maxBranchAngle,
          displayValue: '${(_branchAngle * BinTreeDemo._degreesPerRadian).toStringAsFixed(BinTreeDemo._anglePrecision)}\u00B0',
          onChanged: (v) => setState(() => _branchAngle = v),
        ),
      ),
    ],
  );

  Widget _buildCanvas() => CustomPaint(
    size: Size.infinite,
    painter: _BinTreePainter(
      depth: _depth.toInt(),
      branchAngle: _branchAngle,
    ),
  );
}

class _BinTreePainter extends CustomPainter {
  final int depth;
  final double branchAngle;

  _BinTreePainter({required this.depth, required this.branchAngle});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = BinTreeDemo._branchColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = BinTreeDemo._strokeWidth;

    final startLength = _computeStartLength(size.height);
    final startX = size.width / 2;
    final startY = size.height - BinTreeDemo._bottomMargin;

    _drawBranch(canvas, paint, depth, startX, startY, startLength, BinTreeDemo._initialAngle);
  }

  @override
  bool shouldRepaint(covariant _BinTreePainter oldDelegate) =>
      oldDelegate.depth != depth || oldDelegate.branchAngle != branchAngle;

  /// Computes the initial branch length so the full tree fits vertically.
  ///
  /// The total vertical extent is a geometric series:
  /// sum = L * (1 - s^(d+1)) / (1 - s), where s = LENGTH_SCALE.
  /// We solve for L so that sum = available height.
  double _computeStartLength(double canvasHeight) {
    final available = canvasHeight - BinTreeDemo._bottomMargin * 2;
    final geometricSum = (1 - pow(BinTreeDemo._lengthScale, depth + 1)) /
        (1 - BinTreeDemo._lengthScale);
    return available / geometricSum;
  }

  void _drawBranch(
    Canvas canvas,
    Paint paint,
    int currentDepth,
    double x,
    double y,
    double length,
    double theta,
  ) {
    final x1 = x + length * cos(theta);
    final y1 = y + length * sin(theta);
    canvas.drawLine(Offset(x, y), Offset(x1, y1), paint);

    if (currentDepth <= 1) return;

    final childLength = length * BinTreeDemo._lengthScale;
    _drawBranch(
      canvas, paint, currentDepth - 1, x1, y1, childLength, theta + branchAngle,
    );
    _drawBranch(
      canvas, paint, currentDepth - 1, x1, y1, childLength, theta - branchAngle,
    );
  }
}
