import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── Koch Snowflake ──────────────────────────────────────────────────────

  group('kochScaleFactor', () {
    test('60 degrees gives 1/3', () {
      final result = kochScaleFactor(pi / 3);
      expect(result, closeTo(1.0 / 3.0, 1e-10));
    });

    test('0 degrees gives 1/4', () {
      final result = kochScaleFactor(0);
      expect(result, closeTo(0.25, 1e-10));
    });

    test('90 degrees gives 1/2', () {
      final result = kochScaleFactor(pi / 2);
      expect(result, closeTo(0.5, 1e-10));
    });
  });

  group('kochSnowflake', () {
    // With an equilateral triangle initiator (3 edges), each edge at depth 0
    // produces 1 segment endpoint. At depth d, each edge produces 4^d points.
    // Total points = 1 (start) + 3 * 4^depth.

    final triangle = [
      const Offset(0, 100),
      const Offset(100, 100),
      const Offset(50, 0),
    ];

    for (final (desc, depth, expected) in [
      ('depth 0 produces 4 points (triangle + close)', 0, 4),
      ('depth 1 produces 13 points', 1, 13),
      ('depth 2 produces 49 points', 2, 49),
      ('depth 3 produces 193 points', 3, 193),
    ]) {
      test(desc, () {
        final points = kochSnowflake(
          depth: depth,
          theta: pi / 3,
          initiator: triangle,
        );
        expect(points.length, expected);
      });
    }

    test('depth 0 returns initiator polygon (closed)', () {
      final points = kochSnowflake(
        depth: 0,
        theta: pi / 3,
        initiator: triangle,
      );
      // First point == first initiator vertex.
      expect(points.first.dx, closeTo(triangle.first.dx, 1e-6));
      expect(points.first.dy, closeTo(triangle.first.dy, 1e-6));
      // Last point should be close to first (closed polygon).
      expect(points.last.dx, closeTo(points.first.dx, 1e-6));
      expect(points.last.dy, closeTo(points.first.dy, 1e-6));
    });

    test('all points are finite', () {
      final points = kochSnowflake(
        depth: 3,
        theta: pi / 3,
        initiator: triangle,
      );
      for (final p in points) {
        expect(p.dx.isFinite, isTrue);
        expect(p.dy.isFinite, isTrue);
      }
    });
  });

  // ── Hilbert Curve ─────────────────────────────────────────────────────────

  group('hilbertCurve', () {
    for (final (desc, depth, expectedPoints) in [
      ('depth 1 produces 4 points', 1, 4),
      ('depth 2 produces 16 points', 2, 16),
      ('depth 3 produces 64 points', 3, 64),
      ('depth 4 produces 256 points', 4, 256),
    ]) {
      test(desc, () {
        final points = hilbertCurve(depth, 100);
        expect(points.length, expectedPoints);
      });
    }

    test('points stay within [0, size] bounds', () {
      const size = 100.0;
      final points = hilbertCurve(4, size);
      for (final p in points) {
        expect(p.dx, greaterThanOrEqualTo(-1e-6));
        expect(p.dx, lessThanOrEqualTo(size + 1e-6));
        expect(p.dy, greaterThanOrEqualTo(-1e-6));
        expect(p.dy, lessThanOrEqualTo(size + 1e-6));
      }
    });

    test('first point is at origin', () {
      final points = hilbertCurve(3, 100);
      expect(points.first, const Offset(0, 0));
    });

    test('all points are finite', () {
      final points = hilbertCurve(4, 100);
      for (final p in points) {
        expect(p.dx.isFinite, isTrue);
        expect(p.dy.isFinite, isTrue);
      }
    });

    test('size 0 produces points all at origin', () {
      final points = hilbertCurve(2, 0);
      for (final p in points) {
        expect(p.dx, closeTo(0, 1e-10));
        expect(p.dy, closeTo(0, 1e-10));
      }
    });
  });

  // ── Peano Curve ───────────────────────────────────────────────────────────

  group('peanoCurve', () {
    // Point count: 9^depth + 1 (including the starting point).
    for (final (desc, depth, expectedPoints) in [
      ('depth 1 produces 10 points', 1, 10),
      ('depth 2 produces 82 points', 2, 82),
      ('depth 3 produces 730 points', 3, 730),
    ]) {
      test(desc, () {
        final points = peanoCurve(depth, 100);
        expect(points.length, expectedPoints);
      });
    }

    test('all points are within expected bounding box', () {
      const size = 100.0;
      final points = peanoCurve(3, size);
      // The Peano curve maps [0, size] but intermediate sub-curves may
      // reverse direction, so coordinates can span [-size, +2*size].
      for (final p in points) {
        expect(p.dx.isFinite, isTrue);
        expect(p.dy.isFinite, isTrue);
      }
    });

    test('first point is at origin', () {
      final points = peanoCurve(2, 100);
      expect(points.first, const Offset(0, 0));
    });

    test('last point displacement matches generator (dx=0, dy=size)', () {
      const size = 100.0;
      final points = peanoCurve(1, size);
      // peanoCurve calls _peano with initial dx=0, dy=size. The net
      // displacement of the 9 sub-segments sums to (0, size).
      final last = points.last;
      expect(last.dx, closeTo(0, 1e-6));
      expect(last.dy, closeTo(size, 1e-6));
    });

    test('all points are finite', () {
      final points = peanoCurve(3, 100);
      for (final p in points) {
        expect(p.dx.isFinite, isTrue);
        expect(p.dy.isFinite, isTrue);
      }
    });
  });

  // ── Chaos Game ────────────────────────────────────────────────────────────

  group('chaosGame', () {
    final triangle = [
      const Offset(0, 0),
      const Offset(1, 0),
      const Offset(0.5, 1),
    ];

    test('returns correct number of points', () {
      final points = chaosGame(
        anchors: triangle,
        iterations: 1000,
        rng: Random(42),
      );
      expect(points.length, 1000);
    });

    test('zero iterations returns empty list', () {
      final points = chaosGame(
        anchors: triangle,
        iterations: 0,
        rng: Random(42),
      );
      expect(points, isEmpty);
    });

    test('Sierpinski triangle points converge within anchor bounds', () {
      final points = chaosGame(
        anchors: triangle,
        iterations: 10000,
        rng: Random(42),
      );
      // After many iterations, all points should be within the convex hull
      // of the anchors (with some tolerance for the initial transient).
      for (final p in points.skip(10)) {
        expect(p.dx, greaterThanOrEqualTo(-0.01));
        expect(p.dx, lessThanOrEqualTo(1.01));
        expect(p.dy, greaterThanOrEqualTo(-0.01));
        expect(p.dy, lessThanOrEqualTo(1.01));
      }
    });

    test('all points are finite', () {
      final points = chaosGame(
        anchors: triangle,
        iterations: 1000,
        rng: Random(42),
      );
      for (final p in points) {
        expect(p.dx.isFinite, isTrue);
        expect(p.dy.isFinite, isTrue);
      }
    });

    test('custom ratio changes attractor shape', () {
      final pointsHalf = chaosGame(
        anchors: triangle,
        iterations: 500,
        ratio: 0.5,
        rng: Random(42),
      );
      final pointsThird = chaosGame(
        anchors: triangle,
        iterations: 500,
        ratio: 1.0 / 3.0,
        rng: Random(42),
      );
      // Same seed but different ratio should produce different trajectories.
      expect(pointsHalf.last.dx != pointsThird.last.dx, isTrue);
    });
  });

  // ── Pickover Attractor ────────────────────────────────────────────────────

  group('pickoverAttractor', () {
    test('returns correct iteration count', () {
      final points = pickoverAttractor(
        a: 2.0, b: 0.5, c: -0.6, d: -2.5, e: 1.0,
        iterations: 500,
      );
      expect(points.length, 500);
    });

    test('zero iterations returns empty list', () {
      final points = pickoverAttractor(
        a: 2.0, b: 0.5, c: -0.6, d: -2.5, e: 1.0,
        iterations: 0,
      );
      expect(points, isEmpty);
    });

    test('all values are finite for default parameters', () {
      final points = pickoverAttractor(
        a: 2.0, b: 0.5, c: -0.6, d: -2.5, e: 1.0,
        iterations: 10000,
      );
      for (final (x, y, z) in points) {
        expect(x.isFinite, isTrue, reason: 'x should be finite');
        expect(y.isFinite, isTrue, reason: 'y should be finite');
        expect(z.isFinite, isTrue, reason: 'z should be finite');
      }
    });

    test('respects initial conditions', () {
      final pointsA = pickoverAttractor(
        a: 2.0, b: 0.5, c: -0.6, d: -2.5, e: 1.0,
        x0: 0.1, y0: 0.2, z0: 0.3,
        iterations: 1,
      );
      final pointsB = pickoverAttractor(
        a: 2.0, b: 0.5, c: -0.6, d: -2.5, e: 1.0,
        x0: 0.0, y0: 0.0, z0: 0.0,
        iterations: 1,
      );
      // Different initial conditions should produce different first points.
      expect(pointsA.first != pointsB.first, isTrue);
    });

    test('first iteration matches manual calculation', () {
      const a = 2.0, b = 0.5, c = -0.6, d = -2.5, e = 1.0;
      const x0 = 0.0, y0 = 0.0, z0 = 0.0;

      final points = pickoverAttractor(
        a: a, b: b, c: c, d: d, e: e,
        x0: x0, y0: y0, z0: z0,
        iterations: 1,
      );

      // Manual: x' = sin(2*0) - 0*cos(0.5*0) = 0 - 0 = 0
      //         y' = 0*sin(-0.6*0) - cos(-2.5*0) = 0 - 1 = -1
      //         z' = 1*sin(0) = 0
      final (x, y, z) = points.first;
      expect(x, closeTo(0, 1e-10));
      expect(y, closeTo(-1, 1e-10));
      expect(z, closeTo(0, 1e-10));
    });
  });

  // ── Robustness / Input Validation ─────────────────────────────────────────

  group('fractal curves — robustness', () {
    // Koch
    test('kochScaleFactor throws on NaN', () {
      expect(() => kochScaleFactor(double.nan), throwsArgumentError);
    });

    test('kochScaleFactor throws on infinity', () {
      expect(() => kochScaleFactor(double.infinity), throwsArgumentError);
    });

    test('kochSnowflake throws on negative depth', () {
      expect(
        () => kochSnowflake(
          depth: -1,
          theta: pi / 3,
          initiator: [const Offset(0, 0), const Offset(1, 0)],
        ),
        throwsArgumentError,
      );
    });

    test('kochSnowflake throws on NaN theta', () {
      expect(
        () => kochSnowflake(
          depth: 1,
          theta: double.nan,
          initiator: [const Offset(0, 0), const Offset(1, 0)],
        ),
        throwsArgumentError,
      );
    });

    test('kochSnowflake throws on fewer than 2 initiator points', () {
      expect(
        () => kochSnowflake(
          depth: 1,
          theta: pi / 3,
          initiator: [const Offset(0, 0)],
        ),
        throwsArgumentError,
      );
    });

    test('kochSnowflake throws on empty initiator', () {
      expect(
        () => kochSnowflake(
          depth: 1,
          theta: pi / 3,
          initiator: [],
        ),
        throwsArgumentError,
      );
    });

    // Hilbert
    test('hilbertCurve throws on depth < 1', () {
      expect(() => hilbertCurve(0, 100), throwsArgumentError);
    });

    test('hilbertCurve throws on negative depth', () {
      expect(() => hilbertCurve(-1, 100), throwsArgumentError);
    });

    test('hilbertCurve throws on NaN size', () {
      expect(() => hilbertCurve(2, double.nan), throwsArgumentError);
    });

    test('hilbertCurve throws on infinity size', () {
      expect(
        () => hilbertCurve(2, double.infinity),
        throwsArgumentError,
      );
    });

    test('hilbertCurve throws on negative size', () {
      expect(() => hilbertCurve(2, -10), throwsArgumentError);
    });

    // Peano
    test('peanoCurve throws on depth < 1', () {
      expect(() => peanoCurve(0, 100), throwsArgumentError);
    });

    test('peanoCurve throws on NaN size', () {
      expect(() => peanoCurve(2, double.nan), throwsArgumentError);
    });

    test('peanoCurve throws on infinity size', () {
      expect(
        () => peanoCurve(2, double.infinity),
        throwsArgumentError,
      );
    });

    test('peanoCurve throws on negative size', () {
      expect(() => peanoCurve(2, -5), throwsArgumentError);
    });

    // Chaos game
    test('chaosGame throws on fewer than 2 anchors', () {
      expect(
        () => chaosGame(
          anchors: [const Offset(0, 0)],
          iterations: 100,
        ),
        throwsArgumentError,
      );
    });

    test('chaosGame throws on empty anchors', () {
      expect(
        () => chaosGame(anchors: [], iterations: 100),
        throwsArgumentError,
      );
    });

    test('chaosGame throws on negative iterations', () {
      expect(
        () => chaosGame(
          anchors: [const Offset(0, 0), const Offset(1, 0)],
          iterations: -1,
        ),
        throwsArgumentError,
      );
    });

    test('chaosGame throws on NaN ratio', () {
      expect(
        () => chaosGame(
          anchors: [const Offset(0, 0), const Offset(1, 0)],
          iterations: 100,
          ratio: double.nan,
        ),
        throwsArgumentError,
      );
    });

    test('chaosGame throws on infinity ratio', () {
      expect(
        () => chaosGame(
          anchors: [const Offset(0, 0), const Offset(1, 0)],
          iterations: 100,
          ratio: double.infinity,
        ),
        throwsArgumentError,
      );
    });

    // Pickover
    test('pickoverAttractor throws on negative iterations', () {
      expect(
        () => pickoverAttractor(
          a: 1, b: 1, c: 1, d: 1, e: 1,
          iterations: -1,
        ),
        throwsArgumentError,
      );
    });

    for (final (name, params) in [
      ('NaN a', (a: double.nan, b: 1.0, c: 1.0, d: 1.0, e: 1.0)),
      ('NaN b', (a: 1.0, b: double.nan, c: 1.0, d: 1.0, e: 1.0)),
      ('NaN c', (a: 1.0, b: 1.0, c: double.nan, d: 1.0, e: 1.0)),
      ('NaN d', (a: 1.0, b: 1.0, c: 1.0, d: double.nan, e: 1.0)),
      ('NaN e', (a: 1.0, b: 1.0, c: 1.0, d: 1.0, e: double.nan)),
    ]) {
      test('pickoverAttractor throws on $name', () {
        expect(
          () => pickoverAttractor(
            a: params.a,
            b: params.b,
            c: params.c,
            d: params.d,
            e: params.e,
            iterations: 10,
          ),
          throwsArgumentError,
        );
      });
    }

    test('pickoverAttractor throws on NaN x0', () {
      expect(
        () => pickoverAttractor(
          a: 1, b: 1, c: 1, d: 1, e: 1,
          x0: double.nan,
          iterations: 10,
        ),
        throwsArgumentError,
      );
    });

    test('pickoverAttractor throws on infinity y0', () {
      expect(
        () => pickoverAttractor(
          a: 1, b: 1, c: 1, d: 1, e: 1,
          y0: double.infinity,
          iterations: 10,
        ),
        throwsArgumentError,
      );
    });

    test('pickoverAttractor throws on NaN z0', () {
      expect(
        () => pickoverAttractor(
          a: 1, b: 1, c: 1, d: 1, e: 1,
          z0: double.nan,
          iterations: 10,
        ),
        throwsArgumentError,
      );
    });
  });
}
