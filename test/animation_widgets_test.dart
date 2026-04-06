import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ── OffsetTween ───────────────────────────────────────────────────────────

  group('OffsetTween', () {
    test('defaults to zero at both ends', () {
      final tween = OffsetTween();
      expect(tween.begin, Offset.zero);
      expect(tween.end, Offset.zero);
    });

    test('dx sets both begin and end x', () {
      final tween = OffsetTween(dx: 5);
      expect(tween.begin, const Offset(5, 0));
      expect(tween.end, const Offset(5, 0));
    });

    test('dxBegin and dxEnd override dx', () {
      final tween = OffsetTween(dx: 5, dxBegin: 1, dxEnd: 10);
      expect(tween.begin, const Offset(1, 0));
      expect(tween.end, const Offset(10, 0));
    });

    test('dy sets both begin and end y', () {
      final tween = OffsetTween(dy: 3);
      expect(tween.begin, const Offset(0, 3));
      expect(tween.end, const Offset(0, 3));
    });

    for (final (desc, t, expected) in [
      ('t=0 returns begin', 0.0, const Offset(0, 0)),
      ('t=0.5 returns midpoint', 0.5, const Offset(5, 10)),
      ('t=1 returns end', 1.0, const Offset(10, 20)),
    ]) {
      test(desc, () {
        final tween = OffsetTween(
          dxBegin: 0,
          dxEnd: 10,
          dyBegin: 0,
          dyEnd: 20,
        );
        expect(tween.transform(t), expected);
      });
    }
  });

  // ── FadingSwitcher ────────────────────────────────────────────────────────

  group('FadingSwitcher', () {
    testWidgets('renders child without error', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: FadingSwitcher(child: const Text('hello')),
        ),
      );
      expect(find.text('hello'), findsOneWidget);
    });

    testWidgets('switches children with animation', (tester) async {
      Widget build(Widget child) => Directionality(
            textDirection: TextDirection.ltr,
            child: FadingSwitcher(child: child),
          );

      await tester.pumpWidget(build(const Text('a', key: ValueKey('a'))));
      await tester.pumpWidget(build(const Text('b', key: ValueKey('b'))));
      await tester.pump(const Duration(milliseconds: 100));

      // During transition, both may be present
      expect(find.byType(FadeTransition), findsWidgets);
    });
  });

  // ── SlidingUnveiler ───────────────────────────────────────────────────────

  group('SlidingUnveiler', () {
    testWidgets('renders child without error', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SlidingUnveiler(
            duration: const Duration(milliseconds: 200),
            child: const Text('slide'),
          ),
        ),
      );
      expect(find.text('slide'), findsOneWidget);
    });

    test('static trajectories are distinct', () {
      final trajectories = {
        SlidingUnveiler.dragLeft,
        SlidingUnveiler.dragRight,
        SlidingUnveiler.dropDown,
        SlidingUnveiler.tossUp,
      };
      expect(trajectories.length, 4);
    });
  });

  // ── IlluminatingUnveiler ──────────────────────────────────────────────────

  group('IlluminatingUnveiler', () {
    testWidgets('renders child without error', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: IlluminatingUnveiler(
            opacity: 0.5,
            duration: const Duration(milliseconds: 300),
            child: const Text('glow'),
          ),
        ),
      );
      expect(find.text('glow'), findsOneWidget);
    });
  });

  // ── Blender ───────────────────────────────────────────────────────────────

  group('Blender', () {
    testWidgets('renders child with blend mode', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Blender(
            blendMode: BlendMode.multiply,
            child: const SizedBox(width: 50, height: 50),
          ),
        ),
      );
      expect(find.byType(Blender), findsOneWidget);
    });

    testWidgets('updates render object on rebuild', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Blender(
            blendMode: BlendMode.multiply,
            opacity: 0.5,
            child: SizedBox(width: 50, height: 50),
          ),
        ),
      );
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Blender(
            blendMode: BlendMode.screen,
            opacity: 0.8,
            child: SizedBox(width: 50, height: 50),
          ),
        ),
      );
      expect(find.byType(Blender), findsOneWidget);
    });
  });
}
