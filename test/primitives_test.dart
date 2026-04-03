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

    test('sides < 3 throws ArgumentError', () {
      expect(
        () => regularPolygonPath(Offset.zero, 50, 2),
        throwsArgumentError,
      );
      expect(
        () => regularPolygonPath(Offset.zero, 50, 0),
        throwsArgumentError,
      );
      expect(
        () => regularPolygonPath(Offset.zero, 50, -1),
        throwsArgumentError,
      );
    });

    test('NaN radius throws ArgumentError', () {
      expect(
        () => regularPolygonPath(Offset.zero, double.nan, 4),
        throwsArgumentError,
      );
    });

    test('NaN startAngle throws ArgumentError', () {
      expect(
        () => regularPolygonPath(Offset.zero, 50, 4, startAngle: double.nan),
        throwsArgumentError,
      );
    });

    test('large side count approximates circle', () {
      const radius = 100.0;
      final path = regularPolygonPath(const Offset(0, 0), radius, 360);
      final perimeter = path.computeMetrics().first.length;
      // Circle circumference = 2 * pi * r ≈ 628.3
      expect(perimeter, closeTo(2 * pi * radius, 1.0));
    });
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
}
