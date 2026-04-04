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
