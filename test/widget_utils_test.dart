import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ── zeroWidget ────────────────────────────────────────────────────────────

  group('zeroWidget', () {
    test('isZero is true', () {
      expect(zeroWidget.isZero, isTrue);
      expect(zeroWidget.isNotZero, isFalse);
    });

    test('regular widget is not zero', () {
      const widget = SizedBox.shrink();
      expect(widget.isZero, isFalse);
      expect(widget.isNotZero, isTrue);
    });

    testWidgets('renders as zero size', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: zeroWidget),
        ),
      );
      // zeroWidget is a SizedBox.shrink — find it via the widget reference
      final element = find.byWidget(zeroWidget);
      expect(tester.getSize(element), Size.zero);
    });
  });

  // ── maybeWrapInInkWell ────────────────────────────────────────────────────

  group('maybeWrapInInkWell', () {
    testWidgets('wraps when onTap is provided', (tester) async {
      final widget = const Text('tap me').maybeWrapInInkWell(onTap: () {});
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: widget)),
      );
      expect(find.byType(InkWell), findsOneWidget);
    });

    testWidgets('does not wrap when no callbacks', (tester) async {
      final widget = const Text('no tap').maybeWrapInInkWell();
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: widget)),
      );
      expect(find.byType(InkWell), findsNothing);
    });
  });

  // ── maybeColorFilter ──────────────────────────────────────────────────────

  group('maybeColorFilter', () {
    testWidgets('applies filter when color has opacity', (tester) async {
      final widget = const Text('colored').maybeColorFilter(Colors.red);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: widget)),
      );
      expect(find.byType(ColorFiltered), findsOneWidget);
    });

    testWidgets('skips filter when color is null', (tester) async {
      final widget = const Text('plain').maybeColorFilter(null);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: widget)),
      );
      expect(find.byType(ColorFiltered), findsNothing);
    });

    testWidgets('skips filter when color is fully transparent', (tester) async {
      final widget =
          const Text('plain').maybeColorFilter(Colors.transparent);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: widget)),
      );
      expect(find.byType(ColorFiltered), findsNothing);
    });
  });

  // ── Color.toColorFilter ───────────────────────────────────────────────────

  group('Color.toColorFilter', () {
    test('creates ColorFilter with default blendMode', () {
      final filter = Colors.red.toColorFilter();
      expect(filter, isA<ColorFilter>());
    });

    test('creates ColorFilter with custom blendMode', () {
      final filter = Colors.blue.toColorFilter(blendMode: BlendMode.multiply);
      expect(filter, isA<ColorFilter>());
    });
  });
}
