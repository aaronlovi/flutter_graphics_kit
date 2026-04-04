import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch12/Styles2D.frm — interactive 2D drawing tool
/// with configurable shape type, line style, fill pattern, stroke/fill colors,
/// and stroke width. Features an undo/redo stack for scene editing.
class Styles2dDemo extends StatefulWidget {
  const Styles2dDemo({super.key});

  /// Maximum number of undo snapshots retained.
  static const maxUndoSnapshots = 50;

  /// Width of the controls sidebar.
  static const controlPanelWidth = 200.0;

  /// Minimum stroke width.
  static const minStrokeWidth = 1.0;

  /// Maximum stroke width.
  static const maxStrokeWidth = 9.0;

  /// Number of stroke width slider divisions.
  static const strokeWidthDivisions = 8;

  @override
  State<Styles2dDemo> createState() => _Styles2dDemoState();
}

enum _ShapeType { line, box, circle }

/// A drawn 2D shape with all its visual properties.
class _SceneObject {
  final _ShapeType type;
  final Rect bounds;
  final Color strokeColor;
  final Color fillColor;
  final FillPattern fillPattern;
  final List<double>? dashPattern;
  final double strokeWidth;

  const _SceneObject({
    required this.type,
    required this.bounds,
    required this.strokeColor,
    required this.fillColor,
    required this.fillPattern,
    required this.dashPattern,
    required this.strokeWidth,
  });
}

class _Styles2dDemoState extends State<Styles2dDemo> {
  _ShapeType _shapeType = _ShapeType.line;
  Color _strokeColor = Colors.black;
  Color _fillColor = Colors.black;
  FillPattern _fillPattern = FillPattern.transparent;
  int _dashIndex = 0;
  double _strokeWidth = Styles2dDemo.minStrokeWidth;

  /// The current scene: a list of drawn shapes.
  List<_SceneObject> _scene = [];

  /// Undo/redo stack: each entry is a snapshot of the scene.
  final List<List<_SceneObject>> _snapshots = [[]];
  int _snapshotIndex = 0;

  Offset? _dragStart;
  Rect? _rubberBand;

  bool get _canUndo => _snapshotIndex > 0;
  bool get _canRedo => _snapshotIndex < _snapshots.length - 1;

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
        title: const Text('Chapter 12: 2D Graphics - Styles 2D'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          _buildUndoButton(),
          _buildRedoButton(),
          _buildClearButton(),
        ],
      );

  Widget _buildUndoButton() => IconButton(
        icon: const Icon(Icons.undo),
        tooltip: 'Undo',
        onPressed: _canUndo ? _undo : null,
      );

  Widget _buildRedoButton() => IconButton(
        icon: const Icon(Icons.redo),
        tooltip: 'Redo',
        onPressed: _canRedo ? _redo : null,
      );

  Widget _buildClearButton() => IconButton(
        icon: const Icon(Icons.delete_outline),
        tooltip: 'Clear',
        onPressed: _scene.isEmpty ? null : _clear,
      );

  Widget _buildBody() => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildControls(),
          const VerticalDivider(width: 1),
          Expanded(child: _buildCanvas()),
        ],
      );

  Widget _buildControls() => SizedBox(
        width: Styles2dDemo.controlPanelWidth,
        child: ListView(
          padding: const EdgeInsets.all(8),
          children: [
            _buildShapeSection(),
            const Divider(),
            _buildStrokeWidthSection(),
            const Divider(),
            _buildDrawStyleSection(),
            const Divider(),
            _buildFillStyleSection(),
            const Divider(),
            _buildColorSection('Stroke Color', _strokeColor, (c) {
              setState(() => _strokeColor = c);
            }),
            const Divider(),
            _buildColorSection('Fill Color', _fillColor, (c) {
              setState(() => _fillColor = c);
            }),
          ],
        ),
      );

  Widget _buildShapeSection() => CompactRadioGroup<_ShapeType>(
        label: 'Shape',
        value: _shapeType,
        items: _ShapeType.values,
        nameOf: (t) => t.name,
        onChanged: (v) => setState(() => _shapeType = v),
      );

  Widget _buildStrokeWidthSection() => SliderControl(
        label: 'Stroke Width',
        value: _strokeWidth,
        min: Styles2dDemo.minStrokeWidth,
        max: Styles2dDemo.maxStrokeWidth,
        divisions: Styles2dDemo.strokeWidthDivisions,
        displayValue: '${_strokeWidth.round()}',
        onChanged: (v) => setState(() => _strokeWidth = v),
      );

  Widget _buildDrawStyleSection() => CompactRadioGroup<int>(
        label: 'Draw Style',
        value: _dashIndex,
        items: List.generate(drawStyles.length, (i) => i),
        nameOf: (i) => drawStyles[i].name,
        onChanged: (v) => setState(() => _dashIndex = v),
      );

  Widget _buildFillStyleSection() => CompactRadioGroup<FillPattern>(
        label: 'Fill Style',
        value: _fillPattern,
        items: FillPattern.values,
        nameOf: (p) => p.name,
        onChanged: (v) => setState(() => _fillPattern = v),
      );

  Widget _buildColorSection(
    String label,
    Color current,
    ValueChanged<Color> onChanged,
  ) =>
      CompactRadioGroup<Color>(
        label: label,
        value: current,
        items: colorChoices.map((c) => c.value).toList(),
        nameOf: (c) => colorChoices.firstWhere((ch) => ch.value == c).name,
        onChanged: onChanged,
      );

  Widget _buildCanvas() => GestureDetector(
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        child: CustomPaint(
          size: Size.infinite,
          painter: _Styles2dPainter(
            shapes: _scene,
            rubberBand: _rubberBand,
          ),
        ),
      );

  List<double>? get _currentDashPattern => drawStyles[_dashIndex].pattern;

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _dragStart = details.localPosition;
      _rubberBand = Rect.fromPoints(_dragStart!, _dragStart!);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _rubberBand = Rect.fromPoints(_dragStart!, details.localPosition);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_rubberBand == null) return;

    final newObject = _SceneObject(
      type: _shapeType,
      bounds: _rubberBand!,
      strokeColor: _strokeColor,
      fillColor: _fillColor,
      fillPattern: _fillPattern,
      dashPattern: _currentDashPattern,
      strokeWidth: _strokeWidth,
    );

    setState(() {
      _scene = [..._scene, newObject];
      _rubberBand = null;
      _dragStart = null;
    });

    _saveSnapshot();
  }

  void _saveSnapshot() {
    // Remove any forward history (previously undone snapshots).
    if (_snapshotIndex < _snapshots.length - 1) {
      _snapshots.removeRange(_snapshotIndex + 1, _snapshots.length);
    }

    // Add the current scene as a new snapshot.
    _snapshots.add(List.unmodifiable(_scene));

    // Trim oldest snapshots if we exceed the limit.
    if (_snapshots.length > Styles2dDemo.maxUndoSnapshots + 1) {
      _snapshots.removeAt(0);
    }

    setState(() {
      _snapshotIndex = _snapshots.length - 1;
    });
  }

  void _undo() {
    if (!_canUndo) return;
    setState(() {
      _snapshotIndex--;
      _scene = List.of(_snapshots[_snapshotIndex]);
    });
  }

  void _redo() {
    if (!_canRedo) return;
    setState(() {
      _snapshotIndex++;
      _scene = List.of(_snapshots[_snapshotIndex]);
    });
  }

  void _clear() {
    setState(() {
      _scene = [];
    });
    _saveSnapshot();
  }
}

