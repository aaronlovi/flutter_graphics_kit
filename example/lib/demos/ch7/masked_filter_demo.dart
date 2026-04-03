import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/filter_dropdown.dart';
import '../../widgets/kernel_display.dart';
import '../../widgets/labeled_image_box.dart';
import 'filter_entries.dart';
import 'filter_demo_support.dart';

enum _MaskType { circle, invertedCircle, horizontal, vertical, halfAndHalf }

/// Replicates vb_reference/Ch7/MFilter.frm — applies a convolution filter
/// selectively using a greyscale mask. Black mask pixels apply the filter
/// fully; white pixels keep the original; grey values blend proportionally.
class MaskedFilterDemo extends StatefulWidget {
  static const _imageSize = 225.0;

  const MaskedFilterDemo({super.key});

  @override
  State<MaskedFilterDemo> createState() => _MaskedFilterDemoState();
}

class _MaskedFilterDemoState extends State<MaskedFilterDemo> {
  ui.Image? _sourceImage;
  ui.Image? _maskImage;
  ui.Image? _resultImage;
  Uint8List? _sourcePixels;
  Uint8List? _maskPixels;
  int _selectedFilterIdx = 0;
  List<List<double>>? _customKernel;
  _MaskType _maskType = _MaskType.circle;
  FilterDemoSourceKind _customSourceKind = FilterDemoSourceKind.defaultSource;

