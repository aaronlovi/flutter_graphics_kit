import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── Koch Snowflake ──────────────────────────────────────────────────────

  group('kochScaleFactor', () {
    for (final (desc, angle, expected) in [
      ('60 degrees gives 1/3', pi / 3, 1.0 / 3.0),
      ('0 degrees gives 1/4', 0.0, 0.25),
      ('90 degrees gives 1/2', pi / 2, 0.5),
    ]) {
      test(desc, () {
        expect(kochScaleFactor(angle), closeTo(expected, 1e-10));
      });
    }
  });

  group('kochSnowflake', () {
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
      expect(points.first.dx, closeTo(triangle.first.dx, 1e-6));
      expect(points.first.dy, closeTo(triangle.first.dy, 1e-6));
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
        expect(hilbertCurve(depth, 100).length, expectedPoints);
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
      expect(hilbertCurve(3, 100).first, const Offset(0, 0));
    });

    test('all points are finite', () {
      for (final p in hilbertCurve(4, 100)) {
        expect(p.dx.isFinite, isTrue);
        expect(p.dy.isFinite, isTrue);
      }
    });

    test('size 0 produces points all at origin', () {
      for (final p in hilbertCurve(2, 0)) {
        expect(p.dx, closeTo(0, 1e-10));
        expect(p.dy, closeTo(0, 1e-10));
      }
    });
  });

  // ── Peano Curve ───────────────────────────────────────────────────────────

  group('peanoCurve', () {
    for (final (desc, depth, expectedPoints) in [
      ('depth 1 produces 10 points', 1, 10),
      ('depth 2 produces 82 points', 2, 82),
      ('depth 3 produces 730 points', 3, 730),
    ]) {
      test(desc, () {
        expect(peanoCurve(depth, 100).length, expectedPoints);
      });
    }

    test('all points are finite', () {
      for (final p in peanoCurve(3, 100)) {
        expect(p.dx.isFinite, isTrue);
        expect(p.dy.isFinite, isTrue);
      }
    });

    test('first point is at origin', () {
      expect(peanoCurve(2, 100).first, const Offset(0, 0));
    });

    test('last point displacement matches generator (dx=0, dy=size)', () {
      const size = 100.0;
      final last = peanoCurve(1, size).last;
      expect(last.dx, closeTo(0, 1e-6));
      expect(last.dy, closeTo(size, 1e-6));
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
      expect(
        chaosGame(anchors: triangle, iterations: 1000, rng: Random(42)).length,
        1000,
      );
    });

    test('zero iterations returns empty list', () {
      expect(
        chaosGame(anchors: triangle, iterations: 0, rng: Random(42)),
        isEmpty,
      );
    });

    test('Sierpinski triangle points converge within anchor bounds', () {
      final points = chaosGame(
        anchors: triangle,
        iterations: 10000,
        rng: Random(42),
      );
      for (final p in points.skip(10)) {
        expect(p.dx, greaterThanOrEqualTo(-0.01));
        expect(p.dx, lessThanOrEqualTo(1.01));
        expect(p.dy, greaterThanOrEqualTo(-0.01));
        expect(p.dy, lessThanOrEqualTo(1.01));
      }
    });

    test('all points are finite', () {
      for (final p
          in chaosGame(anchors: triangle, iterations: 1000, rng: Random(42))) {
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
      expect(pointsHalf.last.dx != pointsThird.last.dx, isTrue);
    });
  });

  // ── Pickover Attractor ────────────────────────────────────────────────────

  group('pickoverAttractor', () {
    test('returns correct iteration count', () {
      expect(
        pickoverAttractor(
                a: 2.0, b: 0.5, c: -0.6, d: -2.5, e: 1.0, iterations: 500)
            .length,
        500,
      );
    });

    test('zero iterations returns empty list', () {
      expect(
        pickoverAttractor(
            a: 2.0, b: 0.5, c: -0.6, d: -2.5, e: 1.0, iterations: 0),
        isEmpty,
      );
    });

    test('all values are finite for default parameters', () {
      for (final (x, y, z) in pickoverAttractor(
        a: 2.0,
        b: 0.5,
        c: -0.6,
        d: -2.5,
        e: 1.0,
        iterations: 10000,
      )) {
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
      expect(pointsA.first != pointsB.first, isTrue);
    });

    test('first iteration matches manual calculation', () {
      final points = pickoverAttractor(
        a: 2.0, b: 0.5, c: -0.6, d: -2.5, e: 1.0,
        x0: 0.0, y0: 0.0, z0: 0.0,
        iterations: 1,
      );
      final (x, y, z) = points.first;
      expect(x, closeTo(0, 1e-10));
      expect(y, closeTo(-1, 1e-10));
      expect(z, closeTo(0, 1e-10));
    });
  });

  // ── Robustness / Input Validation ─────────────────────────────────────────

  group('fractal curves — robustness', () {
    // Koch
    for (final (desc, value) in [
      ('NaN', double.nan),
      ('infinity', double.infinity),
    ]) {
      test('kochScaleFactor throws on $desc', () {
        expect(() => kochScaleFactor(value), throwsArgumentError);
      });
    }

    for (final (desc, depth, theta, initiator) in [
      (
        'negative depth',
        -1,
        pi / 3,
        [const Offset(0, 0), const Offset(1, 0)],
      ),
      (
        'NaN theta',
        1,
        double.nan,
        [const Offset(0, 0), const Offset(1, 0)],
      ),
      ('fewer than 2 initiator points', 1, pi / 3, [const Offset(0, 0)]),
      ('empty initiator', 1, pi / 3, <Offset>[]),
    ]) {
      test('kochSnowflake throws on $desc', () {
        expect(
          () => kochSnowflake(
              depth: depth, theta: theta, initiator: initiator),
          throwsArgumentError,
        );
      });
    }

    // Hilbert
    for (final (desc, depth, size) in [
      ('depth < 1', 0, 100.0),
      ('negative depth', -1, 100.0),
      ('NaN size', 2, double.nan),
      ('infinity size', 2, double.infinity),
      ('negative size', 2, -10.0),
    ]) {
      test('hilbertCurve throws on $desc', () {
        expect(() => hilbertCurve(depth, size), throwsArgumentError);
      });
    }

    // Peano
    for (final (desc, depth, size) in [
      ('depth < 1', 0, 100.0),
      ('NaN size', 2, double.nan),
      ('infinity size', 2, double.infinity),
      ('negative size', 2, -5.0),
    ]) {
      test('peanoCurve throws on $desc', () {
        expect(() => peanoCurve(depth, size), throwsArgumentError);
      });
    }

    // Chaos game
    for (final (desc, anchors, iterations, ratio) in [
      (
        'fewer than 2 anchors',
        [const Offset(0, 0)],
        100,
        0.5,
      ),
      ('empty anchors', <Offset>[], 100, 0.5),
      (
        'negative iterations',
        [const Offset(0, 0), const Offset(1, 0)],
        -1,
        0.5,
      ),
      (
        'NaN ratio',
        [const Offset(0, 0), const Offset(1, 0)],
        100,
        double.nan,
      ),
      (
        'infinity ratio',
        [const Offset(0, 0), const Offset(1, 0)],
        100,
        double.infinity,
      ),
    ]) {
      test('chaosGame throws on $desc', () {
        expect(
          () => chaosGame(
              anchors: anchors, iterations: iterations, ratio: ratio),
          throwsArgumentError,
        );
      });
    }

    // Pickover — negative iterations
    test('pickoverAttractor throws on negative iterations', () {
      expect(
        () => pickoverAttractor(
            a: 1, b: 1, c: 1, d: 1, e: 1, iterations: -1),
        throwsArgumentError,
      );
    });

    // Pickover — non-finite coefficients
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

    // Pickover — non-finite initial conditions
    for (final (desc, x0, y0, z0) in [
      ('NaN x0', double.nan, 0.0, 0.0),
      ('infinity y0', 0.0, double.infinity, 0.0),
      ('NaN z0', 0.0, 0.0, double.nan),
    ]) {
      test('pickoverAttractor throws on $desc', () {
        expect(
          () => pickoverAttractor(
            a: 1, b: 1, c: 1, d: 1, e: 1,
            x0: x0, y0: y0, z0: z0,
            iterations: 10,
          ),
          throwsArgumentError,
        );
      });
    }
  });
}
