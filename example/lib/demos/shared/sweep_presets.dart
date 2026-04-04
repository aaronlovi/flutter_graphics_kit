import 'dart:math';

import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

// ---------------------------------------------------------------------------
// Curve shape generators for sweep-surface demos (Ch14/Trans, Ch15/Trans,
// Ch15/Trans2). These produce closed or open 2D profile curves as (x, z)
// pairs in the XZ plane.
// ---------------------------------------------------------------------------

/// Geometry constants shared by the sweep demos.
const sweepLineExtent = 2.0;
const sweepSquareExtent = 2.0;
const sweepOffSquareMin = 1.0;
const sweepOffSquareMax = 3.0;
const sweepCircleRadius = 2.0;
const sweepOffCircleRadius = 1.0;
const sweepOffCircleOffset = 2.0;
const sweepStarOuterRadius = 2.0;
const sweepStarInnerRadius = 1.0;
const sweepStarPoints = 5;
const sweepSemicircleRadius = 2.0;
const sweepHexagonRadius = 3.0;
const sweepHexagonSides = 6;
const sweepOffHexRadius = 2.0;
const sweepCircleSegments = 16;

/// A line segment from (-extent, 0) to (extent, 0).
List<(double, double)> sweepLineSegment({
  double extent = sweepLineExtent,
}) =>
    [(-extent, 0), (extent, 0)];

/// A triangle inscribed in a circle of the given radius.
List<(double, double)> sweepTriangle({
  double radius = sweepCircleRadius,
}) =>
    [
      (radius * cos(0), radius * sin(0)),
      (radius * cos(4 * pi / 3), radius * sin(4 * pi / 3)),
      (radius * cos(2 * pi / 3), radius * sin(2 * pi / 3)),
      (radius * cos(0), radius * sin(0)),
    ];

/// A square centred at the origin.
List<(double, double)> sweepSquare({
  double extent = sweepSquareExtent,
}) =>
    [(-extent, -extent), (-extent, extent), (extent, extent), (extent, -extent),
     (-extent, -extent)];

/// An off-centre square.
List<(double, double)> sweepOffCenterSquare({
  double lo = sweepOffSquareMin,
  double hi = sweepOffSquareMax,
}) =>
    [(lo, lo), (lo, hi), (hi, hi), (hi, lo), (lo, lo)];

/// A circle centred at the origin.
List<(double, double)> sweepCircle({
  double radius = sweepCircleRadius,
  int segments = sweepCircleSegments,
}) {
  final points = <(double, double)>[];
  final dTheta = 2 * pi / segments;
  for (var i = 0; i < segments; i++) {
    final theta = i * dTheta;
    points.add((radius * cos(theta), radius * sin(theta)));
  }
  points.add((radius, 0.0)); // close
  return points;
}

/// An off-centre circle.
List<(double, double)> sweepOffCenterCircle({
  double radius = sweepOffCircleRadius,
  double offset = sweepOffCircleOffset,
  int segments = sweepCircleSegments,
}) {
  final points = <(double, double)>[];
  final dTheta = 2 * pi / segments;
  for (var i = 0; i < segments; i++) {
    final theta = i * dTheta;
    points.add((offset + radius * cos(theta), offset + radius * sin(theta)));
  }
  points.add((offset + radius, offset)); // close
  return points;
}

/// A 5-pointed star.
List<(double, double)> sweepStar({
  double outerRadius = sweepStarOuterRadius,
  double innerRadius = sweepStarInnerRadius,
  int numPoints = sweepStarPoints,
}) {
  final points = <(double, double)>[];
  final dTheta = 2 * pi / numPoints / 2;
  var theta = pi;
  for (var i = 0; i < numPoints; i++) {
    points.add((outerRadius * cos(theta), outerRadius * sin(theta)));
    theta += dTheta;
    points.add((innerRadius * cos(theta), innerRadius * sin(theta)));
    theta += dTheta;
  }
  points.add((outerRadius * cos(pi), outerRadius * sin(pi))); // close
  return points;
}

/// A semicircle (upper half).
List<(double, double)> sweepSemicircle({
  double radius = sweepSemicircleRadius,
  int segments = sweepCircleSegments,
}) {
  final points = <(double, double)>[];
  final halfSteps = segments ~/ 2;
  final dTheta = pi / halfSteps;
  for (var i = 0; i <= halfSteps; i++) {
    final theta = i * dTheta;
    points.add((radius * cos(theta), radius * sin(theta)));
  }
  return points;
}

/// A regular hexagon centred at the origin.
List<(double, double)> sweepHexagon({
  double radius = sweepHexagonRadius,
  int sides = sweepHexagonSides,
}) {
  final points = <(double, double)>[];
  final dTheta = 2 * pi / sides;
  for (var i = 0; i <= sides; i++) {
    final theta = i * dTheta;
    points.add((radius * cos(theta), radius * sin(theta)));
  }
  return points;
}

