import 'package:flutter/material.dart';

import 'ch1/bar_chart_demo.dart';
import 'ch1/color_scheme_demo.dart';
import 'ch1/ellipses_demo.dart';
import 'ch1/fills_demo.dart';
import 'ch1/font_preview_demo.dart';
import 'ch1/mirror_demo.dart';
import 'ch1/paint_picture_demo.dart';
import 'ch1/pie_slice_demo.dart';
import 'ch1/rubber_box_demo.dart';
import 'ch1/style_box_demo.dart';
import 'ch1/styles_demo.dart';
import 'ch2/bk_mode_demo.dart';
import 'ch2/curves_demo.dart';
import 'ch2/fill_mode_demo.dart';
import 'ch2/flood_demo.dart';
import 'ch2/poly_demo.dart';
import 'ch2/rect_demo.dart';
import 'ch4/curve_text_demo.dart';
import 'ch4/font_metrics_demo.dart';
import 'ch4/make_fonts_demo.dart';
import 'ch4/random_styles_demo.dart';
import 'ch4/rich_text_demo.dart';
import 'ch4/spiral_text_demo.dart';
import 'ch6/average_demo.dart';
import 'ch6/binary_contrast_demo.dart';
import 'ch6/compose_demo.dart';
import 'ch6/channel_contrast_demo.dart';
import 'ch6/color_balance_demo.dart';
import 'ch6/complement_demo.dart';
import 'ch6/contrast_demo.dart';
import 'ch6/make_gray_demo.dart';
import 'ch6/sub_edge_demo.dart';
import 'ch7/enlarge_demo.dart';
import 'ch7/filter_demo.dart';
import 'ch7/fish_demo.dart';
import 'ch7/grid_demo.dart';
import 'ch7/masked_filter_demo.dart';
import 'ch7/pinch_demo.dart';
import 'ch7/reduce_demo.dart';
import 'ch7/reflect_demo.dart';
import 'ch7/resize_demo.dart';
import 'ch7/resize2_demo.dart';
import 'ch7/rotate_demo.dart';
import 'ch7/shrink_demo.dart';
import 'ch7/stretch_demo.dart';
import 'ch7/stretch2_demo.dart';
import 'ch7/trans_demo.dart';
import 'ch7/unsharp_demo.dart';
import 'ch7/warp_demo.dart';

class Demo {
  final String title;
  final String subtitle;
  final WidgetBuilder builder;

  const Demo({
    required this.title,
    required this.subtitle,
    required this.builder,
  });
}

class DemoChapter {
  final String title;
  final List<Demo> demos;

  const DemoChapter({required this.title, required this.demos});
}

