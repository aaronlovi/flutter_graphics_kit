import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Demonstrates widget utility helpers: zeroWidget sentinel toggling,
/// maybeWrapInInkWell conditional gesture wrapping, and maybeColorFilter
/// conditional color overlay.
class WidgetUtilsDemo extends StatefulWidget {
  static const _boxSize = 100.0;
  static const _boxRadius = 12.0;
  static const _sectionSpacing = 24.0;
  static const _labelFontSize = 14.0;
  static const _tapCounterFontSize = 20.0;

  const WidgetUtilsDemo({super.key});

  @override
  State<WidgetUtilsDemo> createState() => _WidgetUtilsDemoState();
}

class _WidgetUtilsDemoState extends State<WidgetUtilsDemo> {
  // zeroWidget section
  bool _showContent = true;

  // maybeWrapInInkWell section
  bool _tapEnabled = true;
  int _tapCount = 0;

  // maybeColorFilter section
  bool _filterEnabled = true;
  Color _filterColor = Colors.red;
  double _filterOpacity = 0.5;

  static const _filterColors = [
    ('Red', Colors.red),
    ('Blue', Colors.blue),
    ('Green', Colors.green),
    ('Orange', Colors.orange),
    ('Purple', Colors.purple),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Toolkit: Widget Utils')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildZeroWidgetSection(),
              const SizedBox(height: WidgetUtilsDemo._sectionSpacing),
              _buildInkWellSection(),
              const SizedBox(height: WidgetUtilsDemo._sectionSpacing),
              _buildColorFilterSection(),
            ],
          ),
        ),
      );

  // ── zeroWidget ──────────────────────────────────────────────────────────

  Widget _buildZeroWidgetSection() => _section(
        'zeroWidget',
        'Sentinel widget for "no content" — renders as zero size',
        Row(
          children: [
            FilterChip(
              label: Text(_showContent ? 'Hide' : 'Show'),
              selected: _showContent,
              onSelected: (v) => setState(() => _showContent = v),
            ),
            const SizedBox(width: 16),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[400]!),
                borderRadius:
                    BorderRadius.circular(WidgetUtilsDemo._boxRadius),
              ),
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _showContent
                      ? _sampleBox(Colors.teal, 'Content')
                      : zeroWidget,
                  const SizedBox(height: 4),
                  Text(
                    _showContent ? 'isZero: false' : 'isZero: true',
                    style: TextStyle(
                      fontSize: WidgetUtilsDemo._labelFontSize - 2,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  // ── maybeWrapInInkWell ──────────────────────────────────────────────────

  Widget _buildInkWellSection() => _section(
        'maybeWrapInInkWell',
        'Conditionally wraps widget in InkWell only when callbacks are non-null',
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FilterChip(
                  label: Text(_tapEnabled ? 'Disable tap' : 'Enable tap'),
                  selected: _tapEnabled,
                  onSelected: (v) => setState(() => _tapEnabled = v),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() => _tapCount = 0),
                  child: const Text('Reset count'),
                ),
              ],
            ),
            const SizedBox(width: 16),
            _sampleBox(Colors.indigo, 'Tap me').maybeWrapInInkWell(
              onTap: _tapEnabled
                  ? () => setState(() => _tapCount++)
                  : null,
            ),
            const SizedBox(width: 16),
            Text(
              '$_tapCount',
              style: const TextStyle(
                fontSize: WidgetUtilsDemo._tapCounterFontSize,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );

  // ── maybeColorFilter ────────────────────────────────────────────────────

  Widget _buildColorFilterSection() => _section(
        'maybeColorFilter',
        'Conditionally applies ColorFiltered only when color has opacity',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FilterChip(
                  label: Text(_filterEnabled ? 'Disable' : 'Enable'),
                  selected: _filterEnabled,
                  onSelected: (v) => setState(() => _filterEnabled = v),
                ),
                const SizedBox(width: 16),
                ...(_filterColors.map((entry) {
                  final (name, color) = entry;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(name),
                      selected: _filterColor == color,
                      onSelected: (_) =>
                          setState(() => _filterColor = color),
                    ),
                  );
                })),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Opacity: '),
                Expanded(
                  child: Slider(
                    value: _filterOpacity,
                    onChanged: (v) => setState(() => _filterOpacity = v),
                  ),
                ),
                Text(_filterOpacity.toStringAsFixed(2)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildFilteredImage(),
                const SizedBox(width: 16),
                Text(
                  _filterEnabled
                      ? 'ColorFiltered applied\n(${_filterColor.toARGB32().toRadixString(16).padLeft(8, '0')})'
                      : 'No filter (color is null)',
                  style: TextStyle(
                    fontSize: WidgetUtilsDemo._labelFontSize - 2,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _buildFilteredImage() {
    final color =
        _filterEnabled ? _filterColor.withValues(alpha: _filterOpacity) : null;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(WidgetUtilsDemo._boxRadius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(WidgetUtilsDemo._boxRadius),
        child: const Icon(Icons.landscape, size: 80, color: Colors.brown)
            .maybeColorFilter(color),
      ),
    );
  }

  // ── shared helpers ──────────────────────────────────────────────────────

  Widget _section(String title, String subtitle, Widget content) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: WidgetUtilsDemo._labelFontSize,
                  fontWeight: FontWeight.bold)),
          Text(subtitle,
              style: TextStyle(
                  fontSize: WidgetUtilsDemo._labelFontSize - 2,
                  color: Colors.grey[600])),
          const SizedBox(height: 8),
          content,
        ],
      );

  Widget _sampleBox(Color color, String label) => Container(
        width: WidgetUtilsDemo._boxSize,
        height: WidgetUtilsDemo._boxSize,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(WidgetUtilsDemo._boxRadius),
        ),
        alignment: Alignment.center,
        child: Text(label,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      );
}
