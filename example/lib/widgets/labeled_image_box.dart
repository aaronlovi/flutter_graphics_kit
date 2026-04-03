import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A fixed-size box with a label above it.
///
/// Displays [child] (if provided) or a [ui.Image] inside a square [SizedBox]
/// of [size] × [size]. When neither is provided the box is empty (useful
/// during async load).
class LabeledImageBox extends StatelessWidget {
  static const _defaultLabelFontSize = 13.0;

  final String label;
  final ui.Image? image;
  final double size;
  final double labelFontSize;
  final Widget? child;

  const LabeledImageBox({
    super.key,
    required this.label,
    required this.size,
    this.image,
    this.labelFontSize = _defaultLabelFontSize,
    this.child,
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
        child: child ??
            (image != null
                ? RawImage(image: image, fit: BoxFit.contain)
                : const SizedBox.shrink()),
      ),
    ],
  );
}
