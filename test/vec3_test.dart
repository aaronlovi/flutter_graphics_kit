import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Shared tolerance for floating-point comparisons.
const _epsilon = 1e-10;

/// Asserts that a [Vec3] is component-wise close to expected values.
void _expectVec3(Vec3 actual, double ex, double ey, double ez,
    {double tolerance = _epsilon}) {
  expect(actual.x, closeTo(ex, tolerance));
  expect(actual.y, closeTo(ey, tolerance));
  expect(actual.z, closeTo(ez, tolerance));
}

void main() {
  // ── Construction ──────────────────────────────────────────────────────────

  group('Vec3 — construction', () {
    test('stores x, y, z components', () {
      const v = Vec3(1, 2, 3);
      _expectVec3(v, 1, 2, 3);
    });

    test('Vec3.zero is (0, 0, 0)', () {
      _expectVec3(Vec3.zero, 0, 0, 0);
    });

    test('checked factory accepts finite values', () {
      final v = Vec3.checked(1, 2, 3);
      _expectVec3(v, 1, 2, 3);
    });

    test('const constructor allows compile-time creation', () {
      const v = Vec3(4, 5, 6);
      expect(v.x, 4);
    });
  });

  // ── Length ─────────────────────────────────────────────────────────────────

  group('Vec3 — length', () {
    for (final (desc, vec, expected) in [
      ('unit X', const Vec3(1, 0, 0), 1.0),
      ('unit Y', const Vec3(0, 1, 0), 1.0),
      ('unit Z', const Vec3(0, 0, 1), 1.0),
      ('zero vector', Vec3.zero, 0.0),
      ('(3, 4, 0) = 5', const Vec3(3, 4, 0), 5.0),
      ('(1, 2, 3) = sqrt(14)', const Vec3(1, 2, 3), sqrt(14)),
    ]) {
      test('length of $desc', () {
        expect(vec.length, closeTo(expected, _epsilon));
      });
    }

    test('lengthSquared avoids sqrt', () {
      expect(const Vec3(1, 2, 3).lengthSquared, 14.0);
    });
  });

  // ── Normalization ─────────────────────────────────────────────────────────

  group('Vec3 — normalization', () {
    test('normalizing a unit vector returns same direction', () {
      _expectVec3(const Vec3(1, 0, 0).normalized, 1, 0, 0);
    });

    test('normalized vector has length 1', () {
      expect(const Vec3(3, 4, 0).normalized.length, closeTo(1.0, _epsilon));
    });

    test('normalized preserves direction', () {
      _expectVec3(const Vec3(2, 0, 0).normalized, 1, 0, 0);
    });

    test('normalizing a non-axis-aligned vector', () {
      final n = const Vec3(1, 1, 1).normalized;
      expect(n.length, closeTo(1.0, _epsilon));
      final component = 1.0 / sqrt(3);
      _expectVec3(n, component, component, component);
    });

    test('normalizing zero vector throws StateError', () {
      expect(() => Vec3.zero.normalized, throwsStateError);
    });
  });

  // ── Arithmetic ────────────────────────────────────────────────────────────

  group('Vec3 — arithmetic', () {
    test('addition', () {
      _expectVec3(const Vec3(1, 2, 3) + const Vec3(4, 5, 6), 5, 7, 9);
    });

    test('subtraction', () {
      _expectVec3(const Vec3(4, 5, 6) - const Vec3(1, 2, 3), 3, 3, 3);
    });

    test('scalar multiplication', () {
      _expectVec3(const Vec3(1, 2, 3) * 2, 2, 4, 6);
    });

    test('scalar multiplication by zero', () {
      _expectVec3(const Vec3(1, 2, 3) * 0, 0, 0, 0);
    });

    test('negation', () {
      _expectVec3(-const Vec3(1, -2, 3), -1, 2, -3);
    });

    test('negating zero gives zero', () {
      _expectVec3(-Vec3.zero, 0, 0, 0);
    });
  });

  // ── Dot product ───────────────────────────────────────────────────────────

  group('Vec3 — dot product', () {
    for (final (desc, a, b, expected) in [
      ('orthogonal X·Y', const Vec3(1, 0, 0), const Vec3(0, 1, 0), 0.0),
      ('orthogonal X·Z', const Vec3(1, 0, 0), const Vec3(0, 0, 1), 0.0),
      ('parallel', const Vec3(2, 0, 0), const Vec3(3, 0, 0), 6.0),
      ('antiparallel', const Vec3(1, 0, 0), const Vec3(-1, 0, 0), -1.0),
      ('general case', const Vec3(1, 2, 3), const Vec3(4, 5, 6), 32.0),
      ('with zero vector', const Vec3(1, 2, 3), Vec3.zero, 0.0),
    ]) {
      test(desc, () {
        expect(a.dot(b), closeTo(expected, _epsilon));
      });
    }
  });

  // ── Cross product ─────────────────────────────────────────────────────────

  group('Vec3 — cross product', () {
    for (final (desc, a, b, ex, ey, ez) in [
      ('x cross y = z', const Vec3(1, 0, 0), const Vec3(0, 1, 0), 0.0, 0.0,
          1.0),
      ('y cross x = -z', const Vec3(0, 1, 0), const Vec3(1, 0, 0), 0.0, 0.0,
          -1.0),
      ('y cross z = x', const Vec3(0, 1, 0), const Vec3(0, 0, 1), 1.0, 0.0,
          0.0),
      ('z cross x = y', const Vec3(0, 0, 1), const Vec3(1, 0, 0), 0.0, 1.0,
          0.0),
      ('parallel vectors = zero', const Vec3(1, 0, 0), const Vec3(2, 0, 0),
          0.0, 0.0, 0.0),
      ('with zero vector = zero', const Vec3(1, 2, 3), Vec3.zero, 0.0, 0.0,
          0.0),
      ('general case', const Vec3(1, 2, 3), const Vec3(4, 5, 6), -3.0, 6.0,
          -3.0),
    ]) {
      test(desc, () {
        _expectVec3(a.cross(b), ex, ey, ez);
      });
    }

    test('cross product is perpendicular to both inputs', () {
      const a = Vec3(1, 2, 3);
      const b = Vec3(4, 5, 6);
      final c = a.cross(b);
      expect(c.dot(a), closeTo(0, _epsilon));
      expect(c.dot(b), closeTo(0, _epsilon));
    });
  });

  // ── Projection ────────────────────────────────────────────────────────────

  group('Vec3 — toOffset', () {
    test('projects to 2D by dropping z', () {
      expect(const Vec3(1, 2, 3).toOffset(), const Offset(1, 2));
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
    for (final (desc, r, theta, phi, ex, ey, ez) in [
      ('r=0 returns zero vector', 0.0, 1.0, 1.0, 0.0, 0.0, 0.0),
      ('theta=0, phi=0 yields (r, 0, 0)', 5.0, 0.0, 0.0, 5.0, 0.0, 0.0),
      ('phi=pi/2 yields (0, r, 0)', 3.0, 0.0, pi / 2, 0.0, 3.0, 0.0),
      ('theta=pi/2, phi=0 yields (0, 0, r)', 4.0, pi / 2, 0.0, 0.0, 0.0,
          4.0),
    ]) {
      test(desc, () {
        _expectVec3(Vec3.fromSpherical(r, theta, phi), ex, ey, ez);
      });
    }

    test('length equals r for any angles', () {
      final v = Vec3.fromSpherical(7, 1.2, 0.8);
      expect(v.length, closeTo(7, _epsilon));
    });

    test('matches manual computation', () {
      const r = 10.0;
      const theta = 0.7;
      const phi = 0.3;
      final v = Vec3.fromSpherical(r, theta, phi);
      expect(v.y, closeTo(r * sin(phi), _epsilon));
      final r2 = r * cos(phi);
      expect(v.x, closeTo(r2 * cos(theta), _epsilon));
      expect(v.z, closeTo(r2 * sin(theta), _epsilon));
    });

    for (final (desc, r, theta, phi) in [
      ('non-finite r', double.nan, 0.0, 0.0),
      ('non-finite theta', 1.0, double.infinity, 0.0),
      ('non-finite phi', 1.0, 0.0, double.negativeInfinity),
    ]) {
      test('throws on $desc', () {
        expect(
            () => Vec3.fromSpherical(r, theta, phi), throwsArgumentError);
      });
    }
  });
}
