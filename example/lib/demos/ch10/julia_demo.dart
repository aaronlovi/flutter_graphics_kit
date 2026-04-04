// Replicates vb_reference/Ch10/Julia.frm and JuliaConf.frm — interactive
// Mandelbrot and Julia set explorer with zoom-by-drag, adjustable iteration
// counts, and a selectable colour palette grid.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

class JuliaDemo extends StatefulWidget {
  const JuliaDemo({super.key});

  static const title = 'Chapter 10: Fractals - Julia / Mandelbrot';

  // ── Complex-plane bounds ─────────────────────────────────────────────────
  static const defaultXMin = -2.2;
  static const defaultXMax = 1.0;
  static const defaultYMin = -1.2;
  static const defaultYMax = 1.2;

  // ── Iteration defaults ───────────────────────────────────────────────────
  static const defaultMandelbrotIterations = 64;
  static const defaultJuliaIterations = 32;
  static const minIterations = 4;
  static const maxIterations = 512;

  // ── Rendering ────────────────────────────────────────────────────────────
  static const fractalSize = 400;
  static const fractalSizeDouble = 400.0;
  static const controlPanelWidth = 260.0;
  static const paletteSwatchSize = 24.0;
  static const paletteColumns = 8;
  static const paletteRows = 6;
  static const selectedBorderWidth = 2.0;
  static const unselectedBorderWidth = 1.0;
  static const coordDisplayFontSize = 11.0;
  static const statusFontSize = 12.0;
  static const sectionLabelFontSize = 13.0;
  static const rubberBandStrokeWidth = 1.0;
  static const paletteButtonHeight = 28.0;
  static const paletteButtonFontSize = 11.0;
  static const minDragThreshold = 2.0;

  // ── Default Julia constant ───────────────────────────────────────────────
  static const defaultJuliaRealC = -0.6;
  static const defaultJuliaImagC = 0.4;

  /// The 48-colour palette grid from JuliaConf.frm, arranged as 6 rows x 8
  /// columns. VB6 BackColor values are in BGR; these are converted to ARGB.
  static const paletteGrid = [
    // Row 0: lightest
    0xFFFFFFFF, 0xFFFFC0C0, 0xFFFFE0C0, 0xFFC0FFC0, //
    0xFFC0FFFF, 0xFFC0FFFF, 0xFFC0C0FF, 0xFFFFC0FF,
    // Row 1: light
    0xFFE0E0E0, 0xFFFF8080, 0xFFFFC080, 0xFFFFFF80, //
    0xFF80FF80, 0xFF80FFFF, 0xFF80C0FF, 0xFFFF80FF,
    // Row 2: medium
    0xFFC0C0C0, 0xFFFF0000, 0xFFFF8000, 0xFFFFFF00, //
    0xFF00FF00, 0xFF00FFFF, 0xFF0080FF, 0xFFFF00FF,
    // Row 3: medium-dark
    0xFF404040, 0xFFC00000, 0xFFC04000, 0xFFC0C000, //
    0xFF00C000, 0xFF00C0C0, 0xFF0040C0, 0xFFC000C0,
    // Row 4: dark
    0xFF404040, 0xFF800000, 0xFF804000, 0xFF808000, //
    0xFF008000, 0xFF008080, 0xFF000080, 0xFF800080,
    // Row 5: darkest
    0xFF000000, 0xFF400000, 0xFF404000, 0xFF404000, //
    0xFF004000, 0xFF004040, 0xFF000040, 0xFF400040,
  ];

  /// Default selected palette indices — matches VB6 default (row 2 = indices
  /// 16-23, the saturated colours).
  static const defaultSelectedIndices = {16, 17, 18, 19, 20, 21, 22, 23};

  @override
  State<JuliaDemo> createState() => _JuliaDemoState();
}

class _JuliaDemoState extends State<JuliaDemo> {
  FractalType _fractalType = FractalType.mandelbrot;
  int _mandelbrotIterations = JuliaDemo.defaultMandelbrotIterations;
  int _juliaIterations = JuliaDemo.defaultJuliaIterations;

