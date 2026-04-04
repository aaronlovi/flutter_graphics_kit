import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── bsplinePoint ────────────────────────────────────────────────────────────

  group('bsplinePoint', () {
    test('order=2, periodic curve closes: t=0 equals t=maxT', () {
      final pts = [const Offset(0, 0), const Offset(10, 20)];
      final maxT = pts.length.toDouble();
      final atZero = bsplinePoint(pts, 2, 0);
      final atMax = bsplinePoint(pts, 2, maxT);
      expect(atZero.dx, closeTo(atMax.dx, 1e-10));
      expect(atZero.dy, closeTo(atMax.dy, 1e-10));
    });

    test('order=2, integer t values interpolate control points', () {
      // In a periodic uniform B-spline with order=2, at integer t=i the
      // curve passes through controlPoints[(i-1) mod n].
      final pts = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(30, 5),
      ];
      final n = pts.length;
      for (var i = 1; i <= n; i++) {
        final result = bsplinePoint(pts, 2, i.toDouble());
        final expected = pts[(i - 1) % n];
        expect(result.dx, closeTo(expected.dx, 1e-10), reason: 't=$i');
        expect(result.dy, closeTo(expected.dy, 1e-10), reason: 't=$i');
      }
    });

    test('order=2 linearly interpolates between adjacent control points', () {
      final pts = [
        const Offset(0, 0),
        const Offset(10, 0),
        const Offset(20, 0),
      ];
      // t=1.5 is midway between t=1 (=pts[0]) and t=2 (=pts[1])
      final mid = bsplinePoint(pts, 2, 1.5);
      expect(mid.dx, closeTo(5, 1e-10));
      expect(mid.dy, closeTo(0, 1e-10));
    });

    test('higher order (3) produces smooth midpoints within control polygon', () {
      final pts = [
        const Offset(0, 0),
        const Offset(100, 0),
        const Offset(100, 100),
        const Offset(0, 100),
      ];
      final mid = bsplinePoint(pts, 3, 1.0);
      // Should be somewhere reasonable within the bounding box
      expect(mid.dx, greaterThanOrEqualTo(-10));
      expect(mid.dx, lessThanOrEqualTo(110));
      expect(mid.dy, greaterThanOrEqualTo(-10));
      expect(mid.dy, lessThanOrEqualTo(110));
    });

    test('higher order (4) produces smooth midpoints within control polygon', () {
      final pts = [
        const Offset(0, 0),
        const Offset(100, 0),
        const Offset(100, 100),
        const Offset(0, 100),
      ];
      final mid = bsplinePoint(pts, 4, 2.0);
      expect(mid.dx, greaterThanOrEqualTo(-10));
      expect(mid.dx, lessThanOrEqualTo(110));
      expect(mid.dy, greaterThanOrEqualTo(-10));
      expect(mid.dy, lessThanOrEqualTo(110));
    });

    test('symmetrical square control points produce symmetrical curve', () {
      // Square centered at (50, 50) with half-side 50
      final pts = [
        const Offset(0, 0),
        const Offset(100, 0),
        const Offset(100, 100),
        const Offset(0, 100),
      ];
      const order = 3;
      // Points at t and t+2 should be reflections across the center (periodic
      // with 4 control points, quarter-turn symmetry).
      final p0 = bsplinePoint(pts, order, 0.5);
      final p2 = bsplinePoint(pts, order, 2.5);
      // For a square with 4-fold symmetry, p2 should be the point-reflection
      // of p0 through the center (50, 50).
      expect(p0.dx + p2.dx, closeTo(100, 1e-10));
      expect(p0.dy + p2.dy, closeTo(100, 1e-10));
    });

    test('all identical control points return that point for any t', () {
      final pts = [
        const Offset(42, 77),
        const Offset(42, 77),
        const Offset(42, 77),
      ];
      for (final t in [0.0, 0.5, 1.0, 2.0, 3.0]) {
        final result = bsplinePoint(pts, 2, t);
        expect(result.dx, closeTo(42, 1e-10), reason: 't=$t');
        expect(result.dy, closeTo(77, 1e-10), reason: 't=$t');
      }
    });

    test('blending functions sum to 1 (partition of unity)', () {
      // Verify indirectly: uniform control points at (c, c) should return (c, c).
      const c = 123.0;
      final pts = List.generate(5, (_) => const Offset(c, c));
      for (final t in [0.0, 0.7, 2.3, 4.9, 5.0]) {
        final result = bsplinePoint(pts, 3, t);
        expect(result.dx, closeTo(c, 1e-10), reason: 't=$t');
        expect(result.dy, closeTo(c, 1e-10), reason: 't=$t');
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
      expect(start.dx, closeTo(end.dx, 1e-10));
      expect(start.dy, closeTo(end.dy, 1e-10));
    });

    test('t values outside [0, maxT] throw ArgumentError', () {
      final pts = [const Offset(0, 0), const Offset(10, 10)];
      expect(() => bsplinePoint(pts, 2, -0.5), throwsArgumentError);
      expect(() => bsplinePoint(pts, 2, 2.5), throwsArgumentError);
    });
  });

  group('clampedBsplinePoint', () {
    test('order=2 interpolates the first and last control points', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(30, 5),
      ];
      final maxT = (points.length - 2 + 1).toDouble();

      expect(clampedBsplinePoint(points, 2, 0.0), points.first);
      expect(clampedBsplinePoint(points, 2, maxT), points.last);
    });

    test('order=2 linearly interpolates each segment', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 0),
        const Offset(20, 0),
      ];

      final midpoint = clampedBsplinePoint(points, 2, 0.5);
      expect(midpoint.dx, closeTo(5.0, 1e-10));
      expect(midpoint.dy, closeTo(0.0, 1e-10));
    });

    test('uniform control points always return the same point', () {
      final points = List.generate(4, (_) => const Offset(42, 77));

      for (final t in [0.0, 0.5, 1.0, 2.0, 3.0]) {
        final result = clampedBsplinePoint(points, 2, t);
        expect(result.dx, closeTo(42.0, 1e-10), reason: 't=$t');
        expect(result.dy, closeTo(77.0, 1e-10), reason: 't=$t');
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
      expect(start.dx, closeTo(points.first.dx, 1e-10));
      expect(start.dy, closeTo(points.first.dy, 1e-10));
      expect(end.dx, closeTo(points.last.dx, 1e-10));
      expect(end.dy, closeTo(points.last.dy, 1e-10));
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
      final pts = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(30, 5),
      ];
      const order = 3;
      final curve = bsplineCurve(pts, order, 0.5);
      final expected = bsplinePoint(pts, order, 0);
      expect(curve.first.dx, closeTo(expected.dx, 1e-10));
      expect(curve.first.dy, closeTo(expected.dy, 1e-10));
    });

    test('last point matches bsplinePoint at t=maxT', () {
      final pts = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(30, 5),
      ];
      const order = 3;
      final maxT = pts.length.toDouble();
      final curve = bsplineCurve(pts, order, 0.5);
      final expected = bsplinePoint(pts, order, maxT);
      expect(curve.last.dx, closeTo(expected.dx, 1e-10));
      expect(curve.last.dy, closeTo(expected.dy, 1e-10));
    });

    test('smaller dt produces more points', () {
      final pts = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(30, 5),
      ];
      const order = 2;
      final coarse = bsplineCurve(pts, order, 1.0);
      final fine = bsplineCurve(pts, order, 0.25);
      expect(fine.length, greaterThan(coarse.length));
    });

    test('result length is approximately floor(maxT/dt) + 2', () {
      // The loop runs while t < maxT, incrementing by dt each step,
      // then appends the endpoint. So count = floor(maxT/dt) + 1 from
      // the loop (if maxT is not an exact multiple) + 1 for the endpoint.
      final pts = [
        const Offset(0, 0),
        const Offset(10, 10),
        const Offset(20, 0),
        const Offset(30, 10),
      ];
      const order = 3;
      const dt = 0.3;
      final maxT = pts.length.toDouble(); // 4.0
      final curve = bsplineCurve(pts, order, dt);

      // Count from the while-loop: t starts at 0, increments by 0.3.
      // t values: 0, 0.3, 0.6, ..., 3.9 → that's ceil(4.0 / 0.3) = 14 values
      // plus the endpoint = 15 total.
      // But due to floating-point, we allow ±1 tolerance.
      final expectedLoopCount = (maxT / dt).ceil();
      final expectedTotal = expectedLoopCount + 1;
      expect(curve.length, closeTo(expectedTotal, 1));
    });

    test('dt=maxT produces exactly two points (start and end)', () {
      final pts = [const Offset(0, 0), const Offset(10, 10)];
      final maxT = pts.length.toDouble();
      final curve = bsplineCurve(pts, 2, maxT);
      // Loop: t=0 (added), t=2.0 (not < 2.0, loop ends), then endpoint added.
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

      // Verify first few loop-generated points match direct calls.
      var t = 0.0;
      for (var i = 0; i < curve.length - 1; i++) {
        final expected = bsplinePoint(pts, order, t);
        expect(curve[i].dx, closeTo(expected.dx, 1e-10), reason: 'i=$i, t=$t');
        expect(curve[i].dy, closeTo(expected.dy, 1e-10), reason: 'i=$i, t=$t');
        t += dt;
      }
    });
  });

  group('clampedBsplineCurve', () {
    test('includes clamped endpoints', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(30, 5),
      ];
      const order = 2;
      final maxT = (points.length - order + 1).toDouble();
      final curve = clampedBsplineCurve(points, order, 0.5);

      final start = clampedBsplinePoint(points, order, 0.0);
      final end = clampedBsplinePoint(points, order, maxT);
      expect(curve.first.dx, closeTo(start.dx, 1e-10));
      expect(curve.first.dy, closeTo(start.dy, 1e-10));
      expect(curve.last.dx, closeTo(end.dx, 1e-10));
      expect(curve.last.dy, closeTo(end.dy, 1e-10));
    });

    test('smaller dt produces more samples', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(30, 5),
      ];

      final coarse = clampedBsplineCurve(points, 2, 1.0);
      final fine = clampedBsplineCurve(points, 2, 0.25);
      expect(fine.length, greaterThan(coarse.length));
    });

    test('dt equal to domain length returns exactly start and end', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(30, 5),
      ];
      const order = 2;
      final maxT = (points.length - order + 1).toDouble();
      final curve = clampedBsplineCurve(points, order, maxT);

      expect(curve, hasLength(2));
      expect(curve.first.dx, closeTo(points.first.dx, 1e-10));
      expect(curve.first.dy, closeTo(points.first.dy, 1e-10));
      expect(curve.last.dx, closeTo(points.last.dx, 1e-10));
      expect(curve.last.dy, closeTo(points.last.dy, 1e-10));
    });

    test('dt greater than domain length returns exactly start and end', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(30, 5),
      ];
      final curve = clampedBsplineCurve(points, 2, 5.0);

      expect(curve, hasLength(2));
      expect(curve.first.dx, closeTo(points.first.dx, 1e-10));
      expect(curve.first.dy, closeTo(points.first.dy, 1e-10));
      expect(curve.last.dx, closeTo(points.last.dx, 1e-10));
      expect(curve.last.dy, closeTo(points.last.dy, 1e-10));
    });
  });

  // ── bsplinePoint — edge cases ─────────────────────────────────────────────

  group('bsplinePoint — edge cases', () {
    test('minimum valid inputs: 2 points, order=2', () {
      final pts = [const Offset(5, 10), const Offset(15, 30)];
      // Should not throw
      final result = bsplinePoint(pts, 2, 0);
      expect(result.dx.isFinite, isTrue);
      expect(result.dy.isFinite, isTrue);
    });

    test('order equals controlPoints.length (maximum valid order)', () {
      final pts = [
        const Offset(0, 0),
        const Offset(10, 0),
        const Offset(10, 10),
      ];
      // order=3 = pts.length, the maximum allowed
      final result = bsplinePoint(pts, 3, 1.5);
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
