// Replicates vb_reference/Ch10/Mand.frm — interactive Mandelbrot set viewer
// with configurable iteration count, color palette selection, rubber-band
// zoom, and scale controls.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Color palette entry for the Mandelbrot configuration grid.
///
/// VB6 stores colors as BGR (0x00BBGGRR); these are pre-converted to ARGB.
class _PaletteColor {
  final Color color;
  bool selected;

  _PaletteColor(this.color, {this.selected = false});
}

/// Interactive Mandelbrot set viewer with configurable palette and zoom.
class MandDemo extends StatefulWidget {
  /// Default complex-plane bounds.
  static const defaultXMin = -2.2;
  static const defaultXMax = 1.0;
  static const defaultYMin = -1.2;
  static const defaultYMax = 1.2;

  /// Iteration limits for the slider.
  static const minIterations = 8;
  static const maxIterationsLimit = 512;
  static const defaultIterations = 64;

  /// Palette grid dimensions.
  static const paletteRows = 6;
  static const paletteCols = 8;

  /// Default selected row in the palette (row index 2, the "bright" row).
  static const defaultPaletteRow = 2;

  /// Rendering resolution (pixels per side).
  static const renderSize = 400;

  /// Swatch size in the palette grid.
  static const swatchSize = 28.0;

  /// Swatch border width for selected state.
  static const swatchBorderWidth = 2.5;

  /// Zoom-in selection minimum pixel distance.
  static const minZoomPixels = 2.0;

  /// Font size for coordinate display.
  static const coordFontSize = 11.0;

  /// Font size for the palette header.
  static const paletteHeaderFontSize = 13.0;

  /// Ratio of check icon size to swatch size.
  static const swatchCheckRatio = 0.6;

  /// Luminance threshold for choosing black vs white contrast text.
  static const luminanceThreshold = 0.5;

  /// Decimal places shown in coordinate display.
  static const coordDecimalPlaces = 6;

  /// Progress indicator size in the Draw button.
  static const progressSize = 16.0;

  /// Progress indicator stroke width.
  static const progressStrokeWidth = 2.0;

  /// Zoom-out scale factors.
  static const zoomOutFactors = [2, 4, 8];

  /// The 48-color palette from MandConf.frm, converted from VB6 BGR to ARGB.
  /// Arranged as 6 rows of 8 colors, lightest to darkest top to bottom.
  static const paletteColors = [
    // Row 0 — lightest
    Color(0xFFFFFFFF), Color(0xFFFFC0C0), Color(0xFFFFE0C0), Color(0xFFFFFFC0),
    Color(0xFFC0FFC0), Color(0xFFC0FFFF), Color(0xFFC0C0FF), Color(0xFFFFC0FF),
    // Row 1
    Color(0xFFE0E0E0), Color(0xFFFF8080), Color(0xFFFFC080), Color(0xFFFFFF80),
    Color(0xFF80FF80), Color(0xFF80FFFF), Color(0xFF8080FF), Color(0xFFFF80FF),
    // Row 2 — bright (default)
    Color(0xFFC0C0C0), Color(0xFFFF0000), Color(0xFFFF8000), Color(0xFFFFFF00),
    Color(0xFF00FF00), Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF),
    // Row 3
    Color(0xFF808080), Color(0xFFC00000), Color(0xFFC04000), Color(0xFFC0C000),
    Color(0xFF00C000), Color(0xFF00C0C0), Color(0xFF0000C0), Color(0xFFC000C0),
    // Row 4
    Color(0xFF404040), Color(0xFF800000), Color(0xFF804040), Color(0xFF808000),
    Color(0xFF008000), Color(0xFF008080), Color(0xFF000080), Color(0xFF800080),
    // Row 5 — darkest
    Color(0xFF000000), Color(0xFF400000), Color(0xFF404080), Color(0xFF404000),
    Color(0xFF004000), Color(0xFF004040), Color(0xFF000040), Color(0xFF400040),
  ];

  const MandDemo({super.key});

  @override
  State<MandDemo> createState() => _MandDemoState();
}

