import 'dart:math';

import 'vec3.dart';

// Re-export reflectVector from lighting.dart so ray tracing users can
// access it without a separate import. The actual implementation lives
// in lighting.dart to avoid duplication.
export 'lighting.dart' show reflectVector;

/// A ray defined by an origin point and a direction vector.
///
/// Used as input to intersection tests. The direction does not need to be
/// unit-length, but results are easier to interpret when it is.
class Ray {
  /// The starting point of the ray.
  final Vec3 origin;

  /// The direction the ray travels.
  final Vec3 direction;

  /// Creates a ray from [origin] in [direction].
  ///
  /// Both vectors must have finite components. Throws [ArgumentError]
  /// if any component is NaN or infinity.
  Ray(this.origin, this.direction) {
    _validateVec3(origin, 'origin');
    _validateVec3(direction, 'direction');
  }
}

/// Minimum distance to avoid self-intersection artefacts.
///
/// When a reflected or shadow ray is cast from a surface point, floating-point
/// imprecision can cause the ray to immediately re-intersect the surface it
/// originated from. This epsilon prevents that.
const rayEpsilon = 1e-6;

/// Returns the distance along [ray] to the nearest intersection with a sphere
/// centred at [center] with the given [radius], or `null` if the ray does not
/// hit the sphere.
///
/// Solves the quadratic: |ray.origin + t * ray.direction - center|^2 = radius^2.
/// Returns the smallest positive t (greater than [rayEpsilon]) or `null`.
///
/// Throws [ArgumentError] if [radius] is negative or non-finite, or if
/// [center] has non-finite components.
double? raySphereIntersect(Ray ray, Vec3 center, double radius) {
  _validateVec3(center, 'center');
  _validateFinite(radius, 'radius');
  if (radius < 0) {
    throw ArgumentError('radius must be non-negative, got $radius');
  }

  final oc = ray.origin - center;
  final a = ray.direction.dot(ray.direction);
  final b = 2 * oc.dot(ray.direction);
  final c = oc.dot(oc) - radius * radius;
  final discriminant = b * b - 4 * a * c;
  if (discriminant < 0) return null;

  final sqrtDisc = sqrt(discriminant);
  final twoA = 2 * a;

  // Try the nearer intersection first.
  var t = (-b - sqrtDisc) / twoA;
  if (t < rayEpsilon) {
    // The nearer hit is behind the ray origin (or too close); try the far one.
    t = (-b + sqrtDisc) / twoA;
    if (t < rayEpsilon) return null;
  }
  return t;
}

/// Returns the distance along [ray] to the intersection with the plane defined
/// by [planePoint] and [planeNormal], or `null` if the ray is parallel to the
/// plane or the intersection is behind the ray origin.
///
/// The plane is the set of points P such that (P - planePoint) . planeNormal = 0.
///
/// Throws [ArgumentError] if any vector has non-finite components.
double? rayPlaneIntersect(Ray ray, Vec3 planePoint, Vec3 planeNormal) {
  _validateVec3(planePoint, 'planePoint');
  _validateVec3(planeNormal, 'planeNormal');

  final denom = planeNormal.dot(ray.direction);
  if (denom.abs() < rayEpsilon) return null;

  final t = (planePoint - ray.origin).dot(planeNormal) / denom;
  if (t < rayEpsilon) return null;
  return t;
}

/// Returns the outward unit normal of a sphere at a surface [point].
///
/// The normal points away from [center]. Throws [StateError] if [point]
/// coincides with [center] (zero-length normal).
///
/// Throws [ArgumentError] if any vector has non-finite components.
Vec3 sphereNormalAt(Vec3 point, Vec3 center) {
  _validateVec3(point, 'point');
  _validateVec3(center, 'center');
  return (point - center).normalized;
}

/// Result of a Snell's law refraction computation.
///
/// Contains the transmitted direction vector and a flag indicating whether
/// total internal reflection occurred.
class RefractionResult {
  /// The unit-length transmitted (refracted) direction vector.
  ///
  /// This is `null` when [totalReflection] is `true`.
  final Vec3? transmitted;

  /// Whether total internal reflection occurred (the ray cannot pass through
  /// the boundary at this angle).
  final bool totalReflection;

  /// Creates a refraction result.
  const RefractionResult({required this.transmitted, required this.totalReflection});
}

/// Computes the refracted (transmitted) ray direction using Snell's law.
///
/// Given an [incident] direction vector (pointing toward the surface), a
/// surface [normal] (pointing into the medium the incident ray is in), and
/// refractive indices [n1] (incident medium) and [n2] (transmitted medium),
/// returns a [RefractionResult] containing the transmitted direction or a
/// total-internal-reflection flag.
///
/// The [incident] and [normal] vectors do not need to be unit-length; they
/// will be normalized internally.
///
/// Throws [ArgumentError] if any vector has non-finite components or if
/// [n1] or [n2] is non-finite or non-positive.
RefractionResult computeRefraction({
  required Vec3 incident,
  required Vec3 normal,
  required double n1,
  required double n2,
}) {
  _validateVec3(incident, 'incident');
  _validateVec3(normal, 'normal');
  _validateFinite(n1, 'n1');
  _validateFinite(n2, 'n2');
  if (n1 <= 0) {
    throw ArgumentError('n1 must be positive, got $n1');
  }
  if (n2 <= 0) {
    throw ArgumentError('n2 must be positive, got $n2');
  }

  // Normalize inputs.
  final i = incident.normalized;
  final n = normal.normalized;

  // Compute cos(theta1) = |L . N| where L = -incident direction.
  final lDotN = -(i.dot(n));
  final cosTheta1 = lDotN.abs();

  final ratio = n1 / n2;

  // Check for total internal reflection.
  final cosTheta2Sq = 1.0 - (1.0 - cosTheta1 * cosTheta1) * ratio * ratio;

  if (cosTheta2Sq < 0) {
    return const RefractionResult(transmitted: null, totalReflection: true);
  }

  final cosTheta2 = sqrt(cosTheta2Sq);

  // Compute the transmitted direction.
  // T = (n1/n2) * I + (n1/n2 * cos1 - cos2) * N
  // where the sign of the normal term depends on which side the ray enters.
  final sign = lDotN >= 0 ? 1.0 : -1.0;
  final normalFactor = ratio * cosTheta1 - cosTheta2;
  final t = i * ratio + n * (sign * normalFactor);

  return RefractionResult(transmitted: t.normalized, totalReflection: false);
}

// ---------------------------------------------------------------------------
// Validation helpers
// ---------------------------------------------------------------------------

void _validateFinite(double value, String name) {
  if (!value.isFinite) {
    throw ArgumentError('$name must be finite, got $value');
  }
}

void _validateVec3(Vec3 v, String name) {
  if (!v.x.isFinite) {
    throw ArgumentError('$name.x must be finite, got ${v.x}');
  }
  if (!v.y.isFinite) {
    throw ArgumentError('$name.y must be finite, got ${v.y}');
  }
  if (!v.z.isFinite) {
    throw ArgumentError('$name.z must be finite, got ${v.z}');
  }
}
