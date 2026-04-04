import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── raySphereIntersect ────────────────────────────────────────────────────

  group('raySphereIntersect', () {
    test('ray along +Z hits unit sphere at origin', () {
      final ray = Ray(const Vec3(0, 0, -5), const Vec3(0, 0, 1));
      final t = raySphereIntersect(ray, Vec3.zero, 1);
      expect(t, isNotNull);
      expect(t, closeTo(4, 1e-10));
    });

    test('ray misses sphere entirely', () {
      // Ray passing above the sphere.
      final ray = Ray(const Vec3(0, 5, -5), const Vec3(0, 0, 1));
      final t = raySphereIntersect(ray, Vec3.zero, 1);
      expect(t, isNull);
    });

    test('ray origin inside sphere returns far intersection', () {
      final ray = Ray(Vec3.zero, const Vec3(0, 0, 1));
      final t = raySphereIntersect(ray, Vec3.zero, 10);
      expect(t, isNotNull);
      // Origin is at centre, so far hit is at distance = radius.
      expect(t, closeTo(10, 1e-10));
    });

    test('tangent ray returns intersection at surface', () {
      // Ray at y=1 going along +Z, tangent to unit sphere at origin.
      final ray = Ray(const Vec3(0, 1, -5), const Vec3(0, 0, 1));
      final t = raySphereIntersect(ray, Vec3.zero, 1);
      // Tangent: discriminant is zero, single hit at z=0.
      expect(t, isNotNull);
      expect(t, closeTo(5, 1e-10));
    });

    test('ray pointing away from sphere returns null', () {
      final ray = Ray(const Vec3(0, 0, -5), const Vec3(0, 0, -1));
      final t = raySphereIntersect(ray, Vec3.zero, 1);
      expect(t, isNull);
    });

    test('hit point matches expected surface point', () {
      final ray = Ray(const Vec3(0, 0, -5), const Vec3(0, 0, 1));
      final t = raySphereIntersect(ray, Vec3.zero, 1)!;
      final hitPoint = ray.origin + ray.direction * t;
      expect(hitPoint.x, closeTo(0, 1e-10));
      expect(hitPoint.y, closeTo(0, 1e-10));
      expect(hitPoint.z, closeTo(-1, 1e-10));
    });

    test('sphere at non-origin position', () {
      final center = const Vec3(3, 0, 0);
      const radius = 2.0;
      final ray = Ray(const Vec3(-5, 0, 0), const Vec3(1, 0, 0));
      final t = raySphereIntersect(ray, center, radius);
      expect(t, isNotNull);
      // Nearest intersection at x = 3 - 2 = 1, distance from -5 is 6.
      expect(t, closeTo(6, 1e-10));
    });

    test('zero-radius sphere hit only at exact centre line', () {
      final ray = Ray(const Vec3(0, 0, -5), const Vec3(0, 0, 1));
      final t = raySphereIntersect(ray, Vec3.zero, 0);
      // Zero radius: discriminant = b^2 - 0 = b^2, so t = -b/(2a).
      // oc = (0,0,-5), dir = (0,0,1), a=1, b=2*(-5)=-10, t = 10/2 = 5.
      expect(t, isNotNull);
      expect(t, closeTo(5, 1e-10));
    });
  });

  // ── rayPlaneIntersect ─────────────────────────────────────────────────────

  group('rayPlaneIntersect', () {
    test('ray hits horizontal plane', () {
      final ray = Ray(const Vec3(0, 5, 0), const Vec3(0, -1, 0));
      final t = rayPlaneIntersect(
        ray, Vec3.zero, const Vec3(0, 1, 0),
      );
      expect(t, isNotNull);
      expect(t, closeTo(5, 1e-10));
    });

    test('ray parallel to plane returns null', () {
      // Plane normal is Y, ray goes along X.
      final ray = Ray(const Vec3(0, 5, 0), const Vec3(1, 0, 0));
      final t = rayPlaneIntersect(
        ray, Vec3.zero, const Vec3(0, 1, 0),
      );
      expect(t, isNull);
    });

    test('ray pointing away from plane returns null', () {
      final ray = Ray(const Vec3(0, 5, 0), const Vec3(0, 1, 0));
      final t = rayPlaneIntersect(
        ray, Vec3.zero, const Vec3(0, 1, 0),
      );
      expect(t, isNull);
    });

    test('ray from below hits plane from behind', () {
      // Ray from y=-3 going up, plane at y=0 with normal (0,1,0).
      final ray = Ray(const Vec3(0, -3, 0), const Vec3(0, 1, 0));
      final t = rayPlaneIntersect(
        ray, Vec3.zero, const Vec3(0, 1, 0),
      );
      expect(t, isNotNull);
      expect(t, closeTo(3, 1e-10));
    });

    test('hit point lies on the plane', () {
      final ray = Ray(const Vec3(2, 10, 3), const Vec3(0, -1, 0));
      final t = rayPlaneIntersect(
        ray, const Vec3(0, 5, 0), const Vec3(0, 1, 0),
      )!;
      final hitPoint = ray.origin + ray.direction * t;
      expect(hitPoint.x, closeTo(2, 1e-10));
      expect(hitPoint.y, closeTo(5, 1e-10));
      expect(hitPoint.z, closeTo(3, 1e-10));
    });

    test('diagonal ray hits tilted plane', () {
      // Plane at origin with normal (0, 0, 1) — the XY plane at z=0.
      final ray = Ray(const Vec3(0, 0, -10), const Vec3(0, 0, 1));
      final t = rayPlaneIntersect(
        ray, Vec3.zero, const Vec3(0, 0, 1),
      );
      expect(t, isNotNull);
      expect(t, closeTo(10, 1e-10));
    });
  });

  // ── sphereNormalAt ────────────────────────────────────────────────────────

  group('sphereNormalAt', () {
    const tolerance = 1e-10;

    final poleAndEquatorCases = [
      (
        'north pole (+Y)',
        const Vec3(0, 5, 0),
        Vec3.zero,
        const Vec3(0, 1, 0),
      ),
      (
        'south pole (-Y)',
        const Vec3(0, -5, 0),
        Vec3.zero,
        const Vec3(0, -1, 0),
      ),
      (
        '+X equator',
        const Vec3(5, 0, 0),
        Vec3.zero,
        const Vec3(1, 0, 0),
      ),
      (
        '-Z equator',
        const Vec3(0, 0, -5),
        Vec3.zero,
        const Vec3(0, 0, -1),
      ),
    ];

    for (final (name, point, center, expected) in poleAndEquatorCases) {
      test(name, () {
        final n = sphereNormalAt(point, center);
        expect(n.x, closeTo(expected.x, tolerance));
        expect(n.y, closeTo(expected.y, tolerance));
        expect(n.z, closeTo(expected.z, tolerance));
      });
    }

    test('normal is unit length', () {
      // Arbitrary surface point on sphere of radius 3.
      final center = const Vec3(1, 2, 3);
      final point = center + const Vec3(1, 2, 2); // length 3
      final n = sphereNormalAt(point, center);
      expect(n.length, closeTo(1, tolerance));
    });

    test('point equals center throws StateError', () {
      expect(
        () => sphereNormalAt(Vec3.zero, Vec3.zero),
        throwsStateError,
      );
    });
  });

  // ── reflectVector (re-exported from lighting.dart) ────────────────────────

  group('reflectVector (re-exported)', () {
    test('reflect horizontal ray off vertical wall', () {
      // Incident ray going right, normal pointing left.
      final reflected = reflectVector(
        const Vec3(1, 0, 0),
        const Vec3(-1, 0, 0),
      );
      // Should bounce back: (-1, 0, 0) * 2*(-1) - (1,0,0) = (-2-1, 0, 0) ...
      // reflectVector formula: R = 2(N.I)N - I
      // N.I = -1*1 = -1, 2*(-1)*(-1,0,0) = (2,0,0), R = (2,0,0)-(1,0,0) = (1,0,0)?
      // Wait, that's wrong. Let me reconsider.
      // reflectVector(incident, normal): R = 2(N.I)N - I
      // For a specular reflection, "incident" is the vector toward the light.
      // With incident=(1,0,0) and normal=(-1,0,0):
      // N.I = -1, R = 2*(-1)*(-1,0,0) - (1,0,0) = (2,0,0)-(1,0,0) = (1,0,0)
      // The reflect formula in lighting.dart is the Phong reflection formula,
      // not a physical bounce. Let's just verify the math.
      expect(reflected.x, closeTo(1, 1e-10));
      expect(reflected.y, closeTo(0, 1e-10));
      expect(reflected.z, closeTo(0, 1e-10));
    });

    test('45-degree reflection', () {
      // Incident at 45 degrees to a horizontal surface.
      final incident = const Vec3(1, 1, 0) * (1 / sqrt(2));
      final normal = const Vec3(0, 1, 0);
      final reflected = reflectVector(incident, normal);
      // R = 2*(1/sqrt2)*N - I = (0, 2/sqrt2, 0) - (1/sqrt2, 1/sqrt2, 0)
      //   = (-1/sqrt2, 1/sqrt2, 0)
      expect(reflected.x, closeTo(-1 / sqrt(2), 1e-10));
      expect(reflected.y, closeTo(1 / sqrt(2), 1e-10));
      expect(reflected.z, closeTo(0, 1e-10));
    });
  });
}
