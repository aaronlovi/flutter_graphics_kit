import 'package:flutter/material.dart';

import '../demos/ch7/filter_entries.dart';

/// A filter selector composed of a labelled dropdown (with disabled section
/// headers) and a description line that updates to describe the selected entry.
class FilterDropdown extends StatelessWidget {
  static const _labelFontSize = 13.0;
  static const _descriptionFontSize = 12.0;
  static const _dropdownWidth = 260.0;

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const FilterDropdown({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final entry = filterEntries[selectedIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSelector(),
        if (entry.description != null) ...[
          const SizedBox(height: 4),
          _buildDescription(entry.description!),
        ],
      ],
    );
  }

  Widget _buildSelector() => Row(
    children: [
      const Text('Filter:', style: TextStyle(fontSize: _labelFontSize)),
      const SizedBox(width: 8),
      SizedBox(width: _dropdownWidth, child: _buildDropdown()),
    ],
  );

  Widget _buildDropdown() => DropdownButton<int>(
    isExpanded: true,
    value: selectedIndex,
    items: _buildItems(),
    onChanged: (idx) {
      if (idx != null) onChanged(idx);
    },
  );

  List<DropdownMenuItem<int>> _buildItems() =>
      List.generate(filterEntries.length, (i) {
        final entry = filterEntries[i];
        return DropdownMenuItem<int>(
          value: i,
          enabled: !entry.isHeader,
          child: entry.isHeader
              ? Text(
                  entry.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                )
              : Text(entry.label),
        );
      });

  Widget _buildDescription(String description) => Text(
    description,
    style: const TextStyle(
      fontSize: _descriptionFontSize,
      color: Colors.black54,
    ),
  );
}
