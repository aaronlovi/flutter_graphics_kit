import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/RndTree.frm — recursive random fractal tree
/// with configurable depth, branching, angle spread, tapering, and bending.
class RndTreeDemo extends StatefulWidget {
  static const title = 'Chapter 10: Fractals - Random Tree';

  // Default parameter values (from VB6 source).
  static const defaultDepth = 5;
  static const defaultLengthScale = 0.75;
  static const defaultDTheta = 36.0;
  static const defaultRndScale = 0.20;
  static const defaultRndDTheta = 10.0;
  static const defaultMaxBranches = 3;

  // Parameter limits.
  static const minDepth = 1;
  static const maxDepth = 10;
  static const minLengthScale = 0.3;
  static const maxLengthScale = 0.95;
  static const minDTheta = 5.0;
  static const maxDTheta = 90.0;
  static const minRndScale = 0.0;
  static const maxRndScale = 0.5;
  static const minRndDTheta = 0.0;
  static const maxRndDTheta = 45.0;
  static const minMaxBranches = 2;
  static const maxMaxBranches = 6;

  // Drawing constants (from VB6 DIST_PER_BEND, BEND_FACTOR, MAX_BEND).
  static const distPerBend = 5.0;
  static const bendFactor = 2.0;
  static const maxBendAngle = pi / 6;
  static const initialBendAngle = pi / 90;

  // Layout constants.
  static const controlPanelWidth = 220.0;
  static const trunkPaddingBottom = 5.0;
  static const checkboxFontSize = 13.0;

  // Slider division counts.
  static const lengthScaleDivisions = 65;
  static const dThetaDivisions = 85;
  static const rndScaleDivisions = 50;
  static const rndDThetaDivisions = 45;

  /// Degrees to radians conversion factor.
  static const degToRad = pi / 180;

  const RndTreeDemo({super.key});

  @override
  State<RndTreeDemo> createState() => _RndTreeDemoState();
}

class _RndTreeDemoState extends State<RndTreeDemo> {
  int _depth = RndTreeDemo.defaultDepth;
  double _lengthScale = RndTreeDemo.defaultLengthScale;
  double _dTheta = RndTreeDemo.defaultDTheta;
  double _rndScale = RndTreeDemo.defaultRndScale;
  double _rndDTheta = RndTreeDemo.defaultRndDTheta;
  int _maxBranches = RndTreeDemo.defaultMaxBranches;
  bool _taper = false;
  bool _bend = false;

