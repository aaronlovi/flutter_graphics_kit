import 'package:flutter/material.dart';

/// Replicates vb_reference/Ch4/Rich.frm — interactive rich text editor
/// where you can select text and toggle bold, italic, underline, and
/// strikethrough on the selection.
class RichTextDemo extends StatefulWidget {
  static const _defaultFontSize = 16.0;

  const RichTextDemo({super.key});

  @override
  State<RichTextDemo> createState() => _RichTextDemoState();
}

class _RichTextDemoState extends State<RichTextDemo> {
  final _controller = _StyledTextController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.text = 'Select some text and use the toolbar '
        'to apply formatting. You can make text bold, italic, '
        'underlined, or strikethrough.';
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 4: Text - Rich Text'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildClearButton()],
  );

  Widget _buildClearButton() => IconButton(
    icon: const Icon(Icons.clear_all),
    tooltip: 'Clear formatting',
    onPressed: _clearFormatting,
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        _buildToolbar(),
        const SizedBox(height: 8),
        Expanded(child: _buildEditor()),
      ],
    ),
  );

  Widget _buildToolbar() => Row(
    children: [
      _buildStyleButton('B', FontWeight.bold, _toggleBold),
      const SizedBox(width: 4),
      _buildStyleButton('I', FontWeight.normal, _toggleItalic,
          italic: true),
      const SizedBox(width: 4),
      _buildStyleButton('U', FontWeight.normal, _toggleUnderline,
          underline: true),
      const SizedBox(width: 4),
      _buildStyleButton('S', FontWeight.normal, _toggleStrikethrough,
          strikethrough: true),
    ],
  );

  Widget _buildStyleButton(
    String label,
    FontWeight weight,
    VoidCallback onPressed, {
    bool italic = false,
    bool underline = false,
    bool strikethrough = false,
  }) {
    final decorations = <TextDecoration>[];
    if (underline) decorations.add(TextDecoration.underline);
    if (strikethrough) decorations.add(TextDecoration.lineThrough);

    return OutlinedButton(
      onPressed: onPressed,
      child: Text(
        label,
        style: TextStyle(
          fontWeight: weight,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          decoration: decorations.isEmpty
              ? null
              : TextDecoration.combine(decorations),
        ),
      ),
    );
  }

  Widget _buildEditor() => TextField(
    controller: _controller,
    focusNode: _focusNode,
    maxLines: null,
    expands: true,
    textAlignVertical: TextAlignVertical.top,
    style: const TextStyle(fontSize: RichTextDemo._defaultFontSize),
    decoration: const InputDecoration(
      border: OutlineInputBorder(),
      contentPadding: EdgeInsets.all(12),
    ),
  );

  void _toggleBold() => _applyStyle(_StyleProperty.bold);
  void _toggleItalic() => _applyStyle(_StyleProperty.italic);
  void _toggleUnderline() => _applyStyle(_StyleProperty.underline);
  void _toggleStrikethrough() => _applyStyle(_StyleProperty.strikethrough);

  void _applyStyle(_StyleProperty property) {
    final selection = _controller.selection;
    if (!selection.isValid || selection.isCollapsed) return;

    setState(() {
      _controller.toggleStyle(
        selection.start,
        selection.end,
        property,
      );
    });

    // Re-focus the editor.
    _focusNode.requestFocus();
  }

  void _clearFormatting() {
    setState(() {
      _controller.clearStyles();
    });
  }
}

enum _StyleProperty { bold, italic, underline, strikethrough }

/// A TextEditingController that tracks per-character style flags and
/// renders styled text via buildTextSpan.
class _StyledTextController extends TextEditingController {
  // Per-character style flags stored as a set of active properties.
  List<Set<_StyleProperty>> _charStyles = [];

  @override
  set text(String newText) {
    super.text = newText;
    _syncStyles();
  }

  @override
  set value(TextEditingValue newValue) {
    final oldText = text;
    super.value = newValue;
    if (newValue.text != oldText) {
      _syncStyles();
    }
  }

  /// Ensures _charStyles matches the current text length.
  void _syncStyles() {
    if (_charStyles.length < text.length) {
      _charStyles.addAll(
        List.generate(text.length - _charStyles.length, (_) => {}),
      );
    } else if (_charStyles.length > text.length) {
      _charStyles = _charStyles.sublist(0, text.length);
    }
  }

  void toggleStyle(int start, int end, _StyleProperty property) {
    _syncStyles();
    // Check if all characters in range already have the property.
    final allHave = _charStyles
        .sublist(start, end)
        .every((s) => s.contains(property));

    for (var i = start; i < end; i++) {
      if (allHave) {
        _charStyles[i].remove(property);
      } else {
        _charStyles[i].add(property);
      }
    }
    notifyListeners();
  }

  void clearStyles() {
    for (final s in _charStyles) {
      s.clear();
    }
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    _syncStyles();

    if (text.isEmpty) {
      return TextSpan(text: '', style: style);
    }

    // Build spans by grouping consecutive characters with the same style.
    final spans = <TextSpan>[];
    var spanStart = 0;
    var currentFlags = _charStyles.isNotEmpty ? _charStyles[0] : <_StyleProperty>{};

    for (var i = 1; i <= text.length; i++) {
      final flags = i < text.length ? _charStyles[i] : <_StyleProperty>{};
      final sameStyle = i < text.length && _setsEqual(flags, currentFlags);

      if (!sameStyle) {
        spans.add(TextSpan(
          text: text.substring(spanStart, i),
          style: _buildStyle(style, currentFlags),
        ));
        spanStart = i;
        currentFlags = flags;
      }
    }

    return TextSpan(children: spans);
  }

  TextStyle? _buildStyle(TextStyle? base, Set<_StyleProperty> flags) {
    if (flags.isEmpty) return base;

    final decorations = <TextDecoration>[];
    if (flags.contains(_StyleProperty.underline)) {
      decorations.add(TextDecoration.underline);
    }
    if (flags.contains(_StyleProperty.strikethrough)) {
      decorations.add(TextDecoration.lineThrough);
    }

    return (base ?? const TextStyle()).copyWith(
      fontWeight:
          flags.contains(_StyleProperty.bold) ? FontWeight.bold : null,
      fontStyle:
          flags.contains(_StyleProperty.italic) ? FontStyle.italic : null,
      decoration: decorations.isEmpty
          ? TextDecoration.none
          : TextDecoration.combine(decorations),
    );
  }

  bool _setsEqual(Set<_StyleProperty> a, Set<_StyleProperty> b) {
    if (a.length != b.length) return false;
    return a.containsAll(b);
  }
}
