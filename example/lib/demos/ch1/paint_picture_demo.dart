import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Replicates vb_reference/Ch1/PaintPic.frm — demonstrates how different
/// compositing operations combine a source image with a destination.
/// VB used GDI raster operations (vbSrcCopy, vbSrcAnd, etc.); Flutter
/// uses BlendMode for similar effects.
class PaintPictureDemo extends StatefulWidget {
  static const _sourceSize = 64.0;
  static const _resultSizes = [30.0, 64.0, 164.0];

  const PaintPictureDemo({super.key});

  @override
  State<PaintPictureDemo> createState() => _PaintPictureDemoState();
}

class _PaintPictureDemoState extends State<PaintPictureDemo> {

  int _selectedSource = 0;
  BlendMode _selectedBlendMode = BlendMode.srcOver;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - PaintPicture'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSourceColumn(),
              const SizedBox(width: 16),
              _buildDestColumn(),
              const SizedBox(width: 16),
              _buildBlendModeList(),
              const SizedBox(width: 16),
              _buildResultColumn(),
            ],
          ),
        ),
        _buildDescription(),
      ],
    ),
  );

  Widget _buildSourceColumn() => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      const Text('Source', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      for (var i = 0; i < _sourcePainters.length; i++)
        _buildSourceTile(i),
    ],
  );

  Widget _buildDestColumn() => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      const Text('Dest', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      CustomPaint(
        size: const Size(PaintPictureDemo._sourceSize, PaintPictureDemo._sourceSize),
        painter: _DestPainter(),
      ),
    ],
  );

  BoxDecoration _selectionBorder(int index) => BoxDecoration(
    border: Border.all(
      color: _selectedSource == index ? Colors.blue : Colors.transparent,
      width: 2,
    ),
  );

  Widget _buildSourceTile(int index) => GestureDetector(
    onTap: () => setState(() => _selectedSource = index),
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: _selectionBorder(index),
      child: CustomPaint(
        size: const Size(PaintPictureDemo._sourceSize, PaintPictureDemo._sourceSize),
        painter: _sourcePainters[index],
      ),
    ),
  );

  Widget _buildBlendModeList() => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text('BlendMode', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Expanded(child: _buildBlendModeListView()),
      ],
    ),
  );

  Widget _buildBlendModeListView() => ListView.builder(
    itemCount: BlendMode.values.length,
    itemBuilder: _buildBlendModeTile,
  );

  Widget _buildBlendModeTile(BuildContext context, int index) {
    final mode = BlendMode.values[index];
    return ListTile(
      title: Text(mode.name),
      selected: mode == _selectedBlendMode,
      dense: true,
      onTap: () => setState(() => _selectedBlendMode = mode),
    );
  }

  Widget _buildResultColumn() => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      const Text('Result', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      for (final size in PaintPictureDemo._resultSizes) ...[
        _buildResultTile(size),
        const SizedBox(height: 8),
      ],
    ],
  );

  Widget _buildDescription() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: _descriptionDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDescriptionTitle(),
        const SizedBox(height: 4),
        _buildDescriptionBody(),
        const SizedBox(height: 4),
        _buildDescriptionHint(),
      ],
    ),
  );

  BoxDecoration _descriptionDecoration() => BoxDecoration(
    color: Colors.grey.shade200,
    borderRadius: BorderRadius.circular(8),
  );

  Widget _buildDescriptionTitle() => Text(
    _selectedBlendMode.name,
    style: const TextStyle(fontWeight: FontWeight.bold),
  );

  Widget _buildDescriptionBody() => Text(
    _blendModeDescriptions[_selectedBlendMode] ?? '',
    style: const TextStyle(fontSize: 13),
  );

  Widget _buildDescriptionHint() => Text(
    'Destination: green diamond on transparent background. '
    'Source: selected image on the left.',
    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
  );

  Widget _buildResultTile(double size) => CustomPaint(
    size: Size(size, size),
    painter: _ResultPainter(
      sourcePainter: _sourcePainters[_selectedSource],
      blendMode: _selectedBlendMode,
    ),
  );
}

// Source image painters — stand-ins for the original VB bitmap resources.
final _sourcePainters = <CustomPainter>[
  _CircleSourcePainter(Colors.red),
  _CircleSourcePainter(Colors.blue),
  _CheckerSourcePainter(),
  _GradientSourcePainter(),
];

class _CircleSourcePainter extends CustomPainter {
  static const _radiusRatio = 0.4;

  final Color color;

  _CircleSourcePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide * _radiusRatio,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _CircleSourcePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CheckerSourcePainter extends CustomPainter {
  static const _cells = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / _cells;
    final cellH = size.height / _cells;
    for (var row = 0; row < _cells; row++) {
      for (var col = 0; col < _cells; col++) {
        final color = (row + col).isEven ? Colors.black : Colors.white;
        canvas.drawRect(
          Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH),
          Paint()..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerSourcePainter oldDelegate) => false;
}

class _GradientSourcePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, size.height),
        [Colors.yellow, Colors.purple],
      );
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _GradientSourcePainter oldDelegate) => false;
}

