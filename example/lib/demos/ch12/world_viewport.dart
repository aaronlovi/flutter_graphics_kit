import 'dart:ui';

import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Maps between world coordinates and screen pixels for a rectangular viewport.
class WorldViewport {
  final Rect worldRect;

  const WorldViewport(this.worldRect);

  RangeMapper xMapper(Size size) => RangeMapper(
    inputMin: worldRect.left,
    inputMax: worldRect.right,
    outputMin: 0,
    outputMax: size.width,
  );

  RangeMapper yMapper(Size size, {bool flipY = true}) => RangeMapper(
    inputMin: worldRect.top,
    inputMax: worldRect.bottom,
    outputMin: flipY ? size.height : 0,
    outputMax: flipY ? 0 : size.height,
  );

  Offset worldToScreen(Offset world, Size size, {bool flipY = true}) => Offset(
    xMapper(size).map(world.dx),
    yMapper(size, flipY: flipY).map(world.dy),
  );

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

  double radiusToScreenX(double radius, Size size) =>
      radius / worldRect.width * size.width;

  double radiusToScreenY(double radius, Size size) =>
      radius / worldRect.height * size.height;
}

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

  var result = Rect.fromCenter(center: rect.center, width: width, height: height);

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
