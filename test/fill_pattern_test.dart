import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  group('FillPattern', () {
    late PictureRecorder recorder;
    late Canvas canvas;
    late Paint paint;
    const rect = Rect.fromLTWH(10, 10, 100, 80);

    setUp(() {
      recorder = PictureRecorder();
      canvas = Canvas(recorder);
      paint = Paint()..color = const Color(0xFF000000);
    });

    tearDown(() {
      recorder.endRecording();
    });

    for (final pattern in FillPattern.values) {
      test('draws ${pattern.name} without error', () {
        canvas.drawFillPattern(rect, pattern, paint: paint);
      });
    }

    test('respects custom spacing', () {
      canvas.drawFillPattern(
        rect,
        FillPattern.horizontalLines,
        paint: paint,
        spacing: 12.0,
      );
    });

    test('handles zero-size rect without error', () {
      const zeroRect = Rect.fromLTWH(10, 10, 0, 0);
      for (final pattern in FillPattern.values) {
        canvas.drawFillPattern(zeroRect, pattern, paint: paint);
      }
    });

    test('handles very small rect without error', () {
      const tinyRect = Rect.fromLTWH(10, 10, 1, 1);
      for (final pattern in FillPattern.values) {
        canvas.drawFillPattern(tinyRect, pattern, paint: paint);
      }
    });

    test('enum has expected number of patterns', () {
      expect(FillPattern.values.length, 8);
    });

    test('throws on zero spacing', () {
      expect(
        () => canvas.drawFillPattern(
          rect,
          FillPattern.horizontalLines,
          paint: paint,
          spacing: 0,
        ),
        throwsArgumentError,
      );
    });

    test('throws on negative spacing', () {
      expect(
        () => canvas.drawFillPattern(
          rect,
          FillPattern.horizontalLines,
          paint: paint,
          spacing: -5.0,
        ),
        throwsArgumentError,
      );
    });

    test('draws with opaque background color', () {
      canvas.drawFillPattern(
        rect,
        FillPattern.diagonalCross,
        paint: paint,
        backgroundColor: const Color(0xFFFFFFFF),
      );
    });

    test('draws without background color (transparent mode)', () {
      canvas.drawFillPattern(
        rect,
        FillPattern.diagonalCross,
        paint: paint,
      );
    });
  });

  group('drawCheckerboard', () {
    late PictureRecorder recorder;
    late Canvas canvas;

    setUp(() {
      recorder = PictureRecorder();
      canvas = Canvas(recorder);
    });

    tearDown(() {
      recorder.endRecording();
    });

    test('draws checkerboard without error', () {
      canvas.drawCheckerboard(
        const Rect.fromLTWH(0, 0, 100, 100),
        cellSize: 10,
      );
    });

    test('respects custom color', () {
      canvas.drawCheckerboard(
        const Rect.fromLTWH(0, 0, 100, 100),
        cellSize: 20,
        color: const Color(0xFFFF0000),
      );
    });

    test('throws on non-positive cellSize', () {
      expect(
        () => canvas.drawCheckerboard(
          const Rect.fromLTWH(0, 0, 100, 100),
          cellSize: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => canvas.drawCheckerboard(
          const Rect.fromLTWH(0, 0, 100, 100),
          cellSize: -5,
        ),
        throwsArgumentError,
      );
    });

    test('handles offset rect', () {
      canvas.drawCheckerboard(
        const Rect.fromLTWH(50, 50, 100, 100),
        cellSize: 10,
      );
    });

    test('handles cellSize larger than rect', () {
      canvas.drawCheckerboard(
        const Rect.fromLTWH(0, 0, 5, 5),
        cellSize: 20,
      );
    });
  });

  group('drawFilledPath', () {
    late PictureRecorder recorder;
    late Canvas canvas;
    late Paint fillPaint;
    late Paint strokePaint;

    setUp(() {
      recorder = PictureRecorder();
      canvas = Canvas(recorder);
      fillPaint = Paint()..color = const Color(0xFF000000);
      strokePaint = Paint()
        ..color = const Color(0xFF000000)
        ..style = PaintingStyle.stroke;
    });

    tearDown(() {
      recorder.endRecording();
    });

    test('draws filled path without error', () {
      final path = Path()..addOval(const Rect.fromLTWH(10, 10, 80, 60));
      canvas.drawFilledPath(
        path,
        pattern: FillPattern.diagonalCross,
        fillPaint: fillPaint,
        strokePaint: strokePaint,
      );
    });

    test('supports backgroundColor', () {
      final path = Path()..addRect(const Rect.fromLTWH(10, 10, 80, 60));
      canvas.drawFilledPath(
        path,
        pattern: FillPattern.horizontalLines,
        fillPaint: fillPaint,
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
      canvas.drawFilledPath(
        path,
        pattern: FillPattern.cross,
        fillPaint: fillPaint,
        strokePaint: strokePaint,
      );
    });

    test('draws stroke with transparent fill pattern', () {
      final path = Path()..addRect(const Rect.fromLTWH(10, 10, 80, 60));
      canvas.drawFilledPath(
        path,
        pattern: FillPattern.transparent,
        fillPaint: fillPaint,
        strokePaint: strokePaint,
      );
    });

    test('handles empty path without error', () {
      canvas.drawFilledPath(
        Path(),
        pattern: FillPattern.diagonalCross,
        fillPaint: fillPaint,
        strokePaint: strokePaint,
      );
    });
  });
}
