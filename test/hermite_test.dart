import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── HermiteCoefficients ──────────────────────────────────────────────────

  group('HermiteCoefficients', () {
    test('evaluate(0) returns d', () {
      const c = HermiteCoefficients(5, 3, 7, 11);
      expect(c.evaluate(0), 11);
    });

    test('evaluate(1) returns a + b + c + d', () {
      const c = HermiteCoefficients(5, 3, 7, 11);
      expect(c.evaluate(1), 5 + 3 + 7 + 11);
    });

    test('known polynomial f(t) = 2t^3 - t^2 + 3t + 1', () {
      const c = HermiteCoefficients(2, -1, 3, 1);
      // f(0) = 1
      expect(c.evaluate(0), 1);
      // f(0.5) = 2*0.125 - 1*0.25 + 3*0.5 + 1 = 0.25 - 0.25 + 1.5 + 1 = 2.5
      expect(c.evaluate(0.5), closeTo(2.5, 1e-10));
      // f(1) = 2 - 1 + 3 + 1 = 5
      expect(c.evaluate(1), 5);
      // f(2) = 2*8 - 1*4 + 3*2 + 1 = 16 - 4 + 6 + 1 = 19
      expect(c.evaluate(2), 19);
    });

    test('constant polynomial returns d for all t', () {
      const c = HermiteCoefficients(0, 0, 0, 42);
      for (final t in [-1.0, 0.0, 0.5, 1.0, 2.0]) {
        expect(c.evaluate(t), 42);
      }
    });

    test('linear polynomial f(t) = 3t + 2', () {
      const c = HermiteCoefficients(0, 0, 3, 2);
      expect(c.evaluate(0), 2);
      expect(c.evaluate(1), 5);
      expect(c.evaluate(0.5), closeTo(3.5, 1e-10));
    });
  });

  // ── HermiteCurve.fromEndpoints ───────────────────────────────────────────

  group('HermiteCurve.fromEndpoints', () {
    test('curve passes through p1 at t=0', () {
      final curve = HermiteCurve.fromEndpoints(
        p1: const Offset(10, 20),
        p2: const Offset(100, 200),
        v1: const Offset(50, 50),
        v2: const Offset(-30, 10),
      );
      final p = curve.evaluate(0);
      expect(p.dx, closeTo(10, 1e-10));
      expect(p.dy, closeTo(20, 1e-10));
    });

    test('curve passes through p2 at t=1', () {
      final curve = HermiteCurve.fromEndpoints(
        p1: const Offset(10, 20),
        p2: const Offset(100, 200),
        v1: const Offset(50, 50),
        v2: const Offset(-30, 10),
      );
      final p = curve.evaluate(1);
      expect(p.dx, closeTo(100, 1e-10));
      expect(p.dy, closeTo(200, 1e-10));
    });

    test('zero tangent vectors produce a straight line', () {
      final curve = HermiteCurve.fromEndpoints(
        p1: const Offset(0, 0),
        p2: const Offset(100, 200),
        v1: Offset.zero,
        v2: Offset.zero,
      );
      // Sample midpoint — should be halfway between p1 and p2
      final mid = curve.evaluate(0.5);
      expect(mid.dx, closeTo(50, 1e-10));
      expect(mid.dy, closeTo(100, 1e-10));

      // Check several points lie on the line p1→p2
      for (final t in [0.0, 0.25, 0.5, 0.75, 1.0]) {
        final p = curve.evaluate(t);
        // y/x ratio should be constant (200/100 = 2)
        if (p.dx.abs() > 1e-10) {
          expect(p.dy / p.dx, closeTo(2, 1e-6));
        }
      }
    });

    test('tangent at t=0 matches v1 (numerical derivative)', () {
      const v1 = Offset(80, -40);
      final curve = HermiteCurve.fromEndpoints(
        p1: const Offset(10, 20),
        p2: const Offset(100, 200),
        v1: v1,
        v2: const Offset(-30, 10),
      );
      const epsilon = 1e-6;
      final p0 = curve.evaluate(0);
      final pe = curve.evaluate(epsilon);
      final numericalTangent = Offset(
        (pe.dx - p0.dx) / epsilon,
        (pe.dy - p0.dy) / epsilon,
      );
      expect(numericalTangent.dx, closeTo(v1.dx, 1e-3));
      expect(numericalTangent.dy, closeTo(v1.dy, 1e-3));
    });

    test('tangent at t=1 matches v2 (numerical derivative)', () {
      const v2 = Offset(-30, 10);
      final curve = HermiteCurve.fromEndpoints(
        p1: const Offset(10, 20),
        p2: const Offset(100, 200),
        v1: const Offset(80, -40),
        v2: v2,
      );
      const epsilon = 1e-6;
      final p1 = curve.evaluate(1 - epsilon);
      final p2 = curve.evaluate(1);
      final numericalTangent = Offset(
        (p2.dx - p1.dx) / epsilon,
        (p2.dy - p1.dy) / epsilon,
      );
      expect(numericalTangent.dx, closeTo(v2.dx, 1e-3));
      expect(numericalTangent.dy, closeTo(v2.dy, 1e-3));
    });

    test('symmetric endpoints and tangents produce symmetric midpoint', () {
      // p1 and p2 symmetric about origin, tangents mirrored
      final curve = HermiteCurve.fromEndpoints(
        p1: const Offset(-100, 0),
        p2: const Offset(100, 0),
        v1: const Offset(0, 100),
        v2: const Offset(0, -100),
      );
      final mid = curve.evaluate(0.5);
      // x-midpoint should be 0 (the symmetry axis)
      expect(mid.dx, closeTo(0, 1e-10));
    });

    test('coincident endpoints with tangents produce a loop-like curve', () {
      final curve = HermiteCurve.fromEndpoints(
        p1: const Offset(50, 50),
        p2: const Offset(50, 50),
        v1: const Offset(100, 0),
        v2: const Offset(-100, 0),
      );
      // At t=0 and t=1, we should be at (50, 50)
      expect(curve.evaluate(0).dx, closeTo(50, 1e-10));
      expect(curve.evaluate(1).dx, closeTo(50, 1e-10));
      // Midpoint should deviate from (50, 50) due to tangents
      final mid = curve.evaluate(0.5);
      expect(mid.dx, isNot(closeTo(50, 1)));
    });
  });

  // ── HermiteCurve.evaluate ────────────────────────────────────────────────

  group('HermiteCurve.evaluate', () {
    test('directly constructed curve evaluates correctly', () {
      const cx = HermiteCoefficients(0, 0, 100, 10);
      const cy = HermiteCoefficients(0, 0, 200, 20);
      const curve = HermiteCurve(cx, cy);

      final p0 = curve.evaluate(0);
      expect(p0.dx, 10);
      expect(p0.dy, 20);

      final p1 = curve.evaluate(1);
      expect(p1.dx, 110);
      expect(p1.dy, 220);
    });

    test('evaluate outside [0,1] extrapolates', () {
      final curve = HermiteCurve.fromEndpoints(
        p1: const Offset(0, 0),
        p2: const Offset(100, 100),
        v1: const Offset(100, 100),
        v2: const Offset(100, 100),
      );
      // t = -0.5 and t = 1.5 should produce finite results
      final pNeg = curve.evaluate(-0.5);
      final pOver = curve.evaluate(1.5);
      expect(pNeg.dx.isFinite, isTrue);
      expect(pOver.dx.isFinite, isTrue);
    });
  });

  // ── HermiteCurve.toPath ──────────────────────────────────────────────────

  group('HermiteCurve.toPath', () {
    late HermiteCurve curve;

    setUp(() {
      curve = HermiteCurve.fromEndpoints(
        p1: const Offset(0, 0),
        p2: const Offset(100, 100),
        v1: const Offset(50, 0),
        v2: const Offset(0, 50),
      );
    });

    test('path contains at least 2 points (start and end)', () {
      final path = curve.toPath(dt: 0.5);
      final metrics = path.computeMetrics().toList();
      // Path should have at least one contour with non-zero length
      expect(metrics.isNotEmpty, isTrue);
      expect(metrics.first.length, greaterThan(0));
    });

    test('smaller dt produces more segments (longer path metric list)', () {
      final pathCoarse = curve.toPath(dt: 0.5);
      final pathFine = curve.toPath(dt: 0.1);

      // Count segments by measuring total path length with metrics
      // A finer dt should produce a path closer to the true arc length
      final coarseLen = pathCoarse.computeMetrics().first.length;
      final fineLen = pathFine.computeMetrics().first.length;
      // Fine path should be at least as long as coarse (more segments
      // approximate the curve better)
      expect(fineLen, greaterThanOrEqualTo(coarseLen - 1));
    });

    test('custom startT and stopT restricts the curve segment', () {
      final fullPath = curve.toPath(startT: 0, stopT: 1);
      final halfPath = curve.toPath(startT: 0, stopT: 0.5);

      final fullLen = fullPath.computeMetrics().first.length;
      final halfLen = halfPath.computeMetrics().first.length;

      // Half path should be shorter than full path
      expect(halfLen, lessThan(fullLen));
    });

    test('path starts at evaluate(startT) and ends at evaluate(stopT)', () {
      const startT = 0.2;
      const stopT = 0.8;
      final path = curve.toPath(startT: startT, stopT: stopT, dt: 0.1);
      final bounds = path.getBounds();

      final expectedStart = curve.evaluate(startT);
      final expectedEnd = curve.evaluate(stopT);

      // Verify both start and end points are within tolerance of the path
      // bounds (inflate generously for float rounding in Path internals)
      final inflated = bounds.inflate(1.0);
      expect(inflated.contains(expectedStart), isTrue,
          reason: 'start $expectedStart should be near bounds $bounds');
      expect(inflated.contains(expectedEnd), isTrue,
          reason: 'end $expectedEnd should be near bounds $bounds');
    });

    test('dt equal to range produces exactly start and end', () {
      // dt = stopT - startT means no interior samples
      final path = curve.toPath(startT: 0, stopT: 1, dt: 1.0);
      final metrics = path.computeMetrics().toList();
      expect(metrics.isNotEmpty, isTrue);
      // Should be a single line segment from evaluate(0) to evaluate(1)
      final startPt = curve.evaluate(0);
      final endPt = curve.evaluate(1);
      final expectedLen =
          (endPt - startPt).distance;
      expect(metrics.first.length, closeTo(expectedLen, 1));
    });

    test('default parameters produce a valid path', () {
      final path = curve.toPath();
      expect(path.computeMetrics().isNotEmpty, isTrue);
    });
  });
}
