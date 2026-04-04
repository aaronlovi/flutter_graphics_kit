import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── Construction ──────────────────────────────────────────────────────────

  group('Vec3 — construction', () {
    test('stores x, y, z components', () {
      const v = Vec3(1, 2, 3);
      expect(v.x, 1);
      expect(v.y, 2);
      expect(v.z, 3);
    });

    test('Vec3.zero is (0, 0, 0)', () {
      expect(Vec3.zero.x, 0);
      expect(Vec3.zero.y, 0);
      expect(Vec3.zero.z, 0);
    });

    test('checked factory accepts finite values', () {
      final v = Vec3.checked(1, 2, 3);
      expect(v.x, 1);
      expect(v.y, 2);
      expect(v.z, 3);
    });

    test('const constructor allows compile-time creation', () {
      // Verify const works without issues.
      const v = Vec3(4, 5, 6);
      expect(v.x, 4);
    });
  });

  // ── Length ─────────────────────────────────────────────────────────────────

  group('Vec3 — length', () {
    test('unit vectors have length 1', () {
      expect(const Vec3(1, 0, 0).length, 1.0);
      expect(const Vec3(0, 1, 0).length, 1.0);
      expect(const Vec3(0, 0, 1).length, 1.0);
    });

    test('zero vector has length 0', () {
      expect(Vec3.zero.length, 0.0);
    });

    test('length of (3, 4, 0) is 5', () {
      expect(const Vec3(3, 4, 0).length, 5.0);
    });

    test('length of (1, 2, 3)', () {
      expect(const Vec3(1, 2, 3).length, closeTo(sqrt(14), 1e-10));
    });

    test('lengthSquared avoids sqrt', () {
      expect(const Vec3(1, 2, 3).lengthSquared, 14.0);
    });
  });

  // ── Normalization ─────────────────────────────────────────────────────────

  group('Vec3 — normalization', () {
    test('normalizing a unit vector returns same direction', () {
      const v = Vec3(1, 0, 0);
      final n = v.normalized;
      expect(n.x, 1.0);
      expect(n.y, 0.0);
      expect(n.z, 0.0);
    });

    test('normalized vector has length 1', () {
      final n = const Vec3(3, 4, 0).normalized;
      expect(n.length, closeTo(1.0, 1e-10));
    });

    test('normalized preserves direction', () {
      final n = const Vec3(2, 0, 0).normalized;
      expect(n.x, closeTo(1.0, 1e-10));
      expect(n.y, closeTo(0.0, 1e-10));
      expect(n.z, closeTo(0.0, 1e-10));
    });

    test('normalizing a non-axis-aligned vector', () {
      final v = const Vec3(1, 1, 1);
      final n = v.normalized;
      expect(n.length, closeTo(1.0, 1e-10));
      final component = 1.0 / sqrt(3);
      expect(n.x, closeTo(component, 1e-10));
      expect(n.y, closeTo(component, 1e-10));
      expect(n.z, closeTo(component, 1e-10));
    });

    test('normalizing zero vector throws StateError', () {
      expect(() => Vec3.zero.normalized, throwsStateError);
    });
  });

  // ── Arithmetic ────────────────────────────────────────────────────────────

  group('Vec3 — arithmetic', () {
    test('addition', () {
      const a = Vec3(1, 2, 3);
      const b = Vec3(4, 5, 6);
      final c = a + b;
      expect(c.x, 5);
      expect(c.y, 7);
      expect(c.z, 9);
    });

    test('subtraction', () {
      const a = Vec3(4, 5, 6);
      const b = Vec3(1, 2, 3);
      final c = a - b;
      expect(c.x, 3);
      expect(c.y, 3);
      expect(c.z, 3);
    });

    test('scalar multiplication', () {
      const v = Vec3(1, 2, 3);
      final s = v * 2;
      expect(s.x, 2);
      expect(s.y, 4);
      expect(s.z, 6);
    });

    test('scalar multiplication by zero', () {
      const v = Vec3(1, 2, 3);
      final s = v * 0;
      expect(s.x, 0);
      expect(s.y, 0);
      expect(s.z, 0);
    });

    test('negation', () {
      const v = Vec3(1, -2, 3);
      final n = -v;
      expect(n.x, -1);
      expect(n.y, 2);
      expect(n.z, -3);
    });

    test('negating zero gives zero', () {
      final n = -Vec3.zero;
      expect(n.x, 0);
      expect(n.y, 0);
      expect(n.z, 0);
    });
  });

  // ── Dot product ───────────────────────────────────────────────────────────

  group('Vec3 — dot product', () {
    test('dot product of orthogonal vectors is zero', () {
      expect(const Vec3(1, 0, 0).dot(const Vec3(0, 1, 0)), 0.0);
      expect(const Vec3(1, 0, 0).dot(const Vec3(0, 0, 1)), 0.0);
    });

    test('dot product of parallel vectors equals product of lengths', () {
      const a = Vec3(2, 0, 0);
      const b = Vec3(3, 0, 0);
      expect(a.dot(b), 6.0);
    });

    test('dot product of antiparallel vectors is negative', () {
      const a = Vec3(1, 0, 0);
      const b = Vec3(-1, 0, 0);
      expect(a.dot(b), -1.0);
    });

    test('dot product general case', () {
      const a = Vec3(1, 2, 3);
      const b = Vec3(4, 5, 6);
      // 1*4 + 2*5 + 3*6 = 32
      expect(a.dot(b), 32.0);
    });

    test('dot product with zero vector is zero', () {
      expect(const Vec3(1, 2, 3).dot(Vec3.zero), 0.0);
    });
  });

  // ── Cross product ─────────────────────────────────────────────────────────

  group('Vec3 — cross product', () {
    test('x cross y = z', () {
      final c = const Vec3(1, 0, 0).cross(const Vec3(0, 1, 0));
      expect(c.x, 0.0);
      expect(c.y, 0.0);
      expect(c.z, 1.0);
    });

    test('y cross x = -z', () {
      final c = const Vec3(0, 1, 0).cross(const Vec3(1, 0, 0));
      expect(c.x, 0.0);
      expect(c.y, 0.0);
      expect(c.z, -1.0);
    });

    test('y cross z = x', () {
      final c = const Vec3(0, 1, 0).cross(const Vec3(0, 0, 1));
      expect(c.x, 1.0);
      expect(c.y, 0.0);
      expect(c.z, 0.0);
    });

    test('z cross x = y', () {
      final c = const Vec3(0, 0, 1).cross(const Vec3(1, 0, 0));
      expect(c.x, 0.0);
      expect(c.y, 1.0);
      expect(c.z, 0.0);
    });

    test('cross product of parallel vectors is zero', () {
      final c = const Vec3(1, 0, 0).cross(const Vec3(2, 0, 0));
      expect(c.x, 0.0);
      expect(c.y, 0.0);
      expect(c.z, 0.0);
    });

    test('cross product with zero vector is zero', () {
      final c = const Vec3(1, 2, 3).cross(Vec3.zero);
      expect(c.x, 0.0);
      expect(c.y, 0.0);
      expect(c.z, 0.0);
    });

    test('cross product is perpendicular to both inputs', () {
      const a = Vec3(1, 2, 3);
      const b = Vec3(4, 5, 6);
      final c = a.cross(b);
      expect(c.dot(a), closeTo(0, 1e-10));
      expect(c.dot(b), closeTo(0, 1e-10));
    });

    test('cross product general case', () {
      const a = Vec3(1, 2, 3);
      const b = Vec3(4, 5, 6);
      final c = a.cross(b);
      // (2*6-3*5, 3*4-1*6, 1*5-2*4) = (-3, 6, -3)
      expect(c.x, -3.0);
      expect(c.y, 6.0);
      expect(c.z, -3.0);
    });
  });

  // ── Projection ────────────────────────────────────────────────────────────

  group('Vec3 — toOffset', () {
    test('projects to 2D by dropping z', () {
      const v = Vec3(1, 2, 3);
      expect(v.toOffset(), const Offset(1, 2));
    });

    test('zero vector projects to Offset.zero', () {
      expect(Vec3.zero.toOffset(), Offset.zero);
    });
  });

  // ── Equality & hashCode ───────────────────────────────────────────────────

  group('Vec3 — equality', () {
    test('equal vectors are equal', () {
      expect(const Vec3(1, 2, 3), const Vec3(1, 2, 3));
    });

    test('different vectors are not equal', () {
      expect(const Vec3(1, 2, 3), isNot(const Vec3(1, 2, 4)));
    });

    test('equal vectors have same hashCode', () {
      expect(const Vec3(1, 2, 3).hashCode, const Vec3(1, 2, 3).hashCode);
    });
  });

  // ── toString ──────────────────────────────────────────────────────────────

  group('Vec3 — toString', () {
    test('includes all components', () {
      expect(const Vec3(1, 2, 3).toString(), 'Vec3(1.0, 2.0, 3.0)');
    });
  });

  // ── fromSpherical ────────────────────────────────────────────────────────

  group('Vec3.fromSpherical', () {
    const tolerance = 1e-10;

    test('r=0 returns zero vector', () {
      final v = Vec3.fromSpherical(0, 1, 1);
      expect(v.x, closeTo(0, tolerance));
      expect(v.y, closeTo(0, tolerance));
      expect(v.z, closeTo(0, tolerance));
    });

    test('theta=0, phi=0 yields (r, 0, 0)', () {
      final v = Vec3.fromSpherical(5, 0, 0);
      expect(v.x, closeTo(5, tolerance));
      expect(v.y, closeTo(0, tolerance));
      expect(v.z, closeTo(0, tolerance));
    });

    test('phi=pi/2 yields (0, r, 0)', () {
      final v = Vec3.fromSpherical(3, 0, pi / 2);
      expect(v.x, closeTo(0, tolerance));
      expect(v.y, closeTo(3, tolerance));
      expect(v.z, closeTo(0, tolerance));
    });

    test('theta=pi/2, phi=0 yields (0, 0, r)', () {
      final v = Vec3.fromSpherical(4, pi / 2, 0);
      expect(v.x, closeTo(0, tolerance));
      expect(v.y, closeTo(0, tolerance));
      expect(v.z, closeTo(4, tolerance));
    });

    test('length equals r for any angles', () {
      final v = Vec3.fromSpherical(7, 1.2, 0.8);
      expect(v.length, closeTo(7, tolerance));
    });

    test('matches manual computation', () {
      const r = 10.0;
      const theta = 0.7;
      const phi = 0.3;
      final v = Vec3.fromSpherical(r, theta, phi);
      expect(v.y, closeTo(r * sin(phi), tolerance));
      final r2 = r * cos(phi);
      expect(v.x, closeTo(r2 * cos(theta), tolerance));
      expect(v.z, closeTo(r2 * sin(theta), tolerance));
    });

    test('throws on non-finite r', () {
      expect(() => Vec3.fromSpherical(double.nan, 0, 0), throwsArgumentError);
    });

    test('throws on non-finite theta', () {
      expect(
        () => Vec3.fromSpherical(1, double.infinity, 0),
        throwsArgumentError,
      );
    });

    test('throws on non-finite phi', () {
      expect(
        () => Vec3.fromSpherical(1, 0, double.negativeInfinity),
        throwsArgumentError,
      );
    });
  });
}
