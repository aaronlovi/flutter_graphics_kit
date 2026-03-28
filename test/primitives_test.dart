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
}
