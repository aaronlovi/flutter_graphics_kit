import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch9/Morph.frm — demonstrates image morphing between
/// two source images using deformable control grids and bilinear interpolation.
/// Each source image has a draggable grid overlay. The morph interpolates both
/// the grid positions and pixel colours at a user-controlled fraction.
class MorphDemo extends StatefulWidget {
  /// Size of each image panel in logical pixels.
  static const double imageSize = 200.0;

  /// Number of interior control points per axis.
  static const int numInterior = 5;

  /// Total control points per axis, including border.
  static const int gridPoints = numInterior + 2;

  /// Number of grid cells per axis.
  static const int gridCells = numInterior + 1;

  /// Radius of draggable handle circles.
  static const double handleRadius = 4.0;

  /// Hit-test radius for picking a control point.
  static const double hitRadius = 10.0;

  /// Stroke width for grid lines.
  static const double gridStrokeWidth = 1.0;

  /// Color of grid lines.
  static const Color gridLineColor = Color(0xCCFFFFFF);

  /// Color of draggable interior handles.
  static const Color handleColor = Color(0xFFFFFFFF);

  /// Color of fixed border handles.
  static const Color borderHandleColor = Color(0xFFAAAAAA);

  /// Background color for the source image generator.
  static const Color sourceBackgroundColor = Color(0xFFD9D9D9);

  /// Sentinel for no drag in progress.
  static const int noDrag = -1;

  /// Default number of random shapes per source image.
  static const int shapeCount = 10;

  /// Minimum shape radius for generated images.
  static const double minShapeRadius = 12.0;

  /// Maximum shape radius for generated images.
  static const double maxShapeRadius = 40.0;

  /// Number of source images (always two for morphing).
  static const int sourceCount = 2;

  /// Initial morph fraction.
  static const double initialFraction = 0.5;

  /// Number of slider divisions for the fraction control.
  static const int fractionDivisions = 100;

  /// Decimal places shown in the fraction display value.
  static const int fractionDecimals = 2;

  const MorphDemo({super.key});

  @override
  State<MorphDemo> createState() => _MorphDemoState();
}

class _MorphDemoState extends State<MorphDemo> {
  /// Control point X arrays for each source image [0] and [1].
  late List<List<double>> _gridX;

  /// Control point Y arrays for each source image [0] and [1].
  late List<List<double>> _gridY;

  /// Index of the point being dragged, or [MorphDemo.noDrag].
  int _dragIdx = MorphDemo.noDrag;

  /// Which source image (0 or 1) is being dragged.
  int _dragSource = 0;

  /// Source images and pixel buffers.
  ui.Image? _sourceImage0;
  ui.Image? _sourceImage1;
  Uint8List? _sourcePixels0;
  Uint8List? _sourcePixels1;

  /// Result morphed image.
  ui.Image? _resultImage;

  /// Current morph fraction (0.0 = image 0, 1.0 = image 1).
  double _fraction = MorphDemo.initialFraction;

  @override
  void initState() {
    super.initState();
    _initGrids();
    _generateSourceImages();
  }

