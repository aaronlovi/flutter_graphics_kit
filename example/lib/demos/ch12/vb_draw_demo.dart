import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch12/VbDraw.frm — a vector drawing application
/// with tools for line, freehand scribble, polyline, polygon, and rectangle.
/// Supports foreground/background color selection from the QBColor palette,
/// draw styles (solid, dash, dot), fill patterns, stroke widths, object
/// selection, deletion, undo/redo, and bring-to-front/send-to-back ordering.
class VbDrawDemo extends StatefulWidget {
  static const _controlPanelWidth = 220.0;
  static const _maxUndoSnapshots = 50;
  static const _hitTestRadius = 6.0;
  static const _selectionHandleRadius = 4.0;
  static const _selectionHandleStrokeWidth = 1.5;
  static const _rubberBandStrokeWidth = 1.0;
  static const _scribbleMinDistance = 2.0;
  static const _polylineClickRadius = 8.0;
  static const _maxStrokeWidth = 10.0;
  static const _strokeWidthDivisions = 9;
  static const _defaultStrokeWidth = 1.0;
  static const _selectionBoxInflation = 2.0;
  static const _defaultForeColor = Color(0xFF000000);
  static const _defaultFillColor = Color(0xFF808080);

  const VbDrawDemo({super.key});

  @override
  State<VbDrawDemo> createState() => _VbDrawDemoState();
}

/// The drawing tool currently selected.
enum _DrawTool {
  arrow('Select'),
  line('Line'),
  scribble('Scribble'),
  polyline('Polyline'),
  polygon('Polygon'),
  rectangle('Rectangle');

  const _DrawTool(this.label);
  final String label;
}

/// A single drawn object on the canvas.
class _DrawnObject {
  final _DrawTool tool;
  final List<Offset> points;
  final Color foreColor;
  final Color fillColor;
  final FillPattern fillPattern;
  final List<double>? dashPattern;
  final double strokeWidth;
  bool selected;

  _DrawnObject({
    required this.tool,
    required this.points,
    required this.foreColor,
    required this.fillColor,
    required this.fillPattern,
    required this.dashPattern,
    required this.strokeWidth,
    this.selected = false,
  });

  /// Creates a deep copy of this object.
  _DrawnObject copy() => _DrawnObject(
    tool: tool,
    points: List.of(points),
    foreColor: foreColor,
    fillColor: fillColor,
    fillPattern: fillPattern,
    dashPattern: dashPattern != null ? List.of(dashPattern!) : null,
    strokeWidth: strokeWidth,
    selected: selected,
  );

  /// Returns the bounding rectangle of this object's points.
  Rect get bounds {
    if (points.isEmpty) return Rect.zero;
    var xMin = points[0].dx;
    var yMin = points[0].dy;
    var xMax = xMin;
    var yMax = yMin;
    for (final p in points) {
      xMin = min(xMin, p.dx);
      yMin = min(yMin, p.dy);
      xMax = max(xMax, p.dx);
      yMax = max(yMax, p.dy);
    }
    return Rect.fromLTRB(xMin, yMin, xMax, yMax);
  }

  /// Hit test: returns true if [point] is within [radius] of this object.
  bool hitTest(Offset point, double radius) {
    switch (tool) {
      case _DrawTool.rectangle:
        return _hitTestRect(point, radius);
      case _DrawTool.polygon:
        return _hitTestPolygon(point, radius);
      case _DrawTool.line:
      case _DrawTool.scribble:
      case _DrawTool.polyline:
        return _hitTestPolyline(point, radius);
      case _DrawTool.arrow:
        return false;
    }
  }

  bool _hitTestRect(Offset point, double radius) {
    final r = bounds;
    // Check if inside the filled rect or near the edges.
    if (fillPattern != FillPattern.transparent && r.contains(point)) {
      return true;
    }
    return _distanceToRect(point, r) <= radius;
  }

  bool _hitTestPolygon(Offset point, double radius) {
    if (points.length < 2) return false;
    // Check if inside the polygon (using even-odd rule).
    if (fillPattern != FillPattern.transparent &&
        _isInsidePolygon(point, points)) {
      return true;
    }
    // Check distance to edges.
    for (var i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      if (_distanceToSegment(point, points[i], points[j]) <= radius) {
        return true;
      }
    }
    return false;
  }

  bool _hitTestPolyline(Offset point, double radius) {
    for (var i = 0; i < points.length - 1; i++) {
      if (_distanceToSegment(point, points[i], points[i + 1]) <= radius) {
        return true;
      }
    }
    return false;
  }

