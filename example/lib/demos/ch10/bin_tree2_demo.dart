import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/BinTree2.frm — a recursive binary tree drawn
/// with configurable depth, branch angle spread, length scale, and optional
/// branch-thickness tapering.
class BinTree2Demo extends StatefulWidget {
  static const _defaultDepth = 5;
  static const _minDepth = 1;
  static const _maxDepth = 14;
  static const _defaultLengthScale = 0.75;
  static const _minLengthScale = 0.3;
  static const _maxLengthScale = 0.95;
  static const _defaultDTheta = 36.0;
  static const _minDTheta = 5.0;
  static const _maxDTheta = 90.0;
  static const _bottomMargin = 5.0;
  static const _topMargin = 10.0;
  static const _controlPanelWidth = 220.0;
  static const _labelFontSize = 13.0;
  static const _degreesToRadians = pi / 180.0;
  static const _startAngle = -pi / 2;

  const BinTree2Demo({super.key});

  @override
  State<BinTree2Demo> createState() => _BinTree2DemoState();
}

class _BinTree2DemoState extends State<BinTree2Demo> {
  int _depth = BinTree2Demo._defaultDepth;
  double _lengthScale = BinTree2Demo._defaultLengthScale;
  double _dThetaDegrees = BinTree2Demo._defaultDTheta;
  bool _taper = false;

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 10: Trees & Fractals - Binary Tree'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Row(
    children: [
      _buildControlPanel(),
      Expanded(child: _buildCanvas()),
    ],
  );

  Widget _buildControlPanel() => SizedBox(
    width: BinTree2Demo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDepthSlider(),
          const SizedBox(height: 8),
          _buildLengthScaleSlider(),
          const SizedBox(height: 8),
          _buildDThetaSlider(),
          const SizedBox(height: 8),
          _buildTaperCheckbox(),
        ],
      ),
    ),
  );

  Widget _buildDepthSlider() => SliderControl(
    label: 'Depth',
    value: _depth.toDouble(),
    min: BinTree2Demo._minDepth.toDouble(),
    max: BinTree2Demo._maxDepth.toDouble(),
    divisions: BinTree2Demo._maxDepth - BinTree2Demo._minDepth,
    displayValue: '$_depth',
    onChanged: (v) => setState(() => _depth = v.round()),
  );

  Widget _buildLengthScaleSlider() => SliderControl(
    label: 'Length Scale',
    value: _lengthScale,
    min: BinTree2Demo._minLengthScale,
    max: BinTree2Demo._maxLengthScale,
    displayValue: _lengthScale.toStringAsFixed(2),
    onChanged: (v) => setState(() => _lengthScale = v),
  );

  Widget _buildDThetaSlider() => SliderControl(
    label: 'Angle Spread',
    value: _dThetaDegrees,
    min: BinTree2Demo._minDTheta,
    max: BinTree2Demo._maxDTheta,
    displayValue: '${_dThetaDegrees.toStringAsFixed(0)} deg',
    onChanged: (v) => setState(() => _dThetaDegrees = v),
  );

  Widget _buildTaperCheckbox() => Row(
    children: [
      Checkbox(
        value: _taper,
        onChanged: (v) => setState(() => _taper = v ?? false),
      ),
      Text(
        'Taper Branches',
        style: TextStyle(fontSize: BinTree2Demo._labelFontSize),
      ),
    ],
  );

  Widget _buildCanvas() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: CustomPaint(
      size: Size.infinite,
      painter: _BinTreePainter(
        depth: _depth,
        lengthScale: _lengthScale,
        dThetaRadians: _dThetaDegrees * BinTree2Demo._degreesToRadians,
        taper: _taper,
      ),
    ),
  );
}

class _BinTreePainter extends CustomPainter {
  static const _defaultStrokeWidth = 1.0;
  static const _branchColor = Colors.black;

  final int depth;
  final double lengthScale;
  final double dThetaRadians;
  final bool taper;

  _BinTreePainter({
    required this.depth,
    required this.lengthScale,
    required this.dThetaRadians,
    required this.taper,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final startX = size.width / 2;
    final startY = size.height - BinTree2Demo._bottomMargin;
    final trunkLength = _computeTrunkLength(size.height);
    _drawBranch(
      canvas,
      thickness: taper ? depth.toDouble() : 0,
      depth: depth,
      x: startX,
      y: startY,
      length: trunkLength,
      theta: BinTree2Demo._startAngle,
    );
  }

  /// Computes the trunk length so the tree fits vertically within the canvas.
  ///
  /// Uses the geometric series sum for the total vertical extent:
  ///   availableHeight / sum(lengthScale^i, i=0..depth)
  double _computeTrunkLength(double canvasHeight) {
    final availableHeight =
        canvasHeight - BinTree2Demo._bottomMargin - BinTree2Demo._topMargin;
    if (lengthScale == 1.0) return availableHeight / (depth + 1);
    final geometricSum =
        (1 - pow(lengthScale, depth + 1)) / (1 - lengthScale);
    return availableHeight / geometricSum;
  }

  void _drawBranch(
    Canvas canvas, {
    required double thickness,
    required int depth,
    required double x,
    required double y,
    required double length,
    required double theta,
  }) {
    final x1 = x + length * cos(theta);
    final y1 = y + length * sin(theta);

    final paint = Paint()
      ..color = _branchColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness > 0 ? thickness : _defaultStrokeWidth;

    canvas.drawLine(Offset(x, y), Offset(x1, y1), paint);

    if (depth <= 1) return;

    _drawBranch(
      canvas,
      thickness: thickness - 1,
      depth: depth - 1,
      x: x1,
      y: y1,
      length: length * lengthScale,
      theta: theta + dThetaRadians,
    );
    _drawBranch(
      canvas,
      thickness: thickness - 1,
      depth: depth - 1,
      x: x1,
      y: y1,
      length: length * lengthScale,
      theta: theta - dThetaRadians,
    );
  }

  @override
  bool shouldRepaint(covariant _BinTreePainter oldDelegate) =>
      oldDelegate.depth != depth ||
      oldDelegate.lengthScale != lengthScale ||
      oldDelegate.dThetaRadians != dThetaRadians ||
      oldDelegate.taper != taper;
}
