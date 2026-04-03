import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/labeled_image_box.dart';

/// Replicates vb_reference/Ch6/Compose.frm, Compose2.frm, and Compose3.frm —
/// compares hard-edge and anti-aliased chroma key compositing side by side.
/// The top-left pixel of the foreground is the key color. Compose/Compose2
/// replace key pixels directly with the background; Compose3 additionally
/// blends edge pixels proportionally based on transparent neighbor count,
/// smoothing the hard aliased boundary.
class ComposeDemo extends StatefulWidget {
  static const _imageSize = 160.0;
  static const _labelFontSize = 13.0;
  static const _descriptionFontSize = 11.0;
  static const _panelSpacing = 12.0;
  static const _backgroundAsset = 'assets/compose_background.png';
  static const _foregroundAsset = 'assets/compose_foreground.png';

  const ComposeDemo({super.key});

  @override
  State<ComposeDemo> createState() => _ComposeDemoState();
}

class _ComposeDemoState extends State<ComposeDemo> {
  ui.Image? _background;
  ui.Image? _foreground;
  ui.Image? _mask;
  ui.Image? _hardEdge;
  ui.Image? _antiAliased;

  @override
  void initState() {
    super.initState();
    _loadAndCompose();
  }

  @override
  void dispose() {
    _background?.dispose();
    _foreground?.dispose();
    _mask?.dispose();
    _hardEdge?.dispose();
    _antiAliased?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 6: Image Processing - Chroma Key Compose'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPanelsRow(),
        const SizedBox(height: 16),
        _buildExplanation(),
      ],
    ),
  );

  Widget _buildPanelsRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildPanel('Background', _background, 'Scene to composite onto.'),
      const SizedBox(width: ComposeDemo._panelSpacing),
      _buildPanel(
        'Foreground',
        _foreground,
        'Subject image. Top-left pixel color is the chroma key.',
      ),
      const SizedBox(width: ComposeDemo._panelSpacing),
      _buildPanel(
        'Mask',
        _mask,
        'White = key color (transparent); black = opaque subject.',
      ),
      const SizedBox(width: ComposeDemo._panelSpacing),
      _buildPanel(
        'Hard Edge',
        _hardEdge,
        'Key pixels replaced by background directly. Edges are aliased.',
      ),
      const SizedBox(width: ComposeDemo._panelSpacing),
      _buildPanel(
        'Anti-aliased',
        _antiAliased,
        'Edge pixels blended by transparent neighbor count. Smoother edges.',
      ),
    ],
  );

  Widget _buildPanel(String label, ui.Image? image, String description) =>
      SizedBox(
        width: ComposeDemo._imageSize,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LabeledImageBox(
              label: label,
              image: image,
              size: ComposeDemo._imageSize,
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(
                fontSize: ComposeDemo._descriptionFontSize,
              ),
            ),
          ],
        ),
      );

  Widget _buildExplanation() => const Text(
    'Chroma keying composites a foreground subject over a background by '
    'treating one color as transparent. Anti-aliasing blends pixels near '
    'the edge proportionally to how many of their 3×3 neighbors are '
    'transparent, reducing the hard staircase artifact.',
    style: TextStyle(fontSize: ComposeDemo._labelFontSize),
  );

  Future<void> _loadAndCompose() async {
    final (bgImage, bgPixels) = await imageFromAsset(ComposeDemo._backgroundAsset);
    final (fgImage, fgPixels) = await imageFromAsset(ComposeDemo._foregroundAsset);

    if (!mounted) return;

    final maskPixels = chromaKeyMask(fgPixels);
    final hardEdgePixels = chromaKeyCompose(bgPixels, fgPixels);
    final antiAliasedPixels = chromaKeyComposeAntiAliased(
      bgPixels,
      fgPixels,
      bgImage.width,
      bgImage.height,
    );

    final maskImage = await imageFromBytes(maskPixels, bgImage.width, bgImage.height);
    if (!mounted) return;
    final hardEdgeImage = await imageFromBytes(hardEdgePixels, bgImage.width, bgImage.height);
    if (!mounted) return;
    final antiAliasedImage = await imageFromBytes(antiAliasedPixels, bgImage.width, bgImage.height);
    if (!mounted) return;

    setState(() {
      _background = bgImage;
      _foreground = fgImage;
      _mask = maskImage;
      _hardEdge = hardEdgeImage;
      _antiAliased = antiAliasedImage;
    });
  }
}
