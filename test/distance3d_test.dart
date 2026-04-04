import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── distancePointToPoint ─────────────────────────────────────────────────

  group('distancePointToPoint', () {
    test('same point returns 0', () {
      expect(distancePointToPoint(3, 4, 5, 3, 4, 5), 0.0);
    });

    test('distance along X axis', () {
      expect(distancePointToPoint(0, 0, 0, 7, 0, 0), 7.0);
    });

    test('distance along Y axis', () {
      expect(distancePointToPoint(0, 0, 0, 0, 11, 0), 11.0);
    });

    test('distance along Z axis', () {
      expect(distancePointToPoint(0, 0, 0, 0, 0, 13, ), 13.0);
    });

    test('distance along negative axis', () {
      expect(distancePointToPoint(5, 0, 0, -3, 0, 0), 8.0);
    });

    test('3D diagonal — known sqrt', () {
      // distance from origin to (1,1,1) = sqrt(3)
      expect(distancePointToPoint(0, 0, 0, 1, 1, 1), closeTo(sqrt(3), 1e-12));
    });

    test('3D diagonal — (3,4,0) = 5', () {
      expect(distancePointToPoint(0, 0, 0, 3, 4, 0), closeTo(5.0, 1e-12));
    });

    test('3D diagonal — (1,2,2) = 3', () {
      expect(distancePointToPoint(0, 0, 0, 1, 2, 2), closeTo(3.0, 1e-12));
    });

    test('symmetric — order does not matter', () {
      final d1 = distancePointToPoint(1, 2, 3, 4, 5, 6);
      final d2 = distancePointToPoint(4, 5, 6, 1, 2, 3);
      expect(d1, closeTo(d2, 1e-12));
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
    test('point on the line returns 0', () {
      // Line through origin along X axis; point (5,0,0) is on it
      expect(
        distancePointToLine(5, 0, 0, 0, 0, 0, 1, 0, 0),
        closeTo(0.0, 1e-12),
      );
    });

    test('point on the line — parametrically offset', () {
      // Line through (1,2,3) direction (1,1,1); point (4,5,6) is on it
      expect(
        distancePointToLine(4, 5, 6, 1, 2, 3, 1, 1, 1),
        closeTo(0.0, 1e-12),
      );
    });

    test('point perpendicular to X axis line', () {
      // Line along X axis; point at (0,3,4) — distance = 5
      expect(
        distancePointToLine(0, 3, 4, 0, 0, 0, 1, 0, 0),
        closeTo(5.0, 1e-12),
      );
    });

    test('point perpendicular to Y axis line', () {
      // Line along Y axis; point at (3,0,4) — distance = 5
      expect(
        distancePointToLine(3, 0, 4, 0, 0, 0, 0, 1, 0),
        closeTo(5.0, 1e-12),
      );
    });

    test('point perpendicular to Z axis line', () {
      // Line along Z axis; point at (3,4,0) — distance = 5
      expect(
        distancePointToLine(3, 4, 0, 0, 0, 0, 0, 0, 1),
        closeTo(5.0, 1e-12),
      );
    });

    test('known distance from diagonal line', () {
      // Line along (1,1,0) through origin; point (1,0,0)
      // Projection of (1,0,0) onto (1,1,0) = (0.5, 0.5, 0)
      // Distance = sqrt(0.25+0.25) = sqrt(0.5)
      expect(
        distancePointToLine(1, 0, 0, 0, 0, 0, 1, 1, 0),
        closeTo(sqrt(0.5), 1e-12),
      );
    });

    test('unnormalized direction vector gives same result', () {
      final d1 = distancePointToLine(1, 0, 0, 0, 0, 0, 1, 1, 0);
      final d2 = distancePointToLine(1, 0, 0, 0, 0, 0, 10, 10, 0);
      expect(d1, closeTo(d2, 1e-12));
    });

    test('point directly on the line via negative parameter', () {
      // Line through (2,0,0) direction (1,0,0); point (-3,0,0) is on it
      expect(
        distancePointToLine(-3, 0, 0, 2, 0, 0, 1, 0, 0),
        closeTo(0.0, 1e-12),
      );
    });
  });

  // ── distancePointToPlane ─────────────────────────────────────────────────

  group('distancePointToPlane', () {
    test('point on the plane returns 0', () {
      // XY plane (z=0), normal (0,0,1); point (5,7,0) is on it
      expect(
        distancePointToPlane(5, 7, 0, 0, 0, 0, 0, 0, 1),
        closeTo(0.0, 1e-12),
      );
    });

    test('point above XY plane', () {
      // XY plane at origin with normal (0,0,1); point at (0,0,5) → distance 5
      expect(
        distancePointToPlane(0, 0, 5, 0, 0, 0, 0, 0, 1),
        closeTo(5.0, 1e-12),
      );
    });

    test('point below XY plane — distance is absolute', () {
      expect(
        distancePointToPlane(0, 0, -3, 0, 0, 0, 0, 0, 1),
        closeTo(3.0, 1e-12),
      );
    });

    test('point at known distance from tilted plane', () {
      // Plane through origin with normal (1,1,1); point (1,1,1)
      // distance = |dot((0,0,0)-(1,1,1), (1,1,1))| / |(1,1,1)|
      //          = |(-1-1-1)| / sqrt(3) = 3/sqrt(3) = sqrt(3)
      expect(
        distancePointToPlane(1, 1, 1, 0, 0, 0, 1, 1, 1),
        closeTo(sqrt(3), 1e-12),
      );
    });

    test('point on tilted plane', () {
      // Plane through (1,0,0) with normal (1,1,0); point (0,1,0) is on it
      // dot((1,0,0)-(0,1,0), (1,1,0)) = dot((1,-1,0),(1,1,0)) = 1-1 = 0
      expect(
        distancePointToPlane(0, 1, 0, 1, 0, 0, 1, 1, 0),
        closeTo(0.0, 1e-12),
      );
    });

    test('unnormalized normal gives same result', () {
      final d1 = distancePointToPlane(0, 0, 5, 0, 0, 0, 0, 0, 1);
      final d2 = distancePointToPlane(0, 0, 5, 0, 0, 0, 0, 0, 100);
      expect(d1, closeTo(d2, 1e-12));
    });

    test('offset plane point', () {
      // Plane through (0,0,3) with normal (0,0,1); point at (0,0,7)
      // distance = |7 - 3| = 4
      expect(
        distancePointToPlane(0, 0, 7, 0, 0, 3, 0, 0, 1),
        closeTo(4.0, 1e-12),
      );
    });
  });

  // ── distanceLineToLine ───────────────────────────────────────────────────

  group('distanceLineToLine', () {
    test('intersecting lines return 0', () {
      // X axis and Y axis both through origin
      expect(
        distanceLineToLine(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0),
        closeTo(0.0, 1e-12),
      );
    });

    test('intersecting lines — non-origin intersection', () {
      // Line 1 through (1,1,0) dir (1,0,0); Line 2 through (1,1,0) dir (0,0,1)
      expect(
        distanceLineToLine(1, 1, 0, 1, 1, 0, 1, 0, 0, 0, 0, 1),
        closeTo(0.0, 1e-12),
      );
    });

    test('parallel lines — distance equals point-to-line distance', () {
      // Two parallel lines along X axis, separated by 5 in Y
      // Line 1: (0,0,0) dir (1,0,0); Line 2: (0,5,0) dir (1,0,0)
      expect(
        distanceLineToLine(0, 0, 0, 0, 5, 0, 1, 0, 0, 1, 0, 0),
        closeTo(5.0, 1e-12),
      );
    });

    test('parallel lines — same direction scaled', () {
      // Parallel but different direction magnitudes
      expect(
        distanceLineToLine(0, 0, 0, 0, 3, 4, 1, 0, 0, 2, 0, 0),
        closeTo(5.0, 1e-12),
      );
    });

    test('perpendicular skew lines — known distance', () {
      // Line 1: through (0,0,0) dir (1,0,0) — the X axis
      // Line 2: through (0,0,5) dir (0,1,0) — parallel to Y, offset 5 in Z
      // These are skew; common normal is (0,0,1), distance = 5
      expect(
        distanceLineToLine(0, 0, 0, 0, 0, 5, 1, 0, 0, 0, 1, 0),
        closeTo(5.0, 1e-12),
      );
    });

    test('skew lines — analytical distance', () {
      // Line 1: (0,0,0) dir (1,0,0)
      // Line 2: (0,3,4) dir (0,1,0)
      // Cross product of dirs: (1,0,0)x(0,1,0) = (0,0,1)
      // Vector between points: (0,3,4)
      // Distance = |dot((0,3,4),(0,0,1))| / |(0,0,1)| = 4
      expect(
        distanceLineToLine(0, 0, 0, 0, 3, 4, 1, 0, 0, 0, 1, 0),
        closeTo(4.0, 1e-12),
      );
    });

    test('skew lines — diagonal directions', () {
      // Line 1: (0,0,0) dir (1,1,0)
      // Line 2: (0,0,3) dir (1,-1,0)
      // Cross = (1,1,0)x(1,-1,0) = (0,0,-2), unit (0,0,-1)
      // Vector between: (0,0,3), dot with (0,0,-1) = -3, abs = 3
      expect(
        distanceLineToLine(0, 0, 0, 0, 0, 3, 1, 1, 0, 1, -1, 0),
        closeTo(3.0, 1e-12),
      );
    });

    test('nearly parallel lines', () {
      // Two lines that are nearly parallel — small angle between them
      // Line 1: (0,0,0) dir (1,0,0)
      // Line 2: (0,5,0) dir (1,1e-10,0) — nearly parallel
      // The cross product is tiny: (0,0,1e-10), but should still work
      final d = distanceLineToLine(
        0, 0, 0, 0, 5, 0, 1, 0, 0, 1, 1e-10, 0,
      );
      // Should be close to 5 (the perpendicular separation)
      expect(d, closeTo(5.0, 0.01));
    });

    test('symmetric — order does not matter for skew lines', () {
      final d1 = distanceLineToLine(
        0, 0, 0, 0, 0, 5, 1, 0, 0, 0, 1, 0,
      );
      final d2 = distanceLineToLine(
        0, 0, 5, 0, 0, 0, 0, 1, 0, 1, 0, 0,
      );
      expect(d1, closeTo(d2, 1e-12));
    });
  });
}