class _MandDemoState extends State<MandDemo> {
  // Complex-plane coordinate bounds.
  double _xMin = MandDemo.defaultXMin;
  double _xMax = MandDemo.defaultXMax;
  double _yMin = MandDemo.defaultYMin;
  double _yMax = MandDemo.defaultYMax;

  int _maxIterations = MandDemo.defaultIterations;

  // The rendered Mandelbrot image.
  ui.Image? _image;
  bool _computing = false;

  // Rubber-band zoom state.
  Offset? _dragStart;
  Offset? _dragCurrent;

  // Palette selection state.
  late List<_PaletteColor> _palette;

  @override
  void initState() {
    super.initState();
    _palette = _buildPalette();
    _computeMandelbrot();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chapter 10: Fractals - Mandelbrot'),
    ),
    body: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCanvas(),
        const SizedBox(width: 8),
        Expanded(child: _buildControls()),
      ],
    ),
  );

  // --- Public/override end, private methods begin ---

  List<_PaletteColor> _buildPalette() {
    final palette = <_PaletteColor>[];
    for (var i = 0; i < MandDemo.paletteColors.length; i++) {
      final row = i ~/ MandDemo.paletteCols;
      palette.add(_PaletteColor(
        MandDemo.paletteColors[i],
        selected: row == MandDemo.defaultPaletteRow,
      ));
    }
    return palette;
  }

  static double get _renderSizeDouble => MandDemo.renderSize.toDouble();

  List<Color> get _selectedColors =>
      _palette.where((p) => p.selected).map((p) => p.color).toList();

  Widget _buildCanvas() => Padding(
    padding: const EdgeInsets.all(8.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildImageArea(),
        const SizedBox(height: 4),
        _buildCoordDisplay(),
      ],
    ),
  );

  Widget _buildImageArea() => GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: MouseRegion(
        cursor: SystemMouseCursors.precise,
        child: SizedBox(
          width: _renderSizeDouble,
          height: _renderSizeDouble,
          child: Stack(
            children: [
              if (_image != null)
                RawImage(image: _image, fit: BoxFit.fill)
              else if (_computing)
                const Center(child: CircularProgressIndicator()),
              if (_dragStart != null && _dragCurrent != null)
                _buildRubberBand(),
            ],
          ),
        ),
      ),
    );

  Widget _buildRubberBand() => Positioned.fill(
    child: CustomPaint(
      painter: _RubberBandPainter(
        start: _dragStart!,
        end: _dragCurrent!,
      ),
    ),
  );

  Widget _buildCoordDisplay() => Text(
    '(${_xMin.toStringAsFixed(MandDemo.coordDecimalPlaces)}, '
    '${_yMin.toStringAsFixed(MandDemo.coordDecimalPlaces)}) to '
    '(${_xMax.toStringAsFixed(MandDemo.coordDecimalPlaces)}, '
    '${_yMax.toStringAsFixed(MandDemo.coordDecimalPlaces)})',
    style: const TextStyle(
      fontSize: MandDemo.coordFontSize,
      fontFamily: 'Consolas',
    ),
  );

  Widget _buildControls() => SingleChildScrollView(
    padding: const EdgeInsets.all(8.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildIterationSlider(),
        const SizedBox(height: 12),
        _buildScaleButtons(),
        const SizedBox(height: 12),
        _buildPaletteSection(),
        const SizedBox(height: 12),
        _buildDrawButton(),
      ],
    ),
  );

  Widget _buildIterationSlider() => SliderControl(
    label: 'Max iterations',
    value: _maxIterations.toDouble(),
    min: MandDemo.minIterations.toDouble(),
    max: MandDemo.maxIterationsLimit.toDouble(),
    divisions: MandDemo.maxIterationsLimit - MandDemo.minIterations,
    displayValue: '$_maxIterations',
    onChanged: (v) => setState(() => _maxIterations = v.round()),
  );

  Widget _buildScaleButtons() => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final factor in MandDemo.zoomOutFactors)
        ElevatedButton(
          onPressed: _computing ? null : () => _zoomOut(factor),
          child: Text('x$factor'),
        ),
      ElevatedButton(
        onPressed: _computing ? null : _resetToFullScale,
        child: const Text('Full Scale'),
      ),
    ],
  );

  Widget _buildPaletteSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Color palette',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: MandDemo.paletteHeaderFontSize,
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
      for (var row = 0; row < MandDemo.paletteRows; row++)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var col = 0; col < MandDemo.paletteCols; col++)
              _buildSwatch(row * MandDemo.paletteCols + col),
          ],
        ),
    ],
  );

  Widget _buildSwatch(int index) {
    final entry = _palette[index];
    return GestureDetector(
      onTap: () => setState(() => entry.selected = !entry.selected),
      child: Container(
        width: MandDemo.swatchSize,
        height: MandDemo.swatchSize,
        decoration: BoxDecoration(
          color: entry.color,
          border: entry.selected
              ? Border.all(
                  color: Colors.white,
                  width: MandDemo.swatchBorderWidth,
                )
              : Border.all(color: Colors.grey.shade400),
        ),
        child: entry.selected
            ? Icon(
                Icons.check,
                size: MandDemo.swatchSize * MandDemo.swatchCheckRatio,
                color: _contrastColor(entry.color),
              )
            : null,
      ),
    );
  }

  Widget _buildPaletteButtons() => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      _buildPaletteActionButton('All', _selectAll),
      _buildPaletteActionButton('None', _selectNone),
      _buildPaletteActionButton('Default', _selectDefault),
      for (var row = 0; row < MandDemo.paletteRows; row++)
        _buildPaletteActionButton('Row ${row + 1}', () => _selectRow(row)),
    ],
  );

  Widget _buildPaletteActionButton(String label, VoidCallback onPressed) =>
      OutlinedButton(
        onPressed: onPressed,
        child: Text(label),
      );

  Widget _buildDrawButton() => ElevatedButton.icon(
    onPressed: _computing ? null : _computeMandelbrot,
    icon: _computing
        ? const SizedBox(
            width: MandDemo.progressSize,
            height: MandDemo.progressSize,
            child: CircularProgressIndicator(
              strokeWidth: MandDemo.progressStrokeWidth,
            ),
          )
        : const Icon(Icons.draw),
    label: Text(_computing ? 'Computing...' : 'Draw'),
  );

  // --- Palette selection helpers ---

  void _selectAll() {
    setState(() {
      for (final p in _palette) {
        p.selected = true;
      }
    });
  }

  void _selectNone() {
    setState(() {
      for (final p in _palette) {
        p.selected = false;
      }
    });
  }

  void _selectDefault() => _selectRow(MandDemo.defaultPaletteRow);

  void _selectRow(int row) {
    setState(() {
      for (var i = 0; i < _palette.length; i++) {
        _palette[i].selected = i ~/ MandDemo.paletteCols == row;
      }
    });
  }

  // --- Zoom / scale ---

  void _resetToFullScale() {
    _xMin = MandDemo.defaultXMin;
    _xMax = MandDemo.defaultXMax;
    _yMin = MandDemo.defaultYMin;
    _yMax = MandDemo.defaultYMax;
    _computeMandelbrot();
  }

  void _zoomOut(int factor) {
    final xMid = (_xMin + _xMax) / 2;
    final yMid = (_yMin + _yMax) / 2;
    var xSize = factor * (_xMax - _xMin);
    var ySize = factor * (_yMax - _yMin);

    // Clamp to full scale if we've zoomed out past it.
    final fullWidth = MandDemo.defaultXMax - MandDemo.defaultXMin;
    final fullHeight = MandDemo.defaultYMax - MandDemo.defaultYMin;
    if (xSize > fullWidth || ySize > fullHeight) {
      _resetToFullScale();
      return;
    }

    _xMin = xMid - xSize / 2;
    _xMax = xMid + xSize / 2;
    _yMin = yMid - ySize / 2;
    _yMax = yMid + ySize / 2;
    _computeMandelbrot();
  }

  // --- Rubber-band zoom ---

  void _onPanStart(DragStartDetails details) {
    _dragStart = details.localPosition;
    _dragCurrent = details.localPosition;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() => _dragCurrent = details.localPosition);
  }

  void _onPanEnd(DragEndDetails details) {
    if (_dragStart == null || _dragCurrent == null) return;

    final start = _dragStart!;
    final end = _dragCurrent!;
    _dragStart = null;
    _dragCurrent = null;

    final dx = (end.dx - start.dx).abs();
    final dy = (end.dy - start.dy).abs();
    if (dx < MandDemo.minZoomPixels && dy < MandDemo.minZoomPixels) {
      setState(() {});
      return;
    }

    // Convert pixel coordinates to complex-plane coordinates.
    final x1 = start.dx.clamp(0.0, _renderSizeDouble);
    final x2 = end.dx.clamp(0.0, _renderSizeDouble);
    final y1 = start.dy.clamp(0.0, _renderSizeDouble);
    final y2 = end.dy.clamp(0.0, _renderSizeDouble);

    final left = x1 < x2 ? x1 : x2;
    final right = x1 < x2 ? x2 : x1;
    final top = y1 < y2 ? y1 : y2;
    final bottom = y1 < y2 ? y2 : y1;

    final xFactor = (_xMax - _xMin) / _renderSizeDouble;
    final yFactor = (_yMax - _yMin) / _renderSizeDouble;

    final newXMin = _xMin + left * xFactor;
    final newXMax = _xMin + right * xFactor;
    final newYMin = _yMin + top * yFactor;
    final newYMax = _yMin + bottom * yFactor;

    _xMin = newXMin;
    _xMax = newXMax;
    _yMin = newYMin;
    _yMax = newYMax;

    _adjustAspect();
    _computeMandelbrot();
  }

  /// Adjusts coordinate bounds to maintain 1:1 aspect ratio for the square
  /// render area, matching the VB6 AdjustAspect subroutine.
  void _adjustAspect() {
    final wantAspect = (_yMax - _yMin) / (_xMax - _xMin);
    // Canvas is square, so picCanvas_aspect = 1.0.
    if (wantAspect > 1.0) {
      final wid = _yMax - _yMin;
      final mid = (_xMin + _xMax) / 2;
      _xMin = mid - wid / 2;
      _xMax = mid + wid / 2;
    } else {
      final hgt = _xMax - _xMin;
      final mid = (_yMin + _yMax) / 2;
      _yMin = mid - hgt / 2;
      _yMax = mid + hgt / 2;
    }
  }

  // --- Mandelbrot computation ---

  Future<void> _computeMandelbrot() async {
    if (_computing) return;
    setState(() => _computing = true);

    final colors = _selectedColors;
    if (colors.isEmpty) {
      setState(() => _computing = false);
      return;
    }

    const size = MandDemo.renderSize;

    final result = computeFractal(
      width: size,
      height: size,
      xMin: _xMin,
      xMax: _xMax,
      yMin: _yMin,
      yMax: _yMax,
      maxIterations: _maxIterations,
    );

    final palette = colors.map((c) => c.toARGB32()).toList();
    final pixels = renderFractal(result, palette);

    final image = await imageFromBytes(pixels, size, size);
    if (!mounted) {
      image.dispose();
      return;
    }

    final oldImage = _image;
    setState(() {
      _image = image;
      _computing = false;
    });
    oldImage?.dispose();
  }

  /// Returns black or white for maximum contrast against [color].
  Color _contrastColor(Color color) {
    final luminance = color.computeLuminance();
    return luminance > MandDemo.luminanceThreshold
        ? Colors.black
        : Colors.white;
  }
}

/// Paints a dashed rubber-band rectangle for zoom selection.
class _RubberBandPainter extends CustomPainter {
  static const _strokeWidth = 1.5;

  final Offset start;
  final Offset end;

  _RubberBandPainter({required this.start, required this.end});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromPoints(start, end);
    final path = Path()..addRect(rect);
    final dashedPath = path.dashed(rubberBandDash);

    final paint = Paint()
      ..strokeWidth = _strokeWidth
      ..style = PaintingStyle.stroke;

    // Black background stroke, then white dashed foreground.
    paint.color = Colors.black;
    canvas.drawPath(path, paint);
    paint.color = Colors.white;
    canvas.drawPath(dashedPath, paint);
  }

  @override
  bool shouldRepaint(_RubberBandPainter oldDelegate) =>
      start != oldDelegate.start || end != oldDelegate.end;
}