  @override
  void initState() {
    super.initState();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    _maskImage?.dispose();
    _resultImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Masked Filter'),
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
        FilterDropdown(
          selectedIndex: _selectedFilterIdx,
          onChanged: _onFilterChanged,
        ),
        if (filterEntries[_selectedFilterIdx].isCustom) ...[
          const SizedBox(height: 12),
          _buildCustomSourcePicker(),
        ],
        const SizedBox(height: 12),
        _buildMaskSelector(),
        const SizedBox(height: 12),
        _buildContentRow(),
      ],
    ),
  );

  Widget _buildMaskSelector() => CompactRadioGroup<_MaskType>(
    label: 'Mask',
    value: _maskType,
    items: _MaskType.values,
    nameOf: _maskTypeName,
    onChanged: _onMaskTypeChanged,
  );

  Widget _buildCustomSourcePicker() => CompactRadioGroup<FilterDemoSourceKind>(
    label: 'Source Image',
    value: _customSourceKind,
    items: FilterDemoSourceKind.values,
    nameOf: filterDemoSourceKindLabel,
    onChanged: _onCustomSourceChanged,
  );

  String _maskTypeName(_MaskType m) => switch (m) {
    _MaskType.circle => 'Circle',
    _MaskType.invertedCircle => 'Inv. Circle',
    _MaskType.horizontal => 'Horizontal',
    _MaskType.vertical => 'Vertical',
    _MaskType.halfAndHalf => 'Half & Half',
  };

  Widget _buildContentRow() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildImagesRow(),
        if (shouldShowKernelDisplay(filterEntries[_selectedFilterIdx])) ...[
          const SizedBox(width: 16),
          _buildKernelDisplay(),
        ],
      ],
    ),
  );

  Widget _buildImagesRow() => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LabeledImageBox(
        label: 'Original',
        image: _sourceImage,
        size: MaskedFilterDemo._imageSize,
      ),
      const SizedBox(width: 12),
      LabeledImageBox(
        label: 'Mask',
        image: _maskImage,
        size: MaskedFilterDemo._imageSize,
      ),
      const SizedBox(width: 12),
      LabeledImageBox(
        label: 'Result',
        image: _resultImage,
        size: MaskedFilterDemo._imageSize,
      ),
    ],
  );

  Widget _buildKernelDisplay() => KernelDisplay(
    entry: filterEntries[_selectedFilterIdx],
    customKernel: _customKernel,
    onKernelChanged: (kernel) {
      setState(() => _customKernel = kernel);
      _applyFilter();
    },
  );

  void _onFilterChanged(int? idx) {
    if (idx == null) return;
    final shouldRegenerate =
        _sourceKindFor(filterEntries[idx]) !=
        _sourceKindFor(filterEntries[_selectedFilterIdx]);
    setState(() => _selectedFilterIdx = idx);
    if (shouldRegenerate) {
      _regenerate();
      return;
    }
    _applyFilter();
  }

  void _onMaskTypeChanged(_MaskType m) {
    setState(() => _maskType = m);
    _regenerateMask();
  }

  void _onCustomSourceChanged(FilterDemoSourceKind sourceKind) {
    if (sourceKind == _customSourceKind) return;
    setState(() => _customSourceKind = sourceKind);
    _regenerate();
  }

  void _regenerate() {
    _sourceImage?.dispose();
    _maskImage?.dispose();
    _resultImage?.dispose();
    setState(() {
      _sourceImage = null;
      _maskImage = null;
      _resultImage = null;
      _sourcePixels = null;
      _maskPixels = null;
    });
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = await generateFilterDemoSourceImage(
      _sourceKindFor(filterEntries[_selectedFilterIdx]),
      size: MaskedFilterDemo._imageSize,
    );
    if (!mounted) {
      image.dispose();
      return;
    }

    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _sourceImage?.dispose();
      _sourceImage = image;
      _sourcePixels = byteData!.buffer.asUint8List();
    });

    await _regenerateMask();
  }

  Future<void> _regenerateMask() async {
    if (_sourceImage == null) return;

    final w = _sourceImage!.width;
    final h = _sourceImage!.height;
    final maskPixels = _buildMaskPixels(w, h, _maskType);
    final maskImage = await imageFromBytes(maskPixels, w, h);
    if (!mounted) {
      maskImage.dispose();
      return;
    }

    setState(() {
      _maskImage?.dispose();
      _maskImage = maskImage;
      _maskPixels = maskPixels;
    });

    _applyFilter();
  }

  FilterDemoSourceKind _sourceKindFor(FilterEntry entry) =>
      filterDemoSourceKindForEntry(entry, customSourceKind: _customSourceKind);

  Future<void> _applyFilter() async {
    if (_sourcePixels == null || _maskPixels == null || _sourceImage == null) {
      return;
    }
    final entry = filterEntries[_selectedFilterIdx];
    if (entry.isHeader) return;

    final w = _sourceImage!.width;
    final h = _sourceImage!.height;
    final Uint8List filtered;
    if (entry.isCustom) {
      if (_customKernel == null) return;
      filtered = applyKernel(_sourcePixels!, w, h, _customKernel!);
    } else {
      filtered = entry.apply!(_sourcePixels!, w, h);
    }
    final result = blendWithMask(_sourcePixels!, filtered, _maskPixels!);
    final image = await imageFromBytes(result, w, h);
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _resultImage?.dispose();
      _resultImage = image;
    });
  }

  /// Generates a greyscale RGBA8888 mask buffer.
  /// Black (0) = apply filter fully. White (255) = keep original.
  static Uint8List _buildMaskPixels(int w, int h, _MaskType type) {
    final pixels = Uint8List(w * h * rgbaStride);
    final cx = (w - 1) / 2.0;
    final cy = (h - 1) / 2.0;
    final maxDist = min(cx, cy);

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final grey = _computeGreyValue(x, y, w, h, cx, cy, maxDist, type);
        final i = (y * w + x) * rgbaStride;
        pixels[i] = grey;
        pixels[i + 1] = grey;
        pixels[i + 2] = grey;
        pixels[i + 3] = channelValueMax;
      }
    }
    return pixels;
  }

  static int _computeGreyValue(
    int x,
    int y,
    int w,
    int h,
    double cx,
    double cy,
    double maxDist,
    _MaskType type,
  ) => switch (type) {
    _MaskType.circle =>
      (sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) /
              maxDist *
              channelValueMax)
          .clamp(0, channelValueMax)
          .round(),
    _MaskType.invertedCircle =>
      (channelValueMax -
              sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) /
                  maxDist *
                  channelValueMax)
          .clamp(0, channelValueMax)
          .round(),
    _MaskType.horizontal => (x / (w - 1) * channelValueMax).round(),
    _MaskType.vertical => (y / (h - 1) * channelValueMax).round(),
    _MaskType.halfAndHalf => x < w ~/ 2 ? 0 : channelValueMax,
  };
}
