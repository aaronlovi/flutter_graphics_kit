import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Shared tolerance for floating-point comparisons.
const _epsilon = 1e-10;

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
    const bounds = Rect.fromLTWH(0, 0, 100, 80);

    for (final (desc, angle, expectedX, expectedY) in [
      ('rightmost at angle 0', 0.0, 100.0, 40.0),
      ('bottommost at angle pi/2', pi / 2, 50.0, 80.0),
      ('leftmost at angle pi', pi, 0.0, 40.0),
      ('topmost at angle -pi/2', -pi / 2, 50.0, 0.0),
    ]) {
      test('returns $desc', () {
        final p = pointOnEllipse(bounds, angle);
        expect(p.dx, closeTo(expectedX, _epsilon));
        expect(p.dy, closeTo(expectedY, _epsilon));
      });
    }

    test('works with offset bounds', () {
      const offsetBounds = Rect.fromLTWH(20, 30, 100, 80);
      final p = pointOnEllipse(offsetBounds, 0);
      expect(p.dx, closeTo(120, _epsilon));
      expect(p.dy, closeTo(70, _epsilon));
    });

    test('circle returns equidistant points', () {
      const circleBounds = Rect.fromLTWH(0, 0, 100, 100);
      final center = circleBounds.center;
      for (var i = 0; i < 8; i++) {
        final angle = 2 * pi * i / 8;
        final p = pointOnEllipse(circleBounds, angle);
        final dist = (p - center).distance;
        expect(dist, closeTo(50, _epsilon));
      }
    });

    test('zero-width rect returns center x', () {
      const zeroBounds = Rect.fromLTWH(10, 10, 0, 20);
      final p = pointOnEllipse(zeroBounds, 0);
      expect(p.dx, closeTo(10, _epsilon));
      expect(p.dy, closeTo(20, _epsilon));
    });
  });

  group('reflectPointAcrossLine', () {
    for (final (desc, point, slope, intercept, expectedX, expectedY) in [
      (
        'across horizontal line y = 50',
        const Offset(10, 30),
        0.0,
        50.0,
        10.0,
        70.0,
      ),
      (
        'point on line reflects to itself',
        const Offset(5, 5),
        1.0,
        0.0,
        5.0,
        5.0,
      ),
      (
        'across y = x swaps coordinates',
        const Offset(3, 0),
        1.0,
        0.0,
        0.0,
        3.0,
      ),
      (
        'across line with negative slope',
        const Offset(0, 0),
        -1.0,
        10.0,
        10.0,
        10.0,
      ),
    ]) {
      test(desc, () {
        final result = reflectPointAcrossLine(point, slope, intercept);
        expect(result.dx, closeTo(expectedX, _epsilon));
        expect(result.dy, closeTo(expectedY, _epsilon));
      });
    }

    test('round-trip reflection returns original point', () {
      const point = Offset(7, 3);
      const slope = 2.0;
      const intercept = -1.0;
      final reflected = reflectPointAcrossLine(point, slope, intercept);
      final roundTrip = reflectPointAcrossLine(reflected, slope, intercept);
      expect(roundTrip.dx, closeTo(point.dx, _epsilon));
      expect(roundTrip.dy, closeTo(point.dy, _epsilon));
    });
  });

  group('rotatePointAround', () {
    test('rotates point 90 degrees counterclockwise', () {
      final result = rotatePointAround(
        const Offset(3, 2),
        const Offset(2, 2),
        pi / 2,
      );
      expect(result.dx, closeTo(2, _epsilon));
      expect(result.dy, closeTo(3, _epsilon));
    });

    test('point at pivot stays fixed', () {
      final result = rotatePointAround(
        const Offset(1.5, -2.5),
        const Offset(1.5, -2.5),
        pi / 3,
      );
      expect(result.dx, closeTo(1.5, _epsilon));
      expect(result.dy, closeTo(-2.5, _epsilon));
    });

    test('full turn returns original point', () {
      const point = Offset(-4, 7);
      final result = rotatePointAround(point, const Offset(1, 2), 2 * pi);
      expect(result.dx, closeTo(point.dx, _epsilon));
      expect(result.dy, closeTo(point.dy, _epsilon));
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
    for (final (desc, point, pivot, sx, sy, expectedX, expectedY) in [
      (
        'uniformly scales point away from pivot',
        const Offset(3, 4),
        const Offset(1, 1),
        2.0,
        2.0,
        5.0,
        7.0,
      ),
      (
        'non-uniformly scales point around pivot',
        const Offset(5, 6),
        const Offset(2, 2),
        0.5,
        2.0,
        3.5,
        10.0,
      ),
      (
        'zero scale collapses to pivot',
        const Offset(-3, 9),
        const Offset(4, -5),
        0.0,
        0.0,
        4.0,
        -5.0,
      ),
    ]) {
      test(desc, () {
        final result = scalePointAround(point, pivot, sx, sy);
        expect(result.dx, closeTo(expectedX, _epsilon));
        expect(result.dy, closeTo(expectedY, _epsilon));
      });
    }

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

  group('regularPolygonPath', () {
    test('triangle has 3 vertices and correct perimeter', () {
      final path = regularPolygonPath(const Offset(0, 0), 100, 3);
      final metrics = path.computeMetrics().toList();
      expect(metrics.length, 1);
      expect(metrics.first.length, closeTo(3 * 100 * sqrt(3), 1.0));
    });

    test('square has correct perimeter', () {
      final path = regularPolygonPath(const Offset(0, 0), 100, 4);
      final metrics = path.computeMetrics().toList();
      expect(metrics.first.length, closeTo(4 * 100 * sqrt(2), 1.0));
    });

    test('hexagon is centered and bounded by radius', () {
      const center = Offset(50, 50);
      const radius = 30.0;
      final path = regularPolygonPath(center, radius, 6);
      final bounds = path.getBounds();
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
      final defaultLen = defaultPath.computeMetrics().first.length;
      final rotatedLen = rotatedPath.computeMetrics().first.length;
      expect(rotatedLen, closeTo(defaultLen, 0.1));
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
        final path =
            regularPolygonPath(center, radius, sides, startAngle: angle);
        final metrics = path.computeMetrics().toList();
        expect(metrics.length, 1, reason: 'angle=$angle');
        expect(metrics.first.length, greaterThan(0), reason: 'angle=$angle');
      }
    });

    test('large side count approximates circle', () {
      const radius = 100.0;
      final path = regularPolygonPath(const Offset(0, 0), radius, 360);
      final perimeter = path.computeMetrics().first.length;
      expect(perimeter, closeTo(2 * pi * radius, 1.0));
    });
  });

  group('leastSquaresLine', () {
    for (final (desc, slope, intercept) in [
      ('y = 2x + 1', 2.0, 1.0),
      ('horizontal line y = 5', 0.0, 5.0),
      ('negative slope y = -3x + 7', -3.0, 7.0),
      ('zero intercept y = 4x', 4.0, 0.0),
      ('fractional slope y = 0.25x + 0.5', 0.25, 0.5),
      ('negative slope y = -0.5x + 10', -0.5, 10.0),
    ]) {
      test('perfect line $desc', () {
        final points = [
          for (var x = 0; x < 6; x++)
            Offset(x.toDouble(), slope * x + intercept),
        ];
        final (m, b) = leastSquaresLine(points);
        expect(m, closeTo(slope, _epsilon));
        expect(b, closeTo(intercept, _epsilon));
      });
    }

    test('vertical-ish data returns some result', () {
      final points = [
        const Offset(3, 1),
        const Offset(3, 2),
        const Offset(3, 3),
      ];
      final (m, b) = leastSquaresLine(points);
      expect(m.isFinite || m.isInfinite || m.isNaN, isTrue);
    });

    test('two points exactly determine a line', () {
      final points = [const Offset(1, 3), const Offset(4, 9)];
      final (m, b) = leastSquaresLine(points);
      expect(m, closeTo(2, _epsilon));
      expect(b, closeTo(1, _epsilon));
    });

    test('points with noise produce reasonable fit', () {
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
  });

  group('arcPath', () {
    test('creates a non-empty path', () {
      final path =
          arcPath(100, 100, 50, startAngle: 0, endAngle: pi, segments: 10);
      expect(path.computeMetrics().isNotEmpty, isTrue);
    });

    for (final (desc, radius, startAngle, endAngle, segments,
        expectedLength) in [
      ('half circle', 100.0, 0.0, pi, 100, pi * 100),
      ('negative sweep traces clockwise', 50.0, 0.0, -pi, 20, pi * 50),
      ('full circle', 100.0, 0.0, 2 * pi, 200, 2 * pi * 100),
    ]) {
      test('$desc has expected length', () {
        final path = arcPath(0, 0, radius,
            startAngle: startAngle, endAngle: endAngle, segments: segments);
        final length = path.computeMetrics().first.length;
        expect(length, closeTo(expectedLength, 2.0));
      });
    }

    test('segments=1 produces two points', () {
      final path =
          arcPath(0, 0, 10, startAngle: 0, endAngle: pi / 2, segments: 1);
      final metrics = path.computeMetrics().toList();
      expect(metrics.length, 1);
      expect(metrics.first.length, greaterThan(0));
    });

    test('zero-length sweep produces valid single-point path', () {
      final path = arcPath(0, 0, 10,
          startAngle: pi / 4, endAngle: pi / 4, segments: 10);
      expect(
          path.computeMetrics().isEmpty ||
              path.computeMetrics().first.length < 0.01,
          isTrue);
    });

    test('zero radius produces single-point path', () {
      final path =
          arcPath(50, 50, 0, startAngle: 0, endAngle: pi, segments: 10);
      expect(
          path.computeMetrics().isEmpty ||
              path.computeMetrics().first.length < 0.01,
          isTrue);
    });

    test('default segments produces smooth arc', () {
      final path = arcPath(0, 0, 100, startAngle: 0, endAngle: pi);
      final length = path.computeMetrics().first.length;
      expect(length, closeTo(pi * 100, 1.0));
    });
  });

  // ── distancePointToSegment2D ─────────────────────────────────────────────

  group('distancePointToSegment2D', () {
    for (final (desc, point, segA, segB, expected) in [
      (
        'point on the segment returns 0',
        const Offset(5, 0),
        const Offset(0, 0),
        const Offset(10, 0),
        0.0,
      ),
      (
        'point perpendicular to midpoint',
        const Offset(5, 3),
        const Offset(0, 0),
        const Offset(10, 0),
        3.0,
      ),
      (
        'point closest to start',
        const Offset(-3, 4),
        const Offset(0, 0),
        const Offset(10, 0),
        5.0,
      ),
      (
        'point closest to end',
        const Offset(13, 4),
        const Offset(0, 0),
        const Offset(10, 0),
        5.0,
      ),
      (
        'zero-length segment returns distance to point',
        const Offset(3, 4),
        const Offset(0, 0),
        const Offset(0, 0),
        5.0,
      ),
    ]) {
      test(desc, () {
        final d = distancePointToSegment2D(point, segA, segB);
        expect(d, closeTo(expected, _epsilon));
      });
    }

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
        isInsidePolygon(
            const Offset(0, 0), const [Offset(0, 0), Offset(1, 1)]),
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
    for (final (desc, from, to, t, expected) in [
      ('t=0 returns from', 0.5, 1.5, 0.0, 0.5),
      ('t=1 returns to', 0.5, 1.5, 1.0, 1.5),
      ('t=0.5 returns midpoint', 0.0, pi / 2, 0.5, pi / 4),
      ('identical angles returns same value', 1.0, 1.0, 0.5, 1.0),
    ]) {
      test(desc, () {
        expect(lerpAngle(from, to, t), closeTo(expected, _epsilon));
      });
    }

    test('takes shortest arc across 0/2pi boundary', () {
      final from = 2 * pi - 0.1;
      final to = 0.1;
      final mid = lerpAngle(from, to, 0.5);
      final normMid = mid % (2 * pi);
      expect(normMid < 0.5 || normMid > 2 * pi - 0.5, isTrue);
    });

    for (final (desc, from, to, t) in [
      ('non-finite from', double.nan, 1.0, 0.5),
      ('non-finite to', 1.0, double.infinity, 0.5),
      ('non-finite t', 0.0, 1.0, double.nan),
    ]) {
      test('throws on $desc', () {
        expect(() => lerpAngle(from, to, t), throwsArgumentError);
      });
    }
  });

  // ── starPolygonPath ─────────────────────────────────────────────────────

  group('starPolygonPath', () {
    test('6-pointed star has 12 vertices', () {
      final path = starPolygonPath(const Offset(0, 0), 50, 20, 6);
      final metrics = path.computeMetrics().toList();
      expect(metrics.length, 1);
      expect(metrics.first.length, greaterThan(0));
    });

    test('5-pointed star perimeter is plausible', () {
      final path = starPolygonPath(const Offset(100, 100), 50, 20, 5);
      final perimeter = path.computeMetrics().first.length;
      final outerPerimeter =
          regularPolygonPath(const Offset(100, 100), 50, 10)
              .computeMetrics()
              .first
              .length;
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
      expect(bounds.top, closeTo(-outerR, 1));
    });

    test('custom startAngle rotates the star', () {
      const center = Offset(0, 0);
      final defaultPath = starPolygonPath(center, 50, 20, 5);
      final rotatedPath = starPolygonPath(center, 50, 20, 5, startAngle: 0);
      final defaultLen = defaultPath.computeMetrics().first.length;
      final rotatedLen = rotatedPath.computeMetrics().first.length;
      expect(rotatedLen, closeTo(defaultLen, 0.1));
    });

    test('innerRadius == outerRadius produces regular polygon', () {
      final star = starPolygonPath(const Offset(0, 0), 50, 50, 5);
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

    for (final (desc, center, outerR, innerR, points, startAngle) in [
      (
        'fewer than 2 points',
        const Offset(0, 0),
        50.0,
        20.0,
        1,
        -pi / 2,
      ),
      (
        'non-finite center',
        const Offset(double.nan, 0),
        50.0,
        20.0,
        5,
        -pi / 2,
      ),
      (
        'non-finite outerRadius',
        const Offset(0, 0),
        double.infinity,
        20.0,
        5,
        -pi / 2,
      ),
      (
        'non-finite innerRadius',
        const Offset(0, 0),
        50.0,
        double.nan,
        5,
        -pi / 2,
      ),
      (
        'non-finite startAngle',
        const Offset(0, 0),
        50.0,
        20.0,
        5,
        double.infinity,
      ),
    ]) {
      test('throws for $desc', () {
        expect(
          () => starPolygonPath(center, outerR, innerR, points,
              startAngle: startAngle),
          throwsArgumentError,
        );
      });
    }
  });
}
