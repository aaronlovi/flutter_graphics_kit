import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  group('WireframePainter — shouldRepaint', () {
    const defaultColor = Colors.white;
    const altColor = Colors.red;
    const defaultStrokeWidth = 1.0;
    const altStrokeWidth = 2.0;
    const defaultMargin = 0.1;

    final defaultProjected = [
      const Segment2D(0, 0, 1, 1),
      const Segment2D(1, 1, 2, 0),
    ];

    final altProjected = [
      const Segment2D(0, 0, 3, 3),
    ];

    WireframePainter makePainter({
      List<Segment2D>? projected,
      Color? color,
      double? strokeWidth,
    }) =>
        WireframePainter(
          projected: projected ?? defaultProjected,
          color: color ?? defaultColor,
          strokeWidth: strokeWidth ?? defaultStrokeWidth,
          marginFraction: defaultMargin,
        );

    test('returns false when same values', () {
      final a = makePainter();
      final b = makePainter();
      expect(b.shouldRepaint(a), isFalse);
    });

    test('returns true when projected list changes', () {
      final a = makePainter();
      final b = makePainter(projected: altProjected);
      expect(b.shouldRepaint(a), isTrue);
    });

    test('returns true when color changes', () {
      final a = makePainter();
      final b = makePainter(color: altColor);
      expect(b.shouldRepaint(a), isTrue);
    });

    test('returns true when strokeWidth changes', () {
      final a = makePainter();
      final b = makePainter(strokeWidth: altStrokeWidth);
      expect(b.shouldRepaint(a), isTrue);
    });
  });

  group('WireframePainter — paint edge cases', () {
    testWidgets('empty projected list does not crash', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CustomPaint(
            size: const Size(200, 200),
            painter: const WireframePainter(
              projected: [],
              color: Colors.white,
              strokeWidth: 1,
              marginFraction: 0.1,
            ),
          ),
        ),
      );
      // No exception means success.
      expect(tester.takeException(), isNull);
    });

    testWidgets('single zero-length segment does not crash', (tester) async {
      // Both endpoints the same — dataWidth==0 && dataHeight==0 triggers
      // early return in paint.
      await tester.pumpWidget(
        MaterialApp(
          home: CustomPaint(
            size: const Size(200, 200),
            painter: const WireframePainter(
              projected: [Segment2D(5, 5, 5, 5)],
              color: Colors.white,
              strokeWidth: 1,
              marginFraction: 0.1,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
