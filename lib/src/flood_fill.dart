import 'dart:collection';
import 'dart:typed_data';

/// Performs a span-based flood fill on an RGBA pixel buffer.
///
/// Starting from ([startX], [startY]), fills all connected pixels matching
/// the target color with [fillColor]. Uses horizontal span filling for
/// efficiency.
///
/// [pixels] must be a raw RGBA8888 buffer of size [width] * [height] * 4.
/// The buffer is modified in place.
///
/// [tolerance] controls how similar a pixel must be to the target color
/// to be filled (0 = exact match, 255 = fill everything). Comparison is
/// per-channel: each of R, G, B, A must be within [tolerance] of the
/// target pixel's corresponding channel.
///
/// **Anti-aliasing note:** when filling regions bounded by anti-aliased
/// edges, semi-transparent boundary pixels may not match the target color
/// at low tolerance, leaving a visible fringe. Either increase [tolerance]
/// to cover the blended pixels, or draw boundaries with
/// `Paint()..isAntiAlias = false` for crisp pixel-perfect edges.
void floodFill(
  Uint8List pixels, {
  required int width,
  required int height,
  required int startX,
  required int startY,
  required int fillColor,
  int tolerance = 0,
}) {
  if (startX < 0 || startX >= width || startY < 0 || startY >= height) return;

  final targetOffset = (startY * width + startX) * 4;
  final targetR = pixels[targetOffset];
  final targetG = pixels[targetOffset + 1];
  final targetB = pixels[targetOffset + 2];
  final targetA = pixels[targetOffset + 3];

  final fillR = (fillColor >> 16) & 0xFF;
  final fillG = (fillColor >> 8) & 0xFF;
  final fillB = fillColor & 0xFF;
  final fillA = (fillColor >> 24) & 0xFF;

  // Don't fill if target color matches fill color.
  if (_colorsMatch(targetR, targetG, targetB, targetA,
      fillR, fillG, fillB, fillA, 0)) {
    return;
  }

  final queue = Queue<_Span>();
  final visited = Uint8List(width * height);

  void tryEnqueue(int x, int y) {
    if (x < 0 || x >= width || y < 0 || y >= height) return;
    if (visited[y * width + x] != 0) return;
    final offset = (y * width + x) * 4;
    if (!_colorsMatch(pixels[offset], pixels[offset + 1],
        pixels[offset + 2], pixels[offset + 3],
        targetR, targetG, targetB, targetA, tolerance)) {
      return;
    }
    queue.add(_Span(x, y));
  }

  tryEnqueue(startX, startY);

  while (queue.isNotEmpty) {
    final span = queue.removeFirst();
    var x = span.x;
    final y = span.y;

    if (visited[y * width + x] != 0) continue;

    // Find the leftmost pixel in this span.
    while (x > 0) {
      final leftOffset = (y * width + x - 1) * 4;
      if (!_colorsMatch(pixels[leftOffset], pixels[leftOffset + 1],
          pixels[leftOffset + 2], pixels[leftOffset + 3],
          targetR, targetG, targetB, targetA, tolerance)) {
        break;
      }
      x--;
    }

    // Fill rightward, enqueueing spans above and below.
    var aboveEnqueued = false;
    var belowEnqueued = false;

    while (x < width) {
      final offset = (y * width + x) * 4;
      if (!_colorsMatch(pixels[offset], pixels[offset + 1],
          pixels[offset + 2], pixels[offset + 3],
          targetR, targetG, targetB, targetA, tolerance)) {
        break;
      }

      // Fill this pixel.
      pixels[offset] = fillR;
      pixels[offset + 1] = fillG;
      pixels[offset + 2] = fillB;
      pixels[offset + 3] = fillA;
      visited[y * width + x] = 1;

      // Check above.
      if (y > 0) {
        final aboveOffset = ((y - 1) * width + x) * 4;
        final aboveMatches = _colorsMatch(
          pixels[aboveOffset], pixels[aboveOffset + 1],
          pixels[aboveOffset + 2], pixels[aboveOffset + 3],
          targetR, targetG, targetB, targetA, tolerance,
        ) && visited[(y - 1) * width + x] == 0;

        if (aboveMatches && !aboveEnqueued) {
          queue.add(_Span(x, y - 1));
          aboveEnqueued = true;
        } else if (!aboveMatches) {
          aboveEnqueued = false;
        }
      }

      // Check below.
      if (y < height - 1) {
        final belowOffset = ((y + 1) * width + x) * 4;
        final belowMatches = _colorsMatch(
          pixels[belowOffset], pixels[belowOffset + 1],
          pixels[belowOffset + 2], pixels[belowOffset + 3],
          targetR, targetG, targetB, targetA, tolerance,
        ) && visited[(y + 1) * width + x] == 0;

        if (belowMatches && !belowEnqueued) {
          queue.add(_Span(x, y + 1));
          belowEnqueued = true;
        } else if (!belowMatches) {
          belowEnqueued = false;
        }
      }

      x++;
    }
  }
}

bool _colorsMatch(
  int r1, int g1, int b1, int a1,
  int r2, int g2, int b2, int a2,
  int tolerance,
) =>
    (r1 - r2).abs() <= tolerance &&
    (g1 - g2).abs() <= tolerance &&
    (b1 - b2).abs() <= tolerance &&
    (a1 - a2).abs() <= tolerance;

class _Span {
  final int x;
  final int y;

  _Span(this.x, this.y);
}
