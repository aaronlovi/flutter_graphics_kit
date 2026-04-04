import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Shared tolerance for floating-point comparisons.
const _epsilon = 1e-10;

/// Standard triangle control points used across multiple tests.
const _trianglePts = [
  Offset(0, 0),
  Offset(10, 20),
  Offset(30, 5),
];

/// Square control points for symmetry tests.
const _squarePts = [
  Offset(0, 0),
  Offset(100, 0),
  Offset(100, 100),
  Offset(0, 100),
];

void main() {
  // ── bsplinePoint ────────────────────────────────────────────────────────────

  group('bsplinePoint', () {
    test('order=2, periodic curve closes: t=0 equals t=maxT', () {
      final pts = [const Offset(0, 0), const Offset(10, 20)];
      final maxT = pts.length.toDouble();
      final atZero = bsplinePoint(pts, 2, 0);
      final atMax = bsplinePoint(pts, 2, maxT);
      expect(atZero.dx, closeTo(atMax.dx, _epsilon));
      expect(atZero.dy, closeTo(atMax.dy, _epsilon));
    });

    test('order=2, integer t values interpolate control points', () {
      final n = _trianglePts.length;
      for (var i = 1; i <= n; i++) {
        final result = bsplinePoint(_trianglePts, 2, i.toDouble());
        final expected = _trianglePts[(i - 1) % n];
        expect(result.dx, closeTo(expected.dx, _epsilon), reason: 't=$i');
        expect(result.dy, closeTo(expected.dy, _epsilon), reason: 't=$i');
      }
    });

    test('order=2 linearly interpolates between adjacent control points', () {
      final pts = [
        const Offset(0, 0),
        const Offset(10, 0),
        const Offset(20, 0),
      ];
      final mid = bsplinePoint(pts, 2, 1.5);
      expect(mid.dx, closeTo(5, _epsilon));
      expect(mid.dy, closeTo(0, _epsilon));
    });

    for (final (desc, order, t) in [
      ('order 3', 3, 1.0),
      ('order 4', 4, 2.0),
    ]) {
      test('$desc produces smooth midpoints within control polygon', () {
        final mid = bsplinePoint(_squarePts, order, t);
        expect(mid.dx, greaterThanOrEqualTo(-10));
        expect(mid.dx, lessThanOrEqualTo(110));
        expect(mid.dy, greaterThanOrEqualTo(-10));
        expect(mid.dy, lessThanOrEqualTo(110));
      });
    }

    test('symmetrical square control points produce symmetrical curve', () {
      const order = 3;
      final p0 = bsplinePoint(_squarePts, order, 0.5);
      final p2 = bsplinePoint(_squarePts, order, 2.5);
      expect(p0.dx + p2.dx, closeTo(100, _epsilon));
      expect(p0.dy + p2.dy, closeTo(100, _epsilon));
    });

    test('all identical control points return that point for any t', () {
      final pts = List.generate(3, (_) => const Offset(42, 77));
      for (final t in [0.0, 0.5, 1.0, 2.0, 3.0]) {
        final result = bsplinePoint(pts, 2, t);
        expect(result.dx, closeTo(42, _epsilon), reason: 't=$t');
        expect(result.dy, closeTo(77, _epsilon), reason: 't=$t');
      }
    });

    test('blending functions sum to 1 (partition of unity)', () {
      const c = 123.0;
      final pts = List.generate(5, (_) => const Offset(c, c));
      for (final t in [0.0, 0.7, 2.3, 4.9, 5.0]) {
        final result = bsplinePoint(pts, 3, t);
        expect(result.dx, closeTo(c, _epsilon), reason: 't=$t');
        expect(result.dy, closeTo(c, _epsilon), reason: 't=$t');
      }
    });

    test('curve is periodic: t=0 and t=maxT produce the same point', () {
      final pts = [
        const Offset(10, 20),
        const Offset(30, 40),
        const Offset(50, 10),
        const Offset(20, 50),
      ];
      const order = 3;
      final maxT = pts.length.toDouble();
      final start = bsplinePoint(pts, order, 0);
      final end = bsplinePoint(pts, order, maxT);
      expect(start.dx, closeTo(end.dx, _epsilon));
      expect(start.dy, closeTo(end.dy, _epsilon));
    });

    test('t values outside [0, maxT] throw ArgumentError', () {
      final pts = [const Offset(0, 0), const Offset(10, 10)];
      expect(() => bsplinePoint(pts, 2, -0.5), throwsArgumentError);
      expect(() => bsplinePoint(pts, 2, 2.5), throwsArgumentError);
    });
  });

  group('clampedBsplinePoint', () {
    test('order=2 interpolates the first and last control points', () {
      final maxT = (_trianglePts.length - 2 + 1).toDouble();
      expect(clampedBsplinePoint(_trianglePts, 2, 0.0), _trianglePts.first);
      expect(clampedBsplinePoint(_trianglePts, 2, maxT), _trianglePts.last);
    });

    test('order=2 linearly interpolates each segment', () {
      final pts = [
        const Offset(0, 0),
        const Offset(10, 0),
        const Offset(20, 0),
      ];
      final midpoint = clampedBsplinePoint(pts, 2, 0.5);
      expect(midpoint.dx, closeTo(5.0, _epsilon));
      expect(midpoint.dy, closeTo(0.0, _epsilon));
    });

    test('uniform control points always return the same point', () {
      final points = List.generate(4, (_) => const Offset(42, 77));
      for (final t in [0.0, 0.5, 1.0, 2.0, 3.0]) {
        final result = clampedBsplinePoint(points, 2, t);
        expect(result.dx, closeTo(42.0, _epsilon), reason: 't=$t');
        expect(result.dy, closeTo(77.0, _epsilon), reason: 't=$t');
      }
    });

    test('higher order curve still interpolates the endpoints', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(20, 10),
        const Offset(30, 0),
      ];
      const order = 3;
      final maxT = (points.length - order + 1).toDouble();
      final start = clampedBsplinePoint(points, order, 0.0);
      final end = clampedBsplinePoint(points, order, maxT);
      expect(start.dx, closeTo(points.first.dx, _epsilon));
      expect(start.dy, closeTo(points.first.dy, _epsilon));
      expect(end.dx, closeTo(points.last.dx, _epsilon));
      expect(end.dy, closeTo(points.last.dy, _epsilon));
    });

    test('repeated adjacent control points stay finite', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 10),
        const Offset(10, 10),
        const Offset(20, 0),
      ];
      for (final t in [0.0, 0.5, 1.0, 2.0]) {
        final result = clampedBsplinePoint(points, 3, t);
        expect(result.dx.isFinite, isTrue, reason: 't=$t');
        expect(result.dy.isFinite, isTrue, reason: 't=$t');
      }
    });
  });

  // ── bsplineCurve ──────────────────────────────────────────────────────────

  group('bsplineCurve', () {
    test('returns a list of Offsets', () {
      final pts = [const Offset(0, 0), const Offset(10, 10)];
      final curve = bsplineCurve(pts, 2, 0.5);
      expect(curve, isA<List<Offset>>());
      expect(curve, isNotEmpty);
    });

    test('first point matches bsplinePoint at t=0', () {
      const order = 3;
      final curve = bsplineCurve(_trianglePts, order, 0.5);
      final expected = bsplinePoint(_trianglePts, order, 0);
      expect(curve.first.dx, closeTo(expected.dx, _epsilon));
      expect(curve.first.dy, closeTo(expected.dy, _epsilon));
    });

    test('last point matches bsplinePoint at t=maxT', () {
      const order = 3;
      final maxT = _trianglePts.length.toDouble();
      final curve = bsplineCurve(_trianglePts, order, 0.5);
      final expected = bsplinePoint(_trianglePts, order, maxT);
      expect(curve.last.dx, closeTo(expected.dx, _epsilon));
      expect(curve.last.dy, closeTo(expected.dy, _epsilon));
    });

    test('smaller dt produces more points', () {
      const order = 2;
      final coarse = bsplineCurve(_trianglePts, order, 1.0);
      final fine = bsplineCurve(_trianglePts, order, 0.25);
      expect(fine.length, greaterThan(coarse.length));
    });

    test('result length is approximately floor(maxT/dt) + 2', () {
      final pts = [
        const Offset(0, 0),
        const Offset(10, 10),
        const Offset(20, 0),
        const Offset(30, 10),
      ];
      const order = 3;
      const dt = 0.3;
      final maxT = pts.length.toDouble();
      final curve = bsplineCurve(pts, order, dt);

      final expectedLoopCount = (maxT / dt).ceil();
      final expectedTotal = expectedLoopCount + 1;
      expect(curve.length, closeTo(expectedTotal, 1));
    });

    test('dt=maxT produces exactly two points (start and end)', () {
      final pts = [const Offset(0, 0), const Offset(10, 10)];
      final maxT = pts.length.toDouble();
      final curve = bsplineCurve(pts, 2, maxT);
      expect(curve.length, 2);
    });

    test('each point in curve matches bsplinePoint at that t value', () {
      final pts = [
        const Offset(0, 0),
        const Offset(50, 100),
        const Offset(100, 0),
      ];
      const order = 3;
      const dt = 0.5;
      final curve = bsplineCurve(pts, order, dt);

      var t = 0.0;
      for (var i = 0; i < curve.length - 1; i++) {
        final expected = bsplinePoint(pts, order, t);
        expect(curve[i].dx, closeTo(expected.dx, _epsilon),
            reason: 'i=$i, t=$t');
        expect(curve[i].dy, closeTo(expected.dy, _epsilon),
            reason: 'i=$i, t=$t');
        t += dt;
      }
    });
  });

  group('clampedBsplineCurve', () {
    test('includes clamped endpoints', () {
      const order = 2;
      final maxT = (_trianglePts.length - order + 1).toDouble();
      final curve = clampedBsplineCurve(_trianglePts, order, 0.5);

      final start = clampedBsplinePoint(_trianglePts, order, 0.0);
      final end = clampedBsplinePoint(_trianglePts, order, maxT);
      expect(curve.first.dx, closeTo(start.dx, _epsilon));
      expect(curve.first.dy, closeTo(start.dy, _epsilon));
      expect(curve.last.dx, closeTo(end.dx, _epsilon));
      expect(curve.last.dy, closeTo(end.dy, _epsilon));
    });

    test('smaller dt produces more samples', () {
      final coarse = clampedBsplineCurve(_trianglePts, 2, 1.0);
      final fine = clampedBsplineCurve(_trianglePts, 2, 0.25);
      expect(fine.length, greaterThan(coarse.length));
    });

    for (final (desc, dt) in [
      ('dt equal to domain length', 2.0),
      ('dt greater than domain length', 5.0),
    ]) {
      test('$desc returns exactly start and end', () {
        const order = 2;
        final curve = clampedBsplineCurve(_trianglePts, order, dt);
        expect(curve, hasLength(2));
        expect(curve.first.dx, closeTo(_trianglePts.first.dx, _epsilon));
        expect(curve.first.dy, closeTo(_trianglePts.first.dy, _epsilon));
        expect(curve.last.dx, closeTo(_trianglePts.last.dx, _epsilon));
        expect(curve.last.dy, closeTo(_trianglePts.last.dy, _epsilon));
      });
    }
  });

  // ── bsplinePoint — edge cases ─────────────────────────────────────────────

  group('bsplinePoint — edge cases', () {
    test('minimum valid inputs: 2 points, order=2', () {
      final pts = [const Offset(5, 10), const Offset(15, 30)];
      final result = bsplinePoint(pts, 2, 0);
      expect(result.dx.isFinite, isTrue);
      expect(result.dy.isFinite, isTrue);
    });

    test('order equals controlPoints.length (maximum valid order)', () {
      final result = bsplinePoint(_trianglePts, 3, 1.5);
      expect(result.dx.isFinite, isTrue);
      expect(result.dy.isFinite, isTrue);
    });

    test('many control points with high order', () {
      final pts = List.generate(
        10,
        (i) => Offset(i * 10.0, (i % 2 == 0) ? 0 : 50),
      );
      final result = bsplinePoint(pts, 5, 5.0);
      expect(result.dx.isFinite, isTrue);
      expect(result.dy.isFinite, isTrue);
    });
  });
}
