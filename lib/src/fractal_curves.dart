import 'dart:math';
import 'dart:ui' show Offset;

// ── Koch Snowflake ──────────────────────────────────────────────────────────

/// Returns the Koch generator scale factor for the given [theta] in radians.
///
/// Each sub-edge is this fraction of its parent edge length:
/// `1 / (2 * (1 + cos(theta)))`.
///
/// Throws [ArgumentError] if [theta] is not finite.
double kochScaleFactor(double theta) {
  _validateFiniteDouble(theta, 'theta');
  return 1.0 / (2.0 * (1.0 + cos(theta)));
}

/// Generates a Koch snowflake as a list of points.
///
/// The snowflake is formed by taking the [initiator] polygon and recursively
/// subdividing each edge with a Koch generator whose bump angle is [theta]
/// (in radians). [depth] controls the recursion level (0 returns the original
/// initiator polygon).
///
/// The returned list starts at the first point of the first edge and ends at
/// the last point of the last edge (which equals the first initiator vertex,
/// closing the polygon).
///
/// Throws [ArgumentError] if:
/// - [depth] is negative
/// - [theta] is not finite
/// - [initiator] has fewer than 2 points
List<Offset> kochSnowflake({
  required int depth,
  required double theta,
  required List<Offset> initiator,
}) {
  if (depth < 0) {
    throw ArgumentError('depth must be non-negative, got $depth');
  }
  _validateFiniteDouble(theta, 'theta');
  if (initiator.length < _minInitiatorPoints) {
    throw ArgumentError(
      'initiator must have at least $_minInitiatorPoints points, '
      'got ${initiator.length}',
    );
  }

  final scaleFactor = kochScaleFactor(theta);
  final points = <Offset>[];

  for (var i = 0; i < initiator.length; i++) {
    final p1 = initiator[i];
    final p2 = initiator[(i + 1) % initiator.length];
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final baseTheta = atan2(dy, dx);
    final length = sqrt(dx * dx + dy * dy);

    // Add the starting point of this edge.
    if (i == 0) points.add(p1);

    _kochEdge(
      depth: depth,
      x: p1.dx,
      y: p1.dy,
      theta: baseTheta,
      dist: length,
      scaleFactor: scaleFactor,
      thetaRadians: theta,
      points: points,
    );
  }

  return points;
}

/// Recursively subdivides a single edge and appends endpoint offsets.
void _kochEdge({
  required int depth,
  required double x,
  required double y,
  required double theta,
  required double dist,
  required double scaleFactor,
  required double thetaRadians,
  required List<Offset> points,
}) {
  if (depth <= 0) {
    final x2 = x + dist * cos(theta);
    final y2 = y + dist * sin(theta);
    points.add(Offset(x2, y2));
    return;
  }

  final subDist = dist * scaleFactor;
  var currentX = x;
  var currentY = y;
  var currentTheta = theta;

  for (var i = 0; i < _kochGeneratorSegments; i++) {
    currentTheta += _kochGeneratorMultipliers[i] * thetaRadians;
    _kochEdge(
      depth: depth - 1,
      x: currentX,
      y: currentY,
      theta: currentTheta,
      dist: subDist,
      scaleFactor: scaleFactor,
      thetaRadians: thetaRadians,
      points: points,
    );
    final last = points.last;
    currentX = last.dx;
    currentY = last.dy;
  }
}

/// Number of segments in the Koch generator.
const _kochGeneratorSegments = 4;

/// Angle multipliers for each Koch generator segment: [0, +1, -2, +1].
const _kochGeneratorMultipliers = [0.0, 1.0, -2.0, 1.0];

/// Minimum number of initiator points for a closed polygon.
const _minInitiatorPoints = 2;

// ── Hilbert Curve ───────────────────────────────────────────────────────────

/// Generates points for a Hilbert space-filling curve of the given [depth].
///
/// The curve fills a square of the given [size], starting at (0, 0).
/// The returned list contains `4^depth` points (including the start).
///
/// Throws [ArgumentError] if:
/// - [depth] is less than 1
/// - [size] is not finite or is negative
List<Offset> hilbertCurve(int depth, double size) {
  if (depth < 1) {
    throw ArgumentError('depth must be at least 1, got $depth');
  }
  _validateFiniteDouble(size, 'size');
  if (size < 0) {
    throw ArgumentError('size must be non-negative, got $size');
  }

  final divisor = (1 << depth) - 1; // 2^depth - 1
  final segmentLength = divisor > 0 ? size / divisor : 0.0;

  // Track current position via a mutable list (single-element for pass by ref).
  final pos = [0.0, 0.0];
  final points = <Offset>[const Offset(0, 0)];

  _hilbert(pos, points, depth, segmentLength, 0);

  return points;
}

/// Recursively appends Hilbert curve segments.
///
/// [dx] and [dy] define the primary direction for this recursion level.
void _hilbert(
  List<double> pos,
  List<Offset> points,
  int depth,
  double dx,
  double dy,
) {
  if (depth <= 0) return;

  if (depth > 1) _hilbert(pos, points, depth - 1, dy, dx);
  // Move by (dx, dy).
  pos[0] += dx;
  pos[1] += dy;
  points.add(Offset(pos[0], pos[1]));

  if (depth > 1) _hilbert(pos, points, depth - 1, dx, dy);
  // Move by (dy, dx).
  pos[0] += dy;
  pos[1] += dx;
  points.add(Offset(pos[0], pos[1]));

  if (depth > 1) _hilbert(pos, points, depth - 1, dx, dy);
  // Move by (-dx, -dy).
  pos[0] -= dx;
  pos[1] -= dy;
  points.add(Offset(pos[0], pos[1]));

  if (depth > 1) _hilbert(pos, points, depth - 1, -dy, -dx);
}