class _Styles2dPainter extends CustomPainter {
  final List<_SceneObject> shapes;
  final Rect? rubberBand;

  _Styles2dPainter({required this.shapes, required this.rubberBand});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);

    for (final shape in shapes) {
      _drawShape(canvas, shape);
    }

    if (rubberBand != null) {
      _drawRubberBand(canvas, rubberBand!);
    }
  }

  void _drawShape(Canvas canvas, _SceneObject shape) {
    final fillPaint = Paint()..color = shape.fillColor;
    final strokePaint = Paint()
      ..color = shape.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = shape.strokeWidth;

    // Draw fill if not transparent.
    if (shape.fillPattern != FillPattern.transparent) {
      _drawFill(canvas, shape, fillPaint);
    }

    // Draw stroke.
    final isInvisible = shape.dashPattern != null && shape.dashPattern!.isEmpty;
    if (isInvisible) return;

    _drawStrokedShape(canvas, shape, strokePaint);
  }

  void _drawFill(Canvas canvas, _SceneObject shape, Paint fillPaint) {
    switch (shape.type) {
      case _ShapeType.box:
        canvas.drawFillPattern(
          shape.bounds,
          shape.fillPattern,
          paint: fillPaint,
        );
      case _ShapeType.circle:
        canvas.save();
        canvas.clipPath(Path()..addOval(shape.bounds));
        canvas.drawFillPattern(
          shape.bounds,
          shape.fillPattern,
          paint: fillPaint,
        );
        canvas.restore();
      case _ShapeType.line:
        break;
    }
  }

  void _drawStrokedShape(
    Canvas canvas,
    _SceneObject shape,
    Paint strokePaint,
  ) {
    switch (shape.type) {
      case _ShapeType.line:
        _drawStroke(
          canvas,
          strokePaint,
          shape.dashPattern,
          () => Path()
            ..moveTo(shape.bounds.left, shape.bounds.top)
            ..lineTo(shape.bounds.right, shape.bounds.bottom),
        );
      case _ShapeType.box:
        _drawStroke(
          canvas,
          strokePaint,
          shape.dashPattern,
          () => Path()..addRect(shape.bounds),
        );
      case _ShapeType.circle:
        _drawStroke(
          canvas,
          strokePaint,
          shape.dashPattern,
          () => Path()..addOval(shape.bounds),
        );
    }
  }

  void _drawStroke(
    Canvas canvas,
    Paint paint,
    List<double>? dashPattern,
    Path Function() pathBuilder,
  ) {
    final path = pathBuilder();
    if (dashPattern != null) {
      canvas.drawPath(path.dashed(dashPattern), paint);
    } else {
      canvas.drawPath(path, paint);
    }
  }

  void _drawRubberBand(Canvas canvas, Rect rect) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke;
    final path = Path()..addRect(rect);
    canvas.drawPath(path.dashed(rubberBandDash), paint);
  }

  @override
  bool shouldRepaint(covariant _Styles2dPainter oldDelegate) =>
      oldDelegate.rubberBand != rubberBand ||
      oldDelegate.shapes.length != shapes.length;
}
