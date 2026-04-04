import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Shared tolerance for floating-point comparisons.
const _epsilon = 1e-10;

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

    for (final (desc, t, expected) in [
      ('f(0) = 1', 0.0, 1.0),
      ('f(0.5) = 2.5', 0.5, 2.5),
      ('f(1) = 5', 1.0, 5.0),
      ('f(2) = 19', 2.0, 19.0),
    ]) {
      test('known polynomial f(t) = 2t^3 - t^2 + 3t + 1: $desc', () {
        const c = HermiteCoefficients(2, -1, 3, 1);
        expect(c.evaluate(t), closeTo(expected, _epsilon));
      });
    }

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
      expect(c.evaluate(0.5), closeTo(3.5, _epsilon));
    });
  });

  // ── HermiteCurve.fromEndpoints ───────────────────────────────────────────

  group('HermiteCurve.fromEndpoints', () {
    late HermiteCurve curve;

    setUp(() {
      curve = HermiteCurve.fromEndpoints(
        p1: const Offset(10, 20),
        p2: const Offset(100, 200),
        v1: const Offset(50, 50),
        v2: const Offset(-30, 10),
      );
    });

    test('curve passes through p1 at t=0', () {
      final p = curve.evaluate(0);
      expect(p.dx, closeTo(10, _epsilon));
      expect(p.dy, closeTo(20, _epsilon));
    });

    test('curve passes through p2 at t=1', () {
      final p = curve.evaluate(1);
      expect(p.dx, closeTo(100, _epsilon));
      expect(p.dy, closeTo(200, _epsilon));
    });

    test('zero tangent vectors produce a straight line', () {
      final straight = HermiteCurve.fromEndpoints(
        p1: const Offset(0, 0),
        p2: const Offset(100, 200),
        v1: Offset.zero,
        v2: Offset.zero,
      );
      final mid = straight.evaluate(0.5);
      expect(mid.dx, closeTo(50, _epsilon));
      expect(mid.dy, closeTo(100, _epsilon));

      for (final t in [0.0, 0.25, 0.5, 0.75, 1.0]) {
        final p = straight.evaluate(t);
        if (p.dx.abs() > _epsilon) {
          expect(p.dy / p.dx, closeTo(2, 1e-6));
        }
      }
    });

    test('tangent at t=0 matches v1 (numerical derivative)', () {
      const v1 = Offset(80, -40);
      final tanCurve = HermiteCurve.fromEndpoints(
        p1: const Offset(10, 20),
        p2: const Offset(100, 200),
        v1: v1,
        v2: const Offset(-30, 10),
      );
      const dt = 1e-6;
      final p0 = tanCurve.evaluate(0);
      final pe = tanCurve.evaluate(dt);
      expect((pe.dx - p0.dx) / dt, closeTo(v1.dx, 1e-3));
      expect((pe.dy - p0.dy) / dt, closeTo(v1.dy, 1e-3));
    });

    test('tangent at t=1 matches v2 (numerical derivative)', () {
      const v2 = Offset(-30, 10);
      final tanCurve = HermiteCurve.fromEndpoints(
        p1: const Offset(10, 20),
        p2: const Offset(100, 200),
        v1: const Offset(80, -40),
        v2: v2,
      );
      const dt = 1e-6;
      final p1 = tanCurve.evaluate(1 - dt);
      final p2 = tanCurve.evaluate(1);
      expect((p2.dx - p1.dx) / dt, closeTo(v2.dx, 1e-3));
      expect((p2.dy - p1.dy) / dt, closeTo(v2.dy, 1e-3));
    });

    test('symmetric endpoints and tangents produce symmetric midpoint', () {
      final symCurve = HermiteCurve.fromEndpoints(
        p1: const Offset(-100, 0),
        p2: const Offset(100, 0),
        v1: const Offset(0, 100),
        v2: const Offset(0, -100),
      );
      final mid = symCurve.evaluate(0.5);
      expect(mid.dx, closeTo(0, _epsilon));
    });

    test('coincident endpoints with tangents produce a loop-like curve', () {
      final loopCurve = HermiteCurve.fromEndpoints(
        p1: const Offset(50, 50),
        p2: const Offset(50, 50),
        v1: const Offset(100, 0),
        v2: const Offset(-100, 0),
      );
      expect(loopCurve.evaluate(0).dx, closeTo(50, _epsilon));
      expect(loopCurve.evaluate(1).dx, closeTo(50, _epsilon));
      final mid = loopCurve.evaluate(0.5);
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
      expect(curve.evaluate(-0.5).dx.isFinite, isTrue);
      expect(curve.evaluate(1.5).dx.isFinite, isTrue);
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
      expect(metrics.isNotEmpty, isTrue);
      expect(metrics.first.length, greaterThan(0));
    });

    test('smaller dt produces more segments (longer path metric list)', () {
      final pathCoarse = curve.toPath(dt: 0.5);
      final pathFine = curve.toPath(dt: 0.1);
      final coarseLen = pathCoarse.computeMetrics().first.length;
      final fineLen = pathFine.computeMetrics().first.length;
      expect(fineLen, greaterThanOrEqualTo(coarseLen - 1));
    });

    test('custom startT and stopT restricts the curve segment', () {
      final fullPath = curve.toPath(startT: 0, stopT: 1);
      final halfPath = curve.toPath(startT: 0, stopT: 0.5);
      final fullLen = fullPath.computeMetrics().first.length;
      final halfLen = halfPath.computeMetrics().first.length;
      expect(halfLen, lessThan(fullLen));
    });

    test('path starts at evaluate(startT) and ends at evaluate(stopT)', () {
      const startT = 0.2;
      const stopT = 0.8;
      final path = curve.toPath(startT: startT, stopT: stopT, dt: 0.1);
      final bounds = path.getBounds();

      final expectedStart = curve.evaluate(startT);
      final expectedEnd = curve.evaluate(stopT);

      final inflated = bounds.inflate(1.0);
      expect(inflated.contains(expectedStart), isTrue,
          reason: 'start $expectedStart should be near bounds $bounds');
      expect(inflated.contains(expectedEnd), isTrue,
          reason: 'end $expectedEnd should be near bounds $bounds');
    });

    test('dt equal to range produces exactly start and end', () {
      final path = curve.toPath(startT: 0, stopT: 1, dt: 1.0);
      final metrics = path.computeMetrics().toList();
      expect(metrics.isNotEmpty, isTrue);
      final startPt = curve.evaluate(0);
      final endPt = curve.evaluate(1);
      final expectedLen = (endPt - startPt).distance;
      expect(metrics.first.length, closeTo(expectedLen, 1));
    });

    test('default parameters produce a valid path', () {
      final path = curve.toPath();
      expect(path.computeMetrics().isNotEmpty, isTrue);
    });
  });
}
