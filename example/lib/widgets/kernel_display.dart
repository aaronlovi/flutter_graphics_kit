import 'package:flutter/material.dart';

import '../demos/ch7/filter_entries.dart';
import 'compact_radio_group.dart';

/// Displays the kernel matrix or rank summary for a [FilterEntry].
///
/// For built-in filters the grid is read-only. When [entry.isCustom] is true
/// the widget switches to editable mode so the user can define a custom NxN
/// kernel and apply it.
class KernelDisplay extends StatefulWidget {
  static const _titleFontSize = 13.0;
  static const _valueFontSize = 13.0;
  static const _summaryFontSize = 13.0;
  static const _rankCellSize = 34.0;
  static const _editCellWidth = 54.0;
  static const _editCellFontSize = 12.0;
  static const _editCellContentPadding = EdgeInsets.symmetric(
    horizontal: 4,
    vertical: 6,
  );
  static const _editCellSpacing = 4.0;
  static const _readCellPadding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 6,
  );
  static const _borderColor = Color(0xFFCCCCCC);
  static const _positiveColor = Color(0xFF1565C0);
  static const _negativeColor = Color(0xFFC62828);
  static const _zeroColor = Colors.black38;
  static const _sizes = [3, 5, 7];

  final FilterEntry entry;
  final List<List<double>>? customKernel;
  final ValueChanged<List<List<double>>>? onKernelChanged;

  const KernelDisplay({
    super.key,
    required this.entry,
    this.customKernel,
    this.onKernelChanged,
  });

  @override
  State<KernelDisplay> createState() => _KernelDisplayState();
}

