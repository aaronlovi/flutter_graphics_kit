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
}
