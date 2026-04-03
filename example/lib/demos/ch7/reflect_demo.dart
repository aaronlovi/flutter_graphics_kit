import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch7/Reflect.frm — reflects an image across an
/// arbitrary line y = M*x + B using per-pixel reverse-mapping with bilinear
/// interpolation. The reflection line is drawn on the original for reference.
class ReflectDemo extends StatefulWidget {
  static const _imageSize = 200.0;
  static const _shapeCount = 12;
  static const _minRadius = 10.0;
  static const _maxRadius = 40.0;

  static const _slopeMin = -3.0;
  static const _slopeMax = 3.0;
  static const _slopeDefault = 0.5;
  static const _slopeDivisions = 60;

  static const _interceptMin = 0.0;
  static const _interceptMax = 200.0;
  static const _interceptDefault = 100.0;
  static const _interceptDivisions = 200;

  static const _lineColor = Color(0xFF000000);
  static const _lineStrokeWidth = 1.5;

  const ReflectDemo({super.key});

  @override
  State<ReflectDemo> createState() => _ReflectDemoState();
}

class _ReflectDemoState extends State<ReflectDemo> {
  ui.Image? _original;
  Uint8List? _originalPixels;
  ui.Image? _annotated;
  ui.Image? _reflected;

  double _slope = ReflectDemo._slopeDefault;
  double _intercept = ReflectDemo._interceptDefault;

  @override
  void initState() {
    super.initState();
    _generateSource();
  }

  @override
  void dispose() {
    _original?.dispose();
    _annotated?.dispose();
    _reflected?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Reflect'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Reflects an image across the line y = M·x + B. '
          'For each output pixel the algorithm reverse-maps to an input '
          'coordinate using a translate–rotate–flip–rotate–translate sequence, '
          'then samples the source with bilinear interpolation. '
          'The reflection line is drawn on the original image for reference.',
        ),
        const SizedBox(height: 16),
        _buildControls(),
        const SizedBox(height: 16),
        _buildImages(),
      ],
    ),
  );

  Widget _buildControls() => Column(
    children: [
      SliderControl(
        label: 'Slope M',
        value: _slope,
        min: ReflectDemo._slopeMin,
        max: ReflectDemo._slopeMax,
        displayValue: _slope.toStringAsFixed(2),
        divisions: ReflectDemo._slopeDivisions,
        onChanged: _onSlopeChanged,
      ),
      SliderControl(
        label: 'Intercept B',
        value: _intercept,
        min: ReflectDemo._interceptMin,
        max: ReflectDemo._interceptMax,
        displayValue: _intercept.toStringAsFixed(0),
        divisions: ReflectDemo._interceptDivisions,
        onChanged: _onInterceptChanged,
      ),
    ],
  );

  Widget _buildImages() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original (with line)',
        image: _annotated,
        size: ReflectDemo._imageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: 'Reflected',
        image: _reflected,
        size: ReflectDemo._imageSize,
      ),
    ],
  );

  void _onSlopeChanged(double value) {
    setState(() => _slope = value);
    _applyReflection();
  }

  void _onInterceptChanged(double value) {
    setState(() => _intercept = value);
    _applyReflection();
  }

  Future<void> _generateSource() async {
    final image = await generateRandomShapesImage(
      size: ReflectDemo._imageSize,
      shapeCount: ReflectDemo._shapeCount,
      minRadius: ReflectDemo._minRadius,
      maxRadius: ReflectDemo._maxRadius,
    );
    if (!mounted) {
      image.dispose();
      return;
    }

    final byteData = await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _original?.dispose();
      _original = image;
      _originalPixels = byteData!.buffer.asUint8List();
    });

    await _applyReflection();
  }

  Future<void> _applyReflection() async {
    final source = _original;
    final pixels = _originalPixels;
    if (source == null || pixels == null) return;

    final w = source.width;
    final h = source.height;
    final m = _slope;
    final b = _intercept;

    final annotated = await _drawAnnotated(source, m, b);
    if (!mounted) {
      annotated.dispose();
      return;
    }

    final reflectedPixels = reflectImage(pixels, w, h, m, b);
    final reflected = await imageFromBytes(reflectedPixels, w, h);
    if (!mounted) {
      annotated.dispose();
      reflected.dispose();
      return;
    }

    setState(() {
      _annotated?.dispose();
      _reflected?.dispose();
      _annotated = annotated;
      _reflected = reflected;
    });
  }

  /// Draws the source image with the reflection line y = M*x + B overlaid.
  Future<ui.Image> _drawAnnotated(
    ui.Image source,
    double m,
    double b,
  ) async {
    final w = source.width.toDouble();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawImage(source, Offset.zero, Paint());

    final linePaint = Paint()
      ..color = ReflectDemo._lineColor
      ..strokeWidth = ReflectDemo._lineStrokeWidth
      ..style = PaintingStyle.stroke;

    // Compute the two endpoints of the line across the image.
    final x0 = 0.0;
    final y0 = b;
    final x1 = w;
    final y1 = b + m * w;

    canvas.drawLine(Offset(x0, y0), Offset(x1, y1), linePaint);

    final picture = recorder.endRecording();
    return picture.toImage(source.width, source.height);
  }

}
