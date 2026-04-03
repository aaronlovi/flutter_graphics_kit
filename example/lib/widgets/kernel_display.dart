import 'package:flutter/material.dart';

import 'compact_radio_group.dart';
import '../demos/ch7/filter_entries.dart';

/// Displays the kernel matrix (or rank/threshold summary) for a [FilterEntry].
///
/// For built-in filters the grid is read-only. When [entry.isCustom] is true
/// the widget switches to an editable mode: text fields replace the value
/// labels, a size radio group lets the user pick 3×3 / 5×5 / 7×7, and an
/// Apply button fires [onKernelChanged] with the parsed kernel.
///
/// Colour coding: blue = positive, red = negative, grey = zero.
class KernelDisplay extends StatefulWidget {
  static const _titleFontSize = 13.0;
  static const _valueFontSize = 13.0;
  static const _summaryFontSize = 13.0;
  static const _editCellWidth = 54.0;
  static const _editCellFontSize = 12.0;
  static const _editCellContentPadding = EdgeInsets.symmetric(horizontal: 4, vertical: 6);
  static const _editCellSpacing = 4.0;
  static const _readCellPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 6);
  static const _borderColor = Color(0xFFCCCCCC);
  static const _positiveColor = Color(0xFF1565C0);
  static const _negativeColor = Color(0xFFC62828);
  static const _zeroColor = Colors.black38;
  static const _sizes = [3, 5, 7];

  final FilterEntry entry;

  /// Current custom kernel value; used to seed the editor when entering
  /// custom mode. Ignored for built-in filter entries.
  final List<List<double>>? customKernel;

  /// Called with the new kernel when the user taps Apply in custom mode.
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
  void didUpdateWidget(KernelDisplay old) {
    super.didUpdateWidget(old);
    if (widget.entry.isCustom && !old.entry.isCustom) {
      _enterCustomMode();
    } else if (!widget.entry.isCustom && old.entry.isCustom) {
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
        final v = (initial != null && i < initial.length && j < initial[i].length)
            ? initial[i][j]
            : (i == center && j == center ? 1.0 : 0.0);
        return TextEditingController(text: _fmtEdit(v));
      }),
    );
  }

  void _disposeControllers() {
    if (_controllers == null) return;
    for (final row in _controllers!) {
      for (final c in row) {
        c.dispose();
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

  List<List<double>>? _parseKernel() {
    if (_controllers == null) return null;
    final result = <List<double>>[];
    for (final row in _controllers!) {
      final rowVals = <double>[];
      for (final c in row) {
        final v = double.tryParse(c.text.trim());
        if (v == null) return null;
        rowVals.add(v);
      }
      result.add(rowVals);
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
        const Text('Kernel', style: TextStyle(fontSize: KernelDisplay._titleFontSize)),
        const SizedBox(height: 6),
        body,
      ],
    );
  }

  // ── Read-only display ─────────────────────────────────────────────────────

  Widget? _buildReadBody() {
    if (entry.kernel != null) return _buildReadGrid(entry.kernel!, entry.kernelOffset);
    if (entry.rank != null) return _buildRankBody(entry.rank!);
    return null;
  }

  FilterEntry get entry => widget.entry;

  Widget _buildReadGrid(List<List<double>> kernel, int? offset) {
    final allValues = kernel.expand((r) => r).toList();
    final first = allValues.first;
    if (allValues.every((v) => v == first)) {
      final n = kernel.length;
      final m = kernel[0].length;
      return Text(
        '$n×$m · threshold: ${_fmtDisplay(first)}',
        style: const TextStyle(
          fontSize: KernelDisplay._summaryFontSize,
          color: Colors.black87,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(border: Border.all(color: KernelDisplay._borderColor)),
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.all(color: KernelDisplay._borderColor),
            children: kernel
                .map((row) => TableRow(children: row.map(_buildReadCell).toList()))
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
  }

  Widget _buildReadCell(double v) {
    final color = v > 0
        ? KernelDisplay._positiveColor
        : v < 0
        ? KernelDisplay._negativeColor
        : KernelDisplay._zeroColor;
    return Padding(
      padding: KernelDisplay._readCellPadding,
      child: Text(
        _fmtDisplay(v),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: KernelDisplay._valueFontSize,
          color: color,
        ),
      ),
    );
  }

  Widget _buildRankBody(int rank) => Text(
    '3×3 neighbourhood\nrank $rank of 9',
    style: const TextStyle(
      fontSize: KernelDisplay._summaryFontSize,
      color: Colors.black87,
    ),
  );

  // ── Editable display ──────────────────────────────────────────────────────

  Widget _buildEditBody() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CompactRadioGroup<int>(
        label: 'Size',
        value: _customSize,
        items: KernelDisplay._sizes,
        nameOf: (s) => '$s×$s',
        onChanged: _onSizeChanged,
      ),
      const SizedBox(height: 8),
      _buildEditGrid(),
      if (_error != null) ...[
        const SizedBox(height: 4),
        Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
      ],
      const SizedBox(height: 8),
      FilledButton(onPressed: _onApply, child: const Text('Apply')),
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
              padding: const EdgeInsets.only(right: KernelDisplay._editCellSpacing),
              child: SizedBox(
                width: KernelDisplay._editCellWidth,
                child: TextField(
                  controller: _controllers![i][j],
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: KernelDisplay._editCellFontSize),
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

  // ── Formatting ────────────────────────────────────────────────────────────

  static String _fmtDisplay(double v) {
    if (v == v.truncateToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }

  static String _fmtEdit(double v) {
    if (v == v.truncateToDouble()) return v.toInt().toString();
    return v
        .toStringAsFixed(4)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }
}