class _DestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    paintDiamond(canvas, size);
  }

  @override
  bool shouldRepaint(covariant _DestPainter oldDelegate) => false;

  static void paintDiamond(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.green);
  }
}

const _blendModeDescriptions = <BlendMode, String>{
  // Porter-Duff modes
  BlendMode.clear: 'Drops both source and destination. Result is transparent.',
  BlendMode.src: 'Shows only the source, discarding the destination entirely.',
  BlendMode.dst: 'Shows only the destination, discarding the source entirely.',
  BlendMode.srcOver:
      'Source drawn over destination. Default compositing — opaque source '
      'pixels cover the destination.',
  BlendMode.dstOver:
      'Destination drawn over source. Source shows through where '
      'destination is transparent.',
  BlendMode.srcIn:
      'Shows source only where destination is opaque. '
      'Like a mask — destination shape clips the source.',
  BlendMode.dstIn:
      'Shows destination only where source is opaque. '
      'Source shape clips the destination.',
  BlendMode.srcOut:
      'Shows source only where destination is transparent. '
      'Inverse mask — destination shape cuts a hole.',
  BlendMode.dstOut:
      'Shows destination only where source is transparent. '
      'Source shape cuts a hole in the destination.',
  BlendMode.srcATop:
      'Source over destination, but only where destination is opaque. '
      'Source outside the destination shape is discarded.',
  BlendMode.dstATop:
      'Destination over source, but only where source is opaque. '
      'Destination outside the source shape is discarded.',
  BlendMode.xor:
      'Shows source and destination where they do not overlap. '
      'Overlapping areas become transparent.',
  BlendMode.plus:
      'Adds source and destination colors. Brightens the result; '
      'can overflow to white.',
  BlendMode.modulate:
      'Multiplies source and destination colors. Always darkens — '
      'similar to VB\'s vbSrcAnd. (VB equivalent: vbSrcAnd)',
  // Separable blend modes
  BlendMode.screen:
      'Inverse of multiply — lightens the result. Like projecting two '
      'slides on the same screen.',
  BlendMode.overlay:
      'Combines multiply and screen — darkens darks and lightens lights. '
      'Increases contrast.',
  BlendMode.darken:
      'Keeps the darker of source and destination at each pixel.',
  BlendMode.lighten:
      'Keeps the lighter of source and destination at each pixel.',
  BlendMode.colorDodge:
      'Brightens destination to reflect the source. Vivid highlights.',
  BlendMode.colorBurn:
      'Darkens destination to reflect the source. Deep shadows.',
  BlendMode.hardLight:
      'Like overlay, but with source and destination roles swapped. '
      'Strong contrast effect.',
  BlendMode.softLight:
      'Gentler version of hard light. Subtly lightens or darkens.',
  BlendMode.difference:
      'Absolute difference of source and destination colors. '
      'Similar to VB\'s vbSrcInvert. (VB equivalent: vbSrcInvert)',
  BlendMode.exclusion:
      'Like difference but lower contrast. Gray areas become neutral.',
  BlendMode.multiply:
      'Multiplies source and destination colors. Always darkens. '
      'White is neutral.',
  // Non-separable blend modes
  BlendMode.hue:
      'Uses the hue of the source with the saturation and luminosity '
      'of the destination.',
  BlendMode.saturation:
      'Uses the saturation of the source with the hue and luminosity '
      'of the destination.',
  BlendMode.color:
      'Uses the hue and saturation of the source with the luminosity '
      'of the destination.',
  BlendMode.luminosity:
      'Uses the luminosity of the source with the hue and saturation '
      'of the destination.',
};

class _ResultPainter extends CustomPainter {
  final CustomPainter sourcePainter;
  final BlendMode blendMode;

  _ResultPainter({required this.sourcePainter, required this.blendMode});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Outer layer isolates the blend operation from the rest of the canvas.
    canvas.saveLayer(rect, Paint());

    // Draw destination: a green diamond on transparent background.
    _DestPainter.paintDiamond(canvas, size);

    // Inner layer applies the blend mode when compositing the source
    // onto the destination.
    canvas.saveLayer(rect, Paint()..blendMode = blendMode);

    // Scale source to fill destination.
    final sx = size.width / PaintPictureDemo._sourceSize;
    final sy = size.height / PaintPictureDemo._sourceSize;
    canvas.scale(sx, sy);
    sourcePainter.paint(
      canvas,
      Size(
        PaintPictureDemo._sourceSize,
        PaintPictureDemo._sourceSize,
      ),
    );

    canvas.restore(); // inner layer — blends source onto destination
    canvas.restore(); // outer layer — composites result onto canvas
  }

  @override
  bool shouldRepaint(covariant _ResultPainter oldDelegate) =>
      oldDelegate.sourcePainter != sourcePainter ||
      oldDelegate.blendMode != blendMode;
}
