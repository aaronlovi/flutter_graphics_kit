import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Shared tolerance for floating-point comparisons.
const _epsilon = 1e-10;

void main() {
  group('bezierPoint', () {
    test('returns endpoints at t=0 and t=1', () {
      final points = [
        const Offset(10, 20),
        const Offset(30, 40),
        const Offset(50, 60),
      ];

      expect(bezierPoint(points, 0.0), points.first);
      expect(bezierPoint(points, 1.0), points.last);
    });

    test('order-1 curve linearly interpolates two points', () {
      final points = [const Offset(0, 0), const Offset(10, 20)];
      final mid = bezierPoint(points, 0.5);

      expect(mid.dx, closeTo(5.0, _epsilon));
      expect(mid.dy, closeTo(10.0, _epsilon));
    });

    test('quadratic curve matches known midpoint', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 10),
        const Offset(20, 0),
      ];
      final mid = bezierPoint(points, 0.5);

      expect(mid.dx, closeTo(10.0, _epsilon));
      expect(mid.dy, closeTo(5.0, _epsilon));
    });

    test('cubic curve matches known values', () {
      final points = [
        const Offset(0, 0),
        const Offset(0, 12),
        const Offset(12, 12),
        const Offset(12, 0),
      ];

      for (final (t, expected) in [
        (0.25, const Offset(1.875, 6.75)),
        (0.5, const Offset(6.0, 9.0)),
        (0.75, const Offset(10.125, 6.75)),
      ]) {
        final result = bezierPoint(points, t);
        expect(result.dx, closeTo(expected.dx, _epsilon), reason: 't=$t');
        expect(result.dy, closeTo(expected.dy, _epsilon), reason: 't=$t');
      }
    });

    test('uniform control points return the same point for any t', () {
      final points = List.generate(4, (_) => const Offset(42, 77));

      for (final t in [-1.0, 0.0, 0.25, 0.5, 1.0, 2.0]) {
        final result = bezierPoint(points, t);
        expect(result.dx, closeTo(42.0, _epsilon), reason: 't=$t');
        expect(result.dy, closeTo(77.0, _epsilon), reason: 't=$t');
      }
    });

    test('higher-degree curve returns finite values', () {
      final points = List.generate(
        10,
        (i) => Offset(i * 7.0, (i.isEven ? 20.0 : -15.0) + i),
      );

      for (final t in [0.1, 0.33, 0.67, 0.9]) {
        final result = bezierPoint(points, t);
        expect(result.dx.isFinite, isTrue, reason: 't=$t');
        expect(result.dy.isFinite, isTrue, reason: 't=$t');
      }
    });
  });

  group('bezierCurve', () {
    test('includes start and end points', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 10),
        const Offset(20, 0),
      ];
      final curve = bezierCurve(points, 0.25);

      expect(curve.first.dx, closeTo(points.first.dx, _epsilon));
      expect(curve.first.dy, closeTo(points.first.dy, _epsilon));
      expect(curve.last.dx, closeTo(points.last.dx, _epsilon));
      expect(curve.last.dy, closeTo(points.last.dy, _epsilon));
    });

    test('smaller dt produces more samples', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 10),
        const Offset(20, 0),
      ];

      final coarse = bezierCurve(points, 0.5);
      final fine = bezierCurve(points, 0.1);
      expect(fine.length, greaterThan(coarse.length));
    });

    test('dt equal to 1 returns exactly start and end', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 10),
        const Offset(20, 0),
      ];
      final curve = bezierCurve(points, 1.0);

      expect(curve, hasLength(2));
      expect(curve.first, points.first);
      expect(curve.last, points.last);
    });

    test('dt greater than 1 returns exactly start and end', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 10),
        const Offset(20, 0),
      ];
      final curve = bezierCurve(points, 2.0);

      expect(curve, hasLength(2));
      expect(curve.first, points.first);
      expect(curve.last, points.last);
    });

    test('very small dt still includes the endpoint once', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(20, 0),
      ];
      final curve = bezierCurve(points, 0.001);

      expect(curve.first, points.first);
      expect(curve.last, points.last);
      expect(curve.length, greaterThan(900));
    });

    test('samples match bezierPoint at corresponding t values', () {
      final points = [
        const Offset(0, 0),
        const Offset(10, 20),
        const Offset(20, 20),
        const Offset(30, 0),
      ];
      const dt = 0.25;
      final curve = bezierCurve(points, dt);

      var t = 0.0;
      for (var i = 0; i < curve.length - 1; i++) {
        final expected = bezierPoint(points, t);
        expect(curve[i].dx, closeTo(expected.dx, _epsilon), reason: 'i=$i, t=$t');
        expect(curve[i].dy, closeTo(expected.dy, _epsilon), reason: 'i=$i, t=$t');
        t += dt;
      }
    });
  });
}
