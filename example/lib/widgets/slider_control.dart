import 'package:flutter/material.dart';

/// A labeled slider widget for use in demo control panels.
class SliderControl extends StatelessWidget {
  static const _defaultLabelFontSize = 13.0;

  final String label;
  final double value;
  final double min;
  final double max;
  final String displayValue;
  final ValueChanged<double>? onChanged;
  final int? divisions;
  final double labelFontSize;
  final Color? labelColor;

  const SliderControl({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.displayValue,
    required this.onChanged,
    this.divisions,
    this.labelFontSize = _defaultLabelFontSize,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$label: $displayValue',
        style: TextStyle(fontSize: labelFontSize, color: labelColor),
      ),
      Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        onChanged: onChanged,
      ),
    ],
  );
}
