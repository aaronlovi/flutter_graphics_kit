import 'dart:typed_data';

import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

const _embossOffset = 127;
const _morphThreshold = 127.0;
const _morphKernelSize = 3;

const _kernelIdentity = [
  [1.0],
];
const _kernelHighPassVeryWeak = [
  [-1 / 12, -1 / 12, -1 / 12],
  [-1 / 12, 20 / 12, -1 / 12],
  [-1 / 12, -1 / 12, -1 / 12],
];
const _kernelHighPassWeak = [
  [-0.25, -0.25, -0.25],
  [-0.25, 3.0, -0.25],
  [-0.25, -0.25, -0.25],
];
const _kernelHighPassStrong = [
  [0.0, -1.0, 0.0],
  [-1.0, 5.0, -1.0],
  [0.0, -1.0, 0.0],
];
const _kernelHighPassVeryStrong = [
  [-1.0, -1.0, -1.0],
  [-1.0, 9.0, -1.0],
  [-1.0, -1.0, -1.0],
];
const _kernelLaplacianWeak = [
  [0.0, -1.0, 0.0],
  [-1.0, 4.0, -1.0],
  [0.0, -1.0, 0.0],
];
const _kernelLaplacianStrong = [
  [-1.0, -1.0, -1.0],
  [-1.0, 8.0, -1.0],
  [-1.0, -1.0, -1.0],
];
const _kernelLaplacianVeryStrong = [
  [-1.0, -2.0, -1.0],
  [-2.0, 12.0, -2.0],
  [-1.0, -2.0, -1.0],
];
const _kernelEmboss = [
  [1.0, 0.0, 0.0],
  [0.0, 0.0, 0.0],
  [0.0, 0.0, -1.0],
];
const _kernelPrewittNwSe = [
  [1.0, 1.0, 1.0],
  [1.0, -2.0, -1.0],
  [1.0, -1.0, -1.0],
];
const _kernelPrewittNS = [
  [1.0, 1.0, 1.0],
  [1.0, -2.0, 1.0],
  [-1.0, -1.0, -1.0],
];
const _kernelPrewittNeSw = [
  [1.0, 1.0, 1.0],
  [-1.0, -2.0, 1.0],
  [-1.0, -1.0, 1.0],
];
const _kernelPrewittEW = [
  [-1.0, 1.0, 1.0],
  [-1.0, -2.0, 1.0],
  [-1.0, 1.0, 1.0],
];
const _kernelPrewittSeNw = [
  [-1.0, -1.0, 1.0],
  [-1.0, -2.0, 1.0],
  [1.0, 1.0, 1.0],
];
const _kernelPrewittSN = [
  [-1.0, -1.0, -1.0],
  [1.0, -2.0, 1.0],
  [1.0, 1.0, 1.0],
];
const _kernelPrewittSwNe = [
  [1.0, -1.0, -1.0],
  [1.0, -2.0, -1.0],
  [1.0, 1.0, 1.0],
];
const _kernelPrewittWE = [
  [1.0, 1.0, -1.0],
  [1.0, -2.0, -1.0],
  [1.0, 1.0, -1.0],
];

final _kernelUniform3 = uniformBlurKernel(3);
final _kernelUniform5 = uniformBlurKernel(5);
final _kernelUniform7 = uniformBlurKernel(7);
final _kernelPeaked3 = peakedBlurKernel(3);
final _kernelPeaked5 = peakedBlurKernel(5);
final _kernelPeaked7 = peakedBlurKernel(7);
final _kernelStronglyPeaked = stronglyPeakedBlurKernel();
final _kernelMorph = List.generate(
  _morphKernelSize,
  (_) => List.filled(_morphKernelSize, _morphThreshold),
);

class FilterEntry {
  final String label;
  final String? description;

  /// Convolution kernel coefficients, if this is a kernel-based filter.
  final List<List<double>>? kernel;

  /// Additive offset applied after convolution (e.g. 127 for embossing).
  final int? kernelOffset;

  /// Rank position (1–9) for rank filters; null for all other filter types.
  final int? rank;

  /// True for the custom-kernel entry that opens an editor dialog.
  final bool isCustom;

  final Uint8List Function(Uint8List, int, int)? apply;

  FilterEntry(
    this.label,
    this.description,
    this.apply, {
    this.kernel,
    this.kernelOffset,
    this.rank,
    this.isCustom = false,
  });
  FilterEntry.header(String label) : this(label, null, null);
  FilterEntry.custom()
      : this(
          'Define Custom…',
          'Enter your own NxN coefficient matrix.',
          null,
          isCustom: true,
        );

  /// True for non-selectable section headers.
  bool get isHeader => apply == null && !isCustom;
}

