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

/// Replicates vb_reference/Ch7/Filter.frm — demonstrates convolution kernel
/// filtering, rank filters, and morphological operations on a generated image.
class FilterDemo extends StatefulWidget {
  static const _imageSize = 200.0;

  const FilterDemo({super.key});

  @override
  State<FilterDemo> createState() => _FilterDemoState();
}

class _FilterDemoState extends State<FilterDemo> {
  ui.Image? _sourceImage;
  ui.Image? _resultImage;
  Uint8List? _sourcePixels;
  int _selectedIdx = 0;
  List<List<double>>? _customKernel;
  _FilterSourceKind _customSourceKind = _FilterSourceKind.defaultSource;

  @override
  void initState() {
    super.initState();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    _resultImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: _buildAppBar(context), body: _buildBody());

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 7: Image Processing - Filter'),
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
          selectedIndex: _selectedIdx,
          onChanged: _onFilterChanged,
        ),
        if (filterEntries[_selectedIdx].isCustom) ...[
          const SizedBox(height: 12),
          _buildCustomSourcePicker(),
        ],
        const SizedBox(height: 12),
        _buildContentRow(),
      ],
    ),
  );

  Widget _buildContentRow() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildImagesRow(),
        if (!_usesRankSource(filterEntries[_selectedIdx])) ...[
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
        size: FilterDemo._imageSize,
      ),
      const SizedBox(width: 16),
      LabeledImageBox(
        label: filterEntries[_selectedIdx].label,
        image: _resultImage,
        size: FilterDemo._imageSize,
      ),
    ],
  );

  Widget _buildKernelDisplay() => KernelDisplay(
    entry: filterEntries[_selectedIdx],
    customKernel: _customKernel,
    onKernelChanged: (kernel) {
      setState(() => _customKernel = kernel);
      _applyFilter();
    },
  );

  Widget _buildCustomSourcePicker() => CompactRadioGroup<_FilterSourceKind>(
    label: 'Source Image',
    value: _customSourceKind,
    items: _FilterSourceKind.values,
    nameOf: _sourceKindLabel,
    onChanged: _onCustomSourceChanged,
  );

  void _onFilterChanged(int? idx) {
    if (idx == null) return;
    final shouldRegenerate =
        _sourceKindFor(filterEntries[idx]) !=
        _sourceKindFor(filterEntries[_selectedIdx]);
    setState(() => _selectedIdx = idx);
    if (shouldRegenerate) {
      _regenerate();
      return;
    }
    _applyFilter();
  }

  void _onCustomSourceChanged(_FilterSourceKind sourceKind) {
    if (sourceKind == _customSourceKind) return;
    setState(() => _customSourceKind = sourceKind);
    _regenerate();
  }

  void _regenerate() {
    _sourceImage?.dispose();
    _resultImage?.dispose();
    setState(() {
      _sourceImage = null;
      _resultImage = null;
      _sourcePixels = null;
    });
    _generateSourceImage();
  }

  Future<void> _generateSourceImage() async {
    final image = switch (_sourceKindFor(filterEntries[_selectedIdx])) {
      _FilterSourceKind.rank => await generateRankFilterSourceImage(
        size: FilterDemo._imageSize,
      ),
      _FilterSourceKind.morphology => await generateMorphologySourceImage(
        size: FilterDemo._imageSize,
      ),
      _FilterSourceKind.defaultSource => await generateRandomShapesImage(
        size: FilterDemo._imageSize,
      ),
    };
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

    _applyFilter();
  }

  Future<void> _applyFilter() async {
    if (_sourcePixels == null || _sourceImage == null) return;
    final entry = filterEntries[_selectedIdx];
    if (entry.isHeader) return;

    final w = _sourceImage!.width;
    final h = _sourceImage!.height;
    final result = entry.isCustom
        ? (_customKernel != null
            ? applyKernel(_sourcePixels!, w, h, _customKernel!)
            : _sourcePixels!)
        : entry.apply!(_sourcePixels!, w, h);
    final image = await imageFromBytes(result, _sourceImage!.width, _sourceImage!.height);
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _resultImage?.dispose();
      _resultImage = image;
    });
  }

  bool _usesRankSource(FilterEntry entry) => entry.rank != null;

  _FilterSourceKind _sourceKindFor(FilterEntry entry) {
    if (entry.isCustom) return _customSourceKind;
    if (entry.rank != null) return _FilterSourceKind.rank;
    if (entry.label == 'Erosion' || entry.label == 'Dilation') {
      return _FilterSourceKind.morphology;
    }
    return _FilterSourceKind.defaultSource;
  }

  String _sourceKindLabel(_FilterSourceKind sourceKind) => switch (sourceKind) {
    _FilterSourceKind.defaultSource => 'Shapes',
    _FilterSourceKind.rank => 'Rank',
    _FilterSourceKind.morphology => 'Morphology',
  };
}

enum _FilterSourceKind {
  defaultSource,
  rank,
  morphology,
}
