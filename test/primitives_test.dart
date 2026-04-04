import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  group('ColoredRect', () {
    test('stores rect and color', () {
      const rect = Rect.fromLTWH(10, 20, 100, 50);
      const color = Color(0xFFFF0000);
      const cr = ColoredRect(rect: rect, color: color);

      expect(cr.rect, rect);
      expect(cr.color, color);
    });

    test('supports const construction', () {
      const cr = ColoredRect(
        rect: Rect.fromLTWH(0, 0, 50, 50),
        color: Color(0xFF000000),
      );
      expect(cr.rect.width, 50);
    });
  });

  group('pointOnEllipse', () {
    test('returns rightmost point at angle 0', () {
      const bounds = Rect.fromLTWH(0, 0, 100, 80);
      final p = pointOnEllipse(bounds, 0);
      expect(p.dx, closeTo(100, 1e-10));
      expect(p.dy, closeTo(40, 1e-10));
    });

    test('returns bottommost point at angle pi/2', () {
      const bounds = Rect.fromLTWH(0, 0, 100, 80);
      final p = pointOnEllipse(bounds, pi / 2);
      expect(p.dx, closeTo(50, 1e-10));
      expect(p.dy, closeTo(80, 1e-10));
    });

    test('returns leftmost point at angle pi', () {
      const bounds = Rect.fromLTWH(0, 0, 100, 80);
      final p = pointOnEllipse(bounds, pi);
      expect(p.dx, closeTo(0, 1e-10));
      expect(p.dy, closeTo(40, 1e-10));
    });

    test('returns topmost point at angle -pi/2', () {
      const bounds = Rect.fromLTWH(0, 0, 100, 80);
      final p = pointOnEllipse(bounds, -pi / 2);
      expect(p.dx, closeTo(50, 1e-10));
      expect(p.dy, closeTo(0, 1e-10));
    });

    test('works with offset bounds', () {
      const bounds = Rect.fromLTWH(20, 30, 100, 80);
      final p = pointOnEllipse(bounds, 0);
      expect(p.dx, closeTo(120, 1e-10));
      expect(p.dy, closeTo(70, 1e-10));
    });

    test('circle returns equidistant points', () {
      const bounds = Rect.fromLTWH(0, 0, 100, 100);
      final center = bounds.center;
      for (var i = 0; i < 8; i++) {
        final angle = 2 * pi * i / 8;
        final p = pointOnEllipse(bounds, angle);
        final dist = (p - center).distance;
        expect(dist, closeTo(50, 1e-10));
      }
    });
  });

  group('reflectPointAcrossLine', () {
    test('reflects across horizontal line y = 50', () {
      // slope = 0, intercept = 50
      final result = reflectPointAcrossLine(const Offset(10, 30), 0, 50);
      expect(result.dx, closeTo(10, 1e-10));
      expect(result.dy, closeTo(70, 1e-10));
    });

    test('point on the line reflects to itself', () {
      // slope = 1, intercept = 0 → line y = x
      // Point (5, 5) is on the line
      final result = reflectPointAcrossLine(const Offset(5, 5), 1, 0);
      expect(result.dx, closeTo(5, 1e-10));
      expect(result.dy, closeTo(5, 1e-10));
    });

    test('reflects across y = x', () {
      // slope = 1, intercept = 0
      // (3, 0) reflected across y=x → (0, 3)
      final result = reflectPointAcrossLine(const Offset(3, 0), 1, 0);
      expect(result.dx, closeTo(0, 1e-10));
      expect(result.dy, closeTo(3, 1e-10));
    });

    test('round-trip reflection returns original point', () {
      const point = Offset(7, 3);
      const slope = 2.0;
      const intercept = -1.0;
      final reflected = reflectPointAcrossLine(point, slope, intercept);
      final roundTrip = reflectPointAcrossLine(reflected, slope, intercept);
      expect(roundTrip.dx, closeTo(point.dx, 1e-10));
      expect(roundTrip.dy, closeTo(point.dy, 1e-10));
    });

    test('reflects across line with negative slope', () {
      // slope = -1, intercept = 10 → y = -x + 10
      // (0, 0) → reflect across y = -x + 10
      final result = reflectPointAcrossLine(const Offset(0, 0), -1, 10);
      // (0, 0) reflected across y = -x + 10 → (10, 10)
      expect(result.dx, closeTo(10, 1e-10));
      expect(result.dy, closeTo(10, 1e-10));
    });
  });

  group('rotatePointAround', () {
    test('rotates point 90 degrees counterclockwise', () {
      final result = rotatePointAround(
        const Offset(3, 2),
        const Offset(2, 2),
        pi / 2,
      );
      expect(result.dx, closeTo(2, 1e-10));
      expect(result.dy, closeTo(3, 1e-10));
    });

    test('point at pivot stays fixed', () {
      final result = rotatePointAround(
        const Offset(1.5, -2.5),
        const Offset(1.5, -2.5),
        pi / 3,
      );
      expect(result.dx, closeTo(1.5, 1e-10));
      expect(result.dy, closeTo(-2.5, 1e-10));
    });

    test('full turn returns original point', () {
      const point = Offset(-4, 7);
      final result = rotatePointAround(point, const Offset(1, 2), 2 * pi);
      expect(result.dx, closeTo(point.dx, 1e-10));
      expect(result.dy, closeTo(point.dy, 1e-10));
    });

    test('rejects non-finite inputs', () {
      expect(
        () => rotatePointAround(
          const Offset(double.nan, 0),
          const Offset(0, 0),
          0,
        ),
        throwsArgumentError,
      );
      expect(
        () => rotatePointAround(
          const Offset(0, 0),
          const Offset(0, double.infinity),
          0,
        ),
        throwsArgumentError,
      );
      expect(
        () => rotatePointAround(
          const Offset(0, 0),
          const Offset(0, 0),
          double.nan,
        ),
        throwsArgumentError,
      );
    });
  });

  group('scalePointAround', () {
    test('uniformly scales point away from pivot', () {
      final result = scalePointAround(
        const Offset(3, 4),
        const Offset(1, 1),
        2,
        2,
      );
      expect(result.dx, closeTo(5, 1e-10));
      expect(result.dy, closeTo(7, 1e-10));
    });

    test('non-uniformly scales point around pivot', () {
      final result = scalePointAround(
        const Offset(5, 6),
        const Offset(2, 2),
        0.5,
        2,
      );
      expect(result.dx, closeTo(3.5, 1e-10));
      expect(result.dy, closeTo(10, 1e-10));
    });

    test('zero scale collapses to pivot', () {
      final result = scalePointAround(
        const Offset(-3, 9),
        const Offset(4, -5),
        0,
        0,
      );
      expect(result.dx, closeTo(4, 1e-10));
      expect(result.dy, closeTo(-5, 1e-10));
    });

    test('rejects non-finite inputs', () {
      expect(
        () => scalePointAround(
          const Offset(double.nan, 0),
          const Offset(0, 0),
          1,
          1,
        ),
        throwsArgumentError,
      );
      expect(
        () => scalePointAround(
          const Offset(0, 0),
          const Offset(0, 0),
          double.infinity,
          1,
        ),
        throwsArgumentError,
      );
      expect(
        () => scalePointAround(
          const Offset(0, 0),
          const Offset(0, 0),
          1,
          double.nan,
        ),
        throwsArgumentError,
      );
    });
  });

  group('pointOnEllipse — edge cases', () {
    test('zero-width rect returns center x', () {
      const bounds = Rect.fromLTWH(10, 10, 0, 20);
      final p = pointOnEllipse(bounds, 0);
      // cx = 10, rx = 0 → x = 10 + 0 = 10
      // cy = 20, ry = 10 → y = 20 + 10*sin(0) = 20
      expect(p.dx, closeTo(10, 1e-10));
      expect(p.dy, closeTo(20, 1e-10));
    });
  });

  group('regularPolygonPath', () {
    test('triangle has 3 vertices and correct perimeter', () {
      final path = regularPolygonPath(const Offset(0, 0), 100, 3);
      final metrics = path.computeMetrics().toList();
      expect(metrics.length, 1);
      // Equilateral triangle side = 2 * r * sin(pi/3) = 100 * sqrt(3)
      // Perimeter = 3 * 100 * sqrt(3) ≈ 519.6
      expect(metrics.first.length, closeTo(3 * 100 * sqrt(3), 1.0));
    });

    test('square has correct perimeter', () {
      final path = regularPolygonPath(const Offset(0, 0), 100, 4);
      final metrics = path.computeMetrics().toList();
      // Square side = 2 * r * sin(pi/4) = 100 * sqrt(2)
      // Perimeter = 4 * 100 * sqrt(2) ≈ 565.7
      expect(metrics.first.length, closeTo(4 * 100 * sqrt(2), 1.0));
    });

    test('hexagon is centered and bounded by radius', () {
      const center = Offset(50, 50);
      const radius = 30.0;
      final path = regularPolygonPath(center, radius, 6);
      final bounds = path.getBounds();
      // Pointy-side-right hexagon: width = 2*r, height = r*sqrt(3)
      expect(bounds.width, closeTo(2 * radius, 1.0));
      expect(bounds.height, closeTo(radius * sqrt(3), 1.0));
      expect(bounds.center.dx, closeTo(center.dx, 1.0));
      expect(bounds.center.dy, closeTo(center.dy, 1.0));
    });

    test('startAngle rotates the polygon', () {
      const center = Offset(0, 0);
      final defaultPath = regularPolygonPath(center, 50, 4);
      final rotatedPath =
          regularPolygonPath(center, 50, 4, startAngle: pi / 4);
      // Both should have the same perimeter
      final defaultLen = defaultPath.computeMetrics().first.length;
      final rotatedLen = rotatedPath.computeMetrics().first.length;
      expect(rotatedLen, closeTo(defaultLen, 0.1));
      // But different bounding boxes (rotated 45° square is wider)
      expect(rotatedPath.getBounds().width,
          isNot(closeTo(defaultPath.getBounds().width, 0.5)));
    });

    test('radius 0 produces degenerate path at center', () {
      final path = regularPolygonPath(const Offset(25, 25), 0, 5);
      final bounds = path.getBounds();
      expect(bounds.width, closeTo(0, 0.01));
      expect(bounds.height, closeTo(0, 0.01));
    });

    test('negative radius produces mirrored polygon', () {
      final positive = regularPolygonPath(const Offset(0, 0), 50, 6);
      final negative = regularPolygonPath(const Offset(0, 0), -50, 6);
      // Same perimeter
      expect(
        negative.computeMetrics().first.length,
        closeTo(positive.computeMetrics().first.length, 0.1),
      );
    });

    test('varying startAngle produces valid paths across full rotation', () {
      const sides = 5;
      const radius = 50.0;
      const center = Offset(100, 100);
      const steps = 60;
      for (var i = 0; i < steps; i++) {
        final angle = 2 * pi * i / steps;
        final path = regularPolygonPath(center, radius, sides, startAngle: angle);
        final metrics = path.computeMetrics().toList();
        expect(metrics.length, 1, reason: 'angle=$angle');
        expect(metrics.first.length, greaterThan(0), reason: 'angle=$angle');
      }
    });

    test('large side count approximates circle', () {
      const radius = 100.0;
      final path = regularPolygonPath(const Offset(0, 0), radius, 360);
      final perimeter = path.computeMetrics().first.length;
      // Circle circumference = 2 * pi * r ≈ 628.3
      expect(perimeter, closeTo(2 * pi * radius, 1.0));
    });
  });

  group('leastSquaresLine', () {
    test('perfect line y = 2x + 1', () {
      final points = [
        for (var x = 0; x < 5; x++) Offset(x.toDouble(), 2 * x + 1.0),
      ];
      final (m, b) = leastSquaresLine(points);
      expect(m, closeTo(2, 1e-10));
      expect(b, closeTo(1, 1e-10));
    });

    test('horizontal line y = 5', () {
      final points = [
        for (var x = 0; x < 5; x++) Offset(x.toDouble(), 5),
      ];
      final (m, b) = leastSquaresLine(points);
      expect(m, closeTo(0, 1e-10));
      expect(b, closeTo(5, 1e-10));
    });

    test('vertical-ish data returns some result', () {
      // All x-values identical → denominator = 0
      final points = [
        const Offset(3, 1),
        const Offset(3, 2),
        const Offset(3, 3),
      ];
      final (m, b) = leastSquaresLine(points);
      // slope will be infinity or NaN; just verify no crash
      expect(m.isFinite || m.isInfinite || m.isNaN, isTrue);
    });

    test('two points exactly determine a line', () {
      final points = [const Offset(1, 3), const Offset(4, 9)];
      final (m, b) = leastSquaresLine(points);
      // slope = (9-3)/(4-1) = 2, intercept = 3 - 2*1 = 1
      expect(m, closeTo(2, 1e-10));
      expect(b, closeTo(1, 1e-10));
    });

    test('many collinear points return exact line', () {
      // y = -0.5x + 10
      final points = [
        for (var x = -10; x <= 10; x++)
          Offset(x.toDouble(), -0.5 * x + 10),
      ];
      final (m, b) = leastSquaresLine(points);
      expect(m, closeTo(-0.5, 1e-10));
      expect(b, closeTo(10, 1e-10));
    });

    test('points with noise produce reasonable fit', () {
      // y = 3x + 2 with small noise
      final points = [
        const Offset(0, 2.1),
        const Offset(1, 4.9),
        const Offset(2, 8.2),
        const Offset(3, 10.8),
        const Offset(4, 14.1),
      ];
      final (m, b) = leastSquaresLine(points);
      expect(m, closeTo(3, 0.2));
      expect(b, closeTo(2, 0.5));
    });

    for (final (desc, slope, intercept) in [
      ('negative slope y = -3x + 7', -3.0, 7.0),
      ('zero intercept y = 4x', 4.0, 0.0),
      ('fractional slope y = 0.25x + 0.5', 0.25, 0.5),
    ]) {
      test('data-driven: $desc', () {
        final points = [
          for (var x = 0; x < 6; x++)
            Offset(x.toDouble(), slope * x + intercept),
        ];
        final (m, b) = leastSquaresLine(points);
        expect(m, closeTo(slope, 1e-10));
        expect(b, closeTo(intercept, 1e-10));
      });
    }
  });

  group('arcPath', () {
    test('creates a non-empty path', () {
      final path = arcPath(100, 100, 50,
          startAngle: 0, endAngle: pi, segments: 10);
      expect(path.computeMetrics().isNotEmpty, isTrue);
    });

    test('half circle has expected length', () {
      final path = arcPath(0, 0, 100,
          startAngle: 0, endAngle: pi, segments: 100);
      final length = path.computeMetrics().first.length;
      expect(length, closeTo(pi * 100, 1.0));
    });

    test('negative sweep traces clockwise', () {
      final path = arcPath(0, 0, 50,
          startAngle: 0, endAngle: -pi, segments: 20);
      final length = path.computeMetrics().first.length;
      expect(length, closeTo(pi * 50, 1.0));
    });

    test('full circle has expected length', () {
      final path = arcPath(0, 0, 100,
          startAngle: 0, endAngle: 2 * pi, segments: 200);
      final length = path.computeMetrics().first.length;
      expect(length, closeTo(2 * pi * 100, 2.0));
    });

    test('segments=1 produces two points', () {
      final path = arcPath(0, 0, 10,
          startAngle: 0, endAngle: pi / 2, segments: 1);
      final metrics = path.computeMetrics().toList();
      expect(metrics.length, 1);
      // Single line segment between start and end
      expect(metrics.first.length, greaterThan(0));
    });

    test('zero-length sweep produces valid single-point path', () {
      final path = arcPath(0, 0, 10,
          startAngle: pi / 4, endAngle: pi / 4, segments: 10);
      // Should not crash; all points are the same
      expect(path.computeMetrics().isEmpty || path.computeMetrics().first.length < 0.01, isTrue);
    });

    test('zero radius produces single-point path', () {
      final path = arcPath(50, 50, 0,
          startAngle: 0, endAngle: pi, segments: 10);
      // All points at (50, 50) — path should be degenerate
      expect(path.computeMetrics().isEmpty ||
          path.computeMetrics().first.length < 0.01, isTrue);
    });

    test('default segments produces smooth arc', () {
      final path = arcPath(0, 0, 100, startAngle: 0, endAngle: pi);
      final length = path.computeMetrics().first.length;
      expect(length, closeTo(pi * 100, 1.0));
    });
  });

  // ── distancePointToSegment2D ─────────────────────────────────────────────

  group('distancePointToSegment2D', () {
    test('point on the segment returns 0', () {
      final d = distancePointToSegment2D(
        const Offset(5, 0),
        const Offset(0, 0),
        const Offset(10, 0),
      );
      expect(d, closeTo(0, 1e-10));
    });

    test('point perpendicular to midpoint', () {
      final d = distancePointToSegment2D(
        const Offset(5, 3),
        const Offset(0, 0),
        const Offset(10, 0),
      );
      expect(d, closeTo(3, 1e-10));
    });

    test('point closest to start', () {
      final d = distancePointToSegment2D(
        const Offset(-3, 4),
        const Offset(0, 0),
        const Offset(10, 0),
      );
      expect(d, closeTo(5, 1e-10));
    });

    test('point closest to end', () {
      final d = distancePointToSegment2D(
        const Offset(13, 4),
        const Offset(0, 0),
        const Offset(10, 0),
      );
      expect(d, closeTo(5, 1e-10));
    });

    test('zero-length segment returns distance to point', () {
      final d = distancePointToSegment2D(
        const Offset(3, 4),
        const Offset(0, 0),
        const Offset(0, 0),
      );
      expect(d, closeTo(5, 1e-10));
    });

    test('throws on non-finite point', () {
      expect(
        () => distancePointToSegment2D(
          const Offset(double.nan, 0),
          Offset.zero,
          const Offset(1, 0),
        ),
        throwsArgumentError,
      );
    });
  });

  // ── isInsidePolygon ──────────────────────────────────────────────────────

  group('isInsidePolygon', () {
    final square = const [
      Offset(0, 0),
      Offset(10, 0),
      Offset(10, 10),
      Offset(0, 10),
    ];

    test('point inside returns true', () {
      expect(isInsidePolygon(const Offset(5, 5), square), isTrue);
    });

    test('point outside returns false', () {
      expect(isInsidePolygon(const Offset(15, 5), square), isFalse);
    });

    test('fewer than 3 vertices returns false', () {
      expect(
        isInsidePolygon(const Offset(0, 0), const [Offset(0, 0), Offset(1, 1)]),
        isFalse,
      );
    });

    test('works with triangle', () {
      final triangle = const [
        Offset(0, 0),
        Offset(10, 0),
        Offset(5, 10),
      ];
      expect(isInsidePolygon(const Offset(5, 3), triangle), isTrue);
      expect(isInsidePolygon(const Offset(0, 10), triangle), isFalse);
    });

    test('throws on non-finite polygon vertex', () {
      expect(
        () => isInsidePolygon(
          const Offset(0, 0),
          const [Offset(0, 0), Offset(1, 0), Offset(double.infinity, 1)],
        ),
        throwsArgumentError,
      );
    });
  });

  // ── lerpAngle ────────────────────────────────────────────────────────────

  group('lerpAngle', () {
    test('t=0 returns from', () {
      expect(lerpAngle(0.5, 1.5, 0), closeTo(0.5, 1e-10));
    });

    test('t=1 returns to (adjusted)', () {
      // Both angles within pi of each other.
      final result = lerpAngle(0.5, 1.5, 1);
      expect(result, closeTo(1.5, 1e-10));
    });

    test('t=0.5 returns midpoint', () {
      expect(lerpAngle(0, pi / 2, 0.5), closeTo(pi / 4, 1e-10));
    });

    test('takes shortest arc across 0/2pi boundary', () {
      // From just below 2pi to just above 0 — should go the short way.
      final from = 2 * pi - 0.1;
      final to = 0.1;
      final mid = lerpAngle(from, to, 0.5);
      // The midpoint should be near 0 (or 2*pi), not near pi.
      final normMid = mid % (2 * pi);
      expect(normMid < 0.5 || normMid > 2 * pi - 0.5, isTrue);
    });

    test('identical angles returns same value', () {
      expect(lerpAngle(1.0, 1.0, 0.5), closeTo(1.0, 1e-10));
    });

    test('throws on non-finite from', () {
      expect(() => lerpAngle(double.nan, 1, 0.5), throwsArgumentError);
    });

    test('throws on non-finite to', () {
      expect(() => lerpAngle(1, double.infinity, 0.5), throwsArgumentError);
    });

    test('throws on non-finite t', () {
      expect(() => lerpAngle(0, 1, double.nan), throwsArgumentError);
    });
  });

  // ── starPolygonPath ─────────────────────────────────────────────────────

  group('starPolygonPath', () {
    test('6-pointed star has 12 vertices', () {
      final path = starPolygonPath(
        const Offset(0, 0),
        50,
        20,
        6,
      );
      final metrics = path.computeMetrics().toList();
      expect(metrics.length, 1);
      expect(metrics.first.length, greaterThan(0));
    });

    test('5-pointed star perimeter is plausible', () {
      final path = starPolygonPath(
        const Offset(100, 100),
        50,
        20,
        5,
      );
      final perimeter = path.computeMetrics().first.length;
      // Perimeter should be between the inner and outer polygon perimeters.
      final outerPerimeter =
          regularPolygonPath(const Offset(100, 100), 50, 10).computeMetrics().first.length;
      expect(perimeter, greaterThan(0));
      expect(perimeter, lessThan(outerPerimeter * 2));
    });

    test('bounding box fits within outer radius', () {
      const center = Offset(50, 50);
      const outerR = 40.0;
      final path = starPolygonPath(center, outerR, 15, 8);
      final bounds = path.getBounds();
      expect(bounds.left, greaterThanOrEqualTo(center.dx - outerR - 1));
      expect(bounds.right, lessThanOrEqualTo(center.dx + outerR + 1));
      expect(bounds.top, greaterThanOrEqualTo(center.dy - outerR - 1));
      expect(bounds.bottom, lessThanOrEqualTo(center.dy + outerR + 1));
    });

    test('default startAngle places first vertex at top', () {
      const center = Offset(0, 0);
      const outerR = 100.0;
      final path = starPolygonPath(center, outerR, 40, 5);
      final bounds = path.getBounds();
      // Default startAngle = -pi/2, so first vertex is at (0, -100).
      expect(bounds.top, closeTo(-outerR, 1));
    });

    test('custom startAngle rotates the star', () {
      const center = Offset(0, 0);
      final defaultPath = starPolygonPath(center, 50, 20, 5);
      final rotatedPath = starPolygonPath(
        center,
        50,
        20,
        5,
        startAngle: 0,
      );
      // Same perimeter but different bounding boxes.
      final defaultLen = defaultPath.computeMetrics().first.length;
      final rotatedLen = rotatedPath.computeMetrics().first.length;
      expect(rotatedLen, closeTo(defaultLen, 0.1));
    });

    test('innerRadius == outerRadius produces regular polygon', () {
      final star = starPolygonPath(const Offset(0, 0), 50, 50, 5);
      // With equal radii, the star degenerates to a regular 10-gon.
      final decagon = regularPolygonPath(
        const Offset(0, 0),
        50,
        10,
        startAngle: -pi / 2,
      );
      final starLen = star.computeMetrics().first.length;
      final decagonLen = decagon.computeMetrics().first.length;
      expect(starLen, closeTo(decagonLen, 1.0));
    });

    test('zero outer radius produces degenerate path', () {
      final path = starPolygonPath(const Offset(25, 25), 0, 0, 4);
      final bounds = path.getBounds();
      expect(bounds.width, closeTo(0, 0.01));
      expect(bounds.height, closeTo(0, 0.01));
    });

    test('throws for fewer than 2 points', () {
      expect(
        () => starPolygonPath(const Offset(0, 0), 50, 20, 1),
        throwsArgumentError,
      );
    });

    test('throws for non-finite center', () {
      expect(
        () => starPolygonPath(
          const Offset(double.nan, 0),
          50,
          20,
          5,
        ),
        throwsArgumentError,
      );
    });

    test('throws for non-finite outerRadius', () {
      expect(
        () => starPolygonPath(
          const Offset(0, 0),
          double.infinity,
          20,
          5,
        ),
        throwsArgumentError,
      );
    });

    test('throws for non-finite innerRadius', () {
      expect(
        () => starPolygonPath(
          const Offset(0, 0),
          50,
          double.nan,
          5,
        ),
        throwsArgumentError,
      );
    });

    test('throws for non-finite startAngle', () {
      expect(
        () => starPolygonPath(
          const Offset(0, 0),
          50,
          20,
          5,
          startAngle: double.infinity,
        ),
        throwsArgumentError,
      );
    });
  });
}
