import 'package:flutter/material.dart';

/// A compact radio group widget for use in demo control panels.
class CompactRadioGroup<T> extends StatelessWidget {
  static const defaultLabelFontSize = 12.0;
  static const defaultItemFontSize = 11.0;
  static const defaultIconSize = 16.0;
  static const defaultItemPadding = EdgeInsets.symmetric(vertical: 1);
  static const defaultIconSpacing = 4.0;

  final String label;
  final T value;
  final List<T> items;
  final String Function(T) nameOf;
  final ValueChanged<T> onChanged;
  final CrossAxisAlignment crossAxisAlignment;
  final double labelFontSize;
  final FontWeight labelFontWeight;
  final double itemFontSize;
  final double iconSize;
  final EdgeInsets itemPadding;
  final double iconSpacing;
  final Color? selectedColor;
  final Color unselectedColor;

  const CompactRadioGroup({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.nameOf,
    required this.onChanged,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.labelFontSize = defaultLabelFontSize,
    this.labelFontWeight = FontWeight.bold,
    this.itemFontSize = defaultItemFontSize,
    this.iconSize = defaultIconSize,
    this.itemPadding = defaultItemPadding,
    this.iconSpacing = defaultIconSpacing,
    this.selectedColor,
    this.unselectedColor = Colors.grey,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor =
        selectedColor ?? Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        _buildLabel(),
        for (final item in items)
          _buildTile(item, activeColor),
      ],
    );
  }

  Widget _buildLabel() => Text(
    label,
    style: TextStyle(
      fontWeight: labelFontWeight,
      fontSize: labelFontSize,
    ),
  );

  Widget _buildTile(T item, Color activeColor) {
    final selected = item == value;
    return GestureDetector(
      onTap: () => onChanged(item),
      child: Padding(
        padding: itemPadding,
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: iconSize,
              color: selected ? activeColor : unselectedColor,
            ),
            SizedBox(width: iconSpacing),
            Text(nameOf(item), style: TextStyle(fontSize: itemFontSize)),
          ],
        ),
      ),
    );
  }
}
