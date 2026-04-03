import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';

/// Replicates vb_reference/Ch6/Average.frm — averages four source images
/// pixel-by-pixel to produce a single blended result. The source images are
/// the four original BMP files embedded in Average.frx, extracted as assets.
class AverageDemo extends StatefulWidget {
  static const _imageSize = 200.0;
  static const _labelFontSize = 13.0;
  static const _imagePadding = 8.0;
  static const _assetPaths = [
    'assets/average_0.png',
    'assets/average_1.png',
    'assets/average_2.png',
    'assets/average_3.png',
  ];

  const AverageDemo({super.key});

  @override
  State<AverageDemo> createState() => _AverageDemoState();
}

class _AverageDemoState extends State<AverageDemo> {
  List<ui.Image>? _sourceImages;
  ui.Image? _resultImage;

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  @override
  void dispose() {
    _sourceImages?.forEach((img) => img.dispose());
    _resultImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 6: Image Processing - Image Averaging'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSourceRow(),
        const SizedBox(height: 16),
        _buildResultRow(),
      ],
    ),
  );

  Widget _buildSourceRow() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Source images',
        style: TextStyle(fontSize: AverageDemo._labelFontSize),
      ),
      const SizedBox(height: 8),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(
          AverageDemo._assetPaths.length,
          (i) => Padding(
            padding: EdgeInsets.only(
              right: i < AverageDemo._assetPaths.length - 1
                  ? AverageDemo._imagePadding
                  : 0,
            ),
            child: LabeledImageBox(
              label: 'Image ${i + 1}',
              image: _sourceImages?[i],
              size: AverageDemo._imageSize,
            ),
          ),
        ),
      ),
    ],
  );

  Widget _buildResultRow() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Averaged result',
        style: TextStyle(fontSize: AverageDemo._labelFontSize),
      ),
      const SizedBox(height: 8),
      LabeledImageBox(
        label: 'Average of ${AverageDemo._assetPaths.length}',
        image: _resultImage,
        size: AverageDemo._imageSize,
      ),
    ],
  );

  Future<void> _loadImages() async {
    final images = <ui.Image>[];
    final buffers = <Uint8List>[];

    for (final path in AverageDemo._assetPaths) {
      final bytes = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(),
      );
      final frame = await codec.getNextFrame();
      images.add(frame.image);

      final byteData = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      buffers.add(byteData!.buffer.asUint8List());
    }

    if (!mounted) return;

    final averaged = averageImages(buffers);
    final resultImage = await imageFromBytes(
      averaged,
      images[0].width,
      images[0].height,
    );

    if (!mounted) return;

    setState(() {
      _sourceImages = images;
      _resultImage = resultImage;
    });
  }
}
