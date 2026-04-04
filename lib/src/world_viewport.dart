import 'dart:ui';

import 'range_mapper.dart';

/// Maps between world coordinates and screen pixels for a rectangular viewport.
///
/// Wraps a world-coordinate [Rect] and provides [RangeMapper]-based
/// conversion between world space and screen space. By default, the Y axis
/// is flipped so that world-Y increases upward (mathematical convention)
/// while screen-Y increases downward (Flutter convention).
class WorldViewport {
  /// The world-coordinate rectangle defining the visible region.
  final Rect worldRect;

  /// Creates a viewport for the given world-coordinate rectangle.
  ///
  /// Throws [ArgumentError] if [worldRect] has zero width or height, or
  /// contains non-finite values.
  WorldViewport(this.worldRect) {
    if (!worldRect.left.isFinite ||
        !worldRect.top.isFinite ||
        !worldRect.right.isFinite ||
        !worldRect.bottom.isFinite) {
      throw ArgumentError('worldRect must have finite bounds, got $worldRect');
    }
    if (worldRect.width == 0 || worldRect.height == 0) {
      throw ArgumentError(
        'worldRect must have non-zero width and height, got $worldRect',
      );
    }
  }

  /// Returns a [RangeMapper] for the X axis, mapping world X to screen X.
  RangeMapper xMapper(Size size) => RangeMapper(
        inputMin: worldRect.left,
        inputMax: worldRect.right,
        outputMin: 0,
        outputMax: size.width,
      );

  /// Returns a [RangeMapper] for the Y axis, mapping world Y to screen Y.
  ///
  /// When [flipY] is true (the default), world-Y increases upward while
  /// screen-Y increases downward.
  RangeMapper yMapper(Size size, {bool flipY = true}) => RangeMapper(
        inputMin: worldRect.top,
        inputMax: worldRect.bottom,
        outputMin: flipY ? size.height : 0,
        outputMax: flipY ? 0 : size.height,
      );

  /// Converts a world-coordinate [Offset] to screen pixels.
  Offset worldToScreen(Offset world, Size size, {bool flipY = true}) => Offset(
        xMapper(size).map(world.dx),
        yMapper(size, flipY: flipY).map(world.dy),
      );

  /// Converts a screen-pixel [Offset] to world coordinates.
  Offset screenToWorld(Offset screen, Size size, {bool flipY = true}) => Offset(
        RangeMapper(
          inputMin: 0,
          inputMax: size.width,
          outputMin: worldRect.left,
          outputMax: worldRect.right,
        ).map(screen.dx),
        RangeMapper(
          inputMin: 0,
          inputMax: size.height,
          outputMin: flipY ? worldRect.bottom : worldRect.top,
          outputMax: flipY ? worldRect.top : worldRect.bottom,
        ).map(screen.dy),
      );

  /// Converts a world-space radius to screen pixels using the X axis scale.
  double radiusToScreenX(double radius, Size size) =>
      radius / worldRect.width * size.width;

  /// Converts a world-space radius to screen pixels using the Y axis scale.
  double radiusToScreenY(double radius, Size size) =>
      radius / worldRect.height * size.height;
}

/// Constrains a world-coordinate [Rect] to stay within [bounds], optionally
/// enforcing minimum width and height.
///
/// If the rect is wider/taller than the bounds, it is centred on the bounds
/// axis. Otherwise it is shifted to stay inside.
Rect clampWorldRect(
  Rect rect,
  Rect bounds, {
  double? minWidth,
  double? minHeight,
}) {
  var width = rect.width;
  var height = rect.height;
  if (minWidth != null) {
    width = width.clamp(minWidth, bounds.width).toDouble();
  }
  if (minHeight != null) {
    height = height.clamp(minHeight, bounds.height).toDouble();
  }

  var result =
      Rect.fromCenter(center: rect.center, width: width, height: height);

  if (result.width >= bounds.width) {
    result = Rect.fromCenter(
      center: Offset(bounds.center.dx, result.center.dy),
      width: result.width,
      height: result.height,
    );
  } else {
    if (result.left < bounds.left) {
      result = result.shift(Offset(bounds.left - result.left, 0));
    }
    if (result.right > bounds.right) {
      result = result.shift(Offset(bounds.right - result.right, 0));
    }
  }

  if (result.height >= bounds.height) {
    result = Rect.fromCenter(
      center: Offset(result.center.dx, bounds.center.dy),
      width: result.width,
      height: result.height,
    );
  } else {
    if (result.top < bounds.top) {
      result = result.shift(Offset(0, bounds.top - result.top));
    }
    if (result.bottom > bounds.bottom) {
      result = result.shift(Offset(0, bounds.bottom - result.bottom));
    }
  }

  return result;
}

/// Adjusts a world-coordinate [Rect] to match the aspect ratio of [size].
///
/// The rect is expanded (never shrunk) along whichever axis is too narrow,
/// keeping the centre unchanged.
Rect fitWorldRectToAspect(Rect rect, Size size) {
  if (size.width <= 0 || size.height <= 0) return rect;

  final viewAspect = size.height / size.width;
  final worldAspect = rect.height / rect.width;
  if (worldAspect > viewAspect) {
    return Rect.fromCenter(
      center: rect.center,
      width: rect.height / viewAspect,
      height: rect.height,
    );
  }
  return Rect.fromCenter(
    center: rect.center,
    width: rect.width,
    height: rect.width * viewAspect,
  );
}
