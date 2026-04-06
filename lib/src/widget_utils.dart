import 'package:flutter/material.dart';

/// A constant zero-size widget (SizedBox.shrink).
///
/// Use as a sentinel for "no widget" instead of returning `null` or an
/// empty Container. Test with [WidgetZeroExtensions.isZero].
const Widget zeroWidget = _ZeroWidget();

@immutable
final class _ZeroWidget extends SizedBox {
  const _ZeroWidget() : super.shrink();
}

/// Extensions on [Widget] for testing and conditional wrapping.
extension WidgetZeroExtensions on Widget {
  /// Whether this widget is the [zeroWidget] sentinel.
  bool get isZero => this is _ZeroWidget;

  /// Whether this widget is **not** the [zeroWidget] sentinel.
  bool get isNotZero => this is! _ZeroWidget;
}

/// Conditional wrapping extensions on [Widget].
extension WidgetWrappingExtensions on Widget {
  /// Wraps this widget in an [InkWell] if any gesture callback is non-null.
  ///
  /// Returns the widget unchanged if all callbacks are null, avoiding an
  /// unnecessary [InkWell] in the widget tree.
  Widget maybeWrapInInkWell({
    GestureTapCallback? onTap,
    GestureTapCallback? onDoubleTap,
    GestureLongPressCallback? onLongPress,
    GestureTapDownCallback? onTapDown,
    GestureTapUpCallback? onTapUp,
    GestureTapCallback? onTapCancel,
  }) {
    if (onTap == null &&
        onDoubleTap == null &&
        onLongPress == null &&
        onTapDown == null &&
        onTapUp == null &&
        onTapCancel == null) {
      return this;
    }
    return InkWell(
      onTap: onTap,
      onDoubleTap: onDoubleTap,
      onLongPress: onLongPress,
      onTapDown: onTapDown,
      onTapUp: onTapUp,
      onTapCancel: onTapCancel,
      child: this,
    );
  }

  /// Wraps this widget in a [ColorFiltered] if [color] has non-zero opacity.
  ///
  /// Returns the widget unchanged if [color] is null or fully transparent.
  Widget maybeColorFilter(
    Color? color, {
    BlendMode blendMode = BlendMode.srcIn,
  }) {
    if ((color?.a ?? 0) <= 0) return this;
    return ColorFiltered(
      colorFilter: color!.toColorFilter(blendMode: blendMode),
      child: this,
    );
  }
}

/// Extension on [Color] for creating [ColorFilter] instances.
extension ColorFilterExtension on Color {
  /// Creates a [ColorFilter] from this colour with the given [blendMode].
  ColorFilter toColorFilter({BlendMode blendMode = BlendMode.srcIn}) =>
      ColorFilter.mode(this, blendMode);
}

/// Mixin for [State] subclasses that provides a safe [stateChanged] method.
///
/// Calls `setState(() {})` only if the widget is still [mounted], preventing
/// errors from async operations that complete after disposal.
///
/// ```dart
/// class _MyWidgetState extends State<MyWidget> with WidgetStateMixin {
///   void _onDataLoaded() => stateChanged();
/// }
/// ```
mixin WidgetStateMixin<T extends StatefulWidget> on State<T> {
  /// Triggers a rebuild if the widget is still mounted.
  void stateChanged() {
    if (mounted) setState(() {});
  }
}