class _KernelDisplayState extends State<KernelDisplay> {
  int _customSize = 3;
  List<List<TextEditingController>>? _controllers;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.entry.isCustom) _enterCustomMode();
  }

  @override
  void didUpdateWidget(KernelDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entry.isCustom && !oldWidget.entry.isCustom) {
      _enterCustomMode();
    } else if (!widget.entry.isCustom && oldWidget.entry.isCustom) {
      _disposeControllers();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _enterCustomMode() {
    _customSize = widget.customKernel?.length ?? 3;
    _initControllers(widget.customKernel);
  }

  void _initControllers(List<List<double>>? initial) {
    final center = _customSize ~/ 2;
    _controllers = List.generate(
      _customSize,
      (i) => List.generate(_customSize, (j) {
        final value =
            (initial != null && i < initial.length && j < initial[i].length)
            ? initial[i][j]
            : (i == center && j == center ? 1.0 : 0.0);
        return TextEditingController(text: _formatEditValue(value));
      }),
    );
  }

  void _disposeControllers() {
    final controllers = _controllers;
    if (controllers == null) return;
    for (final row in controllers) {
      for (final controller in row) {
        controller.dispose();
      }
    }
    _controllers = null;
  }

  void _onSizeChanged(int size) {
    _disposeControllers();
    setState(() {
      _customSize = size;
      _initControllers(null);
      _error = null;
    });
  }

  void _onApply() {
    final kernel = _parseKernel();
    if (kernel == null) {
      setState(() => _error = 'All values must be valid numbers.');
      return;
    }
    setState(() => _error = null);
    widget.onKernelChanged?.call(kernel);
  }

  void _onResetToIdentity() {
    _disposeControllers();
    setState(() {
      _customSize = 3;
      _initControllers(const [
        [0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        [0.0, 0.0, 0.0],
      ]);
      _error = null;
    });
    widget.onKernelChanged?.call(const [
      [0.0, 0.0, 0.0],
      [0.0, 1.0, 0.0],
      [0.0, 0.0, 0.0],
    ]);
  }

  List<List<double>>? _parseKernel() {
    final controllers = _controllers;
    if (controllers == null) return null;

    final result = <List<double>>[];
    for (final row in controllers) {
      final rowValues = <double>[];
      for (final controller in row) {
        final value = double.tryParse(controller.text.trim());
        if (value == null) return null;
        rowValues.add(value);
      }
      result.add(rowValues);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final body = widget.entry.isCustom ? _buildEditBody() : _buildReadBody();
    if (body == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _title,
          style: TextStyle(fontSize: KernelDisplay._titleFontSize),
        ),
        const SizedBox(height: 6),
        body,
      ],
    );
  }

  Widget? _buildReadBody() {
    if (_entry.kernel != null) {
      return _buildReadGrid(_entry.kernel!, _entry.kernelOffset);
    }
    if (_entry.rank != null) {
      return _buildRankBody(_entry.rank!);
    }
    return null;
  }

  FilterEntry get _entry => widget.entry;

  String get _title => _entry.rank != null ? 'Rank' : 'Kernel';

  Widget _buildReadGrid(List<List<double>> kernel, int? offset) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        decoration: BoxDecoration(
          border: Border.all(color: KernelDisplay._borderColor),
        ),
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(color: KernelDisplay._borderColor),
          children: kernel
              .map(
                (row) =>
                    TableRow(children: row.map(_buildReadCell).toList()),
              )
              .toList(),
        ),
      ),
      if (offset != null && offset != 0) ...[
        const SizedBox(height: 4),
        Text(
          '+ $offset (grey offset)',
          style: const TextStyle(
            fontSize: KernelDisplay._summaryFontSize,
            color: Colors.black54,
          ),
        ),
      ],
    ],
  );

  Widget _buildReadCell(double value) {
    final color = value > 0
        ? KernelDisplay._positiveColor
        : value < 0
        ? KernelDisplay._negativeColor
        : KernelDisplay._zeroColor;

    return Padding(
      padding: KernelDisplay._readCellPadding,
      child: Text(
        _formatDisplayValue(value),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: KernelDisplay._valueFontSize,
          color: color,
        ),
      ),
    );
  }

  Widget _buildRankBody(int rank) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        decoration: BoxDecoration(
          border: Border.all(color: KernelDisplay._borderColor),
        ),
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(color: KernelDisplay._borderColor),
          children: List.generate(
            3,
            (row) => TableRow(
              children: List.generate(
                3,
                (column) => _buildRankCell(row * 3 + column + 1, rank),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        '3x3 neighbourhood sorted by brightness.\nRank $rank of 9 is selected.',
        style: const TextStyle(
          fontSize: KernelDisplay._summaryFontSize,
          color: Colors.black87,
        ),
      ),
    ],
  );

  Widget _buildRankCell(int value, int selectedRank) {
    final isSelected = value == selectedRank;
    return Container(
      width: KernelDisplay._rankCellSize,
      height: KernelDisplay._rankCellSize,
      color: isSelected ? KernelDisplay._positiveColor.withValues(alpha: 0.12) : null,
      alignment: Alignment.center,
      child: Text(
        '$value',
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: KernelDisplay._valueFontSize,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? KernelDisplay._positiveColor : Colors.black87,
        ),
      ),
    );
  }

  Widget _buildEditBody() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CompactRadioGroup<int>(
        label: 'Size',
        value: _customSize,
        items: KernelDisplay._sizes,
        nameOf: (size) => '${size}x$size',
        onChanged: _onSizeChanged,
      ),
      const SizedBox(height: 8),
      _buildEditGrid(),
      if (_error != null) ...[
        const SizedBox(height: 4),
        Text(
          _error!,
          style: const TextStyle(color: Colors.red, fontSize: 12),
        ),
      ],
      const SizedBox(height: 8),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(onPressed: _onApply, child: const Text('Apply')),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _onResetToIdentity,
            child: const Text('Reset to Identity'),
          ),
        ],
      ),
    ],
  );

  Widget _buildEditGrid() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: List.generate(
      _customSize,
      (i) => Padding(
        padding: const EdgeInsets.only(bottom: KernelDisplay._editCellSpacing),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            _customSize,
            (j) => Padding(
              padding: const EdgeInsets.only(
                right: KernelDisplay._editCellSpacing,
              ),
              child: SizedBox(
                width: KernelDisplay._editCellWidth,
                child: TextField(
                  controller: _controllers![i][j],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: KernelDisplay._editCellFontSize,
                  ),
                  decoration: const InputDecoration(
                    contentPadding: KernelDisplay._editCellContentPadding,
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  static String _formatDisplayValue(double value) {
    if (value == value.truncateToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }

  static String _formatEditValue(double value) {
    if (value == value.truncateToDouble()) return value.toInt().toString();
    return value
        .toStringAsFixed(4)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }
}
