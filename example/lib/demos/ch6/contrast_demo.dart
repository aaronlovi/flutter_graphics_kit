import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/histogram_chart.dart';
import '../../widgets/labeled_image_box.dart';
import '../../widgets/slider_control.dart';

enum _ContrastMode { simple, histogram }

/// Replicates vb_reference/Ch6/Contrast.frm — adjusts image contrast using a
/// ColorFilter matrix and displays per-channel (R, G, B) histograms of the
/// source image pixel distribution.
class ContrastDemo extends StatefulWidget {
  static const _sourceImageSize = 200.0;
  static const _labelFontSize = 13.0;
  static const _contrastMidpoint = 127.5;
  static const _sliderMin = -1.0;
  static const _sliderMax = 1.0;
  static const _sliderDivisions = 200;
  static const _percentMultiplier = 100;
  static const _histogramRedColor = Color(0xFFE53935);
  static const _histogramGreenColor = Color(0xFF43A047);
  static const _histogramBlueColor = Color(0xFF1E88E5);
  static const _maxChannelValue = 255.0;
  static const _histogramSliderMin = 0.0;
  static const _sliderLabelInset = 24.0;
  static const _lowContrastMin = 80;
  static const _lowContrastRange = 100;

  const ContrastDemo({super.key});

  @override
  State<ContrastDemo> createState() => _ContrastDemoState();
}

class _ContrastDemoState extends State<ContrastDemo> {
  double _factor = 0.0;
  _ContrastMode _mode = _ContrastMode.simple;
  bool _lowContrast = false;
  ui.Image? _sourceImage;
  List<List<int>>? _histograms;

  /// Per-channel (scales, offsets) for the current mode and factor.
  ///
  /// Simple mode: all channels share one linear scale around the midpoint.
  /// Histogram mode: each channel is independently stretched so its non-zero
  /// bin range maps toward [0, 255]. Falls back to simple if histograms are
  /// not yet available.
  ({List<double> scales, List<double> offsets}) get _scalesAndOffsets {
    if (_mode == _ContrastMode.simple || _histograms == null) {
      final scale = 1.0 + _factor;
      final offset = (1.0 - scale) * ContrastDemo._contrastMidpoint;
      return (scales: [scale, scale, scale], offsets: [offset, offset, offset]);
    }

    final scales = <double>[];
    final offsets = <double>[];
    for (var ch = 0; ch < rgbChannelCount; ch++) {
      final hist = _histograms![ch];
      var minVal = 0;
      var maxVal = channelValueMax;

      // Find the first non-zero bin.
      for (var i = 0; i < channelValueCount; i++) {
        if (hist[i] > 0) {
          minVal = i;
          break;
        }
      }
      // Find the last non-zero bin.
      for (var i = channelValueCount - 1; i >= 0; i--) {
        if (hist[i] > 0) {
          maxVal = i;
          break;
        }
      }

      final range = maxVal - minVal;
      if (range == 0) {
        scales.add(1.0);
        offsets.add(0.0);
        continue;
      }

      // Interpolate between identity (t=0) and full stretch (t=1).
      final t = _factor.clamp(0.0, 1.0);
      final fullScale = ContrastDemo._maxChannelValue / range;
      scales.add(1.0 + t * (fullScale - 1.0));
      offsets.add(t * (-minVal * fullScale));
    }
    return (scales: scales, offsets: offsets);
  }

  ColorFilter get _contrastFilter {
    final (:scales, :offsets) = _scalesAndOffsets;
    return ColorFilter.matrix(<double>[
      scales[0], 0, 0, 0, offsets[0], //
      0, scales[1], 0, 0, offsets[1], //
      0, 0, scales[2], 0, offsets[2], //
      0, 0, 0, 1, 0, //
    ]);
  }

