import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch6/MakeGray.frm — demonstrates three grayscale
/// conversion methods using Flutter's ColorFilter, plus a slider to blend
/// between the original color image and the luminosity grayscale version.
class MakeGrayDemo extends StatefulWidget {
  static const _sourceImageSize = 200.0;
  static const _shapeCount = 12;
  static const _minShapeRadius = 15.0;
  static const _maxShapeRadius = 45.0;
  static const _labelFontSize = 13.0;
  static const _sectionLabelFontSize = 14.0;
  static const _headerFontSize = 16.0;

  /// Simple average: each output channel = (R + G + B) / 3.
  static const _averageGrayscaleMatrix = ColorFilter.matrix(<double>[
    // R     G     B     A   offset
    1 / 3, 1 / 3, 1 / 3, 0, 0, //
    1 / 3, 1 / 3, 1 / 3, 0, 0, //
    1 / 3, 1 / 3, 1 / 3, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  /// Luminosity-weighted: 0.299R + 0.587G + 0.114B (ITU-R BT.601).
  static const _luminosityRedWeight = 0.299;
  static const _luminosityGreenWeight = 0.587;
  static const _luminosityBlueWeight = 0.114;

  static const _luminosityGrayscaleMatrix = ColorFilter.matrix(<double>[
    _luminosityRedWeight, _luminosityGreenWeight, _luminosityBlueWeight, 0, 0,
    _luminosityRedWeight, _luminosityGreenWeight, _luminosityBlueWeight, 0, 0,
    _luminosityRedWeight, _luminosityGreenWeight, _luminosityBlueWeight, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  /// Saturation blend: overlay a grey color with BlendMode.saturation
  /// to desaturate the image while preserving luminosity.
  static const _saturationGrayscaleFilter = ColorFilter.mode(
    Colors.grey,
    BlendMode.saturation,
  );

  const MakeGrayDemo({super.key});

  @override
  State<MakeGrayDemo> createState() => _MakeGrayDemoState();
}

class _MakeGrayDemoState extends State<MakeGrayDemo> {
  double _blendAmount = 0.0;
  ui.Image? _sourceImage;

  ColorFilter get _blendedLuminosityMatrix {
    final t = _blendAmount;
    final s = 1.0 - t;
    final rw = MakeGrayDemo._luminosityRedWeight;
    final gw = MakeGrayDemo._luminosityGreenWeight;
    final bw = MakeGrayDemo._luminosityBlueWeight;
    return ColorFilter.matrix(<double>[
      s + t * rw, t * gw, t * bw, 0, 0,
      t * rw, s + t * gw, t * bw, 0, 0,
      t * rw, t * gw, s + t * bw, 0, 0,
      0, 0, 0, 1, 0,
    ]);
  }

  @override
  void initState() {
    super.initState();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 6: Image Processing - Make Gray'),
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
        _buildSourceSection(),
        const SizedBox(height: 24),
        _buildGrayscaleMethodsSection(),
        const SizedBox(height: 24),
        _buildBlendSection(),
      ],
    ),
  );

  Widget _buildSourceSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Source Image (procedurally generated)',
        style: TextStyle(
          fontSize: MakeGrayDemo._headerFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 8),
      _buildSourceImage(),
    ],
  );

  Widget _buildSourceImage() => SizedBox(
    width: MakeGrayDemo._sourceImageSize,
    height: MakeGrayDemo._sourceImageSize,
    child: _sourceImage != null
        ? RawImage(image: _sourceImage, fit: BoxFit.contain)
        : const SizedBox.shrink(),
  );

  Widget _buildGrayscaleMethodsSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Grayscale Conversion Methods',
        style: TextStyle(
          fontSize: MakeGrayDemo._headerFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 8),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFilteredPanel(
            'Simple Average',
            '(R+G+B) / 3',
            MakeGrayDemo._averageGrayscaleMatrix,
          ),
          const SizedBox(width: 16),
          _buildFilteredPanel(
            'Luminosity (BT.601)',
            '0.299R + 0.587G + 0.114B',
            MakeGrayDemo._luminosityGrayscaleMatrix,
          ),
          const SizedBox(width: 16),
          _buildFilteredPanel(
            'Saturation Blend',
            'BlendMode.saturation',
            MakeGrayDemo._saturationGrayscaleFilter,
          ),
        ],
      ),
    ],
  );

  Widget _buildFilteredPanel(
    String title,
    String subtitle,
    ColorFilter filter,
  ) => Column(
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: MakeGrayDemo._sectionLabelFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      Text(
        subtitle,
        style: const TextStyle(fontSize: MakeGrayDemo._labelFontSize),
      ),
      const SizedBox(height: 4),
      _buildFilteredImage(filter),
    ],
  );

  Widget _buildFilteredImage(ColorFilter filter) => SizedBox(
    width: MakeGrayDemo._sourceImageSize,
    height: MakeGrayDemo._sourceImageSize,
    child: _sourceImage != null
        ? ColorFiltered(
            colorFilter: filter,
            child: RawImage(image: _sourceImage, fit: BoxFit.contain),
          )
        : const SizedBox.shrink(),
  );

  Widget _buildBlendSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Color-to-Grayscale Blend (Luminosity)',
        style: TextStyle(
          fontSize: MakeGrayDemo._headerFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 8),
      _buildBlendSlider(),
      const SizedBox(height: 8),
      _buildBlendedImage(),
    ],
  );

  Widget _buildBlendSlider() => SliderControl(
    label: 'Grayscale blend',
    value: _blendAmount,
    min: 0,
    max: 1,
    divisions: 100,
    displayValue: '${(_blendAmount * 100).round()}%',
    onChanged: (value) => setState(() => _blendAmount = value),
  );

  Widget _buildBlendedImage() => SizedBox(
    width: MakeGrayDemo._sourceImageSize,
    height: MakeGrayDemo._sourceImageSize,
    child: _sourceImage != null
        ? ColorFiltered(
            colorFilter: _blendedLuminosityMatrix,
            child: RawImage(image: _sourceImage, fit: BoxFit.contain),
          )
        : const SizedBox.shrink(),
  );

  void _regenerate() {
    _sourceImage?.dispose();
    _sourceImage = null;
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final size = MakeGrayDemo._sourceImageSize;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size, size),
      Paint()..color = Colors.white,
    );

    _drawRandomShapes(canvas, size);

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());

    if (mounted) {
      setState(() => _sourceImage = image);
    }
  }

  void _drawRandomShapes(Canvas canvas, double size) {
    for (var i = 0; i < MakeGrayDemo._shapeCount; i++) {
      final color = randomColor();
      final paint = Paint()..color = color;
      final cx = rng.nextDouble() * size;
      final cy = rng.nextDouble() * size;
      final radius =
          MakeGrayDemo._minShapeRadius +
          rng.nextDouble() *
              (MakeGrayDemo._maxShapeRadius - MakeGrayDemo._minShapeRadius);

      if (rng.nextBool()) {
        canvas.drawCircle(Offset(cx, cy), radius, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: radius * 2,
            height: radius * 2,
          ),
          paint,
        );
      }
    }
  }
}
