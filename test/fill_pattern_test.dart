import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

void main() {
  group('FillPattern', () {
    late TestCanvas tc;

    setUp(() => tc = TestCanvas());
    tearDown(() => tc.dispose());

    for (final pattern in FillPattern.values) {
      test('draws ${pattern.name} without error', () {
        tc.canvas.drawFillPattern(
          const Rect.fromLTWH(10, 10, 100, 80),
          pattern,
          paint: tc.paint,
        );
      });
    }

    test('respects custom spacing', () {
      tc.canvas.drawFillPattern(
        const Rect.fromLTWH(10, 10, 100, 80),
        FillPattern.horizontalLines,
        paint: tc.paint,
        spacing: 12.0,
      );
    });

    test('handles zero-size rect without error', () {
      const zeroRect = Rect.fromLTWH(10, 10, 0, 0);
      for (final pattern in FillPattern.values) {
        tc.canvas.drawFillPattern(zeroRect, pattern, paint: tc.paint);
      }
    });

    test('handles very small rect without error', () {
      const tinyRect = Rect.fromLTWH(10, 10, 1, 1);
      for (final pattern in FillPattern.values) {
        tc.canvas.drawFillPattern(tinyRect, pattern, paint: tc.paint);
      }
    });

    test('enum has expected number of patterns', () {
      expect(FillPattern.values.length, 8);
    });

    test('throws on zero spacing', () {
      expect(
        () => tc.canvas.drawFillPattern(
          const Rect.fromLTWH(10, 10, 100, 80),
          FillPattern.horizontalLines,
          paint: tc.paint,
          spacing: 0,
        ),
        throwsArgumentError,
      );
    });

    test('throws on negative spacing', () {
      expect(
        () => tc.canvas.drawFillPattern(
          const Rect.fromLTWH(10, 10, 100, 80),
          FillPattern.horizontalLines,
          paint: tc.paint,
          spacing: -5.0,
        ),
        throwsArgumentError,
      );
    });

    test('draws with opaque background color', () {
      tc.canvas.drawFillPattern(
        const Rect.fromLTWH(10, 10, 100, 80),
        FillPattern.diagonalCross,
        paint: tc.paint,
        backgroundColor: const Color(0xFFFFFFFF),
      );
    });

    test('draws without background color (transparent mode)', () {
      tc.canvas.drawFillPattern(
        const Rect.fromLTWH(10, 10, 100, 80),
        FillPattern.diagonalCross,
        paint: tc.paint,
      );
    });
  });

  group('drawCheckerboard', () {
    late TestCanvas tc;

    setUp(() => tc = TestCanvas());
    tearDown(() => tc.dispose());

    test('draws checkerboard without error', () {
      tc.canvas.drawCheckerboard(
        const Rect.fromLTWH(0, 0, 100, 100),
        cellSize: 10,
      );
    });

    test('respects custom color', () {
      tc.canvas.drawCheckerboard(
        const Rect.fromLTWH(0, 0, 100, 100),
        cellSize: 20,
        color: const Color(0xFFFF0000),
      );
    });

    test('throws on non-positive cellSize', () {
      expect(
        () => tc.canvas.drawCheckerboard(
          const Rect.fromLTWH(0, 0, 100, 100),
          cellSize: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => tc.canvas.drawCheckerboard(
          const Rect.fromLTWH(0, 0, 100, 100),
          cellSize: -5,
        ),
        throwsArgumentError,
      );
    });

    test('handles offset rect', () {
      tc.canvas.drawCheckerboard(
        const Rect.fromLTWH(50, 50, 100, 100),
        cellSize: 10,
      );
    });

    test('handles cellSize larger than rect', () {
      tc.canvas.drawCheckerboard(
        const Rect.fromLTWH(0, 0, 5, 5),
        cellSize: 20,
      );
    });
  });

  group('drawFilledPath', () {
    late TestCanvas tc;
    late Paint strokePaint;

    setUp(() {
      tc = TestCanvas();
      strokePaint = Paint()
        ..color = const Color(0xFF000000)
        ..style = PaintingStyle.stroke;
    });
    tearDown(() => tc.dispose());

    test('draws filled path without error', () {
      final path = Path()..addOval(const Rect.fromLTWH(10, 10, 80, 60));
      tc.canvas.drawFilledPath(
        path,
        pattern: FillPattern.diagonalCross,
        fillPaint: tc.paint,
        strokePaint: strokePaint,
      );
    });

    test('supports backgroundColor', () {
      final path = Path()..addRect(const Rect.fromLTWH(10, 10, 80, 60));
      tc.canvas.drawFilledPath(
        path,
        pattern: FillPattern.horizontalLines,
        fillPaint: tc.paint,
        strokePaint: strokePaint,
        backgroundColor: const Color(0xFFFFFFFF),
      );
    });

    test('works with complex path', () {
      final path = Path()
        ..moveTo(50, 0)
        ..lineTo(100, 50)
        ..lineTo(50, 100)
        ..lineTo(0, 50)
        ..close();
      tc.canvas.drawFilledPath(
        path,
        pattern: FillPattern.cross,
        fillPaint: tc.paint,
        strokePaint: strokePaint,
      );
    });

    test('draws stroke with transparent fill pattern', () {
      final path = Path()..addRect(const Rect.fromLTWH(10, 10, 80, 60));
      tc.canvas.drawFilledPath(
        path,
        pattern: FillPattern.transparent,
        fillPaint: tc.paint,
        strokePaint: strokePaint,
      );
    });

    test('handles empty path without error', () {
      tc.canvas.drawFilledPath(
        Path(),
        pattern: FillPattern.diagonalCross,
        fillPaint: tc.paint,
        strokePaint: strokePaint,
      );
    });
  });
}