  static double _distanceToRect(Offset point, Rect rect) {
    var minDist = double.infinity;
    final corners = [
      rect.topLeft,
      rect.topRight,
      rect.bottomRight,
      rect.bottomLeft,
    ];
    for (var i = 0; i < corners.length; i++) {
      final j = (i + 1) % corners.length;
      final d = _distanceToSegment(point, corners[i], corners[j]);
      if (d < minDist) minDist = d;
    }
    return minDist;
  }

  static double _distanceToSegment(Offset point, Offset a, Offset b) {
    final ab = b - a;
    final lengthSquared = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lengthSquared == 0) return (point - a).distance;
    final t = ((point - a).dx * ab.dx + (point - a).dy * ab.dy) / lengthSquared;
    final clamped = t.clamp(0.0, 1.0);
    final projection = Offset(a.dx + clamped * ab.dx, a.dy + clamped * ab.dy);
    return (point - projection).distance;
  }

  static bool _isInsidePolygon(Offset point, List<Offset> polygon) {
    var inside = false;
    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      if ((polygon[i].dy > point.dy) != (polygon[j].dy > point.dy) &&
          point.dx <
              (polygon[j].dx - polygon[i].dx) *
                      (point.dy - polygon[i].dy) /
                      (polygon[j].dy - polygon[i].dy) +
                  polygon[i].dx) {
        inside = !inside;
      }
    }
    return inside;
  }
}

class _VbDrawDemoState extends State<VbDrawDemo> {
  _DrawTool _currentTool = _DrawTool.arrow;
  Color _foreColor = VbDrawDemo._defaultForeColor;
  Color _fillColor = VbDrawDemo._defaultFillColor;
  FillPattern _fillPattern = FillPattern.solid;
  int _dashIndex = 0;
  double _strokeWidth = VbDrawDemo._defaultStrokeWidth;

  final List<_DrawnObject> _objects = [];

  // Undo/redo state.
  final List<List<_DrawnObject>> _undoStack = [];
  int _undoIndex = -1;

  // In-progress drawing state.
  Offset? _dragStart;
  Offset? _dragCurrent;
  List<Offset> _polyPoints = [];
  bool _buildingPoly = false;