final filterEntries = <FilterEntry>[
  FilterEntry(
    'Identity',
    'Passes the image through unchanged — useful as a no-op baseline.',
    (p, w, h) => applyKernel(p, w, h, _kernelIdentity),
    kernel: _kernelIdentity,
  ),
  FilterEntry.header('— Low Pass —'),
  FilterEntry(
    '3×3 Uniform',
    'Replaces each pixel with the average of its 3×3 neighbourhood. Mild blur.',
    (p, w, h) => applyKernel(p, w, h, _kernelUniform3),
    kernel: _kernelUniform3,
  ),
  FilterEntry(
    '5×5 Uniform',
    'Replaces each pixel with the average of its 5×5 neighbourhood. Moderate blur.',
    (p, w, h) => applyKernel(p, w, h, _kernelUniform5),
    kernel: _kernelUniform5,
  ),
  FilterEntry(
    '7×7 Uniform',
    'Replaces each pixel with the average of its 7×7 neighbourhood. Strong blur.',
    (p, w, h) => applyKernel(p, w, h, _kernelUniform7),
    kernel: _kernelUniform7,
  ),
  FilterEntry(
    '3×3 Peaked',
    'Like uniform blur, but weights the centre pixel more. Softer than uniform.',
    (p, w, h) => applyKernel(p, w, h, _kernelPeaked3),
    kernel: _kernelPeaked3,
  ),
  FilterEntry(
    '5×5 Peaked',
    'Centre-weighted average over a 5×5 neighbourhood. Moderate soft blur.',
    (p, w, h) => applyKernel(p, w, h, _kernelPeaked5),
    kernel: _kernelPeaked5,
  ),
  FilterEntry(
    '7×7 Peaked',
    'Centre-weighted average over a 7×7 neighbourhood. Strong soft blur.',
    (p, w, h) => applyKernel(p, w, h, _kernelPeaked7),
    kernel: _kernelPeaked7,
  ),
  FilterEntry(
    'Strongly Peaked',
    '3×3 kernel where the centre pixel is weighted 12× its neighbours. Very subtle smoothing.',
    (p, w, h) => applyKernel(p, w, h, _kernelStronglyPeaked),
    kernel: _kernelStronglyPeaked,
  ),
  FilterEntry.header('— High Pass —'),
  FilterEntry(
    'Very Weak',
    'Subtracts a small fraction of the neighbourhood average. Slight edge enhancement.',
    (p, w, h) => applyKernel(p, w, h, _kernelHighPassVeryWeak),
    kernel: _kernelHighPassVeryWeak,
  ),
  FilterEntry(
    'Weak',
    'Moderate sharpening — enhances edges while largely preserving overall tone.',
    (p, w, h) => applyKernel(p, w, h, _kernelHighPassWeak),
    kernel: _kernelHighPassWeak,
  ),
  FilterEntry(
    'Strong',
    'Strong edge enhancement using a cross-shaped kernel. Halos may appear.',
    (p, w, h) => applyKernel(p, w, h, _kernelHighPassStrong),
    kernel: _kernelHighPassStrong,
  ),
  FilterEntry(
    'Very Strong',
    'Aggressive sharpening using all 8 neighbours. Pronounced halos around edges.',
    (p, w, h) => applyKernel(p, w, h, _kernelHighPassVeryStrong),
    kernel: _kernelHighPassVeryStrong,
  ),
  FilterEntry.header('— Laplacian Edge Detection —'),
  FilterEntry(
    'Weak',
    'Cross-shaped (4-connected) Laplacian. Highlights edges; flat regions go black.',
    (p, w, h) => applyKernel(p, w, h, _kernelLaplacianWeak),
    kernel: _kernelLaplacianWeak,
  ),
  FilterEntry(
    'Strong',
    '8-connected Laplacian — detects diagonal edges too, producing thicker outlines.',
    (p, w, h) => applyKernel(p, w, h, _kernelLaplacianStrong),
    kernel: _kernelLaplacianStrong,
  ),
  FilterEntry(
    'Very Strong',
    'Enhanced Laplacian with stronger diagonal weights. Boldest edge map.',
    (p, w, h) => applyKernel(p, w, h, _kernelLaplacianVeryStrong),
    kernel: _kernelLaplacianVeryStrong,
  ),
  FilterEntry.header('— Embossing —'),
  FilterEntry(
    'Emboss',
    'Gives the image a raised 3D relief look. Grey (128) is neutral; lighter/darker tones show edge direction.',
    (p, w, h) => applyKernel(p, w, h, _kernelEmboss, offset: _embossOffset),
    kernel: _kernelEmboss,
    kernelOffset: _embossOffset,
  ),
  FilterEntry.header('— Prewitt Gradient —'),
  FilterEntry(
    'NW to SE',
    'Detects edges running NW–SE by computing the brightness gradient in that direction.',
    (p, w, h) => applyKernel(p, w, h, _kernelPrewittNwSe),
    kernel: _kernelPrewittNwSe,
  ),
  FilterEntry(
    'N to S',
    'Detects horizontal edges by computing the brightness gradient from north to south.',
    (p, w, h) => applyKernel(p, w, h, _kernelPrewittNS),
    kernel: _kernelPrewittNS,
  ),
  FilterEntry(
    'NE to SW',
    'Detects edges running NE–SW by computing the brightness gradient in that direction.',
    (p, w, h) => applyKernel(p, w, h, _kernelPrewittNeSw),
    kernel: _kernelPrewittNeSw,
  ),
  FilterEntry(
    'E to W',
    'Detects vertical edges by computing the brightness gradient from east to west.',
    (p, w, h) => applyKernel(p, w, h, _kernelPrewittEW),
    kernel: _kernelPrewittEW,
  ),
  FilterEntry(
    'SE to NW',
    'Detects edges running SE–NW by computing the brightness gradient in that direction.',
    (p, w, h) => applyKernel(p, w, h, _kernelPrewittSeNw),
    kernel: _kernelPrewittSeNw,
  ),
  FilterEntry(
    'S to N',
    'Detects horizontal edges by computing the brightness gradient from south to north.',
    (p, w, h) => applyKernel(p, w, h, _kernelPrewittSN),
    kernel: _kernelPrewittSN,
  ),
  FilterEntry(
    'SW to NE',
    'Detects edges running SW–NE by computing the brightness gradient in that direction.',
    (p, w, h) => applyKernel(p, w, h, _kernelPrewittSwNe),
    kernel: _kernelPrewittSwNe,
  ),
  FilterEntry(
    'W to E',
    'Detects vertical edges by computing the brightness gradient from west to east.',
    (p, w, h) => applyKernel(p, w, h, _kernelPrewittWE),
    kernel: _kernelPrewittWE,
  ),
  FilterEntry.header('— Rank —'),
  FilterEntry(
    'Rank 1 (Minimum)',
    'Replaces each pixel with the darkest in its 3×3 neighbourhood. Shrinks bright regions.',
    (p, w, h) => applyRankFilter(p, w, h, 1),
    rank: 1,
  ),
  FilterEntry(
    'Rank 2',
    'Second-darkest pixel in the 3×3 neighbourhood. Between minimum and median.',
    (p, w, h) => applyRankFilter(p, w, h, 2),
    rank: 2,
  ),
  FilterEntry(
    'Rank 3',
    'Third-darkest pixel in the 3×3 neighbourhood. Between minimum and median.',
    (p, w, h) => applyRankFilter(p, w, h, 3),
    rank: 3,
  ),
  FilterEntry(
    'Rank 4',
    'Fourth-darkest pixel in the 3×3 neighbourhood. Just below the median.',
    (p, w, h) => applyRankFilter(p, w, h, 4),
    rank: 4,
  ),
  FilterEntry(
    'Rank 5 (Median)',
    'Replaces each pixel with the median of its 3×3 neighbourhood. Removes noise while preserving edges.',
    (p, w, h) => applyRankFilter(p, w, h, 5),
    rank: 5,
  ),
  FilterEntry(
    'Rank 6',
    'Sixth-darkest pixel in the 3×3 neighbourhood. Just above the median.',
    (p, w, h) => applyRankFilter(p, w, h, 6),
    rank: 6,
  ),
  FilterEntry(
    'Rank 7',
    'Seventh-darkest pixel in the 3×3 neighbourhood. Between median and maximum.',
    (p, w, h) => applyRankFilter(p, w, h, 7),
    rank: 7,
  ),
  FilterEntry(
    'Rank 8',
    'Eighth-darkest pixel in the 3×3 neighbourhood. Between median and maximum.',
    (p, w, h) => applyRankFilter(p, w, h, 8),
    rank: 8,
  ),
  FilterEntry(
    'Rank 9 (Maximum)',
    'Replaces each pixel with the brightest in its 3×3 neighbourhood. Expands bright regions.',
    (p, w, h) => applyRankFilter(p, w, h, 9),
    rank: 9,
  ),
  FilterEntry.header('— Morphological —'),
  FilterEntry(
    'Erosion',
    'Turns a pixel black if any neighbour falls below the brightness threshold. Shrinks bright regions and removes small bright details.',
    (p, w, h) => applyErosion(p, w, h, _kernelMorph),
    kernel: _kernelMorph,
  ),
  FilterEntry(
    'Dilation',
    'Turns a pixel white if any neighbour meets the brightness threshold. Expands bright regions and fills small dark gaps.',
    (p, w, h) => applyDilation(p, w, h, _kernelMorph),
    kernel: _kernelMorph,
  ),
  FilterEntry.header('— Custom —'),
  FilterEntry.custom(),
];
