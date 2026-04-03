import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../constants.dart';
import '../../utils.dart';

/// A bouncing ball with position, velocity, radius, and color.
///
/// Shared across the Ch8 bounce demos (Bounce1, Bounce1b, Bounce2, Bounce2b).
class BounceBall {
  double x;
  double y;
  double dx;
  double dy;
  final double radius;
  final Color color;

  BounceBall({
    required this.x,
    required this.y,
    required this.dx,
    required this.dy,
    required this.radius,
    required this.color,
  });
}

/// Shared constants and helpers for the Ch8 bounce demos.
abstract final class BounceDefaults {
  static const defaultNumBalls = 20;
  static const minBalls = 1;
  static const maxBalls = 100;
  static const minFps = 1;
  static const maxFps = 60;
  static const minBallRadius = 5.0;
  static const maxBallRadius = 15.0;
  static const maxInitialSpeed = 10.0;
  static const _maxIntSpeed = 10;
  static const _intVelocityRange = _maxIntSpeed * 2 + 1;
  static const backgroundRectCount = 10;
  static const backgroundMinDimension = 10.0;
  static const backgroundDimensionFraction = 1.0 / 3.0;
  static const controlPanelWidth = 220.0;
  static const fpsDisplayFontSize = 12.0;
  static const fpsDecimalPlaces = 1;
  static const backgroundColor = Color(0xFFFFFFFF);

  /// Creates a list of [BounceBall]s with random positions, velocities, and
  /// colors within the given [courtWidth] x [courtHeight] bounds.
  ///
  /// When [integerVelocity] is true (the default for Bounce1/1b which mirror
  /// VB6's `Int(21 * Rnd - 10)` pattern), velocities are rounded to integers.
  static List<BounceBall> createBalls({
    required int count,
    required double courtWidth,
    required double courtHeight,
    bool integerVelocity = false,
  }) =>
      List.generate(count, (_) {
        final radius = minBallRadius +
            rng.nextDouble() * (maxBallRadius - minBallRadius);
        final x = radius +
            rng.nextDouble() *
                (courtWidth - radius * 2).clamp(0, double.infinity);
        final y = radius +
            rng.nextDouble() *
                (courtHeight - radius * 2).clamp(0, double.infinity);

        final double dx;
        final double dy;
        if (integerVelocity) {
          dx = (rng.nextInt(_intVelocityRange) - _maxIntSpeed).toDouble();
          dy = (rng.nextInt(_intVelocityRange) - _maxIntSpeed).toDouble();
        } else {
          dx = (rng.nextDouble() * 2 - 1) * maxInitialSpeed;
          dy = (rng.nextDouble() * 2 - 1) * maxInitialSpeed;
        }

        return BounceBall(
          x: x,
          y: y,
          dx: dx,
          dy: dy,
          radius: radius,
          color: qbColors[rng.nextInt(qbColors.length)],
        );
      });

  /// Advances all [balls] by one step, bouncing off the walls of the
  /// [courtWidth] x [courtHeight] court using the VB6 reflection formula.
  static void updateBalls(
    List<BounceBall> balls, {
    required double courtWidth,
    required double courtHeight,
  }) {
    for (final ball in balls) {
      ball.x += ball.dx;
      if (ball.x < ball.radius) {
        ball.x = 2 * ball.radius - ball.x;
        ball.dx = -ball.dx;
      } else if (ball.x > courtWidth - ball.radius) {
        ball.x = 2 * (courtWidth - ball.radius) - ball.x;
        ball.dx = -ball.dx;
      }

      ball.y += ball.dy;
      if (ball.y < ball.radius) {
        ball.y = 2 * ball.radius - ball.y;
        ball.dy = -ball.dy;
      } else if (ball.y > courtHeight - ball.radius) {
        ball.y = 2 * (courtHeight - ball.radius) - ball.y;
        ball.dy = -ball.dy;
      }
    }
  }

  /// Creates a list of random [ColoredRect]s for the background.
  static List<ColoredRect> createBackgroundRects({
    required double courtWidth,
    required double courtHeight,
  }) =>
      List.generate(backgroundRectCount, (_) {
        final rectW = backgroundMinDimension +
            rng.nextDouble() * courtWidth * backgroundDimensionFraction;
        final rectH = backgroundMinDimension +
            rng.nextDouble() * courtHeight * backgroundDimensionFraction;
        final x = rng.nextDouble() * courtWidth;
        final y = rng.nextDouble() * courtHeight;
        return ColoredRect(
          rect: Rect.fromLTWH(x, y, rectW, rectH),
          color: qbColors[rng.nextInt(qbColors.length)],
        );
      });

  /// Pre-renders the background (white fill + random rectangles) to a
  /// [ui.Image]. The caller must dispose the returned image.
  static ui.Image renderBackgroundImage({
    required double width,
    required double height,
  }) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = backgroundColor,
    );

    final rects = createBackgroundRects(
      courtWidth: width,
      courtHeight: height,
    );
    final paint = Paint();
    for (final bg in rects) {
      paint.color = bg.color;
      canvas.drawRect(bg.rect, paint);
    }

    final picture = recorder.endRecording();
    final image = picture.toImageSync(width.toInt(), height.toInt());
    picture.dispose();
    return image;
  }

  /// Draws balls as filled circles onto a [Canvas].
  static void drawBalls(Canvas canvas, List<BounceBall> balls) {
    final paint = Paint();
    for (final ball in balls) {
      paint.color = ball.color;
      canvas.drawCircle(Offset(ball.x, ball.y), ball.radius, paint);
    }
  }

  /// Draws balls as filled circles with a stroke outline onto a [Canvas].
  static void drawBallsWithStroke(
    Canvas canvas,
    List<BounceBall> balls, {
    required double strokeWidth,
  }) {
    final fillPaint = Paint();
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    for (final ball in balls) {
      final center = Offset(ball.x, ball.y);
      fillPaint.color = ball.color;
      strokePaint.color = ball.color;
      canvas.drawCircle(center, ball.radius, fillPaint);
      canvas.drawCircle(center, ball.radius, strokePaint);
    }
  }
}
