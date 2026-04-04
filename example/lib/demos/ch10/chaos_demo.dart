import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch10/Chaos.frm — the "chaos game" fractal
/// generator. A set of anchor points is chosen (e.g. triangle, square,
/// pentagon, hexagon), then from a random starting point the algorithm
/// repeatedly picks a random anchor and moves halfway toward it, plotting
/// each intermediate point. This produces well-known fractals such as the
/// Sierpinski triangle.
class ChaosDemo extends StatefulWidget {
  static const title = 'Chapter 10: Fractals - Chaos Game';

  static const _controlPanelWidth = 200.0;
  static const _anchorMarkerRadius = 4.0;
  static const _anchorStrokeWidth = 2.0;
  static const _defaultIterations = 50000;
  static const _minIterations = 1000;
  static const _maxIterations = 200000;
  static const _iterationStep = 1000;
  static const _midpointFraction = 0.5;
  static const _batchSize = 5000;

  /// Anchor point presets from the VB6 .cha data files.
  static const _presets = [
    _ChaosPreset(
      name: 'Sierpinski (3)',
      anchors: [Offset(0.1, 0.9), Offset(0.5, 0.1), Offset(0.9, 0.9)],
    ),
    _ChaosPreset(
      name: 'Quad (4)',
      anchors: [
        Offset(0.1, 0.9),
        Offset(0.33, 0.1),
        Offset(0.66, 0.1),
        Offset(0.9, 0.9),
      ],
    ),
    _ChaosPreset(
      name: 'Box (4)',
      anchors: [
        Offset(0.1, 0.1),
        Offset(0.1, 0.9),
        Offset(0.9, 0.1),
        Offset(0.9, 0.9),
      ],
    ),
    _ChaosPreset(
      name: 'Pentagon (5)',
      anchors: [
        Offset(0.50, 0.05),
        Offset(0.93, 0.36),
        Offset(0.76, 0.86),
        Offset(0.24, 0.86),
        Offset(0.07, 0.36),
      ],
    ),
    _ChaosPreset(
      name: 'Hexagon (6)',
      anchors: [
        Offset(0.73, 0.89),
        Offset(0.28, 0.89),
        Offset(0.05, 0.50),
        Offset(0.27, 0.11),
        Offset(0.72, 0.11),
        Offset(0.95, 0.50),
      ],
    ),
  ];

  const ChaosDemo({super.key});

  @override
  State<ChaosDemo> createState() => _ChaosDemoState();
}

class _ChaosDemoState extends State<ChaosDemo> {
  _ChaosPreset _preset = ChaosDemo._presets.first;
  int _iterations = ChaosDemo._defaultIterations;
  ui.Image? _image;
  bool _computing = false;

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ChaosDemo.title)),
    body: Row(
      children: [
        SizedBox(
          width: ChaosDemo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CompactRadioGroup<_ChaosPreset>(
          label: 'Preset',
          value: _preset,
          items: ChaosDemo._presets,
          nameOf: (p) => p.name,
          onChanged: (p) => setState(() {
            _preset = p;
            _image?.dispose();
            _image = null;
          }),
        ),
        const SizedBox(height: 12),
        SliderControl(
          label: 'Iterations',
          value: _iterations.toDouble(),
          min: ChaosDemo._minIterations.toDouble(),
          max: ChaosDemo._maxIterations.toDouble(),
          divisions:
              (ChaosDemo._maxIterations - ChaosDemo._minIterations) ~/
              ChaosDemo._iterationStep,
          displayValue: _iterations.toString(),
          onChanged: (v) => setState(() => _iterations = v.round()),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _computing ? null : _runChaosGame,
          child: Text(_computing ? 'Computing...' : 'Go'),
        ),
      ],
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) {
      final side = min(constraints.maxWidth, constraints.maxHeight);
      return Center(
        child: SizedBox(
          width: side,
          height: side,
          child: CustomPaint(
            painter: _ChaosPainter(
              anchors: _preset.anchors,
              image: _image,
            ),
            size: Size.square(side),
          ),
        ),
      );
    },
  );

  Future<void> _runChaosGame() async {
    setState(() => _computing = true);

    final side = _canvasSide;
    if (side <= 0) {
      setState(() => _computing = false);
      return;
    }

    final dim = side.toInt();
    final pixels = Uint8List(dim * dim * 4);

    // Fill with white background.
    for (var i = 0; i < pixels.length; i += 4) {
      pixels[i] = 255;
      pixels[i + 1] = 255;
      pixels[i + 2] = 255;
      pixels[i + 3] = 255;
    }

    // Run the chaos game: pick random anchor, move halfway, plot.
    var x = rng.nextDouble() * dim;
    var y = rng.nextDouble() * dim;
    final anchors = _preset.anchors;
    final numAnchors = anchors.length;

    for (var i = 0; i < _iterations; i++) {
      final anchor = anchors[rng.nextInt(numAnchors)];
      x = (x + anchor.dx * dim) * ChaosDemo._midpointFraction;
      y = (y + anchor.dy * dim) * ChaosDemo._midpointFraction;

      final px = x.round().clamp(0, dim - 1);
      final py = y.round().clamp(0, dim - 1);
      final idx = (py * dim + px) * 4;
      pixels[idx] = 0;
      pixels[idx + 1] = 0;
      pixels[idx + 2] = 0;
      // alpha already 255

      // Yield periodically to keep UI responsive.
      if (i % ChaosDemo._batchSize == 0) {
        await Future<void>.delayed(Duration.zero);
        if (!mounted) return;
      }
    }

    final image = await imageFromBytes(pixels, dim, dim);
    if (!mounted) {
      image.dispose();
      return;
    }

    _image?.dispose();
    setState(() {
      _image = image;
      _computing = false;
    });
  }

  double get _canvasSide {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return 0;
    final available = box.size.width - ChaosDemo._controlPanelWidth;
    return min(available, box.size.height);
  }
}

class _ChaosPreset {
  final String name;
  final List<Offset> anchors;

  const _ChaosPreset({required this.name, required this.anchors});
}

class _ChaosPainter extends CustomPainter {
  final List<Offset> anchors;
  final ui.Image? image;

  _ChaosPainter({required this.anchors, this.image});

  @override
  void paint(Canvas canvas, Size size) {
    final side = min(size.width, size.height);

    if (image != null) {
      paintImage(
        canvas: canvas,
        rect: Rect.fromLTWH(0, 0, side, side),
        image: image!,
        filterQuality: FilterQuality.none,
      );
    } else {
      // Draw white background with anchor markers.
      canvas.drawRect(
        Rect.fromLTWH(0, 0, side, side),
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }

    _drawAnchors(canvas, side);
  }

  void _drawAnchors(Canvas canvas, double side) {
    final paint = Paint()
      ..color = const Color(0xFFFF0000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ChaosDemo._anchorStrokeWidth;

    for (final anchor in anchors) {
      final cx = anchor.dx * side;
      final cy = anchor.dy * side;
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: ChaosDemo._anchorMarkerRadius * 2,
          height: ChaosDemo._anchorMarkerRadius * 2,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ChaosPainter oldDelegate) =>
      anchors != oldDelegate.anchors || image != oldDelegate.image;
}
