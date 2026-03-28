import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../utils.dart';

/// Replicates vb_reference/Ch4/Styles.frm — displays a paragraph of text
/// where each word has randomly chosen font family, size, color, weight,
/// and style, demonstrating Flutter's RichText/TextSpan capabilities.
class RandomStylesDemo extends StatefulWidget {
  static const _sampleText =
      'If you draw some text, modify the Font object, and then draw more '
      'text, the two pieces of text will be displayed in different styles. '
      'Similarly you can change a form or picture box\'s ForeColor property '
      'to produce text of different colors.';

  static const _minFontSize = 10.0;
  static const _maxFontSize = 24.0;

  static const _colors = [
    Colors.black,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.purple,
    Colors.orange,
    Colors.teal,
    Colors.brown,
  ];

  const RandomStylesDemo({super.key});

  @override
  State<RandomStylesDemo> createState() => _RandomStylesDemoState();
}

class _RandomStylesDemoState extends State<RandomStylesDemo> {
  late List<TextSpan> _spans;

  @override
  void initState() {
    super.initState();
    _generateSpans();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 4: Text - Random Styles'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildRefreshButton()],
  );

  Widget _buildRefreshButton() => IconButton(
    icon: const Icon(Icons.refresh),
    tooltip: 'Randomize',
    onPressed: () => setState(_generateSpans),
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: RichText(text: TextSpan(children: _spans)),
  );

  void _generateSpans() {
    final words = RandomStylesDemo._sampleText.split(' ');
    _spans = words.map((word) {
      final style = _randomStyle();
      return TextSpan(text: '$word ', style: style);
    }).toList();
  }

  TextStyle _randomStyle() {
    final families = fontFamilies;
    final colors = RandomStylesDemo._colors;
    final minSize = RandomStylesDemo._minFontSize;
    final maxSize = RandomStylesDemo._maxFontSize;

    return TextStyle(
      fontFamily: families[rng.nextInt(families.length)],
      fontSize: minSize + rng.nextDouble() * (maxSize - minSize),
      color: colors[rng.nextInt(colors.length)],
      fontWeight: rng.nextBool() ? FontWeight.bold : FontWeight.normal,
      fontStyle: rng.nextBool() ? FontStyle.italic : FontStyle.normal,
    );
  }
}
