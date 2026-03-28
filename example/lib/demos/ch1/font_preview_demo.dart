import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../widgets/slider_control.dart';

/// Inspired by vb_reference/Ch1/ShowFont.frm — previews the default font
/// with adjustable TextStyle properties: size, weight, style, decoration,
/// letter spacing, word spacing, and line height.
class FontPreviewDemo extends StatefulWidget {
  static const _defaultFontSize = 24.0;
  static const _sampleText = 'ABCDE FGHIJ\nKLMNO PQRST\nUVWXY Z\n'
      'abcde fghij\nklmno pqrst\nuvwxy z\n'
      '12345 67890\n'
      'The quick brown fox\njumps over the lazy dog.';

  const FontPreviewDemo({super.key});

  @override
  State<FontPreviewDemo> createState() => _FontPreviewDemoState();
}

class _FontPreviewDemoState extends State<FontPreviewDemo> {
  String _fontFamily = fontFamilies.first;
  double _fontSize = FontPreviewDemo._defaultFontSize;
  FontWeight _fontWeight = FontWeight.normal;
  FontStyle _fontStyle = FontStyle.normal;
  bool _underline = false;
  bool _strikethrough = false;
  bool _overline = false;
  double _letterSpacing = 0;
  double _wordSpacing = 0;
  double _lineHeight = 1.2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Font Preview'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildResetButton()],
  );

  Widget _buildResetButton() => IconButton(
    icon: const Icon(Icons.restart_alt),
    tooltip: 'Reset',
    onPressed: _reset,
  );

  Widget _buildBody() => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _buildControls(),
      const VerticalDivider(width: 1),
      Expanded(child: _buildPreview()),
    ],
  );

  void _reset() {
    setState(() {
      _fontFamily = fontFamilies.first;
      _fontSize = FontPreviewDemo._defaultFontSize;
      _fontWeight = FontWeight.normal;
      _fontStyle = FontStyle.normal;
      _underline = false;
      _strikethrough = false;
      _overline = false;
      _letterSpacing = 0;
      _wordSpacing = 0;
      _lineHeight = 1.2;
    });
  }

  Widget _buildControls() => SizedBox(
    width: 280,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildFamilyDropdown(),
        const Divider(),
        _buildFontSizeSlider(),
        const Divider(),
        _buildWeightDropdown(),
        const Divider(),
        _buildStyleDropdown(),
        const Divider(),
        _buildDecorationToggles(),
        const Divider(),
        _buildLetterSpacingSlider(),
        _buildWordSpacingSlider(),
        _buildLineHeightSlider(),
      ],
    ),
  );

  Widget _buildFontSizeSlider() => SliderControl(
    label: 'Font size',
    value: _fontSize,
    min: 8,
    max: 72,
    displayValue: '${_fontSize.round()}',
    onChanged: (v) => setState(() => _fontSize = v),
  );

  Widget _buildFamilyDropdown() => Row(
    children: [
      const Text('Family: '),
      const SizedBox(width: 8),
      Expanded(child: _buildFamilyDropdownButton()),
    ],
  );

  Widget _buildFamilyDropdownButton() => DropdownButton<String>(
    value: _fontFamily,
    isExpanded: true,
    items: _familyItems,
    onChanged: (v) => setState(() => _fontFamily = v!),
  );

  Widget _buildLetterSpacingSlider() => SliderControl(
    label: 'Letter spacing',
    value: _letterSpacing,
    min: -5,
    max: 20,
    displayValue: _letterSpacing.toStringAsFixed(1),
    onChanged: (v) => setState(() => _letterSpacing = v),
  );

  Widget _buildWordSpacingSlider() => SliderControl(
    label: 'Word spacing',
    value: _wordSpacing,
    min: -5,
    max: 40,
    displayValue: _wordSpacing.toStringAsFixed(1),
    onChanged: (v) => setState(() => _wordSpacing = v),
  );

  Widget _buildLineHeightSlider() => SliderControl(
    label: 'Line height',
    value: _lineHeight,
    min: 0.5,
    max: 3.0,
    displayValue: _lineHeight.toStringAsFixed(1),
    onChanged: (v) => setState(() => _lineHeight = v),
  );

  Widget _buildWeightDropdown() => Row(
    children: [
      const Text('Weight: '),
      const SizedBox(width: 8),
      Expanded(child: _buildWeightDropdownButton()),
    ],
  );

  Widget _buildWeightDropdownButton() => DropdownButton<FontWeight>(
    value: _fontWeight,
    isExpanded: true,
    items: _weightItems,
    onChanged: (v) => setState(() => _fontWeight = v!),
  );

  Widget _buildStyleDropdown() => Row(
    children: [
      const Text('Style: '),
      const SizedBox(width: 8),
      Expanded(child: _buildStyleDropdownButton()),
    ],
  );

  Widget _buildStyleDropdownButton() => DropdownButton<FontStyle>(
    value: _fontStyle,
    isExpanded: true,
    items: _styleItems,
    onChanged: (v) => setState(() => _fontStyle = v!),
  );

  Widget _buildDecorationToggles() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Decoration:'),
      _buildCheckbox('Underline', _underline, (v) {
        setState(() => _underline = v!);
      }),
      _buildCheckbox('Strikethrough', _strikethrough, (v) {
        setState(() => _strikethrough = v!);
      }),
      _buildCheckbox('Overline', _overline, (v) {
        setState(() => _overline = v!);
      }),
    ],
  );

  Widget _buildCheckbox(
    String label,
    bool value,
    ValueChanged<bool?> onChanged,
  ) => GestureDetector(
    onTap: () => onChanged(!value),
    child: Row(
      children: [
        Checkbox(value: value, onChanged: onChanged),
        Text(label),
      ],
    ),
  );

  Widget _buildPreview() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Text(
      FontPreviewDemo._sampleText,
      style: _buildTextStyle(),
    ),
  );

  TextStyle _buildTextStyle() {
    final decorations = <TextDecoration>[];
    if (_underline) decorations.add(TextDecoration.underline);
    if (_strikethrough) decorations.add(TextDecoration.lineThrough);
    if (_overline) decorations.add(TextDecoration.overline);

    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: _fontSize,
      fontWeight: _fontWeight,
      fontStyle: _fontStyle,
      decoration: decorations.isEmpty
          ? TextDecoration.none
          : TextDecoration.combine(decorations),
      letterSpacing: _letterSpacing,
      wordSpacing: _wordSpacing,
      height: _lineHeight,
    );
  }
}

final _familyItems = fontFamilies
    .map((f) => DropdownMenuItem(
          value: f,
          child: Text(f),
        ))
    .toList();

final _weightItems = FontWeight.values
    .map((w) => DropdownMenuItem(
          value: w,
          child: Text('w${w.value}'),
        ))
    .toList();

final _styleItems = FontStyle.values
    .map((s) => DropdownMenuItem(
          value: s,
          child: Text(s.name),
        ))
    .toList();
