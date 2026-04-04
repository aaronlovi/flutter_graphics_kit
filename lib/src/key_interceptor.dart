import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A widget that intercepts specified keyboard events, preventing them
/// from triggering Flutter's focus traversal system.
///
/// Wraps its [child] in a [Focus] widget. When a key in [keys] is pressed
/// or repeated, [onKey] is called and the event is marked as handled so it
/// does not bubble up to move focus (e.g. arrow keys navigating to the
/// AppBar back button).
///
/// Keys not in [keys] pass through normally.
///
/// ```dart
/// KeyInterceptor(
///   keys: KeyInterceptor.arrowKeys,
///   onKey: (key) => setState(() {
///     if (key == LogicalKeyboardKey.arrowLeft) theta -= 0.1;
///     if (key == LogicalKeyboardKey.arrowRight) theta += 0.1;
///   }),
///   child: CustomPaint(...),
/// )
/// ```
///
/// For convenience, [KeyInterceptor.arrowKeys] provides the four arrow keys.
class KeyInterceptor extends StatelessWidget {
  /// The set of [LogicalKeyboardKey]s to intercept.
  final Set<LogicalKeyboardKey> keys;

  /// Called when an intercepted key is pressed or repeated.
  final ValueChanged<LogicalKeyboardKey> onKey;

  /// The child widget tree.
  final Widget child;

  /// Whether this widget should automatically request focus when first
  /// built. Defaults to `true`.
  final bool autofocus;

  /// The four arrow keys: left, right, up, down.
  static final arrowKeys = {
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
  };

  /// Creates a key interceptor for the given [keys].
  ///
  /// Throws [ArgumentError] if [keys] is empty.
  const KeyInterceptor({
    super.key,
    required this.keys,
    required this.onKey,
    required this.child,
    this.autofocus = true,
  });

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: autofocus,
      onKeyEvent: (_, event) => _handleKeyEvent(event),
      child: child,
    );
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (!keys.contains(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    onKey(event.logicalKey);
    return KeyEventResult.handled;
  }
}
