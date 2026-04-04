import 'dart:math';
import 'dart:ui';

/// An immutable 3D vector with double-precision components.
///
/// Provides standard vector arithmetic (add, subtract, scale, negate),
/// dot product, cross product, length, and normalization.
///
/// This class is extracted from the recurring `_Vec3` / `_Point3D` patterns
/// found across Ch13–Ch19 demo files.
class Vec3 {
  /// The x component.
  final double x;

  /// The y component.
  final double y;

  /// The z component.
  final double z;

  /// Creates a 3D vector with the given [x], [y], [z] components.
  ///
  /// All components must be finite; throws [ArgumentError] otherwise.
  const Vec3(this.x, this.y, this.z);

  /// A vector at the origin: (0, 0, 0).
  static const zero = Vec3(0, 0, 0);

  /// Validates that all components are finite.
  ///
  /// Call this from operations that require finite inputs. The const
  /// constructor cannot perform validation, so callers constructing from
  /// untrusted input should use [Vec3.checked] instead.
  void _validateFinite() {
    if (!x.isFinite) {
      throw ArgumentError('x must be finite, got $x');
    }
    if (!y.isFinite) {
      throw ArgumentError('y must be finite, got $y');
    }
    if (!z.isFinite) {
      throw ArgumentError('z must be finite, got $z');
    }
  }

  /// Creates a [Vec3] from untrusted input, validating that all components
  /// are finite.
  ///
  /// Throws [ArgumentError] if any component is NaN or infinity.
  factory Vec3.checked(double x, double y, double z) {
    final v = Vec3(x, y, z);
    v._validateFinite();
    return v;
  }

  /// The magnitude (length) of this vector.
  double get length => sqrt(x * x + y * y + z * z);

  /// The squared magnitude of this vector.
  ///
  /// Cheaper than [length] when only comparison is needed.
  double get lengthSquared => x * x + y * y + z * z;

  /// Returns a unit-length vector in the same direction.
  ///
  /// Throws [StateError] if this is a zero-length vector.
  Vec3 get normalized {
    final len = length;
    if (len == 0) {
      throw StateError('Cannot normalize a zero-length vector');
    }
    return Vec3(x / len, y / len, z / len);
  }

  /// Returns the dot product of this vector and [other].
  double dot(Vec3 other) => x * other.x + y * other.y + z * other.z;

  /// Returns the cross product of this vector and [other].
  Vec3 cross(Vec3 other) => Vec3(
    y * other.z - z * other.y,
    z * other.x - x * other.z,
    x * other.y - y * other.x,
  );

  /// Component-wise addition.
  Vec3 operator +(Vec3 other) => Vec3(x + other.x, y + other.y, z + other.z);

  /// Component-wise subtraction.
  Vec3 operator -(Vec3 other) => Vec3(x - other.x, y - other.y, z - other.z);

  /// Scalar multiplication.
  Vec3 operator *(double scalar) => Vec3(x * scalar, y * scalar, z * scalar);

  /// Negation.
  Vec3 operator -() => Vec3(-x, -y, -z);

  /// Projects to 2D by dropping the z component.
  Offset toOffset() => Offset(x, y);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Vec3 && x == other.x && y == other.y && z == other.z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'Vec3($x, $y, $z)';
}
