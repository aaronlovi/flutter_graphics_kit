import 'dart:math';
import 'dart:ui';

void _validateFiniteOffset(String name, Offset point) {
  if (!point.dx.isFinite || !point.dy.isFinite) {
    throw ArgumentError('$name must have finite coordinates, got $point');
  }
}

void _validateFiniteDouble(String name, double value) {
  if (!value.isFinite) {
    throw ArgumentError('$name must be finite, got $value');
  }
}

/// Applies a wave distortion to [point], displacing x by a sine function of y
/// and y by a sine function of x.
///
/// - [amplitude] controls the maximum displacement in pixels.
/// - [frequency] controls how rapidly the wave oscillates (in radians per
///   pixel; higher values produce tighter waves).
///
/// The transformation is:
///   x' = x + amplitude * sin(y * frequency)
///   y' = y + amplitude * sin(x * frequency)
Offset waveDistort(
  Offset point, {
  required double amplitude,
  required double frequency,
}) {
  _validateFiniteOffset('point', point);
  _validateFiniteDouble('amplitude', amplitude);
  _validateFiniteDouble('frequency', frequency);

  return Offset(
    point.dx + amplitude * sin(point.dy * frequency),
    point.dy + amplitude * sin(point.dx * frequency),
  );
}

/// Applies a twist distortion to [point], rotating it around [center] by an
/// angle proportional to its distance from [center].
///
/// - [strength] controls how quickly the twist angle grows with distance.
///   A value of 0 produces no distortion. The rotation angle at distance r
///   from the centre is `r * strength`.
/// - [center] is the pivot of the twist (defaults to the origin).
Offset twistDistort(
  Offset point, {
  required double strength,
  Offset center = Offset.zero,
}) {
  _validateFiniteOffset('point', point);
  _validateFiniteDouble('strength', strength);
  _validateFiniteOffset('center', center);

  final dx = point.dx - center.dx;
  final dy = point.dy - center.dy;
  final r = sqrt(dx * dx + dy * dy);
  final angle = r * strength;
  final sinA = sin(angle);
  final cosA = cos(angle);
  return Offset(
    center.dx + dx * cosA - dy * sinA,
    center.dy + dx * sinA + dy * cosA,
  );
}

/// Applies a fish-eye distortion to [point], pushing points away from
/// [center] with a non-linear radial mapping.
///
/// - [radius] controls the spatial extent of the effect. Points at distance
///   `radius` from the centre are displaced significantly; the mapping is
///   `r' = radius * (1 - 1 / (r / radius * scale + 1))` where `scale` is
///   [strength].
/// - [strength] controls the intensity of the bulge. Higher values produce
///   a more pronounced fish-eye. Must be positive.
/// - [center] is the focal point of the distortion (defaults to the origin).
///
/// Points closer than 1 pixel to [center] are returned unchanged to avoid
/// division by near-zero values.
Offset fishEyeDistort(
  Offset point, {
  required double radius,
  required double strength,
  Offset center = Offset.zero,
}) {
  _validateFiniteOffset('point', point);
  _validateFiniteDouble('radius', radius);
  _validateFiniteDouble('strength', strength);
  _validateFiniteOffset('center', center);
  if (strength <= 0) {
    throw ArgumentError('strength must be positive, got $strength');
  }

  final dx = point.dx - center.dx;
  final dy = point.dy - center.dy;
  final r = sqrt(dx * dx + dy * dy);

  // Avoid division by near-zero.
  const minRadius = 1.0;
  if (r < minRadius) return point;

  final newR = radius * (1 - 1 / (r / radius * strength + 1));
  return Offset(
    center.dx + dx / r * newR,
    center.dy + dy / r * newR,
  );
}