  @override
  void initState() {
    super.initState();
    _saveSnapshot();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(context),
    body: _buildBody(),
  );

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 12: OOP - VbDraw'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: _buildActions(),
  );

  List<Widget> _buildActions() => [
    IconButton(
      icon: const Icon(Icons.undo),
      tooltip: 'Undo',
      onPressed: _canUndo ? _undo : null,
    ),
    IconButton(
      icon: const Icon(Icons.redo),
      tooltip: 'Redo',
      onPressed: _canRedo ? _redo : null,
    ),
    IconButton(
      icon: const Icon(Icons.flip_to_front),
      tooltip: 'Bring to Front',
      onPressed: _hasSelection ? _bringToFront : null,
    ),
    IconButton(
      icon: const Icon(Icons.flip_to_back),
      tooltip: 'Send to Back',
      onPressed: _hasSelection ? _sendToBack : null,
    ),
    IconButton(
      icon: const Icon(Icons.delete_outline),
      tooltip: 'Delete Selected',
      onPressed: _hasSelection ? _deleteSelected : null,
    ),
    IconButton(
      icon: const Icon(Icons.clear_all),
      tooltip: 'Clear All',
      onPressed: _objects.isNotEmpty ? _clearAll : null,
    ),
  ];

  bool get _canUndo => _undoIndex > 0;
  bool get _canRedo => _undoIndex < _undoStack.length - 1;
  bool get _hasSelection => _objects.any((o) => o.selected);

  Widget _buildBody() => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _buildControlPanel(),
      const VerticalDivider(width: 1),
      Expanded(child: _buildCanvas()),
    ],
  );

  Widget _buildControlPanel() => SizedBox(
    width: VbDrawDemo._controlPanelWidth,
    child: ListView(
      padding: const EdgeInsets.all(8),
      children: [
        _buildToolSection(),
        const Divider(),
        _buildStrokeWidthSection(),
        const Divider(),
        _buildDrawStyleSection(),
        const Divider(),
        _buildFillStyleSection(),
        const Divider(),
        _buildColorSection('Fore Color', _foreColor, _onForeColorChanged),
        const Divider(),
        _buildColorSection('Fill Color', _fillColor, _onFillColorChanged),
      ],
    ),
  );

  Widget _buildToolSection() => CompactRadioGroup<_DrawTool>(
    label: 'Tool',
    value: _currentTool,
    items: _DrawTool.values,
    nameOf: (t) => t.label,
    onChanged: _onToolChanged,
  );

  Widget _buildStrokeWidthSection() => SliderControl(
    label: 'Stroke Width',
    value: _strokeWidth,
    min: VbDrawDemo._defaultStrokeWidth,
    max: VbDrawDemo._maxStrokeWidth,
    divisions: VbDrawDemo._strokeWidthDivisions,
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
    label: 'Fill Pattern',
    value: _fillPattern,
    items: FillPattern.values,
    nameOf: (p) => p.name,
    onChanged: (v) => setState(() => _fillPattern = v),
  );

  Widget _buildColorSection(
    String label,
    Color current,
    ValueChanged<Color> onChanged,
  ) => CompactRadioGroup<Color>(
    label: label,
    value: current,
    items: colorChoices.map((c) => c.value).toList(),
    nameOf: (c) => colorChoices.firstWhere((ch) => ch.value == c).name,
    onChanged: onChanged,
  );

  void _onForeColorChanged(Color c) => setState(() => _foreColor = c);
  void _onFillColorChanged(Color c) => setState(() => _fillColor = c);

  void _onToolChanged(_DrawTool tool) {
    setState(() {
      _currentTool = tool;
      _cancelInProgress();
    });
  }

  Widget _buildCanvas() => Focus(
    autofocus: true,
    onKeyEvent: _onKeyEvent,
    child: Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      child: CustomPaint(
        size: Size.infinite,
        painter: _VbDrawPainter(
          objects: _objects,
          dragStart: _dragStart,
          dragCurrent: _dragCurrent,
          currentTool: _currentTool,
          polyPoints: _polyPoints,
          foreColor: _foreColor,
          dashPattern: _currentDashPattern,
          strokeWidth: _strokeWidth,
        ),
      ),
    ),
  );

  List<double>? get _currentDashPattern => drawStyles[_dashIndex].pattern;

  // -- Pointer event handling --

  void _onPointerDown(PointerDownEvent event) {
    final pos = event.localPosition;

    switch (_currentTool) {
      case _DrawTool.arrow:
        _handleArrowDown(pos);
      case _DrawTool.line:
      case _DrawTool.rectangle:
      case _DrawTool.scribble:
        setState(() {
          _dragStart = pos;
          _dragCurrent = pos;
        });
      case _DrawTool.polyline:
      case _DrawTool.polygon:
        _handlePolyDown(pos);
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    final pos = event.localPosition;

    switch (_currentTool) {
      case _DrawTool.arrow:
        break;
      case _DrawTool.line:
      case _DrawTool.rectangle:
        setState(() => _dragCurrent = pos);
      case _DrawTool.scribble:
        _handleScribbleMove(pos);
      case _DrawTool.polyline:
      case _DrawTool.polygon:
        if (_buildingPoly) {
          setState(() => _dragCurrent = pos);
        }
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    final pos = event.localPosition;

    switch (_currentTool) {
      case _DrawTool.arrow:
        break;
      case _DrawTool.line:
        _finishLine(pos);
      case _DrawTool.rectangle:
        _finishRectangle(pos);
      case _DrawTool.scribble:
        _finishScribble();
      case _DrawTool.polyline:
      case _DrawTool.polygon:
        break; // Poly handled via clicks, not up.
    }
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.delete) {
      if (_hasSelection) {
        _deleteSelected();
        return KeyEventResult.handled;
      }
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _cancelInProgress();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // -- Arrow tool --

  void _handleArrowDown(Offset pos) {
    setState(() {
      final hit = _findObjectAt(pos);
      if (hit == null) {
        _deselectAll();
      } else {
        // Shift-click toggles selection; otherwise exclusive selection.
        if (HardwareKeyboard.instance.isShiftPressed) {
          hit.selected = !hit.selected;
        } else {
          _deselectAll();
          hit.selected = true;
        }
      }
    });
  }

  _DrawnObject? _findObjectAt(Offset pos) {
    // Search from front to back (last drawn is on top).
    for (var i = _objects.length - 1; i >= 0; i--) {
      if (_objects[i].hitTest(pos, VbDrawDemo._hitTestRadius)) {
        return _objects[i];
      }
    }
    return null;
  }

  void _deselectAll() {
    for (final obj in _objects) {
      obj.selected = false;
    }
  }

  // -- Line tool --

  void _finishLine(Offset pos) {
    if (_dragStart == null) return;
    _addObject(_DrawnObject(
      tool: _DrawTool.line,
      points: [_dragStart!, pos],
      foreColor: _foreColor,
      fillColor: _fillColor,
      fillPattern: _fillPattern,
      dashPattern: _currentDashPattern,
      strokeWidth: _strokeWidth,
    ));
    setState(() {
      _dragStart = null;
      _dragCurrent = null;
    });
  }

  // -- Rectangle tool --

  void _finishRectangle(Offset pos) {
    if (_dragStart == null) return;
    final rect = Rect.fromPoints(_dragStart!, pos);
    _addObject(_DrawnObject(
      tool: _DrawTool.rectangle,
      points: [rect.topLeft, rect.bottomRight],
      foreColor: _foreColor,
      fillColor: _fillColor,
      fillPattern: _fillPattern,
      dashPattern: _currentDashPattern,
      strokeWidth: _strokeWidth,
    ));
    setState(() {
      _dragStart = null;
      _dragCurrent = null;
    });
  }

  // -- Scribble tool --

  void _handleScribbleMove(Offset pos) {
    if (_dragStart == null) return;
    // Only add point if moved enough distance.
    final lastPoint = _dragCurrent ?? _dragStart!;
    if ((pos - lastPoint).distance >= VbDrawDemo._scribbleMinDistance) {
      setState(() => _dragCurrent = pos);
      _polyPoints.add(pos);
    }
  }

  void _finishScribble() {
    if (_dragStart == null) return;
    final points = [_dragStart!, ..._polyPoints];
    if (points.length >= 2) {
      _addObject(_DrawnObject(
        tool: _DrawTool.scribble,
        points: points,
        foreColor: _foreColor,
        fillColor: _fillColor,
        fillPattern: _fillPattern,
        dashPattern: _currentDashPattern,
        strokeWidth: _strokeWidth,
      ));
    }
    setState(() {
      _dragStart = null;
      _dragCurrent = null;
      _polyPoints = [];
    });
  }

  // -- Polyline / Polygon tools --

  void _handlePolyDown(Offset pos) {
    setState(() {
      if (!_buildingPoly) {
        // Start a new polyline/polygon.
        _buildingPoly = true;
        _polyPoints = [pos];
        _dragCurrent = pos;
      } else {
        // Check if double-click near start to close polygon.
        if (_polyPoints.length >= 2 &&
            _currentTool == _DrawTool.polygon &&
            (pos - _polyPoints.first).distance <=
                VbDrawDemo._polylineClickRadius) {
          _finishPoly(close: true);
          return;
        }
        // Check if clicking near last point to finish polyline.
        if (_polyPoints.length >= 2 &&
            _currentTool == _DrawTool.polyline &&
            (pos - _polyPoints.last).distance <=
                VbDrawDemo._polylineClickRadius) {
          _finishPoly(close: false);
          return;
        }
        _polyPoints.add(pos);
        _dragCurrent = pos;
      }
    });
  }

  void _finishPoly({required bool close}) {
    final tool = close ? _DrawTool.polygon : _DrawTool.polyline;
    if (_polyPoints.length >= 2) {
      _addObject(_DrawnObject(
        tool: tool,
        points: List.of(_polyPoints),
        foreColor: _foreColor,
        fillColor: _fillColor,
        fillPattern: _fillPattern,
        dashPattern: _currentDashPattern,
        strokeWidth: _strokeWidth,
      ));
    }
    setState(() {
      _buildingPoly = false;
      _polyPoints = [];
      _dragStart = null;
      _dragCurrent = null;
    });
  }

  void _cancelInProgress() {
    _buildingPoly = false;
    _polyPoints = [];
    _dragStart = null;
    _dragCurrent = null;
  }

  // -- Object management --

  void _addObject(_DrawnObject obj) {
    _deselectAll();
    _objects.add(obj);
    _saveSnapshot();
  }

  void _deleteSelected() {
    setState(() {
      _objects.removeWhere((o) => o.selected);
    });
    _saveSnapshot();
  }

  void _clearAll() {
    setState(() {
      _objects.clear();
    });
    _saveSnapshot();
  }

  void _bringToFront() {
    setState(() {
      final selected = _objects.where((o) => o.selected).toList();
      _objects.removeWhere((o) => o.selected);
      _objects.addAll(selected);
    });
    _saveSnapshot();
  }

  void _sendToBack() {
    setState(() {
      final selected = _objects.where((o) => o.selected).toList();
      _objects.removeWhere((o) => o.selected);
      _objects.insertAll(0, selected);
    });
    _saveSnapshot();
  }

  // -- Undo / Redo --

  void _saveSnapshot() {
    // Remove any redo snapshots beyond current index.
    if (_undoIndex < _undoStack.length - 1) {
      _undoStack.removeRange(_undoIndex + 1, _undoStack.length);
    }
    // Save a deep copy.
    _undoStack.add(_objects.map((o) => o.copy()).toList());
    // Trim to max undo limit.
    if (_undoStack.length > VbDrawDemo._maxUndoSnapshots) {
      _undoStack.removeAt(0);
    }
    _undoIndex = _undoStack.length - 1;
  }

  void _restoreSnapshot(int index) {
    setState(() {
      _undoIndex = index;
      _objects
        ..clear()
        ..addAll(_undoStack[index].map((o) => o.copy()));
    });
  }

  void _undo() {
    if (!_canUndo) return;
    _restoreSnapshot(_undoIndex - 1);
  }

  void _redo() {
    if (!_canRedo) return;
    _restoreSnapshot(_undoIndex + 1);
  }
}

// -- Custom painter --

class _VbDrawPainter extends CustomPainter {
  static const _backgroundFillColor = Colors.white;

  final List<_DrawnObject> objects;
  final Offset? dragStart;
  final Offset? dragCurrent;
  final _DrawTool currentTool;
  final List<Offset> polyPoints;
  final Color foreColor;
  final List<double>? dashPattern;
  final double strokeWidth;

  _VbDrawPainter({
    required this.objects,
    required this.dragStart,
    required this.dragCurrent,
    required this.currentTool,
    required this.polyPoints,
    required this.foreColor,
    required this.dashPattern,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // White background.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = _backgroundFillColor,
    );

    // Draw all objects.
    for (final obj in objects) {
      _drawObject(canvas, obj);
    }

    // Draw in-progress shape.
    _drawInProgress(canvas);
  }

  void _drawObject(Canvas canvas, _DrawnObject obj) {
    switch (obj.tool) {
      case _DrawTool.line:
        _drawLine(canvas, obj);
      case _DrawTool.scribble:
      case _DrawTool.polyline:
        _drawPolyline(canvas, obj);
      case _DrawTool.polygon:
        _drawPolygon(canvas, obj);
      case _DrawTool.rectangle:
        _drawRectangle(canvas, obj);
      case _DrawTool.arrow:
        break;
    }

    // Draw selection handles if selected.
    if (obj.selected) {
      _drawSelectionHandles(canvas, obj);
    }
  }

  void _drawLine(Canvas canvas, _DrawnObject obj) {
    if (obj.points.length < 2) return;
    final paint = Paint()
      ..color = obj.foreColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = obj.strokeWidth;
    final path = Path()
      ..moveTo(obj.points[0].dx, obj.points[0].dy)
      ..lineTo(obj.points[1].dx, obj.points[1].dy);
    _drawStrokedPath(canvas, path, paint, obj.dashPattern);
  }

  void _drawPolyline(Canvas canvas, _DrawnObject obj) {
    if (obj.points.length < 2) return;
    final paint = Paint()
      ..color = obj.foreColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = obj.strokeWidth;
    final path = Path()..moveTo(obj.points[0].dx, obj.points[0].dy);
    for (var i = 1; i < obj.points.length; i++) {
      path.lineTo(obj.points[i].dx, obj.points[i].dy);
    }
    _drawStrokedPath(canvas, path, paint, obj.dashPattern);
  }

  void _drawPolygon(Canvas canvas, _DrawnObject obj) {
    if (obj.points.length < 2) return;
    final path = Path()..moveTo(obj.points[0].dx, obj.points[0].dy);
    for (var i = 1; i < obj.points.length; i++) {
      path.lineTo(obj.points[i].dx, obj.points[i].dy);
    }
    path.close();

    // Fill and stroke.
    final fillPaint = Paint()..color = obj.fillColor;
    final strokePaint = Paint()
      ..color = obj.foreColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = obj.strokeWidth;

    if (obj.fillPattern != FillPattern.transparent) {
      canvas.drawFilledPath(
        path,
        pattern: obj.fillPattern,
        strokePaint: strokePaint,
        fillPaint: fillPaint,
      );
    } else {
      _drawStrokedPath(canvas, path, strokePaint, obj.dashPattern);
    }
  }

  void _drawRectangle(Canvas canvas, _DrawnObject obj) {
    if (obj.points.length < 2) return;
    final rect = Rect.fromPoints(obj.points[0], obj.points[1]);

    // Fill.
    if (obj.fillPattern != FillPattern.transparent) {
      final fillPaint = Paint()..color = obj.fillColor;
      canvas.drawFillPattern(rect, obj.fillPattern, paint: fillPaint);
    }

    // Stroke.
    final strokePaint = Paint()
      ..color = obj.foreColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = obj.strokeWidth;
    final path = Path()..addRect(rect);
    _drawStrokedPath(canvas, path, strokePaint, obj.dashPattern);
  }

  void _drawStrokedPath(
    Canvas canvas,
    Path path,
    Paint paint,
    List<double>? dash,
  ) {
    if (dash != null && dash.isEmpty) return; // Invisible style.
    if (dash != null) {
      canvas.drawPath(path.dashed(dash), paint);
    } else {
      canvas.drawPath(path, paint);
    }
  }

  void _drawSelectionHandles(Canvas canvas, _DrawnObject obj) {
    final rect = obj.bounds;
    final paint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = VbDrawDemo._selectionHandleStrokeWidth;

    // Draw dashed bounding box.
    final boxPath = Path()..addRect(rect.inflate(VbDrawDemo._selectionBoxInflation));
    canvas.drawPath(boxPath.dashed(rubberBandDash), paint);

    // Draw corner handles.
    final corners = [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ];
    final handlePaint = Paint()..color = Colors.blue;
    for (final corner in corners) {
      canvas.drawCircle(
        corner,
        VbDrawDemo._selectionHandleRadius,
        handlePaint,
      );
    }
  }

  void _drawInProgress(Canvas canvas) {
    if (dragStart == null || dragCurrent == null) {
      if (polyPoints.isNotEmpty &&
          (currentTool == _DrawTool.polyline ||
              currentTool == _DrawTool.polygon)) {
        _drawInProgressPoly(canvas);
      }
      return;
    }

    switch (currentTool) {
      case _DrawTool.line:
        _drawInProgressLine(canvas);
      case _DrawTool.rectangle:
        _drawInProgressRectangle(canvas);
      case _DrawTool.scribble:
        _drawInProgressScribble(canvas);
      case _DrawTool.polyline:
      case _DrawTool.polygon:
        _drawInProgressPoly(canvas);
      case _DrawTool.arrow:
        break;
    }
  }

  void _drawInProgressLine(Canvas canvas) {
    final paint = Paint()
      ..color = foreColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final path = Path()
      ..moveTo(dragStart!.dx, dragStart!.dy)
      ..lineTo(dragCurrent!.dx, dragCurrent!.dy);
    _drawStrokedPath(canvas, path, paint, dashPattern);
  }

  void _drawInProgressRectangle(Canvas canvas) {
    final rect = Rect.fromPoints(dragStart!, dragCurrent!);
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = VbDrawDemo._rubberBandStrokeWidth;
    final path = Path()..addRect(rect);
    canvas.drawPath(path.dashed(rubberBandDash), paint);
  }

  void _drawInProgressScribble(Canvas canvas) {
    if (polyPoints.isEmpty && dragStart != null) return;
    final paint = Paint()
      ..color = foreColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final path = Path()..moveTo(dragStart!.dx, dragStart!.dy);
    for (final p in polyPoints) {
      path.lineTo(p.dx, p.dy);
    }
    _drawStrokedPath(canvas, path, paint, dashPattern);
  }

  void _drawInProgressPoly(Canvas canvas) {
    if (polyPoints.isEmpty) return;
    final paint = Paint()
      ..color = foreColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final path = Path()
      ..moveTo(polyPoints[0].dx, polyPoints[0].dy);
    for (var i = 1; i < polyPoints.length; i++) {
      path.lineTo(polyPoints[i].dx, polyPoints[i].dy);
    }
    if (dragCurrent != null) {
      path.lineTo(dragCurrent!.dx, dragCurrent!.dy);
    }
    _drawStrokedPath(canvas, path, paint, dashPattern);
  }

  @override
  bool shouldRepaint(covariant _VbDrawPainter oldDelegate) => true;
}