  @override
  void dispose() {
    _sourceImage0?.dispose();
    _sourceImage1?.dispose();
    _resultImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 9: Morphing - Morph'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [
      TextButton(
        onPressed: _regenerate,
        child: const Text('Regenerate', style: TextStyle(color: Colors.black)),
      ),
    ],
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Drag the white handles on the source images to define how each '
          'region maps during morphing. Adjust the fraction slider to '
          'control the blend between images, then press Morph.',
        ),
        const SizedBox(height: 16),
        _buildSourcePanels(),
        const SizedBox(height: 12),
        _buildFractionSlider(),
        const SizedBox(height: 12),
        _buildControls(),
        const SizedBox(height: 12),
        _buildResultPanel(),
      ],
    ),
  );

  Widget _buildSourcePanels() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Source 0 (drag handles)',
        size: MorphDemo.imageSize,
        child: _buildGridOverlay(0),
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: 'Source 1 (drag handles)',
        size: MorphDemo.imageSize,
        child: _buildGridOverlay(1),
      ),
    ],
  );

  Widget _buildGridOverlay(int index) => GestureDetector(
    onPanDown: (d) => _onPanDown(index, d),
    onPanUpdate: _onPanUpdate,
    onPanEnd: _onPanEnd,
    onPanCancel: _onPanCancel,
    child: CustomPaint(
      size: const Size(MorphDemo.imageSize, MorphDemo.imageSize),
      painter: _MorphGridPainter(
        sourceImage: index == 0 ? _sourceImage0 : _sourceImage1,
        cpX: _gridX[index],
        cpY: _gridY[index],
      ),
    ),
  );

  Widget _buildFractionSlider() => SliderControl(
    label: 'Morph fraction',
    value: _fraction,
    min: 0.0,
    max: 1.0,
    divisions: MorphDemo.fractionDivisions,
    displayValue: _fraction.toStringAsFixed(MorphDemo.fractionDecimals),
    onChanged: (v) => setState(() => _fraction = v),
  );

  Widget _buildControls() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      ElevatedButton(onPressed: _morph, child: const Text('Morph')),
      ElevatedButton(
        onPressed: () => _resetGrid(0),
        child: const Text('Reset Grid 0'),
      ),
      ElevatedButton(
        onPressed: () => _resetGrid(1),
        child: const Text('Reset Grid 1'),
      ),
    ],
  );

  Widget _buildResultPanel() => LabeledImageBox(
    label: 'Morphed result',
    image: _resultImage,
    size: MorphDemo.imageSize,
  );

  // ── Grid management ──────────────────────────────────────────────────────

  void _initGrids() {
    final n = MorphDemo.gridPoints;
    _gridX = List.generate(
      MorphDemo.sourceCount,
      (_) => List<double>.filled(n * n, 0),
    );
    _gridY = List.generate(
      MorphDemo.sourceCount,
      (_) => List<double>.filled(n * n, 0),
    );
    _fillUniformGrid(0);
    _fillUniformGrid(1);
  }

  void _fillUniformGrid(int index) {
    final n = MorphDemo.gridPoints;
    final cellW = MorphDemo.imageSize / MorphDemo.gridCells;
    final cellH = MorphDemo.imageSize / MorphDemo.gridCells;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        _gridX[index][r * n + c] = c * cellW;
        _gridY[index][r * n + c] = r * cellH;
      }
    }
  }

  void _resetGrid(int index) {
    _fillUniformGrid(index);
    setState(() {});
  }

  // ── Dragging ─────────────────────────────────────────────────────────────

  bool _isBorderPoint(int r, int c) {
    final last = MorphDemo.gridPoints - 1;
    return r == 0 || r == last || c == 0 || c == last;
  }

  void _onPanDown(int index, DragDownDetails details) {
    final pos = details.localPosition;
    final n = MorphDemo.gridPoints;
    for (var i = 0; i < n * n; i++) {
      final r = i ~/ n;
      final c = i % n;
      if (_isBorderPoint(r, c)) continue;
      final dx = _gridX[index][i] - pos.dx;
      final dy = _gridY[index][i] - pos.dy;
      if (dx * dx + dy * dy <= MorphDemo.hitRadius * MorphDemo.hitRadius) {
        _dragIdx = i;
        _dragSource = index;
        return;
      }
    }
    _dragIdx = MorphDemo.noDrag;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_dragIdx == MorphDemo.noDrag) return;
    final pos = details.localPosition;
    setState(() {
      _gridX[_dragSource][_dragIdx] = pos.dx.clamp(0.0, MorphDemo.imageSize);
      _gridY[_dragSource][_dragIdx] = pos.dy.clamp(0.0, MorphDemo.imageSize);
    });
  }

  void _onPanEnd(DragEndDetails details) => _dragIdx = MorphDemo.noDrag;

  void _onPanCancel() => _dragIdx = MorphDemo.noDrag;

  // ── Image generation ─────────────────────────────────────────────────────

  Future<void> _generateSourceImages() async {
    final image0 = await generateRandomShapesImage(
      size: MorphDemo.imageSize,
      shapeCount: MorphDemo.shapeCount,
      minRadius: MorphDemo.minShapeRadius,
      maxRadius: MorphDemo.maxShapeRadius,
      backgroundColor: MorphDemo.sourceBackgroundColor,
    );
    if (!mounted) {
      image0.dispose();
      return;
    }
    final byteData0 =
        await image0.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      image0.dispose();
      return;
    }

    final image1 = await generateRandomShapesImage(
      size: MorphDemo.imageSize,
      shapeCount: MorphDemo.shapeCount,
      minRadius: MorphDemo.minShapeRadius,
      maxRadius: MorphDemo.maxShapeRadius,
      backgroundColor: MorphDemo.sourceBackgroundColor,
    );
    if (!mounted) {
      image0.dispose();
      image1.dispose();
      return;
    }
    final byteData1 =
        await image1.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      image0.dispose();
      image1.dispose();
      return;
    }

    setState(() {
      _sourceImage0?.dispose();
      _sourceImage1?.dispose();
      _resultImage?.dispose();
      _sourceImage0 = image0;
      _sourceImage1 = image1;
      _sourcePixels0 = byteData0!.buffer.asUint8List();
      _sourcePixels1 = byteData1!.buffer.asUint8List();
      _resultImage = null;
    });
  }

  void _regenerate() {
    _sourceImage0?.dispose();
    _sourceImage1?.dispose();
    _resultImage?.dispose();
    setState(() {
      _sourceImage0 = null;
      _sourceImage1 = null;
      _sourcePixels0 = null;
      _sourcePixels1 = null;
      _resultImage = null;
    });
    _initGrids();
    _generateSourceImages();
  }

  // ── Morphing ─────────────────────────────────────────────────────────────

  Future<void> _morph() async {
    final p0 = _sourcePixels0;
    final p1 = _sourcePixels1;
    if (p0 == null || p1 == null) return;

    final size = MorphDemo.imageSize.toInt();
    final morphed = morphImages(
      p0,
      p1,
      size,
      size,
      _gridX[0],
      _gridY[0],
      _gridX[1],
      _gridY[1],
      MorphDemo.gridCells,
      MorphDemo.gridCells,
      _fraction,
    );
    final image = await imageFromBytes(morphed, size, size);
    if (!mounted) {
      image.dispose();
      return;
    }
    setState(() {
      _resultImage?.dispose();
      _resultImage = image;
    });
  }
}