  // Incremented to force repaint with a new random seed.
  int _generation = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(RndTreeDemo.title)),
    body: Row(
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: RndTreeDemo.controlPanelWidth,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDepthSlider(),
          _buildMaxBranchesSlider(),
          _buildLengthScaleSlider(),
          _buildDThetaSlider(),
          _buildRndScaleSlider(),
          _buildRndDThetaSlider(),
          const SizedBox(height: 8),
          _buildTaperCheckbox(),
          _buildBendCheckbox(),
          const SizedBox(height: 12),
          _buildGoButton(),
        ],
      ),
    ),
  );

  Widget _buildDepthSlider() => SliderControl(
    label: 'Depth',
    value: _depth.toDouble(),
    min: RndTreeDemo.minDepth.toDouble(),
    max: RndTreeDemo.maxDepth.toDouble(),
    divisions: RndTreeDemo.maxDepth - RndTreeDemo.minDepth,
    displayValue: '$_depth',
    onChanged: (v) => setState(() => _depth = v.round()),
  );

  Widget _buildMaxBranchesSlider() => SliderControl(
    label: 'Max Branches',
    value: _maxBranches.toDouble(),
    min: RndTreeDemo.minMaxBranches.toDouble(),
    max: RndTreeDemo.maxMaxBranches.toDouble(),
    divisions: RndTreeDemo.maxMaxBranches - RndTreeDemo.minMaxBranches,
    displayValue: '$_maxBranches',
    onChanged: (v) => setState(() => _maxBranches = v.round()),
  );

  Widget _buildLengthScaleSlider() => SliderControl(
    label: 'Length Scale',
    value: _lengthScale,
    min: RndTreeDemo.minLengthScale,
    max: RndTreeDemo.maxLengthScale,
    divisions: RndTreeDemo.lengthScaleDivisions,
    displayValue: _lengthScale.toStringAsFixed(2),
    onChanged: (v) => setState(() => _lengthScale = v),
  );

  Widget _buildDThetaSlider() => SliderControl(
    label: 'DTheta',
    value: _dTheta,
    min: RndTreeDemo.minDTheta,
    max: RndTreeDemo.maxDTheta,
    divisions: RndTreeDemo.dThetaDivisions,
    displayValue: '${_dTheta.round()}°',
    onChanged: (v) => setState(() => _dTheta = v),
  );

  Widget _buildRndScaleSlider() => SliderControl(
    label: 'Rnd Scale',
    value: _rndScale,
    min: RndTreeDemo.minRndScale,
    max: RndTreeDemo.maxRndScale,
    divisions: RndTreeDemo.rndScaleDivisions,
    displayValue: _rndScale.toStringAsFixed(2),
    onChanged: (v) => setState(() => _rndScale = v),
  );

  Widget _buildRndDThetaSlider() => SliderControl(
    label: 'Rnd DTheta',
    value: _rndDTheta,
    min: RndTreeDemo.minRndDTheta,
    max: RndTreeDemo.maxRndDTheta,
    divisions: RndTreeDemo.rndDThetaDivisions,
    displayValue: '${_rndDTheta.round()}°',
    onChanged: (v) => setState(() => _rndDTheta = v),
  );

  Widget _buildTaperCheckbox() => CheckboxListTile(
    title: const Text('Taper Branches', style: TextStyle(fontSize: RndTreeDemo.checkboxFontSize)),
    value: _taper,
    dense: true,
    contentPadding: EdgeInsets.zero,
    onChanged: (v) => setState(() => _taper = v ?? false),
  );

  Widget _buildBendCheckbox() => CheckboxListTile(
    title: const Text('Bend Branches', style: TextStyle(fontSize: RndTreeDemo.checkboxFontSize)),
    value: _bend,
    dense: true,
    contentPadding: EdgeInsets.zero,
    onChanged: (v) => setState(() => _bend = v ?? false),
  );

  Widget _buildGoButton() => Center(
    child: ElevatedButton(
      onPressed: () => setState(() => _generation++),
      child: const Text('Go'),
    ),
  );

  Widget _buildCanvas() => ClipRect(
    child: CustomPaint(
      painter: _TreePainter(
        depth: _depth,
        lengthScale: _lengthScale,
        dTheta: _dTheta * RndTreeDemo.degToRad,
        rndScale: _rndScale,
        rndDTheta: _rndDTheta * RndTreeDemo.degToRad,
        maxBranches: _maxBranches,
        taper: _taper,
        bend: _bend,
        generation: _generation,
      ),
      size: Size.infinite,
    ),
  );
}

class _TreePainter extends CustomPainter {
  static const _trunkColor = Color(0xFF4A2F1B);
  static const _leafColor = Color(0xFF2E7D32);
  static const _leafDepthThreshold = 2;
  static const _halfAdjust = 0.5;
  static const _defaultStrokeWidth = 1.0;
  static const _minBranchCount = 2;
  static const _taperDecrement = 1.0;
  static const _epsilonGeometric = 1e-10;
  static const _initialAngle = -pi / 2;
  static const _angleSpreadMultiplier = 2;

  final int depth;
  final double lengthScale;
  final double dTheta;
  final double rndScale;
  final double rndDTheta;
  final int maxBranches;
  final bool taper;
  final bool bend;
  final int generation;

  late Random _rng;