// ── Peano Curve ─────────────────────────────────────────────────────────────

/// Generates points for a Peano space-filling curve of the given [depth].
///
/// The curve fills a square of the given [size], starting at (0, 0).
/// The returned list contains `9^depth + 1` points (including the start).
///
/// Throws [ArgumentError] if:
/// - [depth] is less than 1
/// - [size] is not finite or is negative
List<Offset> peanoCurve(int depth, double size) {
  if (depth < 1) {
    throw ArgumentError('depth must be at least 1, got $depth');
  }
  _validateFiniteDouble(size, 'size');
  if (size < 0) {
    throw ArgumentError('size must be non-negative, got $size');
  }

  final points = <Offset>[const Offset(0, 0)];
  _peano(points, depth, 0, size);
  return points;
}

/// Recursively builds the Peano curve as a list of points.
///
/// At each level the step (dx, dy) is divided by 3 and 9 sub-curves are
/// drawn, alternating the roles of dx/dy to create the space-filling pattern.
void _peano(List<Offset> points, int d, double dx, double dy) {
  if (d <= 0) {
    final last = points.last;
    points.add(Offset(last.dx + dx, last.dy + dy));
    return;
  }

  final dx3 = dx / _peanoStepDivisor;
  final dy3 = dy / _peanoStepDivisor;

  _peano(points, d - 1, dx3, dy3);
  _peano(points, d - 1, dy3, dx3);
  _peano(points, d - 1, dx3, dy3);
  _peano(points, d - 1, -dy3, -dx3);
  _peano(points, d - 1, -dx3, -dy3);
  _peano(points, d - 1, -dy3, -dx3);
  _peano(points, d - 1, dx3, dy3);
  _peano(points, d - 1, dy3, dx3);
  _peano(points, d - 1, dx3, dy3);
}

/// Peano curve step divisor: each recursion divides step by 3.
const _peanoStepDivisor = 3.0;

// ── Chaos Game ──────────────────────────────────────────────────────────────

/// Runs the chaos game IFS attractor.
///
/// Starting from a random point (or the midpoint of the first two anchors),
/// the algorithm repeatedly picks a random anchor and moves [ratio] of the
/// way toward it, recording each intermediate point.
///
/// Returns a list of [iterations] points (not counting the initial position).
///
/// The anchor coordinates are used as-is; no scaling is applied. Pass anchors
/// in whatever coordinate space you need.
///
/// Throws [ArgumentError] if:
/// - [anchors] has fewer than 2 points
/// - [iterations] is negative
/// - [ratio] is not finite
List<Offset> chaosGame({
  required List<Offset> anchors,
  required int iterations,
  double ratio = 0.5,
  Random? rng,
}) {
  if (anchors.length < _minChaosAnchors) {
    throw ArgumentError(
      'anchors must have at least $_minChaosAnchors points, '
      'got ${anchors.length}',
    );
  }
  if (iterations < 0) {
    throw ArgumentError('iterations must be non-negative, got $iterations');
  }
  _validateFiniteDouble(ratio, 'ratio');

  final random = rng ?? Random();
  final numAnchors = anchors.length;

  // Start at the midpoint of the first two anchors.
  var x = (anchors[0].dx + anchors[1].dx) / 2;
  var y = (anchors[0].dy + anchors[1].dy) / 2;

  final points = <Offset>[];
  for (var i = 0; i < iterations; i++) {
    final anchor = anchors[random.nextInt(numAnchors)];
    x = x + (anchor.dx - x) * ratio;
    y = y + (anchor.dy - y) * ratio;
    points.add(Offset(x, y));
  }

  return points;
}

/// Minimum number of anchor points for the chaos game.
const _minChaosAnchors = 2;

// ── Pickover Attractor ──────────────────────────────────────────────────────

/// Iterates the Pickover 3D strange attractor system.
///
/// The dynamical system is:
/// ```
/// x' = sin(a * y) - z * cos(b * x)
/// y' = z * sin(c * x) - cos(d * y)
/// z' = e * sin(x)
/// ```
///
/// Returns [iterations] points as `(x, y, z)` tuples.
///
/// Throws [ArgumentError] if:
/// - [iterations] is negative
/// - any of [a], [b], [c], [d], [e], [x0], [y0], [z0] is not finite
List<(double, double, double)> pickoverAttractor({
  required double a,
  required double b,
  required double c,
  required double d,
  required double e,
  double x0 = 0,
  double y0 = 0,
  double z0 = 0,
  required int iterations,
}) {
  _validateFiniteDouble(a, 'a');
  _validateFiniteDouble(b, 'b');
  _validateFiniteDouble(c, 'c');
  _validateFiniteDouble(d, 'd');
  _validateFiniteDouble(e, 'e');
  _validateFiniteDouble(x0, 'x0');
  _validateFiniteDouble(y0, 'y0');
  _validateFiniteDouble(z0, 'z0');
  if (iterations < 0) {
    throw ArgumentError('iterations must be non-negative, got $iterations');
  }

  var x = x0;
  var y = y0;
  var z = z0;

  final result = <(double, double, double)>[];
  for (var i = 0; i < iterations; i++) {
    final x2 = sin(a * y) - z * cos(b * x);
    final y2 = z * sin(c * x) - cos(d * y);
    z = e * sin(x);
    x = x2;
    y = y2;
    result.add((x, y, z));
  }

  return result;
}

// ── Shared Validation ───────────────────────────────────────────────────────

void _validateFiniteDouble(double value, String name) {
  if (!value.isFinite) {
    throw ArgumentError('$name must be finite, got $value');
  }
}
