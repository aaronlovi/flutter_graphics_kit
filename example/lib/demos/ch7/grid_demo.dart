import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';

/// Replicates vb_reference/Ch7/Grid.frm — demonstrates bilinear grid-based
/// image warping. A deformable control-point grid is overlaid on the source
/// image; dragging the interior handles reshapes the grid, and pressing
/// "Transform" remaps the image pixels using bilinear interpolation within
/// each distorted grid cell.
class GridDemo extends StatefulWidget {
  /// Size of each image panel in logical pixels.
  static const double imageSize = 240.0;

  /// Number of interior control points per axis (total grid is (N+2)×(N+2)).
  static const int numInterior = 3;

  /// Total control points per axis, including the fixed border row/col.
  static const int gridPoints = numInterior + 2;

  /// Number of grid cells per axis (= numInterior + 1).
  static const int gridCells = numInterior + 1;

  /// Radius of the draggable handle circles drawn on the grid.
  static const double handleRadius = 5.0;

  /// Hit-test radius for picking a control point on touch/mouse down.
  static const double hitRadius = 10.0;

  /// Stroke width for the grid lines drawn over the source image.
  static const double gridStrokeWidth = 1.0;

  /// Color of the grid lines.
  static const Color gridLineColor = Color(0xFFFFFFFF);

  /// Color of the draggable interior handle circles.
  static const Color handleColor = Color(0xFFFFFFFF);

  /// Color of the fixed border handle circles.
  static const Color borderHandleColor = Color(0xFFAAAAAA);

  /// Background color shown in the grid overlay before the source image loads.
  static const Color loadingPlaceholderColor = Color(0xFFE0E0E0);
  static const Color sourceBackgroundColor = Color(0xFFD9D9D9);

  /// Sentinel value for [_dragIdx] meaning no point is being dragged.
  static const int noDrag = -1;

  const GridDemo({super.key});

  @override
  State<GridDemo> createState() => _GridDemoState();
}

class _GridDemoState extends State<GridDemo> {
  /// Flat row-major control point X positions, size gridPoints×gridPoints.
  late List<double> _cpX;

  /// Flat row-major control point Y positions, size gridPoints×gridPoints.
  late List<double> _cpY;

  /// Index into _cpX/_cpY of the point currently being dragged, or [GridDemo.noDrag].
  int _dragIdx = GridDemo.noDrag;

  ui.Image? _sourceImage;
  Uint8List? _sourcePixels;
  ui.Image? _resultImage;

