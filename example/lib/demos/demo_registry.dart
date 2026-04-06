import 'package:flutter/material.dart';

import 'toolkit/animation_scheduler_demo.dart';
import 'toolkit/animation_widgets_demo.dart';
import 'toolkit/widget_utils_demo.dart';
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
import 'ch7/reduce_demo.dart';
import 'ch7/reflect_demo.dart';
import 'ch7/resize_demo.dart';
import 'ch7/resize2_demo.dart';
import 'ch7/rotate_demo.dart';
import 'ch7/shrink_demo.dart';
import 'ch7/stretch_demo.dart';
import 'ch7/trans_demo.dart';
import 'ch7/unsharp_demo.dart';
import 'ch7/warp_demo.dart';
import 'ch8/bounce1_demo.dart';
import 'ch8/bounce1b_demo.dart';
import 'ch8/bounce2_demo.dart';
import 'ch8/bounce2b_demo.dart';
import 'ch8/play_bits_demo.dart';
import 'ch8/play_fast_demo.dart';
import 'ch8/play_file_demo.dart';
import 'ch8/play_tmr_demo.dart';
import 'ch8/play_wait_demo.dart';
import 'ch8/stocks1_demo.dart';
import 'ch8/stocks2_demo.dart';
import 'ch8/stocks2b_demo.dart';
import 'ch9/cannon_demo.dart';
import 'ch9/dissolve_demo.dart';
import 'ch9/fade_demo.dart';
import 'ch9/icon_anim_demo.dart';
import 'ch9/morph_demo.dart';
import 'ch9/planets_demo.dart';
import 'ch9/quad_map_demo.dart';
import 'ch9/robot_demo.dart';
import 'ch9/sprites_demo.dart';
import 'ch9/tween_end_demo.dart';
import 'ch9/tween_rob_demo.dart';
import 'ch9/tween_smo_demo.dart';
import 'ch10/bin_tree_demo.dart';
import 'ch10/bin_tree2_demo.dart';
import 'ch10/chaos_demo.dart';
import 'ch10/flake_demo.dart';
import 'ch10/flake2_demo.dart';
import 'ch10/flake_an1_demo.dart';
import 'ch10/flake_an2_demo.dart';
import 'ch10/hilbert_demo.dart';
import 'ch10/julia_demo.dart';
import 'ch10/mand_demo.dart';
import 'ch10/peano_demo.dart';
import 'ch10/pickover_demo.dart';
import 'ch10/rnd_tree_demo.dart';
import 'ch10/sierp_demo.dart';
import 'ch10/sierp_box_demo.dart';
import 'ch10/sierp_g_demo.dart';
import 'ch10/sierp_g2_demo.dart';
import 'ch10/tile_demo.dart';
import 'ch10/tile_hex_demo.dart';
import 'ch11/b_spline_demo.dart';
import 'ch11/bspline2_demo.dart';
import 'ch11/bditch_demo.dart';
import 'ch11/bditch2_demo.dart';
import 'ch11/bezier_demo.dart';
import 'ch11/bezier2_demo.dart';
import 'ch11/circle1_demo.dart';
import 'ch11/circle2_demo.dart';
import 'ch11/circle3_demo.dart';
import 'ch11/cycloid_demo.dart';
import 'ch11/cycloid2_demo.dart';
import 'ch11/hermite_demo.dart';
import 'ch11/least_sq_demo.dart';
import 'ch11/least_sq2_demo.dart';
import 'ch11/least_sq3_demo.dart';
import 'ch11/spiral_demo.dart';
import 'ch11/spiral2_demo.dart';
import 'ch12/aspect_demo.dart';
import 'ch12/distort_demo.dart';
import 'ch12/hexes1_demo.dart';
import 'ch12/hexes2_demo.dart';
import 'ch12/panview1_demo.dart';
import 'ch12/panview2_demo.dart';
import 'ch12/refl_at_demo.dart';
import 'ch12/rot_at_demo.dart';
import 'ch12/rot_rect_demo.dart';
import 'ch12/scale_at_demo.dart';
import 'ch12/show_2d_demo.dart';
import 'ch12/styles_2d_demo.dart';
import 'ch12/vb_draw_demo.dart';
import 'ch12/viewport_demo.dart';
import 'ch13/axon_demo.dart';
import 'ch13/clip_demo.dart';
import 'ch13/distort_demo.dart' as ch13_distort;
import 'ch13/oblique_demo.dart';
import 'ch13/orth_demo.dart';
import 'ch13/platonic_demo.dart';
import 'ch13/reflect_demo.dart' as ch13_reflect;
import 'ch13/rot_order_demo.dart';
import 'ch13/rotate_3d_demo.dart';
import 'ch13/shapes_demo.dart';
import 'ch13/up_demo.dart';
import 'ch14/altitude_demo.dart';
import 'ch14/bezier_demo.dart';
import 'ch14/bspline_demo.dart';
import 'ch14/bspline2_demo.dart';
import 'ch14/extrude_demo.dart';
import 'ch14/fractal_demo.dart' as ch14_fractal;
import 'ch14/hi_lo_demo.dart';
import 'ch14/rotate_demo.dart' as ch14_rotate;
import 'ch14/surface1_demo.dart';
import 'ch14/surface2_demo.dart';
import 'ch14/surface3_demo.dart';
import 'ch14/surface4_demo.dart';
import 'ch14/trans_demo.dart' as ch14_trans;
import 'ch14/valley_demo.dart';
import 'ch14/z_order_demo.dart';
import 'ch15/backface_demo.dart';
import 'ch15/depth1_demo.dart';
import 'ch15/depth2_demo.dart';
import 'ch15/rotate_demo.dart' as ch15_rotate;
import 'ch15/trans_demo.dart' as ch15_trans;
import 'ch15/trans2_demo.dart';
import 'ch16/gouraud_demo.dart';
import 'ch16/gz_order_demo.dart';
import 'ch16/light1_demo.dart';
import 'ch16/light2_demo.dart';
import 'ch16/light3_demo.dart';
import 'ch16/light4_demo.dart';
import 'ch16/phong_demo.dart';
import 'ch16/pz_order_demo.dart';
import 'ch17/show_frames_demo.dart';
import 'ch17/transmit_demo.dart';
import 'ch17/vb_ray_demo.dart';
import 'ch18/animated_demo.dart';
import 'ch18/fold_demo.dart';
import 'ch18/parallel_demo.dart';
import 'ch18/persp_demo.dart';
import 'ch18/temporal_demo.dart';
import 'ch19/distance_demo.dart';
import 'ch19/solids_demo.dart';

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
        title: 'Fish Eye / Pinch',
        subtitle: 'Radial fisheye/pinch warp centred at a tapped point with bilinear interpolation',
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
        subtitle: 'Upscales centre crops with nearest-neighbour vs bilinear interpolation toggle',
        builder: (_) => const StretchDemo(),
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
  DemoChapter(
    title: 'Chapter 8: Animation',
    demos: [
      Demo(
        title: 'Bounce (Bitmap Bytes)',
        subtitle: 'Timer-driven bouncing balls with synchronous bitmap background cache',
        builder: (_) => const Bounce1bDemo(),
      ),
      Demo(
        title: 'Bounce (Full Redraw)',
        subtitle: 'Timer-driven bouncing balls clearing and redrawing every frame',
        builder: (_) => const Bounce1Demo(),
      ),
      Demo(
        title: 'Bounce (Sprite Restore)',
        subtitle: 'Ticker-driven bouncing balls with adjustable count and frame rate',
        builder: (_) => const Bounce2Demo(),
      ),
      Demo(
        title: 'Bounce (Cached BG)',
        subtitle: 'Bouncing balls over a pre-rendered background image (BitBlt equivalent)',
        builder: (_) => const Bounce2bDemo(),
      ),
      Demo(
        title: 'Play Bits',
        subtitle: 'Pre-rendered bitmap frame animation with three playback modes',
        builder: (_) => const PlayBitsDemo(),
      ),
      Demo(
        title: 'Play Fast',
        subtitle: 'Pre-rendered frame playback measuring maximum FPS throughput',
        builder: (_) => const PlayFastDemo(),
      ),
      Demo(
        title: 'Play File',
        subtitle: 'Pre-loaded frame sequence with rotating gradient and three playback modes',
        builder: (_) => const PlayFileDemo(),
      ),
      Demo(
        title: 'Play Timer',
        subtitle: 'Timer-driven animation with live-adjustable speed and rotating polygon trail',
        builder: (_) => const PlayTmrDemo(),
      ),
      Demo(
        title: 'Play Wait',
        subtitle: 'Frame-by-frame animation with FPS control and playback modes',
        builder: (_) => const PlayWaitDemo(),
      ),
      Demo(
        title: 'Stock Ticker',
        subtitle: 'Animated bar chart of 10 random-walk stocks over 100 frames',
        builder: (_) => const Stocks1Demo(),
      ),
      Demo(
        title: 'Scrolling Stocks (Timer)',
        subtitle: 'Scrolling stock ticker using Timer.periodic for frame pacing',
        builder: (_) => const Stocks2Demo(),
      ),
      Demo(
        title: 'Scrolling Stocks (Ticker)',
        subtitle: 'Scrolling stock ticker using Ticker for frame pacing',
        builder: (_) => const Stocks2bDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 9: Image Transitions',
    demos: [
      Demo(
        title: 'Cannon',
        subtitle: 'Projectile motion with adjustable angle, speed, and house target',
        builder: (_) => const CannonDemo(),
      ),
      Demo(
        title: 'Dissolve',
        subtitle: 'Cross-fade dissolve between two images via per-pixel linear interpolation',
        builder: (_) => const DissolveDemo(),
      ),
      Demo(
        title: 'Fade',
        subtitle: 'Fade an image to black over configurable frames with animated playback',
        builder: (_) => const FadeDemo(),
      ),
      Demo(
        title: 'Icon Anim',
        subtitle: 'Three timer-driven icon animations: rotating ring, flickering flame, traffic signal',
        builder: (_) => const IconAnimDemo(),
      ),
      Demo(
        title: 'Morph',
        subtitle: 'Grid-based image morphing with draggable control points and bilinear interpolation',
        builder: (_) => const MorphDemo(),
      ),
      Demo(
        title: 'Planets',
        subtitle: 'Gravitational N-body orbital simulation with preset configurations',
        builder: (_) => const PlanetsDemo(),
      ),
      Demo(
        title: 'Quad Map',
        subtitle: 'Bilinear parametric coordinate mapping between three quadrilaterals',
        builder: (_) => const QuadMapDemo(),
      ),
      Demo(
        title: 'Robot',
        subtitle: 'Stick-figure robot with draggable joints and keyframe animation',
        builder: (_) => const RobotDemo(),
      ),
      Demo(
        title: 'Sprites',
        subtitle: 'Bouncing circles, rectangles, and triangles with adjustable count and FPS',
        builder: (_) => const SpritesDemo(),
      ),
      Demo(
        title: 'Tween Endpoints',
        subtitle: 'Polyline endpoint interpolation between keyframes with playback',
        builder: (_) => const TweenEndDemo(),
      ),
      Demo(
        title: 'Tween Robot',
        subtitle: 'Robot joint-angle tweening between keyframes with wrap-around interpolation',
        builder: (_) => const TweenRobDemo(),
      ),
      Demo(
        title: 'Tween Smooth',
        subtitle: 'Smooth cubic Hermite interpolation between polyline keyframes',
        builder: (_) => const TweenSmoDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 10: Fractals & Recursion',
    demos: [
      Demo(
        title: 'Binary Tree',
        subtitle: 'Recursive fractal tree with adjustable depth and branching angle',
        builder: (_) => const BinTreeDemo(),
      ),
      Demo(
        title: 'Binary Tree 2',
        subtitle: 'Fractal tree with length scale, angle spread, and optional tapering',
        builder: (_) => const BinTree2Demo(),
      ),
      Demo(
        title: 'Chaos Game',
        subtitle: 'Iterative fractal generation with preset anchor configurations',
        builder: (_) => const ChaosDemo(),
      ),
      Demo(
        title: 'Koch Snowflake',
        subtitle: 'Koch curve fractal with adjustable depth and generator angle',
        builder: (_) => const FlakeDemo(),
      ),
      Demo(
        title: 'Fractal Curves',
        subtitle: 'Koch snowflake and Gosper curve from preset initiator/generator definitions',
        builder: (_) => const Flake2Demo(),
      ),
      Demo(
        title: 'Snowflake Animation 1',
        subtitle: 'Animated Koch snowflake growing through depth levels',
        builder: (_) => const FlakeAn1Demo(),
      ),
      Demo(
        title: 'Snowflake Animation 2',
        subtitle: 'Koch snowflake morphing from triangle to fractal at target angle',
        builder: (_) => const FlakeAn2Demo(),
      ),
      Demo(
        title: 'Hilbert Curve',
        subtitle: 'Recursive space-filling curve with adjustable depth',
        builder: (_) => const HilbertDemo(),
      ),
      Demo(
        title: 'Julia Set',
        subtitle: 'Interactive Julia/Mandelbrot fractal viewer with zoom and color palette',
        builder: (_) => const JuliaDemo(),
      ),
      Demo(
        title: 'Mandelbrot Set',
        subtitle: 'Mandelbrot fractal viewer with rubber-band zoom and color palette',
        builder: (_) => const MandDemo(),
      ),
      Demo(
        title: 'Peano Curve',
        subtitle: 'Recursive Peano space-filling curve with adjustable depth',
        builder: (_) => const PeanoDemo(),
      ),
      Demo(
        title: 'Pickover Attractor',
        subtitle: '3D dynamical system projected onto 2D with adjustable parameters',
        builder: (_) => const PickoverDemo(),
      ),
      Demo(
        title: 'Random Tree',
        subtitle: 'Randomized fractal tree with jitter, tapering, and bend controls',
        builder: (_) => const RndTreeDemo(),
      ),
      Demo(
        title: 'Sierpinski Curve',
        subtitle: 'Recursive Sierpinski space-filling curve with adjustable depth',
        builder: (_) => const SierpDemo(),
      ),
      Demo(
        title: 'Sierpinski Carpet',
        subtitle: 'Recursive square subdivision with centre removal at each depth',
        builder: (_) => const SierpBoxDemo(),
      ),
      Demo(
        title: 'Sierpinski Gasket',
        subtitle: 'Triangle fractal by recursive centre-triangle erasure',
        builder: (_) => const SierpGDemo(),
      ),
      Demo(
        title: 'Sierpinski Gasket Curve',
        subtitle: 'Recursive curve tracing the Sierpinski triangle outline',
        builder: (_) => const SierpG2Demo(),
      ),
      Demo(
        title: 'Tile Patterns',
        subtitle: 'Procedural tile patterns repeated in a grid',
        builder: (_) => const TileDemo(),
      ),
      Demo(
        title: 'Hexagonal Tiles',
        subtitle: 'Six interlocking hexagonal and diamond tiling patterns',
        builder: (_) => const TileHexDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 11: Parametric Curves',
    demos: [
      Demo(
        title: 'B-Spline',
        subtitle: 'Interactive B-spline curve with draggable control points and adjustable order',
        builder: (_) => const BSplineDemo(),
      ),
      Demo(
        title: 'B-Spline (Periodic)',
        subtitle: 'Periodic uniform B-spline with Cox-de Boor evaluation and knot markers',
        builder: (_) => const BSpline2Demo(),
      ),
      Demo(
        title: 'Lissajous',
        subtitle: 'Lissajous (Bowditch) curve with adjustable frequencies and dashed axes',
        builder: (_) => const BditchDemo(),
      ),
      Demo(
        title: 'Lissajous (Scaled)',
        subtitle: 'Lissajous curve with independent X/Y scaling and rotation',
        builder: (_) => const Bditch2Demo(),
      ),
      Demo(
        title: 'Bezier',
        subtitle: 'Interactive cubic Bezier curve with draggable control points',
        builder: (_) => const BezierDemo(),
      ),
      Demo(
        title: 'Bezier (N-point)',
        subtitle: 'General Bernstein Bezier curve with click-to-place control points',
        builder: (_) => const Bezier2Demo(),
      ),
      Demo(
        title: 'Circle (Parametric)',
        subtitle: 'Parametric circle with adjustable t range and step size',
        builder: (_) => const Circle1Demo(),
      ),
      Demo(
        title: 'Circle (Scaled)',
        subtitle: 'Parametric circle with independent X/Y scaling',
        builder: (_) => const Circle2Demo(),
      ),
      Demo(
        title: 'Circle (Rotated)',
        subtitle: 'Parametric circle with X/Y scaling and rotation angle',
        builder: (_) => const Circle3Demo(),
      ),
      Demo(
        title: 'Cycloid',
        subtitle: 'Parametric epicycloid curve with adjustable t range and step size',
        builder: (_) => const CycloidDemo(),
      ),
      Demo(
        title: 'Cycloid (Scaled)',
        subtitle: 'Parametric epitrochoid with scaling and rotation controls',
        builder: (_) => const Cycloid2Demo(),
      ),
      Demo(
        title: 'Hermite',
        subtitle: 'Interactive cubic Hermite curve with draggable endpoints and tangent sliders',
        builder: (_) => const HermiteDemo(),
      ),
      Demo(
        title: 'Least Squares (Linear)',
        subtitle: 'Click to place points and fit a best-fit line via linear regression',
        builder: (_) => const LeastSqDemo(),
      ),
      Demo(
        title: 'Least Squares (Quadratic)',
        subtitle: 'Click to place points and fit a best-fit parabola',
        builder: (_) => const LeastSq2Demo(),
      ),
      Demo(
        title: 'Least Squares (Polynomial)',
        subtitle: 'Polynomial curve fitting with adjustable degree via Gaussian elimination',
        builder: (_) => const LeastSq3Demo(),
      ),
      Demo(
        title: 'Spiral',
        subtitle: 'Parametric spiral curve with adjustable t range and step size',
        builder: (_) => const SpiralDemo(),
      ),
      Demo(
        title: 'Spiral (Scaled)',
        subtitle: 'Scaled and rotated parametric spiral with auto-fit',
        builder: (_) => const Spiral2Demo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 12: 2D Transformations',
    demos: [
      Demo(
        title: 'Aspect Ratio',
        subtitle: 'Rubber-band rectangles constrained to a configurable aspect ratio',
        builder: (_) => const AspectDemo(),
      ),
      Demo(
        title: 'Distort',
        subtitle: 'Grid distortion with wave, twist, and fish-eye transforms',
        builder: (_) => const DistortDemo(),
      ),
      Demo(
        title: 'Hexagonal Grid',
        subtitle: 'Pan and zoom over 2500 hexagons with tap-to-highlight',
        builder: (_) => const Hexes1Demo(),
      ),
      Demo(
        title: 'Hexagonal Grid (Quadtree)',
        subtitle: 'Quadtree-accelerated hexagon rendering with spatial culling',
        builder: (_) => const Hexes2Demo(),
      ),
      Demo(
        title: 'Pan & View',
        subtitle: 'Pannable zoomable viewport with smiley face and grid overlay',
        builder: (_) => const Panview1Demo(),
      ),
      Demo(
        title: 'Pan & View (Rubber Band)',
        subtitle: 'Pan/zoom with rubber-band selection and scroll bars',
        builder: (_) => const Panview2Demo(),
      ),
      Demo(
        title: 'Reflect At',
        subtitle: 'Reflect a shape across an arbitrary line',
        builder: (_) => const ReflAtDemo(),
      ),
      Demo(
        title: 'Rotate At',
        subtitle: 'Rotate a shape around an arbitrary point with angle slider',
        builder: (_) => const RotAtDemo(),
      ),
      Demo(
        title: 'Rotated Rectangles',
        subtitle: 'Rubber-band rectangles drawn at a configurable rotation angle',
        builder: (_) => const RotRectDemo(),
      ),
      Demo(
        title: 'Scale At',
        subtitle: 'Scale a shape around its centre point with preset magnifications',
        builder: (_) => const ScaleAtDemo(),
      ),
      Demo(
        title: 'Show 2D',
        subtitle: 'Scene graph viewer parsing VB6 2D object format with fill patterns',
        builder: (_) => const Show2dDemo(),
      ),
      Demo(
        title: 'Styles 2D',
        subtitle: 'Interactive drawing with stroke, fill, undo/redo, and shape tools',
        builder: (_) => const Styles2dDemo(),
      ),
      Demo(
        title: 'VB Draw',
        subtitle: 'Full vector drawing app with selection, z-ordering, and undo/redo',
        builder: (_) => const VbDrawDemo(),
      ),
      Demo(
        title: 'Viewport',
        subtitle: 'World-to-viewport coordinate mapping with adjustable scale',
        builder: (_) => const ViewportDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 13: 3D Transformations',
    demos: [
      Demo(
        title: 'Axonometric',
        subtitle: 'Step-by-step axonometric orthographic projection pipeline',
        builder: (_) => const AxonDemo(),
      ),
      Demo(
        title: 'Clipping',
        subtitle: 'Perspective projection with z-clipping to remove behind-camera geometry',
        builder: (_) => const ClipDemo(),
      ),
      Demo(
        title: '3D Distort',
        subtitle: 'Wireframe grid with wave, sine, and twist distortions in 3D',
        builder: (_) => const ch13_distort.DistortDemo(),
      ),
      Demo(
        title: 'Oblique Projections',
        subtitle: 'Orthographic, cavalier, and cabinet projections side by side',
        builder: (_) => const ObliqueDemo(),
      ),
      Demo(
        title: 'Orthographic',
        subtitle: 'Top, side, front orthographic views vs perspective projection',
        builder: (_) => const OrthDemo(),
      ),
      Demo(
        title: 'Platonic Solids',
        subtitle: 'Wireframe tetrahedron, cube, octahedron, dodecahedron, icosahedron',
        builder: (_) => const PlatonicDemo(),
      ),
      Demo(
        title: '3D Reflect',
        subtitle: 'Step-by-step reflection of a 3D object across an arbitrary plane',
        builder: (_) => const ch13_reflect.ReflectDemo(),
      ),
      Demo(
        title: 'Rotation Order',
        subtitle: 'Three methods of rotating a point onto the Z axis compared',
        builder: (_) => const RotOrderDemo(),
      ),
      Demo(
        title: '3D Rotate',
        subtitle: 'Step-by-step rotation of a cube around an arbitrary 3D line',
        builder: (_) => const Rotate3dDemo(),
      ),
      Demo(
        title: '3D Shapes',
        subtitle: '13 wireframe solids and parametric surfaces with perspective projection',
        builder: (_) => const ShapesDemo(),
      ),
      Demo(
        title: 'Up Vector',
        subtitle: 'Step-by-step perspective projection pipeline with configurable UP vector',
        builder: (_) => const UpDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 14: 3D Surfaces',
    demos: [
      Demo(
        title: 'Altitude Map',
        subtitle: 'Fractal terrain with elevation-based coloring and hidden surface removal',
        builder: (_) => const AltitudeDemo(),
      ),
      Demo(
        title: 'Bezier Surface',
        subtitle: '3D Bezier surface with draggable control grid and nine preset shapes',
        builder: (_) => const BezierSurfaceDemo(),
      ),
      Demo(
        title: 'B-Spline Surface',
        subtitle: 'Clamped B-spline surface with nine preset shapes and control grid',
        builder: (_) => const BsplineDemo(),
      ),
      Demo(
        title: 'B-Spline Surface (Interactive)',
        subtitle: 'Interactive B-spline surface editor with orthographic side-view panels',
        builder: (_) => const Bspline2SurfaceDemo(),
      ),
      Demo(
        title: 'Extrude',
        subtitle: '3D extrusion of 2D cross-sections along configurable 3D paths',
        builder: (_) => const ExtrudeDemo(),
      ),
      Demo(
        title: 'Fractal Terrain',
        subtitle: 'Midpoint displacement fractal landscape with hidden surface removal',
        builder: (_) => const ch14_fractal.FractalDemo(),
      ),
      Demo(
        title: 'Hi-Lo Removal',
        subtitle: 'Surface rendering with column-based hidden line removal algorithm',
        builder: (_) => const HiLoDemo(),
      ),
      Demo(
        title: 'Surface of Revolution',
        subtitle: '14 profile curves rotated around Y axis to form 3D solids',
        builder: (_) => const ch14_rotate.RotateDemo(),
      ),
      Demo(
        title: 'Surface 1 (Wireframe)',
        subtitle: '14 mathematical surfaces as wireframe grids with perspective projection',
        builder: (_) => const Surface1Demo(),
      ),
      Demo(
        title: 'Surface 2 (Wireframe Alt)',
        subtitle: '14 surfaces with alternative wireframe rendering and zoom controls',
        builder: (_) => const Surface2Demo(),
      ),
      Demo(
        title: 'Surface 3 (Sparse Grid)',
        subtitle: 'Surfaces from scattered random samples with nearest-neighbour interpolation',
        builder: (_) => const Surface3Demo(),
      ),
      Demo(
        title: 'Surface 4 (Scattered Data)',
        subtitle: 'Surfaces from scattered data with inverse-distance weighted interpolation',
        builder: (_) => const Surface4Demo(),
      ),
      Demo(
        title: 'Sweep Transform',
        subtitle: '2D profiles swept through 3D transformations to create surfaces',
        builder: (_) => const ch14_trans.TransDemo(),
      ),
      Demo(
        title: 'Valley',
        subtitle: 'Fractal valley terrain with river, elevation coloring, and hidden surfaces',
        builder: (_) => const ValleyDemo(),
      ),
      Demo(
        title: 'Z-Order Removal',
        subtitle: 'Surfaces with back-to-front z-order hidden surface removal',
        builder: (_) => const ZOrderDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 15: Hidden Surface Removal',
    demos: [
      Demo(
        title: 'Backface Culling',
        subtitle: 'Toggle backface removal on 3D solids with drag rotation',
        builder: (_) => const BackfaceDemo(),
      ),
      Demo(
        title: 'Depth Sort',
        subtitle: 'Painter\'s algorithm depth sorting for Platonic solids',
        builder: (_) => const Depth1Demo(),
      ),
      Demo(
        title: 'Depth Sort (Stellate)',
        subtitle: 'Stellate polyhedra with depth-sorted filled faces',
        builder: (_) => const Depth2Demo(),
      ),
      Demo(
        title: 'Surface of Revolution',
        subtitle: 'Solid surfaces of revolution with backface culling and depth sorting',
        builder: (_) => const ch15_rotate.Ch15RotateDemo(),
      ),
      Demo(
        title: 'Sweep (Triangles)',
        subtitle: 'Swept surfaces with triangulated faces and hidden surface removal',
        builder: (_) => const ch15_trans.Ch15TransDemo(),
      ),
      Demo(
        title: 'Sweep (Quads)',
        subtitle: 'Swept surfaces with quad faces, backface culling, and depth sorting',
        builder: (_) => const Trans2Demo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 16: Lighting & Shading',
    demos: [
      Demo(
        title: 'Gouraud Shading',
        subtitle: 'Smooth Gouraud-shaded sphere with multiple colored lights',
        builder: (_) => const GouraudDemo(),
      ),
      Demo(
        title: 'Gouraud Z-Order',
        subtitle: 'Gouraud-shaded mathematical surfaces with colored lights',
        builder: (_) => const GzOrderDemo(),
      ),
      Demo(
        title: 'Diffuse Lighting',
        subtitle: 'Platonic solids with Lambert diffuse shading and colored lights',
        builder: (_) => const Light1Demo(),
      ),
      Demo(
        title: 'Diffuse + Ambient',
        subtitle: 'Solids with diffuse and ambient lighting from colored sources',
        builder: (_) => const Light2Demo(),
      ),
      Demo(
        title: 'Diffuse + Ambient (Extended)',
        subtitle: 'Extended diffuse/ambient lighting with more solid presets',
        builder: (_) => const Light3Demo(),
      ),
      Demo(
        title: 'Phong Lighting',
        subtitle: 'Full Phong model with diffuse, specular, and ambient on solids',
        builder: (_) => const Light4Demo(),
      ),
      Demo(
        title: 'Phong Shading',
        subtitle: 'Per-pixel Phong shading on a tessellated sphere',
        builder: (_) => const PhongDemo(),
      ),
      Demo(
        title: 'Phong Z-Order',
        subtitle: 'Phong-lit mathematical surfaces with z-order hidden surface removal',
        builder: (_) => const PzOrderDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 17: Ray Tracing',
    demos: [
      Demo(
        title: 'Frame Player',
        subtitle: 'Timer-driven animation of procedurally generated 3D scene frames',
        builder: (_) => const ShowFramesDemo(),
      ),
      Demo(
        title: 'Snell\'s Law',
        subtitle: 'Interactive refraction visualization with adjustable refractive indices',
        builder: (_) => const TransmitDemo(),
      ),
      Demo(
        title: 'Ray Tracer',
        subtitle: 'Phong-lit ray tracer with reflections, shadows, and multiple scenes',
        builder: (_) => const VbRayDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 18: 4D Graphics',
    demos: [
      Demo(
        title: 'Animated Hypercube',
        subtitle: 'Animated 4D tesseract with rotating pre/post transformations',
        builder: (_) => const AnimatedDemo(),
      ),
      Demo(
        title: 'Hypercube Fold',
        subtitle: 'Animated folding of 8 cubes into a 4D tesseract',
        builder: (_) => const FoldDemo(),
      ),
      Demo(
        title: 'Parallel Projection',
        subtitle: '4D hypercube with parallel (orthographic) projection and 6 rotation planes',
        builder: (_) => const ParallelDemo(),
      ),
      Demo(
        title: 'Perspective Projection',
        subtitle: '4D hypercube with perspective projection along W axis',
        builder: (_) => const PerspDemo(),
      ),
      Demo(
        title: 'Temporal Surface',
        subtitle: 'Animated 3D surface with time-varying height function',
        builder: (_) => const TemporalDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Chapter 19: CSG & Distance',
    demos: [
      Demo(
        title: '3D Distance Calculator',
        subtitle: 'Point-to-point, point-to-line, point-to-plane, and line-to-line distances',
        builder: (_) => const DistanceDemo(),
      ),
      Demo(
        title: 'Platonic Solids',
        subtitle: 'Five Platonic solids with edge-length and vertex-distance verification',
        builder: (_) => const SolidsDemo(),
      ),
    ],
  ),
  DemoChapter(
    title: 'Toolkit',
    demos: [
      Demo(
        title: 'Animation Widgets',
        subtitle: 'FadingSwitcher, SlidingUnveiler, IlluminatingUnveiler, Blender',
        builder: (_) => const AnimationWidgetsDemo(),
      ),
      Demo(
        title: 'Animation Scheduler',
        subtitle: 'Sequential segments with run, flush, and dispose control',
        builder: (_) => const AnimationSchedulerDemo(),
      ),
      Demo(
        title: 'Widget Utils',
        subtitle: 'zeroWidget, maybeWrapInInkWell, maybeColorFilter',
        builder: (_) => const WidgetUtilsDemo(),
      ),
    ],
  ),
];
