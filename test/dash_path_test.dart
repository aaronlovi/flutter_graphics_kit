import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  group('DashPathExtension', () {
    test('creates dashed version of a line', () {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(100, 0);
      final dashed = path.dashed([10, 5]);
      // Should produce segments — result path should not be empty.
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });

    test('creates dashed version of a rectangle', () {
      final path = Path()..addRect(const Rect.fromLTWH(0, 0, 100, 50));
      final dashed = path.dashed([12, 6]);
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });

    test('handles complex dash pattern', () {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(200, 0);
      final dashed = path.dashed([12, 4, 3, 4]);
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });

    test('handles path shorter than dash length', () {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(5, 0);
      final dashed = path.dashed([10, 5]);
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });

    test('throws on empty pattern', () {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(100, 0);
      expect(() => path.dashed([]), throwsArgumentError);
    });

    test('throws on non-positive pattern value', () {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(100, 0);
      expect(() => path.dashed([10, 0, 5]), throwsArgumentError);
      expect(() => path.dashed([-5, 10]), throwsArgumentError);
    });

    test('works on empty path without error', () {
      final path = Path();
      final dashed = path.dashed([10, 5]);
      expect(dashed.computeMetrics().isEmpty, isTrue);
    });

    test('works on closed path', () {
      final path = Path()
        ..addOval(const Rect.fromLTWH(0, 0, 100, 100));
      final dashed = path.dashed([8, 4]);
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });

    test('works with DashPattern.dash', () {
      final path = Path()..moveTo(0, 0)..lineTo(100, 0);
      final dashed = path.dashed(DashPattern.dash);
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });

    test('works with DashPattern.dot', () {
      final path = Path()..moveTo(0, 0)..lineTo(100, 0);
      final dashed = path.dashed(DashPattern.dot);
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });

    test('works with DashPattern.dashDot', () {
      final path = Path()..moveTo(0, 0)..lineTo(100, 0);
      final dashed = path.dashed(DashPattern.dashDot);
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });

    test('works with DashPattern.dashDotDot', () {
      final path = Path()..moveTo(0, 0)..lineTo(100, 0);
      final dashed = path.dashed(DashPattern.dashDotDot);
      expect(dashed.computeMetrics().isNotEmpty, isTrue);
    });
  });
}