  @override
  void initState() {
    super.initState();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 6: Image Processing - Contrast'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [
      TextButton(
        onPressed: _regenerate,
        child: const Text('Regenerate', style: TextStyle(color: Colors.black)),
      ),
    ],
  );

  Widget _buildBody() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildImagesRow(),
        const SizedBox(height: 16),
        _buildLowContrastToggle(),
        const SizedBox(height: 8),
        _buildModeToggle(),
        const SizedBox(height: 8),
        _buildSlider(),
        const SizedBox(height: 24),
        _buildHistogramsRow(),
      ],
    ),
  );

  Widget _buildImagesRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original',
        image: _sourceImage,
        size: ContrastDemo._sourceImageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: 'Adjusted',
        size: ContrastDemo._sourceImageSize,
        child: ColorFiltered(
          colorFilter: _contrastFilter,
          child: SizedBox(
            width: ContrastDemo._sourceImageSize,
            height: ContrastDemo._sourceImageSize,
            child: _sourceImage != null
                ? RawImage(image: _sourceImage, fit: BoxFit.contain)
                : const SizedBox.shrink(),
          ),
        ),
      ),
    ],
  );

  Widget _buildLowContrastToggle() => GestureDetector(
    onTap: () {
      setState(() => _lowContrast = !_lowContrast);
      _regenerate();
    },
    child: Row(
      children: [
        Checkbox(
          value: _lowContrast,
          onChanged: (v) {
            setState(() => _lowContrast = v!);
            _regenerate();
          },
        ),
        const Text('Low-contrast source (to demonstrate histogram stretching)'),
      ],
    ),
  );

  Widget _buildModeToggle() => CompactRadioGroup<_ContrastMode>(
    label: 'Method',
    value: _mode,
    items: _ContrastMode.values,
    nameOf: (m) => m == _ContrastMode.simple
        ? 'Simple (scale around midpoint)'
        : 'Histogram (stretch min/max to 0-255)',
    onChanged: (v) => setState(() {
      _mode = v;
      _factor = 0.0;
    }),
  );

  Widget _buildSlider() {
    final isHistogram = _mode == _ContrastMode.histogram;
    final min = isHistogram ? ContrastDemo._histogramSliderMin : ContrastDemo._sliderMin;
    final max = ContrastDemo._sliderMax;
    final value = _factor.clamp(min, max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSliderControl(isHistogram, value, min, max),
        if (!isHistogram) _buildSliderLabels(),
      ],
    );
  }

  Widget _buildSliderControl(
    bool isHistogram, double value, double min, double max,
  ) => SliderControl(
    label: isHistogram ? 'Stretch' : 'Contrast',
    value: value,
    min: min,
    max: max,
    divisions: isHistogram
        ? ContrastDemo._percentMultiplier
        : ContrastDemo._sliderDivisions,
    displayValue: '${(value * ContrastDemo._percentMultiplier).round()}%',
    onChanged: (v) => setState(() => _factor = v),
  );

  Widget _buildSliderLabels() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: ContrastDemo._sliderLabelInset),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [_buildLabel('Less'), _buildLabel('More')],
    ),
  );

  Widget _buildHistogramsRow() {
    if (_histograms == null) return const SizedBox.shrink();

    final adjusted = _computeAdjustedHistograms();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHistogramSection('Original Histograms', _histograms!),
        const SizedBox(height: 16),
        _buildHistogramSection('Adjusted Histograms', adjusted),
      ],
    );
  }

  Widget _buildLabel(String text) =>
      Text(text, style: const TextStyle(fontSize: ContrastDemo._labelFontSize));

  Widget _buildHistogramSection(String title, List<List<int>> histograms) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel(title),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildHistogram(
                histograms[0],
                ContrastDemo._histogramRedColor,
                'Red',
              ),
              const SizedBox(width: 12),
              _buildHistogram(
                histograms[1],
                ContrastDemo._histogramGreenColor,
                'Green',
              ),
              const SizedBox(width: 12),
              _buildHistogram(
                histograms[2],
                ContrastDemo._histogramBlueColor,
                'Blue',
              ),
            ],
          ),
        ],
      );

  List<List<int>> _computeAdjustedHistograms() {
    if (_histograms == null) return [];
    final (:scales, :offsets) = _scalesAndOffsets;
    return transformHistograms(_histograms!, scales, offsets);
  }

  Widget _buildHistogram(List<int> counts, Color barColor, String label) =>
      Column(
        children: [
          HistogramChart(counts: counts, barColor: barColor),
          const SizedBox(height: 4),
          _buildLabel(label),
        ],
      );

  void _regenerate() {
    _sourceImage?.dispose();
    _sourceImage = null;
    _histograms = null;
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final fullImage = await generateRandomShapesImage(
      size: ContrastDemo._sourceImageSize,
    );
    if (!mounted) return;

    final ui.Image image;
    if (_lowContrast) {
      image = await _compressRange(fullImage);
      fullImage.dispose();
    } else {
      image = fullImage;
    }

    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) return;

    setState(() {
      _sourceImage = image;
      _histograms = computeRgbHistograms(byteData!.buffer.asUint8List());
    });
  }

  /// Compresses pixel values to a narrow range to simulate a low-contrast image.
  Future<ui.Image> _compressRange(ui.Image source) async {
    final byteData = await source.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) return source;
    final result = remapChannelRange(
      byteData.buffer.asUint8List(),
      ContrastDemo._lowContrastMin,
      ContrastDemo._lowContrastRange,
    );
    return imageFromBytes(result, source.width, source.height);
  }
}