  @override
  void initState() {
    super.initState();
    _initGrid();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    _resultImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Grid Warp'),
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
          'Drag the white handles on the left panel to deform the control '
          'grid, then press Transform to warp the image using bilinear '
          'interpolation. Edge handles stay fixed on the image border.',
        ),
        const SizedBox(height: 16),
        _buildPanels(),
        const SizedBox(height: 12),
        _buildTransformButton(),
      ],
    ),
  );

  Widget _buildPanels() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Source (drag handles)',
        size: GridDemo.imageSize,
        child: _buildGridOverlay(),
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: 'Warped result',
        image: _resultImage,
        size: GridDemo.imageSize,
      ),
    ],
  );

  Widget _buildGridOverlay() => GestureDetector(
    onPanDown: _onPanDown,
    onPanUpdate: _onPanUpdate,
    onPanEnd: _onPanEnd,
    onPanCancel: _onPanCancel,
    child: CustomPaint(
      size: const Size(GridDemo.imageSize, GridDemo.imageSize),
      painter: _GridPainter(
        sourceImage: _sourceImage,
        cpX: _cpX,
        cpY: _cpY,
      ),
    ),
  );

  Widget _buildTransformButton() => ElevatedButton(
    onPressed: _transform,
    child: const Text('Transform'),
  );

  void _initGrid() {
    final n = GridDemo.gridPoints;
    _cpX = List<double>.filled(n * n, 0);
    _cpY = List<double>.filled(n * n, 0);
    final cellW = GridDemo.imageSize / GridDemo.gridCells;
    final cellH = GridDemo.imageSize / GridDemo.gridCells;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        _cpX[r * n + c] = c * cellW;
        _cpY[r * n + c] = r * cellH;
      }
    }
  }

  bool _isBorderPoint(int r, int c) {
    final last = GridDemo.gridPoints - 1;
    return r == 0 || r == last || c == 0 || c == last;
  }

  void _onPanDown(DragDownDetails details) {
    final pos = details.localPosition;
    final n = GridDemo.gridPoints;
    for (var i = 0; i < n * n; i++) {
      final r = i ~/ n;
      final c = i % n;
      if (_isBorderPoint(r, c)) continue;
      final dx = _cpX[i] - pos.dx;
      final dy = _cpY[i] - pos.dy;
      if (dx * dx + dy * dy <= GridDemo.hitRadius * GridDemo.hitRadius) {
        _dragIdx = i;
        return;
      }
    }
    _dragIdx = GridDemo.noDrag;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_dragIdx == GridDemo.noDrag) return;
    final pos = details.localPosition;
    setState(() {
      _cpX[_dragIdx] = pos.dx.clamp(0.0, GridDemo.imageSize);
      _cpY[_dragIdx] = pos.dy.clamp(0.0, GridDemo.imageSize);
    });
  }

  void _onPanEnd(DragEndDetails details) => _dragIdx = GridDemo.noDrag;

  void _onPanCancel() => _dragIdx = GridDemo.noDrag;

  Future<void> _generateSourceImage() async {
    final image = await generateRandomShapesImage(
      size: GridDemo.imageSize,
      backgroundColor: GridDemo.sourceBackgroundColor,
    );
    if (!mounted) {
      image.dispose();
      return;
    }
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      image.dispose();
      return;
    }
    setState(() {
      _sourceImage?.dispose();
      _resultImage?.dispose();
      _sourceImage = image;
      _sourcePixels = byteData!.buffer.asUint8List();
      _resultImage = null;
    });
    _initGrid();
  }

  void _regenerate() {
    _sourceImage?.dispose();
    _resultImage?.dispose();
    setState(() {
      _sourceImage = null;
      _sourcePixels = null;
      _resultImage = null;
    });
    _generateSourceImage();
  }

  Future<void> _transform() async {
    final pixels = _sourcePixels;
    if (pixels == null) return;
    final size = GridDemo.imageSize.toInt();
    final warped = gridWarpPixels(
      pixels,
      size,
      size,
      _cpX,
      _cpY,
      GridDemo.gridCells,
      GridDemo.gridCells,
    );
    final image = await imageFromBytes(warped, size, size);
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

// ── Painter ───────────────────────────────────────────────────────────────────

class _GridPainter extends CustomPainter {
  final ui.Image? sourceImage;
  final List<double> cpX;
  final List<double> cpY;

  const _GridPainter({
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
        Paint()..color = GridDemo.loadingPlaceholderColor,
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
      ..color = GridDemo.gridLineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = GridDemo.gridStrokeWidth;

    final n = GridDemo.gridPoints;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final x = cpX[r * n + c];
        final y = cpY[r * n + c];
        // Draw line to the right neighbour.
        if (c < n - 1) {
          canvas.drawLine(
            Offset(x, y),
            Offset(cpX[r * n + c + 1], cpY[r * n + c + 1]),
            linePaint,
          );
        }
        // Draw line to the bottom neighbour.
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
      ..color = GridDemo.handleColor
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = GridDemo.borderHandleColor
      ..style = PaintingStyle.fill;

    final n = GridDemo.gridPoints;
    final last = n - 1;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final isBorder = r == 0 || r == last || c == 0 || c == last;
        canvas.drawCircle(
          Offset(cpX[r * n + c], cpY[r * n + c]),
          GridDemo.handleRadius,
          isBorder ? borderPaint : interiorPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) =>
      old.sourceImage != sourceImage ||
      !_samePoints(old.cpX, cpX) ||
      !_samePoints(old.cpY, cpY);

  bool _samePoints(List<double> a, List<double> b) {
    if (identical(a, b)) return false;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
