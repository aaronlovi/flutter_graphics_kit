import 'package:flutter/material.dart';

/// Inspired by vb_reference/Ch1/SysColor.frm — displays all colors from the
/// current Material ColorScheme, the Flutter equivalent of VB's system colors.
class ColorSchemeDemo extends StatefulWidget {
  static const _swatchSize = 40.0;
  static const _swatchRadius = 4.0;
  static const _nameFontSize = 13.0;
  static const _descriptionFontSize = 11.0;

  const ColorSchemeDemo({super.key});

  @override
  State<ColorSchemeDemo> createState() => _ColorSchemeDemoState();
}

class _ColorSchemeDemoState extends State<ColorSchemeDemo> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(context),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Color Scheme'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
  );

  Widget _buildBody(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entries = _colorEntries(scheme);
    return Scrollbar(
      thumbVisibility: true,
      controller: _scrollController,
      child: ListView.builder(
        controller: _scrollController,
        itemCount: entries.length,
        itemBuilder: (context, index) => _buildColorTile(entries[index]),
      ),
    );
  }

  Widget _buildColorTile(_ColorEntry entry) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        _buildSwatch(entry.color),
        const SizedBox(width: 12),
        Expanded(child: _buildLabel(entry)),
      ],
    ),
  );

  Widget _buildSwatch(Color color) => Container(
    width: ColorSchemeDemo._swatchSize,
    height: ColorSchemeDemo._swatchSize,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: Colors.black26),
      borderRadius: BorderRadius.circular(ColorSchemeDemo._swatchRadius),
    ),
  );

  Widget _buildLabel(_ColorEntry entry) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildLabelTitle(entry),
      _buildLabelDescription(entry),
    ],
  );

  Widget _buildLabelTitle(_ColorEntry entry) => Text(
    '${entry.name}  ${_colorToHex(entry.color)}',
    style: const TextStyle(fontSize: ColorSchemeDemo._nameFontSize),
  );

  Widget _buildLabelDescription(_ColorEntry entry) => Text(
    entry.description,
    style: TextStyle(fontSize: ColorSchemeDemo._descriptionFontSize, color: Colors.grey.shade600),
  );

  String _colorToHex(Color color) =>
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
}

class _ColorEntry {
  final String name;
  final Color color;
  final String description;

  const _ColorEntry(this.name, this.color, this.description);
}

List<_ColorEntry> _colorEntries(ColorScheme s) => [
  _ColorEntry('primary', s.primary,
      'Main brand color for key UI elements like buttons, active states'),
  _ColorEntry('onPrimary', s.onPrimary,
      'Text/icons displayed on top of primary color'),
  _ColorEntry('primaryContainer', s.primaryContainer,
      'Standout fill for elements needing less emphasis than primary'),
  _ColorEntry('onPrimaryContainer', s.onPrimaryContainer,
      'Text/icons on primaryContainer'),
  _ColorEntry('primaryFixed', s.primaryFixed,
      'Fixed primary tone, does not change with light/dark mode'),
  _ColorEntry('onPrimaryFixed', s.onPrimaryFixed,
      'Text/icons on primaryFixed'),
  _ColorEntry('secondary', s.secondary,
      'Accent color for less prominent UI elements like chips, filters'),
  _ColorEntry('onSecondary', s.onSecondary,
      'Text/icons on secondary'),
  _ColorEntry('secondaryContainer', s.secondaryContainer,
      'Fill for secondary-accented elements like selected nav items'),
  _ColorEntry('onSecondaryContainer', s.onSecondaryContainer,
      'Text/icons on secondaryContainer'),
  _ColorEntry('secondaryFixed', s.secondaryFixed,
      'Fixed secondary tone, does not change with light/dark mode'),
  _ColorEntry('onSecondaryFixed', s.onSecondaryFixed,
      'Text/icons on secondaryFixed'),
  _ColorEntry('tertiary', s.tertiary,
      'Third accent for balancing primary and secondary colors'),
  _ColorEntry('onTertiary', s.onTertiary,
      'Text/icons on tertiary'),
  _ColorEntry('tertiaryContainer', s.tertiaryContainer,
      'Fill for tertiary-accented elements'),
  _ColorEntry('onTertiaryContainer', s.onTertiaryContainer,
      'Text/icons on tertiaryContainer'),
  _ColorEntry('tertiaryFixed', s.tertiaryFixed,
      'Fixed tertiary tone, does not change with light/dark mode'),
  _ColorEntry('onTertiaryFixed', s.onTertiaryFixed,
      'Text/icons on tertiaryFixed'),
  _ColorEntry('error', s.error,
      'Error states, destructive actions, validation failures'),
  _ColorEntry('onError', s.onError,
      'Text/icons on error color'),
  _ColorEntry('errorContainer', s.errorContainer,
      'Fill for error-related elements needing less emphasis'),
  _ColorEntry('onErrorContainer', s.onErrorContainer,
      'Text/icons on errorContainer'),
  _ColorEntry('surface', s.surface,
      'Default background for cards, sheets, dialogs'),
  _ColorEntry('onSurface', s.onSurface,
      'Primary text and icons on surface'),
  _ColorEntry('surfaceDim', s.surfaceDim,
      'Darker surface variant for reduced emphasis backgrounds'),
  _ColorEntry('surfaceBright', s.surfaceBright,
      'Brighter surface variant for increased emphasis backgrounds'),
  _ColorEntry('surfaceContainerLowest', s.surfaceContainerLowest,
      'Lowest emphasis container, closest to surface'),
  _ColorEntry('surfaceContainerLow', s.surfaceContainerLow,
      'Low emphasis container background'),
  _ColorEntry('surfaceContainer', s.surfaceContainer,
      'Default container background (cards, nav bars)'),
  _ColorEntry('surfaceContainerHigh', s.surfaceContainerHigh,
      'High emphasis container (dialogs, search bars)'),
  _ColorEntry('surfaceContainerHighest', s.surfaceContainerHighest,
      'Highest emphasis container (text fields, menus)'),
  _ColorEntry('onSurfaceVariant', s.onSurfaceVariant,
      'Secondary text and leading icons on surface'),
  _ColorEntry('outline', s.outline,
      'Borders and dividers for medium emphasis'),
  _ColorEntry('outlineVariant', s.outlineVariant,
      'Subtle borders and dividers for low emphasis'),
  _ColorEntry('shadow', s.shadow,
      'Color used for elevation shadows'),
  _ColorEntry('scrim', s.scrim,
      'Color used for modal barrier overlays'),
  _ColorEntry('inverseSurface', s.inverseSurface,
      'Surface color for snackbars and contrasting elements'),
  _ColorEntry('onInverseSurface', s.onInverseSurface,
      'Text/icons on inverseSurface'),
  _ColorEntry('inversePrimary', s.inversePrimary,
      'Primary color for use on inverseSurface'),
];