  _TreePainter({
    required this.depth,
    required this.lengthScale,
    required this.dTheta,
    required this.rndScale,
    required this.rndDTheta,
    required this.maxBranches,
    required this.taper,
    required this.bend,
    required this.generation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _rng = Random(generation);

    // Compute initial trunk length using geometric series sum, matching VB6.
    final trunkLength = (size.height - RndTreeDemo.trunkPaddingBottom) /
        _geometricSeriesSum(lengthScale, depth + 1);

    final startX = size.width / 2;
    final startY = size.height - RndTreeDemo.trunkPaddingBottom;
    final bendValue = bend ? RndTreeDemo.initialBendAngle : 0.0;
    final thickness = taper ? depth.toDouble() : 0.0;

    _drawBranch(
      canvas,
      bendValue,
      thickness,
      depth,
      startX,
      startY,
      trunkLength,
      lengthScale,
      rndScale,
      _initialAngle,
      dTheta,
      rndDTheta,
      maxBranches,
    );
  }

  @override
  bool shouldRepaint(_TreePainter old) =>
      depth != old.depth ||
      lengthScale != old.lengthScale ||
      dTheta != old.dTheta ||
      rndScale != old.rndScale ||
      rndDTheta != old.rndDTheta ||
      maxBranches != old.maxBranches ||
      taper != old.taper ||
      bend != old.bend ||
      generation != old.generation;

  /// Computes (1 - r^n) / (1 - r) for the geometric series sum.
  double _geometricSeriesSum(double r, int n) {
    if ((r - 1.0).abs() < _epsilonGeometric) return n.toDouble();
    return (1 - pow(r, n)) / (1 - r);
  }

  void _drawBranch(
    Canvas canvas,
    double bendValue,
    double thickness,
    int branchDepth,
    double x,
    double y,
    double length,
    double branchLengthScale,
    double branchRndScale,
    double theta,
    double branchDTheta,
    double branchRndDTheta,
    int branchMaxBranches,
  ) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = branchDepth <= _leafDepthThreshold ? _leafColor : _trunkColor;

    if (thickness > 0) {
      paint.strokeWidth = thickness;
    } else {
      paint.strokeWidth = _defaultStrokeWidth;
    }

    double endX;
    double endY;

    if (bendValue > 0) {
      // Bending branch: draw small segments with random angular variation.
      final numBends = (length / RndTreeDemo.distPerBend).floor();
      var t = theta;
      var x1 = x;
      var y1 = y;
      for (var i = 0; i < numBends; i++) {
        final x2 = x1 + RndTreeDemo.distPerBend * cos(t);
        final y2 = y1 + RndTreeDemo.distPerBend * sin(t);
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
        t += bendValue * (_rng.nextDouble() - _halfAdjust);
        x1 = x2;
        y1 = y2;
      }
      endX = x1;
      endY = y1;
    } else {
      // Straight branch.
      endX = x + length * cos(theta);
      endY = y + length * sin(theta);
      canvas.drawLine(Offset(x, y), Offset(endX, endY), paint);
    }

    // If depth > 1, draw child branches.
    if (branchDepth <= 1) return;

    final numBranches =
        (((branchMaxBranches - 1) * _rng.nextDouble()) + _minBranchCount).floor();
    final dt = _angleSpreadMultiplier * branchDTheta / (numBranches - 1);
    var t = theta - branchDTheta;

    for (var i = 0; i < numBranches; i++) {
      final newLength =
          length * (branchLengthScale + branchRndScale * (_rng.nextDouble() - _halfAdjust));
      final newTheta = t + branchRndDTheta * (_rng.nextDouble() - _halfAdjust);
      t += dt;

      var newBend = bendValue;
      if (bendValue > 0) {
        newBend = bendValue * RndTreeDemo.bendFactor;
        if (newBend > RndTreeDemo.maxBendAngle) {
          newBend = RndTreeDemo.maxBendAngle;
        }
      }

      _drawBranch(
        canvas,
        newBend,
        thickness > 0 ? thickness - _taperDecrement : 0,
        branchDepth - 1,
        endX,
        endY,
        newLength,
        branchLengthScale,
        branchRndScale,
        newTheta,
        branchDTheta,
        branchRndDTheta,
        branchMaxBranches,
      );
    }
  }
}
