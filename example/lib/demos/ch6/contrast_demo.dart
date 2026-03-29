import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/histogram_chart.dart';
import '../../widgets/slider_control.dart';

enum _ContrastMode { simple, histogram }

/// Replicates vb_reference/Ch6/Contrast.frm — adjusts image contrast using a
/// ColorFilter matrix and displays per-channel (R, G, B) histograms of the
/// source image pixel distribution.
class ContrastDemo extends StatefulWidget {
  static const _sourceImageSize = 200.0;
  static const _shapeCount = 12;
  static const _minShapeRadius = 15.0;
  static const _maxShapeRadius = 45.0;
  static const _labelFontSize = 13.0;
  static const _contrastMidpoint = 127.5;
  static const _sliderMin = -1.0;
  static const _sliderMax = 1.0;
  static const _sliderDivisions = 200;
  static const _percentMultiplier = 100;
  static const _histogramRedColor = Color(0xFFE53935);
  static const _histogramGreenColor = Color(0xFF43A047);
  static const _histogramBlueColor = Color(0xFF1E88E5);
  static const _channelCount = 3;
  static const _brightnessLevels = 256;
  static const _rgbaStride = 4;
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

  ColorFilter get _contrastFilter {
    switch (_mode) {
      case _ContrastMode.simple:
        return _simpleContrastFilter;
      case _ContrastMode.histogram:
        return _histogramContrastFilter;
    }
  }

  ColorFilter get _simpleContrastFilter {
    final scale = 1.0 + _factor;
    final offset = (1.0 - scale) * ContrastDemo._contrastMidpoint;
    return ColorFilter.matrix(<double>[
      scale, 0, 0, 0, offset, //
      0, scale, 0, 0, offset, //
      0, 0, scale, 0, offset, //
      0, 0, 0, 1, 0, //
    ]);
  }

  /// Histogram-based contrast: stretches each channel's [min, max] range
  /// toward [0, 255]. The slider controls how much stretching to apply.
  ColorFilter get _histogramContrastFilter {
    if (_histograms == null) return _simpleContrastFilter;

    final scales = <double>[];
    final offsets = <double>[];

    for (var ch = 0; ch < ContrastDemo._channelCount; ch++) {
      final hist = _histograms![ch];
      var minVal = 0;
      var maxVal = 255;

      // Find the first non-zero bin.
      for (var i = 0; i < ContrastDemo._brightnessLevels; i++) {
        if (hist[i] > 0) {
          minVal = i;
          break;
        }
      }
      // Find the last non-zero bin.
      for (var i = ContrastDemo._brightnessLevels - 1; i >= 0; i--) {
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

      // Interpolate between identity and full stretch based on _factor.
      // _factor goes from -1 to +1; use abs(_factor) for stretch amount,
      // sign for direction (negative = compress, positive = stretch).
      final t = _factor.clamp(0.0, 1.0);
      final fullScale = 255.0 / range;
      final scale = 1.0 + t * (fullScale - 1.0);
      final fullOffset = -minVal * fullScale;
      final offset = t * fullOffset;

      scales.add(scale);
      offsets.add(offset);
    }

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
      _buildLabeledImage('Original', null),
      const SizedBox(width: 16),
      _buildLabeledImage('Adjusted', _contrastFilter),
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

  Widget _buildLabeledImage(String label, ColorFilter? filter) => Column(
    children: [
      _buildLabel(label),
      const SizedBox(height: 4),
      _buildImageBox(filter),
    ],
  );

  Widget _buildImageBox(ColorFilter? filter) {
    final imageWidget = SizedBox(
      width: ContrastDemo._sourceImageSize,
      height: ContrastDemo._sourceImageSize,
      child: _sourceImage != null
          ? RawImage(image: _sourceImage, fit: BoxFit.contain)
          : const SizedBox.shrink(),
    );

    if (filter == null) return imageWidget;

    return ColorFiltered(colorFilter: filter, child: imageWidget);
  }

  Widget _buildSlider() {
    final isHistogram = _mode == _ContrastMode.histogram;
    final min = isHistogram ? 0.0 : ContrastDemo._sliderMin;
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
    padding: const EdgeInsets.symmetric(horizontal: 24),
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

  /// Computes adjusted histograms by applying the current contrast
  /// transform to each bin index mathematically.
  List<List<int>> _computeAdjustedHistograms() {
    if (_histograms == null) return [];

    // Extract per-channel scale and offset from the current filter's matrix.
    // This works for both simple and histogram modes.
    final List<double> scales;
    final List<double> offsets;

    if (_mode == _ContrastMode.simple) {
      final scale = 1.0 + _factor;
      final offset = (1.0 - scale) * ContrastDemo._contrastMidpoint;
      scales = [scale, scale, scale];
      offsets = [offset, offset, offset];
    } else {
      // Recompute the histogram filter's per-channel values.
      scales = [];
      offsets = [];
      for (var ch = 0; ch < ContrastDemo._channelCount; ch++) {
        final hist = _histograms![ch];
        var minVal = 0;
        var maxVal = 255;
        for (var i = 0; i < ContrastDemo._brightnessLevels; i++) {
          if (hist[i] > 0) {
            minVal = i;
            break;
          }
        }
        for (var i = ContrastDemo._brightnessLevels - 1; i >= 0; i--) {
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
        final t = _factor.clamp(0.0, 1.0);
        final fullScale = 255.0 / range;
        final scale = 1.0 + t * (fullScale - 1.0);
        final fullOffset = -minVal * fullScale;
        offsets.add(t * fullOffset);
        scales.add(scale);
      }
    }

    final adjusted = List.generate(
      ContrastDemo._channelCount,
      (_) => List.filled(ContrastDemo._brightnessLevels, 0),
    );

    for (var ch = 0; ch < ContrastDemo._channelCount; ch++) {
      for (var i = 0; i < ContrastDemo._brightnessLevels; i++) {
        if (_histograms![ch][i] == 0) continue;
        final newBin = (scales[ch] * i + offsets[ch]).round().clamp(0, 255);
        adjusted[ch][newBin] += _histograms![ch][i];
      }
    }

    return adjusted;
  }

  Widget _buildHistogram(List<int> counts, Color barColor, String label) =>
      Column(
        children: [
          HistogramChart(counts: counts, barColor: barColor),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: ContrastDemo._labelFontSize),
          ),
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
      shapeCount: ContrastDemo._shapeCount,
      minRadius: ContrastDemo._minShapeRadius,
      maxRadius: ContrastDemo._maxShapeRadius,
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
    final byteData = await source.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (byteData == null) return source;

    final bytes = byteData.buffer.asUint8List();
    final result = Uint8List.fromList(bytes);

    for (var i = 0; i < result.length; i += ContrastDemo._rgbaStride) {
      for (var ch = 0; ch < ContrastDemo._channelCount; ch++) {
        result[i + ch] =
            ContrastDemo._lowContrastMin +
            (result[i + ch] * ContrastDemo._lowContrastRange ~/ 255);
      }
      // Alpha unchanged.
    }

    return imageFromBytes(result, source.width, source.height);
  }
}