final List<DemoChapter> chapters = [
  DemoChapter(
    title: 'Chapter 1: Visual Basics',
    demos: [
      Demo(
        title: 'Color Scheme',
        subtitle: 'Material ColorScheme reference chart',
        builder: (_) => const ColorSchemeDemo(),
      ),
      Demo(
        title: 'Bar Chart',
        subtitle: 'Random bars with hatch fill patterns',
        builder: (_) => const BarChartDemo(),
      ),
      Demo(
        title: 'Ellipses',
        subtitle: 'Circle vs line segments vs drawOval',
        builder: (_) => const EllipsesDemo(),
      ),
      Demo(
        title: 'Fills',
        subtitle: 'All 8 FillPattern hatch styles',
        builder: (_) => const FillsDemo(),
      ),
      Demo(
        title: 'Font Preview',
        subtitle: 'Adjustable TextStyle properties',
        builder: (_) => const FontPreviewDemo(),
      ),
      Demo(
        title: 'Mirror',
        subtitle: 'Pixel-by-pixel vs canvas transform flipping',
        builder: (_) => const MirrorDemo(),
      ),
      Demo(
        title: 'PaintPicture',
        subtitle: 'BlendMode compositing operations',
        builder: (_) => const PaintPictureDemo(),
      ),
      Demo(
        title: 'Pie Slice',
        subtitle: 'Arc vs pie slice with angle controls',
        builder: (_) => const PieSliceDemo(),
      ),
      Demo(
        title: 'Rubber Box',
        subtitle: 'Click and drag to draw colored rectangles',
        builder: (_) => const RubberBoxDemo(),
      ),
      Demo(
        title: 'Style Box',
        subtitle: 'Dash, dot, and other line styles',
        builder: (_) => const StyleBoxDemo(),
      ),
      Demo(
        title: 'Styles',
        subtitle: 'Interactive drawing with shape, line, fill, and color options',
        builder: (_) => const StylesDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 2: Drawing',
    demos: [
      Demo(
        title: 'Background Mode',
        subtitle: 'Transparent vs opaque hatch fill over checkerboard',
        builder: (_) => const BkModeDemo(),
      ),
      Demo(
        title: 'Flood Fill',
        subtitle: 'Click to flood fill regions with random colors',
        builder: (_) => const FloodDemo(),
      ),
      Demo(
        title: 'Fill Mode',
        subtitle: 'Even-odd vs winding fill rules with star and rectangle',
        builder: (_) => const FillModeDemo(),
      ),
      Demo(
        title: 'Curves',
        subtitle: 'Ellipse, Arc, Chord, and Pie with guide lines',
        builder: (_) => const CurvesDemo(),
      ),
      Demo(
        title: 'Poly',
        subtitle: 'Polyline, Polygon, PolyPolyline, PolyPolygon via Path',
        builder: (_) => const PolyDemo(),
      ),
      Demo(
        title: 'Rect',
        subtitle: 'Nested rectangles alternating sharp and rounded corners',
        builder: (_) => const RectDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 3: Bitmaps (Windows-specific, skipped)',
    demos: [],
  ),
  DemoChapter(
    title: 'Chapter 4: Text',
    demos: [
      Demo(
        title: 'Curve Text',
        subtitle: 'Text along sine wave, circle, and diamond paths',
        builder: (_) => const CurveTextDemo(),
      ),
      Demo(
        title: 'Font Metrics',
        subtitle: 'Visualize ascent, descent, baseline, and line height',
        builder: (_) => const FontMetricsDemo(),
      ),
      Demo(
        title: 'Make Fonts',
        subtitle: 'Font weight variations and rotated text',
        builder: (_) => const MakeFontsDemo(),
      ),
      Demo(
        title: 'Spiral Text',
        subtitle: 'Text drawn along a spiral path following the tangent',
        builder: (_) => const SpiralTextDemo(),
      ),
      Demo(
        title: 'Rich Text',
        subtitle: 'Interactive editor with bold, italic, underline, strikethrough',
        builder: (_) => const RichTextDemo(),
      ),
      Demo(
        title: 'Random Styles',
        subtitle: 'Each word with random font, size, color, weight, style',
        builder: (_) => const RandomStylesDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 5: Printing (not applicable, skipped)',
    demos: [],
  ),
  DemoChapter(
    title: 'Chapter 6: Image Processing',
    demos: [
      Demo(
        title: 'Average',
        subtitle: 'Pixel-wise mean of four source images to reduce noise',
        builder: (_) => const AverageDemo(),
      ),
      Demo(
        title: 'Chroma Key Compose',
        subtitle: 'Composite foreground over background using top-left pixel as key color',
        builder: (_) => const ComposeDemo(),
      ),
      Demo(
        title: 'Binary Contrast',
        subtitle: 'Black/white threshold via brightness histogram cutoff',
        builder: (_) => const BinaryContrastDemo(),
      ),
      Demo(
        title: 'Channel Contrast',
        subtitle:
            'Per-channel R/G/B binary threshold with clickable histograms',
        builder: (_) => const ChannelContrastDemo(),
      ),
      Demo(
        title: 'Color Balance',
        subtitle: 'Per-channel R/G/B brightness; equal values = uniform brightness',
        builder: (_) => const ColorBalanceDemo(),
      ),
      Demo(
        title: 'Contrast',
        subtitle: 'Contrast adjustment with per-channel RGB histograms',
        builder: (_) => const ContrastDemo(),
      ),
      Demo(
        title: 'Complement',
        subtitle: 'Color inversion via ColorFilter matrix with blend slider',
        builder: (_) => const ComplementDemo(),
      ),
      Demo(
        title: 'Make Gray',
        subtitle: 'Grayscale conversion via ColorFilter matrix and saturation blend',
        builder: (_) => const MakeGrayDemo(),
      ),
      Demo(
        title: 'Subtractive Edge',
        subtitle: 'Diagonal vs omnidirectional edge detection compared side by side',
        builder: (_) => const SubEdgeDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 7: Image Processing',
    demos: [
      Demo(
        title: 'Enlarge',
        subtitle: 'Bilinear interpolation upscaling with adjustable scale factor',
        builder: (_) => const EnlargeDemo(),
      ),
      Demo(
        title: 'Filter',
        subtitle: 'Convolution kernels: blur, sharpen, edge detection, emboss, rank, morphological',
        builder: (_) => const FilterDemo(),
      ),
      Demo(
        title: 'Fish Eye',
        subtitle: 'Radial fisheye warp centred at a tapped point with bilinear interpolation',
        builder: (_) => const FishDemo(),
      ),
      Demo(
        title: 'Grid Warp',
        subtitle: 'Drag a deformable control grid to warp an image via bilinear interpolation',
        builder: (_) => const GridDemo(),
      ),
      Demo(
        title: 'Masked Filter',
        subtitle: 'Applies a filter selectively via a greyscale mask blending original and filtered',
        builder: (_) => const MaskedFilterDemo(),
      ),
      Demo(
        title: 'Pinch',
        subtitle: 'Radial pinch warp toward a tapped point using squared-distance mapping',
        builder: (_) => const PinchDemo(),
      ),
      Demo(
        title: 'Reduce',
        subtitle: 'Area-average downscaling: each output pixel averages its source region',
        builder: (_) => const ReduceDemo(),
      ),
      Demo(
        title: 'Reflect',
        subtitle: 'Reflects an image across an adjustable line y = M·x + B with bilinear interpolation',
        builder: (_) => const ReflectDemo(),
      ),
      Demo(
        title: 'Resize',
        subtitle: 'Area-averaging shrink and bilinear-interpolation enlarge at adjustable scale',
        builder: (_) => const ResizeDemo(),
      ),
      Demo(
        title: 'Resize (Quality)',
        subtitle: 'Compare FilterQuality modes (nearest, bilinear, Lanczos) at adjustable scale',
        builder: (_) => const Resize2Demo(),
      ),
      Demo(
        title: 'Rotate',
        subtitle: 'Rotate an image by any angle using inverse mapping with bilinear interpolation',
        builder: (_) => const RotateDemo(),
      ),
      Demo(
        title: 'Shrink',
        subtitle: 'Draws a starburst at full size then displays it shrunk to half dimensions',
        builder: (_) => const ShrinkDemo(),
      ),
      Demo(
        title: 'Stretch',
        subtitle: 'Upscales progressively smaller centre crops to show magnification pixelation',
        builder: (_) => const StretchDemo(),
      ),
      Demo(
        title: 'Stretch (Bilinear)',
        subtitle: 'Upscales progressively smaller centre crops using per-pixel bilinear interpolation',
        builder: (_) => const Stretch2Demo(),
      ),
      Demo(
        title: 'Trans (Rotation)',
        subtitle: 'Bilinear-interpolated rotation with expanding output canvas at preset and adjustable angles',
        builder: (_) => const TransDemo(),
      ),
      Demo(
        title: 'Unsharp Mask',
        subtitle: 'Sharpens by subtracting a blurred copy from the original with adjustable amount',
        builder: (_) => const UnsharpDemo(),
      ),
      Demo(
        title: 'Warp',
        subtitle: 'Six pixel warp effects (fish eye, twist, wave, perspective, wiggles) via inverse mapping',
        builder: (_) => const WarpDemo(),
      ),
    ],
  ),
];
