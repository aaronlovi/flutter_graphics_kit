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

  // ── computeAutoFit ──────────────────────────────────────────────────────

  group('computeAutoFit', () {
    test('centres a single point in the canvas', () {
      final result = computeAutoFit(
        [const Offset(5, 5)],
        const Size(200, 200),
      );
      // Single point: scale = 1, offset centres at (100, 100).
      expect(result.scale, 1.0);
      final screenX = 5 * result.scale + result.offsetX;
      final screenY = 5 * result.scale + result.offsetY;
      expect(screenX, closeTo(100, 1e-10));
      expect(screenY, closeTo(100, 1e-10));
    });

    test('fits a horizontal span with correct scale', () {
      final result = computeAutoFit(
        [const Offset(0, 0), const Offset(100, 0)],
        const Size(200, 200),
        marginFraction: 0.1,
      );
      // Margin = 200 * 0.1 = 20, available = 160.
      // dataWidth = 100, dataHeight = 0 → scale = 160 / 100 = 1.6.
      expect(result.scale, closeTo(1.6, 1e-10));
    });

    test('fits a vertical span with correct scale', () {
      final result = computeAutoFit(
        [const Offset(0, 0), const Offset(0, 100)],
        const Size(200, 200),
        marginFraction: 0.1,
      );
      expect(result.scale, closeTo(1.6, 1e-10));
    });

    test('uses uniform scale for non-square data in square canvas', () {
      // Data: 200 wide, 100 tall. Canvas: 400x400, margin 0.1.
      // Margin = 40, available = 320.
      // scaleX = 320/200 = 1.6, scaleY = 320/100 = 3.2 → min = 1.6.
      final result = computeAutoFit(
        [const Offset(0, 0), const Offset(200, 100)],
        const Size(400, 400),
        marginFraction: 0.1,
      );
      expect(result.scale, closeTo(1.6, 1e-10));
    });

    test('centres data within the canvas', () {
      final points = [const Offset(0, 0), const Offset(100, 50)];
      final result = computeAutoFit(points, const Size(400, 400));
      // Verify all points map within canvas bounds.
      for (final p in points) {
        final sx = p.dx * result.scale + result.offsetX;
        final sy = p.dy * result.scale + result.offsetY;
        expect(sx, greaterThanOrEqualTo(0));
        expect(sx, lessThanOrEqualTo(400));
        expect(sy, greaterThanOrEqualTo(0));
        expect(sy, lessThanOrEqualTo(400));
      }
    });

    test('zero margin fraction uses full canvas', () {
      final result = computeAutoFit(
        [const Offset(0, 0), const Offset(100, 100)],
        const Size(200, 200),
        marginFraction: 0,
      );
      // Available = 200, data = 100 → scale = 2.
      expect(result.scale, closeTo(2.0, 1e-10));
    });

    test('throws on empty points list', () {
      expect(
        () => computeAutoFit([], const Size(200, 200)),
        throwsArgumentError,
      );
    });

    test('throws on non-finite canvas size', () {
      expect(
        () => computeAutoFit(
          [const Offset(0, 0)],
          const Size(double.infinity, 200),
        ),
        throwsArgumentError,
      );
    });

    test('throws on non-finite margin', () {
      expect(
        () => computeAutoFit(
          [const Offset(0, 0)],
          const Size(200, 200),
          marginFraction: double.nan,
        ),
        throwsArgumentError,
      );
    });

    test('throws on non-finite point', () {
      expect(
        () => computeAutoFit(
          [const Offset(double.nan, 0)],
          const Size(200, 200),
        ),
        throwsArgumentError,
      );
    });
  });
}