// ── Painter ────────────────────────────────────────────────────────────────────

class _MorphGridPainter extends CustomPainter {
  final ui.Image? sourceImage;
  final List<double> cpX;
  final List<double> cpY;

  const _MorphGridPainter({
    required this.sourceImage,
    required this.cpX,
    required this.cpY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawSourceImage(canvas, size);
    _drawGridLines(canvas);
    _drawHandles(canvas);
  }

  void _drawSourceImage(Canvas canvas, Size size) {
    final img = sourceImage;
    if (img == null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = MorphDemo.sourceBackgroundColor,
      );
      return;
    }
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Offset.zero & size,
      Paint(),
    );
  }

  void _drawGridLines(Canvas canvas) {
    final linePaint = Paint()
      ..color = MorphDemo.gridLineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = MorphDemo.gridStrokeWidth;

    final n = MorphDemo.gridPoints;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final x = cpX[r * n + c];
        final y = cpY[r * n + c];
        if (c < n - 1) {
          canvas.drawLine(
            Offset(x, y),
            Offset(cpX[r * n + c + 1], cpY[r * n + c + 1]),
            linePaint,
          );
        }
        if (r < n - 1) {
          canvas.drawLine(
            Offset(x, y),
            Offset(cpX[(r + 1) * n + c], cpY[(r + 1) * n + c]),
            linePaint,
          );
        }
      }
    }
  }

  void _drawHandles(Canvas canvas) {
    final interiorPaint = Paint()
      ..color = MorphDemo.handleColor
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = MorphDemo.borderHandleColor
      ..style = PaintingStyle.fill;

    final n = MorphDemo.gridPoints;
    final last = n - 1;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final isBorder = r == 0 || r == last || c == 0 || c == last;
        canvas.drawCircle(
          Offset(cpX[r * n + c], cpY[r * n + c]),
          MorphDemo.handleRadius,
          isBorder ? borderPaint : interiorPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MorphGridPainter old) => true;
}
