import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KeyInterceptor', () {
    group('arrowKeys static field', () {
      test('contains all four arrow keys', () {
        expect(
          KeyInterceptor.arrowKeys,
          containsAll([
            LogicalKeyboardKey.arrowLeft,
            LogicalKeyboardKey.arrowRight,
            LogicalKeyboardKey.arrowUp,
            LogicalKeyboardKey.arrowDown,
          ]),
        );
        expect(KeyInterceptor.arrowKeys.length, 4);
      });
    });

    group('functional tests', () {
      testWidgets('arrow key press calls onKey with correct key',
          (tester) async {
        final pressed = <LogicalKeyboardKey>[];

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: KeyInterceptor(
              keys: KeyInterceptor.arrowKeys,
              onKey: pressed.add,
              child: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
        expect(pressed, [LogicalKeyboardKey.arrowLeft]);
      });

      testWidgets('arrow key repeat calls onKey', (tester) async {
        final pressed = <LogicalKeyboardKey>[];

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: KeyInterceptor(
              keys: KeyInterceptor.arrowKeys,
              onKey: pressed.add,
              child: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
        expect(pressed.length, 2);
        expect(pressed, [
          LogicalKeyboardKey.arrowRight,
          LogicalKeyboardKey.arrowRight,
        ]);
      });

      testWidgets('non-intercepted key does not call onKey', (tester) async {
        final pressed = <LogicalKeyboardKey>[];

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: KeyInterceptor(
              keys: KeyInterceptor.arrowKeys,
              onKey: pressed.add,
              child: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
        expect(pressed, isEmpty);
      });

      testWidgets('KeyUpEvent does not call onKey', (tester) async {
        final pressed = <LogicalKeyboardKey>[];

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: KeyInterceptor(
              keys: KeyInterceptor.arrowKeys,
              onKey: pressed.add,
              child: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pump();

        // Press then release — only the down event should trigger onKey.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowUp);
        pressed.clear();

        await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowUp);
        expect(pressed, isEmpty);
      });

      testWidgets('custom key set works (WASD)', (tester) async {
        final wasdKeys = {
          LogicalKeyboardKey.keyW,
          LogicalKeyboardKey.keyA,
          LogicalKeyboardKey.keyS,
          LogicalKeyboardKey.keyD,
        };
        final pressed = <LogicalKeyboardKey>[];

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: KeyInterceptor(
              keys: wasdKeys,
              onKey: pressed.add,
              child: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
        expect(pressed, [LogicalKeyboardKey.keyW]);

        // Arrow key should be ignored since it is not in the custom set.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
        expect(pressed.length, 1);
      });

      testWidgets('multiple keys in set all work', (tester) async {
        final pressed = <LogicalKeyboardKey>[];

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: KeyInterceptor(
              keys: KeyInterceptor.arrowKeys,
              onKey: pressed.add,
              child: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowUp);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowUp);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);

        expect(pressed, [
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
          LogicalKeyboardKey.arrowUp,
          LogicalKeyboardKey.arrowDown,
        ]);
      });

      testWidgets('autofocus=false does not auto-request focus',
          (tester) async {
        final pressed = <LogicalKeyboardKey>[];

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: KeyInterceptor(
              keys: KeyInterceptor.arrowKeys,
              onKey: pressed.add,
              autofocus: false,
              child: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pump();

        // Without autofocus the widget does not have focus, so key events
        // should not reach the interceptor.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
        expect(pressed, isEmpty);
      });
    });
  });
}
