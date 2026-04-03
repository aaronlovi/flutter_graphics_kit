import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// ── Image rendering utilities ─────────────────────────────────────────────────

/// Extracts a centred crop of `1/scaleFactor` the source dimensions and
/// stretches it to fill an output image the same size as [source], using
/// nearest-neighbour sampling (`FilterQuality.none`).
///
/// For example, with `scaleFactor = 4.0` on a 200×200 source, a 50×50
/// centre region is stretched to fill the full 200×200 output, producing
/// a ×4 magnification with visible pixel blocks.
///
/// The output [ui.Image] is the same dimensions as [source].
Future<ui.Image> stretchCentreCrop(
  ui.Image source,
  double scaleFactor,
) async {
  final srcW = source.width.toDouble();
  final srcH = source.height.toDouble();
  final cropW = srcW / scaleFactor;
  final cropH = srcH / scaleFactor;
  final cropX = (srcW - cropW) / 2;
  final cropY = (srcH - cropH) / 2;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  canvas.drawImageRect(
    source,
    Rect.fromLTWH(cropX, cropY, cropW, cropH),
    Rect.fromLTWH(0, 0, srcW, srcH),
    Paint()..filterQuality = FilterQuality.none,
  );

  final picture = recorder.endRecording();
  return picture.toImage(source.width, source.height);
}
