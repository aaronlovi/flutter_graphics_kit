import 'dart:math';

import 'package:flutter/rendering.dart';

import 'transform3d.dart';

/// The result of [computeAutoFit]: a uniform scale factor and translation
/// offsets that map data coordinates into canvas coordinates.
class AutoFitResult {
  /// Uniform scale factor applied to both axes.
  final double scale;

  /// Horizontal translation to apply after scaling.
  final double offsetX;

  /// Vertical translation to apply after scaling.
  final double offsetY;

  /// Creates an [AutoFitResult].
  const AutoFitResult({
    required this.scale,
    required this.offsetX,
    required this.offsetY,
  });
}

/// Computes a uniform scale and centre offset that fits [points] into
/// [canvasSize] with a margin on each side.
///
/// The margin is computed as [marginFraction] of the shorter canvas dimension.
/// Returns an [AutoFitResult] with `scale`, `offsetX`, and `offsetY` such that
/// for each point `p`:
///   final screenX = p.dx * scale + offsetX;
///   final screenY = p.dy * scale + offsetY;
///
/// If all points coincide (zero-extent bounding box on both axes), the
/// returned scale is 1.0 and the offsets centre the single point.
AutoFitResult computeAutoFit(
  List<Offset> points,
  Size canvasSize, {
  double marginFraction = 0.1,
}) {
  if (points.isEmpty) {
    throw ArgumentError('points must not be empty');
  }
  if (!canvasSize.width.isFinite || !canvasSize.height.isFinite) {
    throw ArgumentError('canvasSize must be finite, got $canvasSize');
  }
  if (!marginFraction.isFinite) {
    throw ArgumentError(
      'marginFraction must be finite, got $marginFraction',
    );
  }

  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;

  for (final p in points) {
    if (!p.dx.isFinite || !p.dy.isFinite) {
      throw ArgumentError('All points must be finite, got $p');
    }
    minX = min(minX, p.dx);
    minY = min(minY, p.dy);
    maxX = max(maxX, p.dx);
    maxY = max(maxY, p.dy);
  }

  final dataWidth = maxX - minX;
  final dataHeight = maxY - minY;

  final margin = min(canvasSize.width, canvasSize.height) * marginFraction;
  final availW = canvasSize.width - margin * 2;
  final availH = canvasSize.height - margin * 2;

  final double scale;
  if (dataWidth == 0 && dataHeight == 0) {
    scale = 1.0;
  } else if (dataWidth == 0) {
    scale = availH / dataHeight;
  } else if (dataHeight == 0) {
    scale = availW / dataWidth;
  } else {
    scale = min(availW / dataWidth, availH / dataHeight);
  }

  final offsetX = (canvasSize.width - dataWidth * scale) / 2 - minX * scale;
  final offsetY = (canvasSize.height - dataHeight * scale) / 2 - minY * scale;

  return AutoFitResult(scale: scale, offsetX: offsetX, offsetY: offsetY);
}

/// A [CustomPainter] that draws projected 2D wireframe segments, auto-fitting
/// them into the available canvas space with uniform scaling, centring, and
/// Y-flip (so positive Y points up, matching the VB6 coordinate system).
///
/// Segments are provided as a list of [Segment2D] (typically produced by
/// [projectSegments]). The painter computes the bounding box of all segment
/// endpoints, then scales and centres the result within the canvas, leaving
/// a configurable margin around the edges.
class WireframePainter extends CustomPainter {
  /// The projected 2D segments to draw.
  final List<Segment2D> projected;

  /// The colour used for all line segments.
  final Color color;

  /// The stroke width used for all line segments.
  final double strokeWidth;

  /// The fraction of the shorter canvas dimension reserved as margin on each
  /// side. For example, `0.1` leaves 10 % padding on every edge.
  final double marginFraction;

  /// Creates a [WireframePainter] that draws [projected] segments.
  const WireframePainter({
    required this.projected,
    required this.color,
    required this.strokeWidth,
    required this.marginFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (projected.isEmpty) return;

    // Find bounding box of projected segments.
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final s in projected) {
      minX = min(minX, min(s.x1, s.x2));
      minY = min(minY, min(s.y1, s.y2));
      maxX = max(maxX, max(s.x1, s.x2));
      maxY = max(maxY, max(s.y1, s.y2));
    }

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;
    if (dataWidth == 0 && dataHeight == 0) return;

    // Compute uniform scale to fit data into the panel with margin.
    final margin = min(size.width, size.height) * marginFraction;
    final availW = size.width - margin * 2;
    final availH = size.height - margin * 2;
    final scale = (dataWidth == 0)
        ? availH / dataHeight
        : (dataHeight == 0)
            ? availW / dataWidth
            : min(availW / dataWidth, availH / dataHeight);

    // Centre the data.
    final offsetX = (size.width - dataWidth * scale) / 2 - minX * scale;
    final offsetY = (size.height - dataHeight * scale) / 2 - minY * scale;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    for (final s in projected) {
      // Flip Y so positive Y points up (matching VB6 coordinate system).
      canvas.drawLine(
        Offset(
          s.x1 * scale + offsetX,
          size.height - (s.y1 * scale + offsetY),
        ),
        Offset(
          s.x2 * scale + offsetX,
          size.height - (s.y2 * scale + offsetY),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant WireframePainter oldDelegate) =>
      oldDelegate.projected != projected ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