/// An off-centre hexagon (shifted up by its radius).
List<(double, double)> sweepOffCenterHexagon({
  double radius = sweepOffHexRadius,
  int sides = sweepHexagonSides,
}) {
  final points = <(double, double)>[];
  final dTheta = 2 * pi / sides;
  for (var i = 0; i <= sides; i++) {
    final theta = i * dTheta;
    points.add((radius * cos(theta), radius + radius * sin(theta)));
  }
  return points;
}

// ---------------------------------------------------------------------------
// Transformation sequence builders for sweep-surface demos.
// ---------------------------------------------------------------------------

/// Transformation constants shared by the sweep demos.
const sweepShortSteps = 9;
const sweepLongSteps = 18;
const sweepShortYDivisor = 2.0;
const sweepLongYDivisor = 4.0;
const sweepTwistDtheta = pi / 12;
const sweepWaverAmplitude = pi / 2;
const sweepGrowScaleDivisor = 9.0;
const sweepShrinkGrowFrequency = 2.0;
const sweepShrinkGrowAmplitude = 0.5;

/// Translate up + twist around Y axis.
List<Matrix4x4> sweepUpTwist() {
  final result = <Matrix4x4>[];
  for (var i = 1; i <= sweepShortSteps; i++) {
    final y = i / sweepShortYDivisor;
    final theta = i * sweepTwistDtheta;
    final a = Matrix4x4.translate(0, y, 0);
    final b = Matrix4x4.rotateY(theta);
    result.add(a * b);
  }
  return result;
}

/// Translate up + shrink to a point.
List<Matrix4x4> sweepUpShrink() {
  final result = <Matrix4x4>[];
  for (var i = 1; i <= sweepShortSteps; i++) {
    final y = i / sweepShortYDivisor;
    final s = (sweepShortSteps - i) / sweepShortSteps;
    final a = Matrix4x4.scale(s, 1, s);
    final b = Matrix4x4.translate(0, y, 0);
    result.add(a * b);
  }
  return result;
}

/// Translate up + shrink + twist.
List<Matrix4x4> sweepUpShrinkTwist() {
  final result = <Matrix4x4>[];
  for (var i = 1; i <= sweepShortSteps; i++) {
    final y = i / sweepShortYDivisor;
    final s = (sweepShortSteps - i) / sweepShortSteps;
    final theta = i * sweepTwistDtheta;
    final a = Matrix4x4.scale(s, 1, s);
    final b = Matrix4x4.translate(0, y, 0);
    final ab = a * b;
    final c = Matrix4x4.rotateY(theta);
    result.add(ab * c);
  }
  return result;
}

/// Translate up with oscillating scale.
List<Matrix4x4> sweepUpShrinkGrow() {
  final result = <Matrix4x4>[];
  for (var i = 1; i <= sweepLongSteps; i++) {
    final y = i / sweepLongYDivisor;
    final theta = i * sweepTwistDtheta;
    final s = 1 +
        sin(sweepShrinkGrowFrequency * theta) * sweepShrinkGrowAmplitude;
    final a = Matrix4x4.scale(s, 1, s);
    final b = Matrix4x4.translate(0, y, 0);
    result.add(a * b);
  }
  return result;
}

/// Wobbling Z-rotation + translation (the "weird" preset).
List<Matrix4x4> sweepWeird() {
  final result = <Matrix4x4>[];
  for (var i = 1; i <= sweepLongSteps; i++) {
    final y = i / sweepLongYDivisor;
    final theta = i * sweepTwistDtheta;
    final a = Matrix4x4.rotateZ(sweepWaverAmplitude * sin(theta));
    final b = Matrix4x4.translate(0, y, 0);
    result.add(a * b);
  }
  return result;
}

/// Growing scale + Z-rotation wobble.
List<Matrix4x4> sweepGrowRotate() {
  final result = <Matrix4x4>[];
  for (var i = 1; i <= sweepLongSteps; i++) {
    final theta = i * sweepTwistDtheta;
    final s = i / sweepGrowScaleDivisor;
    final a = Matrix4x4.rotateZ(sweepWaverAmplitude * sin(theta));
    final b = Matrix4x4.scale(s, s, s);
    result.add(a * b);
  }
  return result;
}

/// Full rotation around a single axis.
List<Matrix4x4> sweepAxisRotate(Matrix4x4 Function(double) rotateFactory) {
  final result = <Matrix4x4>[];
  final dTheta = 2 * pi / sweepLongSteps;
  for (var i = 1; i <= sweepLongSteps; i++) {
    result.add(rotateFactory(i * dTheta));
  }
  return result;
}
