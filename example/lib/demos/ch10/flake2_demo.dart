import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// A snowflake definition: an initiator polygon and a generator rule.
class _SnowflakePreset {
  final String name;

  /// Initiator polygon vertices (closed: last connects back to first).
  final List<Offset> initiator;

  /// Scale factor applied to edge length at each recursion level.
  final double scaleFactor;

  /// Generator angle deltas in radians. Each edge is replaced by segments
  /// at these cumulative angle offsets from the original edge direction.
  final List<double> generatorAngles;

  const _SnowflakePreset({
    required this.name,
    required this.initiator,
    required this.scaleFactor,
    required this.generatorAngles,
  });
}

/// Replicates vb_reference/Ch10/Flake2.frm — recursive fractal snowflake
/// curves with configurable initiator polygons and generator angle patterns.
///
/// The user selects a preset snowflake definition (Koch or Gosper) and a
/// recursion depth, then the fractal is drawn by recursively replacing each
/// initiator edge with the generator pattern.
class Flake2Demo extends StatefulWidget {
  static const _title = 'Chapter 10: Fractals - Snowflake Curves';
  static const _minDepth = 0;
  static const _maxDepth = 7;
  static const _defaultDepth = 3;
  static const _strokeWidth = 1.0;
  static const _canvasPadding = 16.0;
  static const _controlPanelWidth = 200.0;
  static const _degreesPerRadian = 180.0;

  /// Convert degrees to radians.
  static double _degToRad(double degrees) => degrees * pi / _degreesPerRadian;

  static final _presets = [
    _SnowflakePreset(
      name: 'Koch Snowflake',
      initiator: const [
        Offset(115, 27),
        Offset(27, 27),
        Offset(27, 115),
        Offset(115, 115),
      ],
      scaleFactor: 0.4472136,
      generatorAngles: [
        _degToRad(26.565051),
        _degToRad(-90),
        _degToRad(90),
      ],
    ),
    _SnowflakePreset(
      name: 'Gosper Curve',
      initiator: const [
        Offset(71, 8.5),
        Offset(17.5, 39.5),
        Offset(17.5, 101.5),
        Offset(71, 132.5),
        Offset(124.5, 101.5),
        Offset(124.5, 39.5),
      ],
      scaleFactor: 0.3779645,
      generatorAngles: [
        _degToRad(19.1),
        _degToRad(-60),
        _degToRad(60),
      ],
    ),
  ];

  const Flake2Demo({super.key});

  @override
  State<Flake2Demo> createState() => _Flake2DemoState();
}

class _Flake2DemoState extends State<Flake2Demo> {
  int _depth = Flake2Demo._defaultDepth;
  int _presetIndex = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Flake2Demo._title)),
    body: Row(
      children: [
        _buildControls(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControls() => SizedBox(
    width: Flake2Demo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompactRadioGroup<int>(
            label: 'Preset',
            value: _presetIndex,
            items: List.generate(Flake2Demo._presets.length, (i) => i),
            nameOf: (i) => Flake2Demo._presets[i].name,
            onChanged: (i) => setState(() => _presetIndex = i),
          ),
          const SizedBox(height: 12),
          SliderControl(
            label: 'Depth',
            value: _depth.toDouble(),
            min: Flake2Demo._minDepth.toDouble(),
            max: Flake2Demo._maxDepth.toDouble(),
            divisions: Flake2Demo._maxDepth - Flake2Demo._minDepth,
            displayValue: '$_depth',
            onChanged: (v) => setState(() => _depth = v.round()),
          ),
        ],
      ),
    ),
  );

  Widget _buildCanvas() => LayoutBuilder(
    builder: (context, constraints) => CustomPaint(
      size: Size(constraints.maxWidth, constraints.maxHeight),
      painter: _FlakePainter(
        preset: Flake2Demo._presets[_presetIndex],
        depth: _depth,
      ),
    ),
  );
}

class _FlakePainter extends CustomPainter {
  static const _strokeWidth = Flake2Demo._strokeWidth;
  static const _padding = Flake2Demo._canvasPadding;
  static const _strokeColor = Color(0xFF000000);

  final _SnowflakePreset preset;
  final int depth;

  const _FlakePainter({required this.preset, required this.depth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _strokeColor
      ..strokeWidth = _strokeWidth
      ..style = PaintingStyle.stroke;

    // Compute the bounding box of the initiator to determine scaling.
    final scaledInitiator = _scaleInitiatorToFit(size);
    final path = Path();

    for (var i = 0; i < scaledInitiator.length; i++) {
      final p1 = scaledInitiator[i];
      final p2 = scaledInitiator[(i + 1) % scaledInitiator.length];
      final dx = p2.dx - p1.dx;
      final dy = p2.dy - p1.dy;
      final theta = atan2(dy, dx);
      final length = sqrt(dx * dx + dy * dy);

      final cursor = _Cursor(p1.dx, p1.dy);
      _drawFlakeEdge(path, cursor, depth, theta, length);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FlakePainter oldDelegate) =>
      oldDelegate.preset != preset || oldDelegate.depth != depth;

  /// Scale and centre the initiator polygon to fit the available canvas size.
  List<Offset> _scaleInitiatorToFit(Size size) {
    if (preset.initiator.isEmpty) return [];

    var minX = preset.initiator[0].dx;
    var maxX = minX;
    var minY = preset.initiator[0].dy;
    var maxY = minY;

    for (final p in preset.initiator) {
      minX = min(minX, p.dx);
      maxX = max(maxX, p.dx);
      minY = min(minY, p.dy);
      maxY = max(maxY, p.dy);
    }

    final srcWidth = maxX - minX;
    final srcHeight = maxY - minY;
    if (srcWidth == 0 || srcHeight == 0) return preset.initiator;

    final availableWidth = size.width - _padding * 2;
    final availableHeight = size.height - _padding * 2;
    final scale = min(availableWidth / srcWidth, availableHeight / srcHeight);

    final scaledWidth = srcWidth * scale;
    final scaledHeight = srcHeight * scale;
    final offsetX = _padding + (availableWidth - scaledWidth) / 2;
    final offsetY = _padding + (availableHeight - scaledHeight) / 2;

    return [
      for (final p in preset.initiator)
        Offset(
          (p.dx - minX) * scale + offsetX,
          (p.dy - minY) * scale + offsetY,
        ),
    ];
  }

  /// Recursively draw a fractal edge.
  void _drawFlakeEdge(
    Path path,
    _Cursor cursor,
    int depth,
    double theta,
    double dist,
  ) {
    if (depth <= 0) {
      final x2 = cursor.x + dist * cos(theta);
      final y2 = cursor.y + dist * sin(theta);
      path.moveTo(cursor.x, cursor.y);
      path.lineTo(x2, y2);
      cursor.x = x2;
      cursor.y = y2;
      return;
    }

    final scaledDist = dist * preset.scaleFactor;
    var currentTheta = theta;
    for (final dTheta in preset.generatorAngles) {
      currentTheta += dTheta;
      _drawFlakeEdge(path, cursor, depth - 1, currentTheta, scaledDist);
    }
  }
}

/// Mutable cursor position passed through recursive calls.
class _Cursor {
  double x;
  double y;

  _Cursor(this.x, this.y);
}
