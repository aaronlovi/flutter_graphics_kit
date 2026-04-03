import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A fixed-size image box with a label above it.
///
/// Displays a [ui.Image] inside a square [SizedBox] of [size] × [size].
/// While [image] is null the box is empty (useful during async load).
class LabeledImageBox extends StatelessWidget {
  static const _defaultLabelFontSize = 13.0;

  final String label;
  final ui.Image? image;
  final double size;
  final double labelFontSize;

  const LabeledImageBox({
    super.key,
    required this.label,
    required this.image,
    required this.size,
    this.labelFontSize = _defaultLabelFontSize,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(fontSize: labelFontSize)),
      const SizedBox(height: 4),
      SizedBox(
        width: size,
        height: size,
        child: image != null
            ? RawImage(image: image, fit: BoxFit.contain)
            : const SizedBox.shrink(),
      ),
    ],
  );
}
