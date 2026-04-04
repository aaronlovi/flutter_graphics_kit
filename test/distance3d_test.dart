import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Shared tolerance for floating-point comparisons.
const _epsilon = 1e-12;

void main() {
  // ── distancePointToPoint ─────────────────────────────────────────────────

  group('distancePointToPoint', () {
    for (final (desc, x1, y1, z1, x2, y2, z2, expected) in [
      ('same point', 3.0, 4.0, 5.0, 3.0, 4.0, 5.0, 0.0),
      ('along X axis', 0.0, 0.0, 0.0, 7.0, 0.0, 0.0, 7.0),
      ('along Y axis', 0.0, 0.0, 0.0, 0.0, 11.0, 0.0, 11.0),
      ('along Z axis', 0.0, 0.0, 0.0, 0.0, 0.0, 13.0, 13.0),
      ('along negative axis', 5.0, 0.0, 0.0, -3.0, 0.0, 0.0, 8.0),
      ('diagonal (1,1,1)', 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, sqrt(3)),
      ('diagonal (3,4,0) = 5', 0.0, 0.0, 0.0, 3.0, 4.0, 0.0, 5.0),
      ('diagonal (1,2,2) = 3', 0.0, 0.0, 0.0, 1.0, 2.0, 2.0, 3.0),
    ]) {
      test(desc, () {
        expect(
          distancePointToPoint(x1, y1, z1, x2, y2, z2),
          closeTo(expected, _epsilon),
        );
      });
    }

    test('symmetric — order does not matter', () {
      final d1 = distancePointToPoint(1, 2, 3, 4, 5, 6);
      final d2 = distancePointToPoint(4, 5, 6, 1, 2, 3);
      expect(d1, closeTo(d2, _epsilon));
    });

    test('very large coordinates', () {
      const big = 1e15;
      expect(
        distancePointToPoint(big, big, big, big + 1, big, big),
        closeTo(1.0, 1e-3),
      );
    });

    test('very small distance', () {
      const eps = 1e-10;
      expect(
        distancePointToPoint(0, 0, 0, eps, 0, 0),
        closeTo(eps, 1e-20),
      );
    });
  });

  // ── distancePointToLine ──────────────────────────────────────────────────

  group('distancePointToLine', () {
    for (final (desc, px, py, pz, lx, ly, lz, dx, dy, dz, expected) in [
      ('point on the line', 5.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0,
          0.0),
      ('point on line — parametrically offset', 4.0, 5.0, 6.0, 1.0, 2.0, 3.0,
          1.0, 1.0, 1.0, 0.0),
      ('perpendicular to X axis', 0.0, 3.0, 4.0, 0.0, 0.0, 0.0, 1.0, 0.0,
          0.0, 5.0),
      ('perpendicular to Y axis', 3.0, 0.0, 4.0, 0.0, 0.0, 0.0, 0.0, 1.0,
          0.0, 5.0),
      ('perpendicular to Z axis', 3.0, 4.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
          1.0, 5.0),
      ('known distance from diagonal', 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0,
          1.0, 0.0, sqrt(0.5)),
      ('on line via negative parameter', -3.0, 0.0, 0.0, 2.0, 0.0, 0.0, 1.0,
          0.0, 0.0, 0.0),
    ]) {
      test(desc, () {
        expect(
          distancePointToLine(px, py, pz, lx, ly, lz, dx, dy, dz),
          closeTo(expected, _epsilon),
        );
      });
    }

    test('unnormalized direction vector gives same result', () {
      final d1 = distancePointToLine(1, 0, 0, 0, 0, 0, 1, 1, 0);
      final d2 = distancePointToLine(1, 0, 0, 0, 0, 0, 10, 10, 0);
      expect(d1, closeTo(d2, _epsilon));
    });
  });

  // ── distancePointToPlane ─────────────────────────────────────────────────

  group('distancePointToPlane', () {
    for (final (desc, px, py, pz, plx, ply, plz, nx, ny, nz, expected) in [
      ('point on XY plane', 5.0, 7.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0,
          0.0),
      ('point above XY plane', 0.0, 0.0, 5.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0,
          5.0),
      ('point below XY plane', 0.0, 0.0, -3.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0,
          3.0),
      ('known distance from tilted plane', 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 1.0,
          1.0, 1.0, sqrt(3)),
      ('point on tilted plane', 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 1.0, 1.0, 0.0,
          0.0),
      ('offset plane point', 0.0, 0.0, 7.0, 0.0, 0.0, 3.0, 0.0, 0.0, 1.0,
          4.0),
    ]) {
      test(desc, () {
        expect(
          distancePointToPlane(px, py, pz, plx, ply, plz, nx, ny, nz),
          closeTo(expected, _epsilon),
        );
      });
    }

    test('unnormalized normal gives same result', () {
      final d1 = distancePointToPlane(0, 0, 5, 0, 0, 0, 0, 0, 1);
      final d2 = distancePointToPlane(0, 0, 5, 0, 0, 0, 0, 0, 100);
      expect(d1, closeTo(d2, _epsilon));
    });
  });

  // ── distanceLineToLine ───────────────────────────────────────────────────

  group('distanceLineToLine', () {
    for (final (desc, args, expected) in [
      (
        'intersecting lines at origin',
        (0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0),
        0.0,
      ),
      (
        'intersecting lines — non-origin',
        (1.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0),
        0.0,
      ),
      (
        'parallel lines separated by 5',
        (0.0, 0.0, 0.0, 0.0, 5.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 0.0),
        5.0,
      ),
      (
        'parallel lines — scaled direction',
        (0.0, 0.0, 0.0, 0.0, 3.0, 4.0, 1.0, 0.0, 0.0, 2.0, 0.0, 0.0),
        5.0,
      ),
      (
        'perpendicular skew lines',
        (0.0, 0.0, 0.0, 0.0, 0.0, 5.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0),
        5.0,
      ),
      (
        'skew lines — analytical distance 4',
        (0.0, 0.0, 0.0, 0.0, 3.0, 4.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0),
        4.0,
      ),
      (
        'skew lines — diagonal directions',
        (0.0, 0.0, 0.0, 0.0, 0.0, 3.0, 1.0, 1.0, 0.0, 1.0, -1.0, 0.0),
        3.0,
      ),
    ]) {
      test(desc, () {
        final (p1x, p1y, p1z, p2x, p2y, p2z, d1x, d1y, d1z, d2x, d2y,
            d2z) = args;
        expect(
          distanceLineToLine(
              p1x, p1y, p1z, p2x, p2y, p2z, d1x, d1y, d1z, d2x, d2y, d2z),
          closeTo(expected, _epsilon),
        );
      });
    }

    test('nearly parallel lines', () {
      final d = distanceLineToLine(
        0, 0, 0, 0, 5, 0, 1, 0, 0, 1, 1e-10, 0,
      );
      expect(d, closeTo(5.0, 0.01));
    });

    test('symmetric — order does not matter for skew lines', () {
      final d1 = distanceLineToLine(
        0, 0, 0, 0, 0, 5, 1, 0, 0, 0, 1, 0,
      );
      final d2 = distanceLineToLine(
        0, 0, 5, 0, 0, 0, 0, 1, 0, 1, 0, 0,
      );
      expect(d1, closeTo(d2, _epsilon));
    });
  });
}