  double _xMin = JuliaDemo.defaultXMin;
  double _xMax = JuliaDemo.defaultXMax;
  double _yMin = JuliaDemo.defaultYMin;
  double _yMax = JuliaDemo.defaultYMax;

  double _juliaRealC = JuliaDemo.defaultJuliaRealC;
  double _juliaImagC = JuliaDemo.defaultJuliaImagC;

  Set<int> _selectedColors = Set<int>.from(JuliaDemo.defaultSelectedIndices);

  ui.Image? _image;
  bool _computing = false;

  // Rubber-band drag state
  Offset? _dragStart;
  Offset? _dragCurrent;

  @override
  void initState() {
    super.initState();
    _computeAndRender();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(JuliaDemo.title)),
    body: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFractalCanvas(),
          const SizedBox(width: 12),
          _buildControlPanel(),
        ],
      ),
    ),
  );

  // ── Public/override methods above, private below ─────────────────────────

  Widget _buildFractalCanvas() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      GestureDetector(
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        child: MouseRegion(
          cursor: SystemMouseCursors.precise,
          child: CustomPaint(
            size: const Size.square(JuliaDemo.fractalSizeDouble),
            painter: _FractalPainter(
              image: _image,
              dragStart: _dragStart,
              dragCurrent: _dragCurrent,
            ),
          ),
        ),
      ),
      const SizedBox(height: 4),
      _buildCoordinateDisplay(),
      if (_computing)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Computing...',
            style: TextStyle(
              fontSize: JuliaDemo.statusFontSize,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
    ],
  );

  Widget _buildCoordinateDisplay() => Text(
    'x: [${_xMin.toStringAsFixed(4)}, ${_xMax.toStringAsFixed(4)}]  '
    'y: [${_yMin.toStringAsFixed(4)}, ${_yMax.toStringAsFixed(4)}]',
    style: const TextStyle(
      fontSize: JuliaDemo.coordDisplayFontSize,
      fontFamily: 'Consolas',
    ),
  );

  Widget _buildControlPanel() => SizedBox(
    width: JuliaDemo.controlPanelWidth,
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFractalTypeSelector(),
          const SizedBox(height: 8),
          _buildIterationsSlider(),
          if (_fractalType == FractalType.julia) ...[
            const SizedBox(height: 8),
            _buildJuliaConstantControls(),
          ],
          const SizedBox(height: 12),
          _buildPaletteSection(),
          const SizedBox(height: 12),
          _buildActionButtons(),
        ],
      ),
    ),
  );

  Widget _buildFractalTypeSelector() => CompactRadioGroup<FractalType>(
    label: 'Fractal Type',
    value: _fractalType,
    items: FractalType.values,
    nameOf: (t) => t == FractalType.mandelbrot ? 'Mandelbrot' : 'Julia',
    onChanged: (t) {
      setState(() => _fractalType = t);
      _resetBoundsAndCompute();
    },
  );

  Widget _buildIterationsSlider() {
    final currentIterations = _fractalType == FractalType.mandelbrot
        ? _mandelbrotIterations
        : _juliaIterations;
    return SliderControl(
      label: 'Max Iterations',
      value: currentIterations.toDouble(),
      min: JuliaDemo.minIterations.toDouble(),
      max: JuliaDemo.maxIterations.toDouble(),
      divisions: JuliaDemo.maxIterations - JuliaDemo.minIterations,
      displayValue: currentIterations.toString(),
      onChanged: (v) {
        setState(() {
          if (_fractalType == FractalType.mandelbrot) {
            _mandelbrotIterations = v.round();
          } else {
            _juliaIterations = v.round();
          }
        });
        _computeAndRender();
      },
    );
  }

  Widget _buildJuliaConstantControls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Julia constant c',
        style: TextStyle(
          fontSize: JuliaDemo.sectionLabelFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      SliderControl(
        label: 'Real',
        value: _juliaRealC,
        min: JuliaDemo.defaultXMin,
        max: JuliaDemo.defaultXMax,
        displayValue: _juliaRealC.toStringAsFixed(3),
        onChanged: (v) {
          setState(() => _juliaRealC = v);
          _computeAndRender();
        },
      ),
      SliderControl(
        label: 'Imaginary',
        value: _juliaImagC,
        min: JuliaDemo.defaultYMin,
        max: JuliaDemo.defaultYMax,
        displayValue: _juliaImagC.toStringAsFixed(3),
        onChanged: (v) {
          setState(() => _juliaImagC = v);
          _computeAndRender();
        },
      ),
    ],
  );

  Widget _buildPaletteSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Colour Palette',
        style: TextStyle(
          fontSize: JuliaDemo.sectionLabelFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 4),
      _buildPaletteGrid(),
      const SizedBox(height: 4),
      _buildPaletteButtons(),
    ],
  );

  Widget _buildPaletteGrid() => Column(
    children: [
      for (var row = 0; row < JuliaDemo.paletteRows; row++)
        Row(
          children: [
            for (var col = 0; col < JuliaDemo.paletteColumns; col++)
              _buildPaletteSwatch(row * JuliaDemo.paletteColumns + col),
          ],
        ),
    ],
  );

  Widget _buildPaletteSwatch(int index) {
    final selected = _selectedColors.contains(index);
    final color = Color(JuliaDemo.paletteGrid[index]);
    return GestureDetector(
      onTap: () {
        setState(() {
          if (selected) {
            _selectedColors.remove(index);
          } else {
            _selectedColors.add(index);
          }
        });
        _computeAndRender();
      },
      child: Container(
        width: JuliaDemo.paletteSwatchSize,
        height: JuliaDemo.paletteSwatchSize,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(
            color: selected ? Colors.white : Colors.grey,
            width: selected
                ? JuliaDemo.selectedBorderWidth
                : JuliaDemo.unselectedBorderWidth,
          ),
        ),
      ),
    );
  }

  Widget _buildPaletteButtons() => Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [
      _paletteButton('All', _selectAll),
      _paletteButton('None', _selectNone),
      for (var row = 0; row < JuliaDemo.paletteRows; row++)
        _paletteButton('R${row + 1}', () => _selectRow(row)),
    ],
  );

  Widget _paletteButton(String label, VoidCallback onPressed) =>
      SizedBox(
        height: JuliaDemo.paletteButtonHeight,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            textStyle: const TextStyle(fontSize: JuliaDemo.paletteButtonFontSize),
          ),
          child: Text(label),
        ),
      );

  Widget _buildActionButtons() => Wrap(
    spacing: 8,
    children: [
      ElevatedButton(
        onPressed: _computing ? null : _resetBoundsAndCompute,
        child: const Text('Full Scale'),
      ),
      ElevatedButton(
        onPressed: _computing ? null : _computeAndRender,
        child: const Text('Redraw'),
      ),
    ],
  );

  // ── Palette selection helpers ────────────────────────────────────────────

  void _selectAll() {
    setState(() {
      _selectedColors = Set<int>.from(
        List.generate(
          JuliaDemo.paletteRows * JuliaDemo.paletteColumns,
          (i) => i,
        ),
      );
    });
    _computeAndRender();
  }

  void _selectNone() {
    setState(() => _selectedColors = {});
    _computeAndRender();
  }

  void _selectRow(int row) {
    setState(() {
      _selectedColors = Set<int>.from(
        List.generate(
          JuliaDemo.paletteColumns,
          (col) => row * JuliaDemo.paletteColumns + col,
        ),
      );
    });
    _computeAndRender();
  }

  // ── Drag-to-zoom ────────────────────────────────────────────────────────

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _dragStart = details.localPosition;
      _dragCurrent = details.localPosition;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() => _dragCurrent = details.localPosition);
  }

  void _onPanEnd(DragEndDetails details) {
    if (_dragStart == null || _dragCurrent == null) return;

    const canvasSize = JuliaDemo.fractalSizeDouble;
    final x1 = _dragStart!.dx.clamp(0.0, canvasSize);
    final y1 = _dragStart!.dy.clamp(0.0, canvasSize);
    final x2 = _dragCurrent!.dx.clamp(0.0, canvasSize);
    final y2 = _dragCurrent!.dy.clamp(0.0, canvasSize);

    final left = x1 < x2 ? x1 : x2;
    final right = x1 < x2 ? x2 : x1;
    final top = y1 < y2 ? y1 : y2;
    final bottom = y1 < y2 ? y2 : y1;

    if (right - left < JuliaDemo.minDragThreshold ||
        bottom - top < JuliaDemo.minDragThreshold) {
      setState(() {
        _dragStart = null;
        _dragCurrent = null;
      });
      return;
    }

    final xRange = _xMax - _xMin;
    final yRange = _yMax - _yMin;

    final newXMin = _xMin + (left / canvasSize) * xRange;
    final newXMax = _xMin + (right / canvasSize) * xRange;
    final newYMin = _yMin + (top / canvasSize) * yRange;
    final newYMax = _yMin + (bottom / canvasSize) * yRange;

    setState(() {
      _xMin = newXMin;
      _xMax = newXMax;
      _yMin = newYMin;
      _yMax = newYMax;
      _dragStart = null;
      _dragCurrent = null;
    });

    _computeAndRender();
  }

  // ── Computation ──────────────────────────────────────────────────────────

  void _resetBoundsAndCompute() {
    setState(() {
      _xMin = JuliaDemo.defaultXMin;
      _xMax = JuliaDemo.defaultXMax;
      _yMin = JuliaDemo.defaultYMin;
      _yMax = JuliaDemo.defaultYMax;
    });
    _computeAndRender();
  }

  List<int> get _activePalette {
    final sorted = _selectedColors.toList()..sort();
    final colors = sorted.map((i) => JuliaDemo.paletteGrid[i]).toList();
    if (colors.isEmpty) {
      // Fallback: use black so we don't crash
      return [0xFF000000];
    }
    return colors;
  }

  int get _currentMaxIterations => _fractalType == FractalType.mandelbrot
      ? _mandelbrotIterations
      : _juliaIterations;

  Future<void> _computeAndRender() async {
    if (_computing) return;
    setState(() => _computing = true);

    // Run computation in a microtask to let the UI update first
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;

    final result = computeFractal(
      width: JuliaDemo.fractalSize,
      height: JuliaDemo.fractalSize,
      xMin: _xMin,
      xMax: _xMax,
      yMin: _yMin,
      yMax: _yMax,
      maxIterations: _currentMaxIterations,
      type: _fractalType,
      juliaRealC: _juliaRealC,
      juliaImagC: _juliaImagC,
    );

    final pixels = renderFractal(result, _activePalette);

    final image = await imageFromBytes(
      pixels,
      JuliaDemo.fractalSize,
      JuliaDemo.fractalSize,
    );
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _image?.dispose();
      _image = image;
      _computing = false;
    });
  }
}

// ── Painter ──────────────────────────────────────────────────────────────────

class _FractalPainter extends CustomPainter {
  final ui.Image? image;
  final Offset? dragStart;
  final Offset? dragCurrent;

  const _FractalPainter({
    required this.image,
    required this.dragStart,
    required this.dragCurrent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Black background
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF000000),
    );

    if (image != null) {
      canvas.drawImage(image!, Offset.zero, Paint());
    }

    _drawRubberBand(canvas);
  }

  void _drawRubberBand(Canvas canvas) {
    if (dragStart == null || dragCurrent == null) return;

    final rect = Rect.fromPoints(dragStart!, dragCurrent!);
    final path = Path()..addRect(rect);
    final dashedPath = path.dashed(rubberBandDash);

    canvas.drawPath(
      dashedPath,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = JuliaDemo.rubberBandStrokeWidth,
    );
  }

  @override
  bool shouldRepaint(covariant _FractalPainter oldDelegate) =>
      image != oldDelegate.image ||
      dragStart != oldDelegate.dragStart ||
      dragCurrent != oldDelegate.dragCurrent;
}
