import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'widget_utils.dart';

/// An [AnimatedSwitcher] that fades between children.
///
/// ```dart
/// FadingSwitcher(child: showTitle ? titleWidget : zeroWidget)
/// ```
class FadingSwitcher extends AnimatedSwitcher {
  /// Creates a fading switcher with the given [duration] and [curve].
  FadingSwitcher({
    super.duration = const Duration(milliseconds: 200),
    Curve curve = Curves.easeOut,
    super.child,
    super.key,
  }) : super(
          switchInCurve: curve,
          switchOutCurve: curve,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: child,
          ),
        );
}

/// An [AnimatedSwitcher] that combines a slide transition with a fade.
///
/// Use the static trajectory constants [dragLeft], [dragRight], [dropDown],
/// and [tossUp] for common slide directions, or pass a custom
/// [Animatable<Offset>].
///
/// ```dart
/// SlidingUnveiler(
///   duration: const Duration(milliseconds: 300),
///   trajectory: SlidingUnveiler.dropDown,
///   child: isVisible ? content : zeroWidget,
/// )
/// ```
class SlidingUnveiler extends AnimatedSwitcher {
  /// Creates a sliding unveiler.
  SlidingUnveiler({
    required super.duration,
    super.reverseDuration,
    Curve curve = Curves.easeOut,
    Animatable<Offset>? trajectory,
    super.child,
    super.key,
  }) : super(
          switchInCurve: curve,
          switchOutCurve: curve,
          layoutBuilder: _unveilerLayoutBuilder,
          transitionBuilder: (child, animation) => ClipRect(
            clipBehavior: Clip.antiAlias,
            child: SlideTransition(
              position: (trajectory ?? dropDown).animate(animation),
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            ),
          ),
        );

  /// Slides in from the right.
  static final Animatable<Offset> dragLeft = OffsetTween(dxBegin: 1);

  /// Slides in from the left.
  static final Animatable<Offset> dragRight = OffsetTween(dxBegin: -1);

  /// Slides down from above.
  static final Animatable<Offset> dropDown = OffsetTween(dyBegin: -1);

  /// Slides up from below.
  static final Animatable<Offset> tossUp = OffsetTween(dyBegin: 1);
}

/// An [AnimatedSwitcher] with a three-stage fade sequence: fade in to
/// [maxOpacity], hold, then settle to [opacity].
///
/// The weights (2:4:1) produce a quick appearance, a visible hold, and
/// a gentle fade to the final opacity.
///
/// ```dart
/// IlluminatingUnveiler(
///   opacity: 0.6,
///   duration: const Duration(milliseconds: 500),
///   child: highlight ? glowWidget : zeroWidget,
/// )
/// ```
class IlluminatingUnveiler extends AnimatedSwitcher {
  /// Creates an illuminating unveiler.
  IlluminatingUnveiler({
    required double opacity,
    double maxOpacity = 1,
    required super.duration,
    Curve curve = Curves.easeIn,
    super.child,
    super.key,
  }) : super(
          switchInCurve: curve,
          switchOutCurve: curve,
          layoutBuilder: _unveilerLayoutBuilder,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: TweenSequence([
              TweenSequenceItem(
                tween: Tween<double>(begin: 0, end: maxOpacity),
                weight: 2,
              ),
              TweenSequenceItem(
                tween: ConstantTween<double>(maxOpacity),
                weight: 4,
              ),
              TweenSequenceItem(
                tween: Tween<double>(begin: maxOpacity, end: opacity),
                weight: 1,
              ),
            ]).animate(animation),
            child: child,
          ),
        );
}

Widget _unveilerLayoutBuilder(
  Widget? currentChild,
  List<Widget> previousChildren,
) {
  if (currentChild?.isZero ?? true) {
    return AnimatedSwitcher.defaultLayoutBuilder(
      currentChild,
      previousChildren,
    );
  }
  return currentChild!;
}

/// A [Tween] for [Offset] with independent begin/end control over dx and dy.
///
/// Convenience alternative to `Tween<Offset>(begin: ..., end: ...)` when
/// you want to specify each axis independently with shared defaults.
///
/// ```dart
/// OffsetTween(dxBegin: 1)        // slides from (1, 0) to (0, 0)
/// OffsetTween(dyBegin: -1)       // slides from (0, -1) to (0, 0)
/// OffsetTween(dx: 0.5, dy: 0.5)  // constant offset (0.5, 0.5)
/// ```
class OffsetTween extends Tween<Offset> {
  /// Creates an offset tween.
  ///
  /// [dx] / [dy] set both begin and end for that axis.
  /// [dxBegin], [dxEnd], [dyBegin], [dyEnd] override individual endpoints.
  OffsetTween({
    double? dx,
    double? dxBegin,
    double? dxEnd,
    double? dy,
    double? dyBegin,
    double? dyEnd,
  }) : super(
          begin: Offset(
            dxBegin ?? dx ?? 0,
            dyBegin ?? dy ?? 0,
          ),
          end: Offset(
            dxEnd ?? dx ?? 0,
            dyEnd ?? dy ?? 0,
          ),
        );
}

/// A widget that applies a [BlendMode] to its child via a compositing layer.
///
/// Wraps the child in a `saveLayer` / `restore` pair with the specified
/// [blendMode] and [opacity].
///
/// ```dart
/// Blender(
///   blendMode: BlendMode.multiply,
///   opacity: 0.8,
///   child: Image.asset('overlay.png'),
/// )
/// ```
@immutable
class Blender extends SingleChildRenderObjectWidget {
  /// The blend mode to apply when compositing the child.
  final BlendMode blendMode;

  /// The opacity of the compositing layer (0.0 to 1.0).
  final double opacity;

  /// Creates a blender widget.
  const Blender({
    required this.blendMode,
    this.opacity = 1.0,
    super.child,
    super.key,
  });

  @override
  RenderObject createRenderObject(BuildContext context) =>
      BlendingRender(blendMode, opacity);

  @override
  void updateRenderObject(BuildContext context, BlendingRender renderObject) {
    renderObject
      ..blendMode = blendMode
      ..opacity = opacity;
  }
}

/// The [RenderProxyBox] used by [Blender] to apply blend mode compositing.
class BlendingRender extends RenderProxyBox {
  BlendMode _blendMode;
  double _opacity;

  /// Creates a [BlendingRender].
  BlendingRender(this._blendMode, this._opacity);

  /// The blend mode to apply when compositing.
  BlendMode get blendMode => _blendMode;
  set blendMode(BlendMode value) {
    if (_blendMode == value) return;
    _blendMode = value;
    markNeedsPaint();
  }

  /// The opacity of the compositing layer.
  double get opacity => _opacity;
  set opacity(double value) {
    if (_opacity == value) return;
    _opacity = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.canvas.saveLayer(
      offset & size,
      Paint()
        ..blendMode = _blendMode
        ..color = Colors.white.withValues(alpha: _opacity),
    );
    super.paint(context, offset);
    context.canvas.restore();
  }
}
