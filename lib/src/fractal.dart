import 'dart:typed_data';

/// The type of fractal to compute.
enum FractalType {
  /// Mandelbrot set: z₀ = 0, c varies per pixel.
  mandelbrot,

  /// Julia set: c is fixed, z₀ varies per pixel.
  julia,
}

/// Result of an escape-time fractal computation.
///
/// Contains the iteration count at which each pixel escaped, plus the
/// final magnitude squared (useful for smooth colouring). Both are stored
/// as flat row-major arrays of size `width × height`.
class FractalResult {
  /// Iteration count at which each pixel escaped (0-based).
  /// If a pixel never escapes it gets [maxIterations].
  final Int32List iterations;

  /// Final |z|² for each pixel (for smooth colour interpolation).
  final Float64List magnitudeSquared;

  /// Width of the computed grid.
  final int width;

  /// Height of the computed grid.
  final int height;

  /// Maximum iteration count used in the computation.
  final int maxIterations;

  const FractalResult({
    required this.iterations,
    required this.magnitudeSquared,
    required this.width,
    required this.height,
    required this.maxIterations,
  });
}

/// Computes an escape-time fractal (Mandelbrot or Julia) over a rectangular
/// region of the complex plane.
///
/// For the Mandelbrot set, each pixel's complex coordinate becomes `c` and
/// `z₀ = 0`. For a Julia set, `c` is the fixed value ([juliaRealC],
/// [juliaImagC]) and each pixel's coordinate becomes `z₀`.
///
/// Returns a [FractalResult] containing per-pixel iteration counts and
/// final magnitude squared values.
///
/// [width], [height] — dimensions of the output grid (pixels).
/// [xMin], [xMax], [yMin], [yMax] — bounds in the complex plane.
/// [maxIterations] — escape-time cutoff.
/// [type] — Mandelbrot or Julia.
/// [juliaRealC], [juliaImagC] — the constant `c` for Julia sets (ignored
///   for Mandelbrot).
FractalResult computeFractal({
  required int width,
  required int height,
  required double xMin,
  required double xMax,
  required double yMin,
  required double yMax,
  required int maxIterations,
  FractalType type = FractalType.mandelbrot,
  double juliaRealC = 0.0,
  double juliaImagC = 0.0,
}) {
  _validateInputs(width, height, xMin, xMax, yMin, yMax, maxIterations);

  final totalPixels = width * height;
  final iterations = Int32List(totalPixels);
  final magSq = Float64List(totalPixels);

  final dReal = width > 1 ? (xMax - xMin) / (width - 1) : 0.0;
  final dImag = height > 1 ? (yMax - yMin) / (height - 1) : 0.0;

  for (var px = 0; px < width; px++) {
    final pixelReal = xMin + px * dReal;
    for (var py = 0; py < height; py++) {
      final pixelImag = yMin + py * dImag;
      final index = py * width + px;

      double reaC, imaC, reaZ, imaZ;
      if (type == FractalType.mandelbrot) {
        reaC = pixelReal;
        imaC = pixelImag;
        reaZ = 0.0;
        imaZ = 0.0;
      } else {
        reaC = juliaRealC;
        imaC = juliaImagC;
        reaZ = pixelReal;
        imaZ = pixelImag;
      }

      var reaZ2 = reaZ * reaZ;
      var imaZ2 = imaZ * imaZ;
      var iter = 0;

      while (iter < maxIterations && reaZ2 + imaZ2 < _escapeRadius) {
        imaZ = 2.0 * imaZ * reaZ + imaC;
        reaZ = reaZ2 - imaZ2 + reaC;
        reaZ2 = reaZ * reaZ;
        imaZ2 = imaZ * imaZ;
        iter++;
      }

      iterations[index] = iter;
      magSq[index] = reaZ2 + imaZ2;
    }
  }

  return FractalResult(
    iterations: iterations,
    magnitudeSquared: magSq,
    width: width,
    height: height,
    maxIterations: maxIterations,
  );
}

/// Renders a [FractalResult] into an RGBA8888 pixel buffer using a provided
/// colour palette.
///
/// Pixels that escaped are coloured by `palette[iteration % palette.length]`.
/// Pixels that did not escape (iteration == maxIterations) are coloured
/// with [interiorColor] (defaults to black, 0xFF000000).
///
/// Each palette entry is a 32-bit ARGB colour value (e.g. `0xFFFF0000` for
/// opaque red).
Uint8List renderFractal(
  FractalResult result,
  List<int> palette, {
  int interiorColor = 0xFF000000,
}) {
  if (palette.isEmpty) {
    throw ArgumentError('palette must not be empty');
  }

  final totalPixels = result.width * result.height;
  final pixels = Uint8List(totalPixels * _bytesPerPixel);
  final paletteLen = palette.length;

  for (var i = 0; i < totalPixels; i++) {
    final iter = result.iterations[i];
    final color =
        iter >= result.maxIterations
            ? interiorColor
            : palette[iter % paletteLen];

    final offset = i * _bytesPerPixel;
    // RGBA8888 layout
    pixels[offset] = (color >> 16) & _maxByte; // R
    pixels[offset + 1] = (color >> 8) & _maxByte; // G
    pixels[offset + 2] = color & _maxByte; // B
    pixels[offset + 3] = (color >> 24) & _maxByte; // A
  }

  return pixels;
}

// ── Constants ────────────────────────────────────────────────────────────────

const _escapeRadius = 4.0;
const _bytesPerPixel = 4;
const _maxByte = 0xFF;

// ── Validation ───────────────────────────────────────────────────────────────

void _validateInputs(
  int width,
  int height,
  double xMin,
  double xMax,
  double yMin,
  double yMax,
  int maxIterations,
) {
  if (width < 0 || height < 0) {
    throw ArgumentError(
      'width and height must be non-negative, got ${width}x$height',
    );
  }
  if (!xMin.isFinite || !xMax.isFinite || !yMin.isFinite || !yMax.isFinite) {
    throw ArgumentError(
      'coordinate bounds must be finite, got x:[$xMin, $xMax] y:[$yMin, $yMax]',
    );
  }
  if (maxIterations < 1) {
    throw ArgumentError(
      'maxIterations must be at least 1, got $maxIterations',
    );
  }
}
