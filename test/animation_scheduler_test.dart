import 'dart:async' show unawaited;

import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps frames in small increments to let the scheduler's async run() loop
/// advance through segments.
Future<void> pumpUntilSettled(
  WidgetTester tester, {
  Duration step = const Duration(milliseconds: 50),
  int steps = 10,
}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(step);
  }
}

/// Creates a scheduler with [names.length] segments, each of [duration],
/// and records lifecycle events as `"$name-start"` / `"$name-finish"` into
/// [events].
AnimationScheduler buildTrackedScheduler(
  WidgetTester tester, {
  required List<String> names,
  required List<String> events,
  Duration duration = const Duration(milliseconds: 100),
  Clock? clock,
}) {
  final scheduler = AnimationScheduler(tester, clock: clock);
  for (final name in names) {
    final segment = scheduler.addSegment(duration, name);
    segment.addOnStart(() => events.add('$name-start'));
    segment.addOnFinish(() => events.add('$name-finish'));
  }
  return scheduler;
}

/// Returns the expected event list for segments playing in order.
List<String> expectedEvents(List<String> names) =>
    [for (final n in names) ...['$n-start', '$n-finish']];

void main() {
  // ── AnimationSegment ──────────────────────────────────────────────────────

  group('AnimationSegment', () {
    testWidgets('exposes name and duration', (tester) async {
      final segment = AnimationSegment(
        'fade',
        const Duration(milliseconds: 300),
        tester,
      );
      expect(segment.name, 'fade');
      expect(segment.duration, const Duration(milliseconds: 300));
      expect(segment.isDisposed, isFalse);
      segment.dispose();
      expect(segment.isDisposed, isTrue);
    });

    testWidgets('dispose is idempotent', (tester) async {
      final segment = AnimationSegment(
        'test',
        const Duration(milliseconds: 100),
        tester,
      );
      segment.dispose();
      segment.dispose(); // should not throw
      expect(segment.isDisposed, isTrue);
    });

    testWidgets('flush fires start and finish callbacks exactly once',
        (tester) async {
      final segment = AnimationSegment(
        'test',
        const Duration(milliseconds: 100),
        tester,
      );
      var startCount = 0;
      var finishCount = 0;
      segment.addOnStart(() => startCount++);
      segment.addOnFinish(() => finishCount++);

      segment.flush();

      expect(startCount, 1);
      expect(finishCount, 1);
      expect(segment.isDisposed, isTrue);
    });

    testWidgets('flush on disposed segment is a no-op', (tester) async {
      final segment = AnimationSegment(
        'test',
        const Duration(milliseconds: 100),
        tester,
      );
      var callbackCount = 0;
      segment.addOnStart(() => callbackCount++);
      segment.addOnFinish(() => callbackCount++);

      segment.dispose();
      segment.flush(); // should not throw or fire callbacks

      expect(callbackCount, 0);
    });

    testWidgets('multiple callbacks fire in registration order',
        (tester) async {
      final segment = AnimationSegment(
        'test',
        const Duration(milliseconds: 100),
        tester,
      );
      final events = <String>[];
      segment.addOnStart(() => events.add('start-1'));
      segment.addOnStart(() => events.add('start-2'));
      segment.addOnFinish(() => events.add('finish-1'));
      segment.addOnFinish(() => events.add('finish-2'));

      segment.flush();

      expect(events, ['start-1', 'start-2', 'finish-1', 'finish-2']);
    });

    testWidgets('dispose does not fire callbacks', (tester) async {
      final segment = AnimationSegment(
        'test',
        const Duration(milliseconds: 100),
        tester,
      );
      var called = false;
      segment.addOnStart(() => called = true);
      segment.addOnFinish(() => called = true);

      segment.dispose();

      expect(called, isFalse);
    });

    for (final (desc, name, duration) in [
      ('zero duration', 'ok', Duration.zero),
      ('large duration', 'ok', const Duration(hours: 1)),
    ]) {
      testWidgets('accepts $desc', (tester) async {
        final segment = AnimationSegment(name, duration, tester);
        expect(segment.duration, duration);
        segment.dispose();
      });
    }

    testWidgets('toString includes name and duration', (tester) async {
      final segment = AnimationSegment(
        'slide',
        const Duration(milliseconds: 250),
        tester,
      );
      expect(segment.toString(), 'AnimationSegment("slide", 250ms)');
      segment.dispose();
    });
  });

  // ── AnimationScheduler — segment management ───────────────────────────────

  group('AnimationScheduler', () {
    group('segment management', () {
      testWidgets('addSegment creates segments with correct totalDuration',
          (tester) async {
        final scheduler = AnimationScheduler(tester);

        final s1 = scheduler.addSegment(
          const Duration(milliseconds: 100),
          'first',
        );
        final s2 = scheduler.addSegment(
          const Duration(milliseconds: 200),
          'second',
        );

        expect(s1.name, 'first');
        expect(s2.name, 'second');
        expect(
          scheduler.totalDuration,
          const Duration(milliseconds: 300),
        );
        scheduler.dispose();
      });

      testWidgets('getSegment returns segment by name', (tester) async {
        final scheduler = AnimationScheduler(tester);

        scheduler.addSegment(const Duration(milliseconds: 100), 'alpha');
        scheduler.addSegment(const Duration(milliseconds: 200), 'beta');

        expect(scheduler.getSegment('alpha')?.name, 'alpha');
        expect(scheduler.getSegment('beta')?.name, 'beta');
        expect(scheduler.getSegment('gamma'), isNull);
        scheduler.dispose();
      });

      testWidgets('getSegment returns last match when duplicates exist',
          (tester) async {
        final scheduler = AnimationScheduler(tester);

        scheduler.addSegment(const Duration(milliseconds: 100), 'dup');
        final s2 = scheduler.addSegment(
          const Duration(milliseconds: 200),
          'dup',
        );

        expect(identical(scheduler.getSegment('dup'), s2), isTrue);
        scheduler.dispose();
      });

      testWidgets('addSegment with alwaysCreateNew=false reuses existing',
          (tester) async {
        final scheduler = AnimationScheduler(tester);

        final s1 = scheduler.addSegment(
          const Duration(milliseconds: 100),
          'reuse',
        );
        final s2 = scheduler.addSegment(
          const Duration(milliseconds: 200),
          'reuse',
          alwaysCreateNew: false,
        );

        expect(identical(s1, s2), isTrue);
        expect(scheduler.totalDuration, const Duration(milliseconds: 100));
        scheduler.dispose();
      });

      testWidgets('addSegment with alwaysCreateNew=true creates duplicate',
          (tester) async {
        final scheduler = AnimationScheduler(tester);

        final s1 = scheduler.addSegment(
          const Duration(milliseconds: 100),
          'dup',
        );
        final s2 = scheduler.addSegment(
          const Duration(milliseconds: 200),
          'dup',
        );

        expect(identical(s1, s2), isFalse);
        expect(scheduler.totalDuration, const Duration(milliseconds: 300));
        scheduler.dispose();
      });

      for (final (desc, getter) in <(String, AnimationSegment Function(AnimationScheduler))>[
        ('nextSegment', (s) => s.nextSegment),
        ('lastSegment', (s) => s.lastSegment),
      ]) {
        testWidgets('$desc creates default if empty', (tester) async {
          final scheduler = AnimationScheduler(tester);

          final segment = getter(scheduler);
          expect(segment.name, 'default');
          expect(segment.duration, Duration.zero);
          scheduler.dispose();
        });
      }

      testWidgets('schedule fires callback only with last segment',
          (tester) async {
        final scheduler = AnimationScheduler(tester);
        final events = <String>[];

        final a = scheduler.addSegment(
          const Duration(milliseconds: 100),
          'a',
        );
        a.addOnFinish(() => events.add('a-finish'));

        scheduler.addSegment(const Duration(milliseconds: 100), 'b');
        scheduler.schedule(() => events.add('scheduled'));

        scheduler.flush();

        // 'scheduled' should fire with b's finish, after a-finish
        final scheduledIdx = events.indexOf('scheduled');
        final aFinishIdx = events.indexOf('a-finish');
        expect(scheduledIdx, greaterThan(aFinishIdx));
      });

      testWidgets('totalDuration is zero after flush', (tester) async {
        final scheduler = AnimationScheduler(tester);
        scheduler.addSegment(const Duration(milliseconds: 100), 'a');
        scheduler.addSegment(const Duration(milliseconds: 200), 'b');

        scheduler.flush();

        expect(scheduler.totalDuration, Duration.zero);
      });

      testWidgets('totalDuration is zero after all segments run',
          (tester) async {
        final scheduler = AnimationScheduler(tester);
        scheduler.addSegment(Duration.zero, 'a');

        await scheduler.run();

        expect(scheduler.totalDuration, Duration.zero);
        scheduler.dispose();
      });
    });

    // ── run ───────────────────────────────────────────────────────────────────

    group('run', () {
      for (final names in [
        ['first', 'second'],
        ['a', 'b', 'c'],
      ]) {
        testWidgets('plays ${names.length} segments sequentially',
            (tester) async {
          final events = <String>[];
          final scheduler = buildTrackedScheduler(
            tester,
            names: names,
            events: events,
            duration: const Duration(milliseconds: 50),
          );

          unawaited(scheduler.run());
          await pumpUntilSettled(tester);

          expect(events, expectedEvents(names));
        });
      }

      testWidgets('zero-duration segments fire callbacks immediately',
          (tester) async {
        final events = <String>[];
        final scheduler = buildTrackedScheduler(
          tester,
          names: ['instant'],
          events: events,
          duration: Duration.zero,
        );

        await scheduler.run();

        expect(events, expectedEvents(['instant']));
      });

      testWidgets('animation value progresses from 0 to 1', (tester) async {
        final scheduler = AnimationScheduler(tester);
        final values = <double>[];

        final s = scheduler.addSegment(
          const Duration(milliseconds: 200),
          'progress',
        );
        s.animation.addListener(() => values.add(s.animation.value));

        unawaited(scheduler.run());
        await pumpUntilSettled(tester);

        expect(values, isNotEmpty);
        expect(values.last, 1.0);
      });

      testWidgets('completes immediately on empty scheduler', (tester) async {
        final scheduler = AnimationScheduler(tester);

        await scheduler.run(); // should not hang

        scheduler.dispose();
      });
    });

    // ── flush ─────────────────────────────────────────────────────────────────

    group('flush', () {
      testWidgets('fires all callbacks instantly', (tester) async {
        final events = <String>[];
        final scheduler = buildTrackedScheduler(
          tester,
          names: ['first', 'second'],
          events: events,
          duration: const Duration(milliseconds: 500),
        );

        scheduler.flush();

        expect(events, expectedEvents(['first', 'second']));
      });

      testWidgets('on empty scheduler is a no-op', (tester) async {
        final scheduler = AnimationScheduler(tester);

        scheduler.flush(); // should not throw

        scheduler.dispose();
      });
    });

    // ── dispose ───────────────────────────────────────────────────────────────

    group('dispose', () {
      testWidgets('cleans up all segments', (tester) async {
        final scheduler = AnimationScheduler(tester);

        final s1 = scheduler.addSegment(
          const Duration(milliseconds: 100),
          'a',
        );
        final s2 = scheduler.addSegment(
          const Duration(milliseconds: 100),
          'b',
        );

        scheduler.dispose();

        expect(scheduler.isDisposed, isTrue);
        expect(s1.isDisposed, isTrue);
        expect(s2.isDisposed, isTrue);
      });

      testWidgets('does not fire callbacks', (tester) async {
        final events = <String>[];
        final scheduler = buildTrackedScheduler(
          tester,
          names: ['a', 'b'],
          events: events,
        );

        scheduler.dispose();

        expect(events, isEmpty);
      });

      testWidgets('is idempotent', (tester) async {
        final scheduler = AnimationScheduler(tester);
        scheduler.addSegment(const Duration(milliseconds: 100), 'a');

        scheduler.dispose();
        scheduler.dispose(); // should not throw
        expect(scheduler.isDisposed, isTrue);
      });
    });

    // ── interrupting a running animation ──────────────────────────────────────

    for (final (desc, action, expectedFinal) in <(String, void Function(AnimationScheduler), List<String>)>[
      (
        'flush fires all remaining callbacks',
        (AnimationScheduler s) => s.flush(),
        expectedEvents(['first', 'second']),
      ),
      (
        'dispose does not fire remaining callbacks',
        (AnimationScheduler s) => s.dispose(),
        ['first-start'],
      ),
    ]) {
      testWidgets('interrupting a running animation: $desc',
          (tester) async {
        final events = <String>[];
        final scheduler = buildTrackedScheduler(
          tester,
          names: ['first', 'second'],
          events: events,
          duration: const Duration(milliseconds: 500),
        );

        unawaited(scheduler.run());
        await tester.pump(const Duration(milliseconds: 100));
        expect(events, ['first-start']);

        action(scheduler);
        await tester.pump();

        expect(events, expectedFinal);
      });
    }

    // ── pause / resume ─────────────────────────────────────────────────────────

    group('pause / resume', () {
      testWidgets('pause stops the current segment', (tester) async {
        final events = <String>[];
        final scheduler = buildTrackedScheduler(
          tester,
          names: ['a', 'b'],
          events: events,
          duration: const Duration(milliseconds: 500),
        );

        unawaited(scheduler.run());
        await tester.pump(const Duration(milliseconds: 100));
        expect(events, ['a-start']);

        scheduler.pause();
        expect(scheduler.isPaused, isTrue);

        final valueAtPause = scheduler.currentSegment!.value;
        await tester.pump(const Duration(milliseconds: 200));

        // Value should not have changed while paused
        expect(scheduler.currentSegment!.value, valueAtPause);

        scheduler.dispose();
        await tester.pump();
      });

      testWidgets('resume continues from paused position', (tester) async {
        final events = <String>[];
        final scheduler = buildTrackedScheduler(
          tester,
          names: ['a', 'b'],
          events: events,
          duration: const Duration(milliseconds: 500),
        );

        unawaited(scheduler.run());
        // Pump several frames to advance the animation partway
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        scheduler.pause();
        // Pump to let TickerCanceled be caught and completer be created
        await tester.pump();

        final valueAtPause = scheduler.currentSegment!.value;
        expect(valueAtPause, greaterThan(0));
        expect(valueAtPause, lessThan(1));

        scheduler.resume();
        expect(scheduler.isPaused, isFalse);

        // Pump to let the completer resolve, then settle both segments
        await pumpUntilSettled(tester, steps: 30);

        expect(events, expectedEvents(['a', 'b']));
      });

      testWidgets('scrub while paused updates animation value',
          (tester) async {
        final scheduler = AnimationScheduler(tester);
        final values = <double>[];

        final s = scheduler.addSegment(
          const Duration(milliseconds: 500),
          'scrub',
        );
        s.animation.addListener(() => values.add(s.animation.value));

        unawaited(scheduler.run());
        await tester.pump(const Duration(milliseconds: 100));
        scheduler.pause();

        values.clear();
        scheduler.currentSegment!.value = 0.75;

        expect(values, contains(0.75));

        scheduler.dispose();
        await tester.pump();
      });

      testWidgets('pause then flush completes all segments', (tester) async {
        final events = <String>[];
        final scheduler = buildTrackedScheduler(
          tester,
          names: ['a', 'b'],
          events: events,
          duration: const Duration(milliseconds: 500),
        );

        unawaited(scheduler.run());
        await tester.pump(const Duration(milliseconds: 100));
        scheduler.pause();
        scheduler.flush();
        await tester.pump();

        expect(events, expectedEvents(['a', 'b']));
      });

      testWidgets('pause then dispose cancels without callbacks',
          (tester) async {
        final events = <String>[];
        final scheduler = buildTrackedScheduler(
          tester,
          names: ['a', 'b'],
          events: events,
          duration: const Duration(milliseconds: 500),
        );

        unawaited(scheduler.run());
        await tester.pump(const Duration(milliseconds: 100));
        expect(events, ['a-start']);

        scheduler.pause();
        scheduler.dispose();
        await tester.pump();

        // Only a-start fired — no finish callbacks from dispose
        expect(events, ['a-start']);
      });

      testWidgets('pause on non-running scheduler is a no-op',
          (tester) async {
        final scheduler = AnimationScheduler(tester);
        scheduler.pause(); // should not throw
        expect(scheduler.isPaused, isFalse);
        scheduler.dispose();
      });

      testWidgets('resume on non-paused scheduler is a no-op',
          (tester) async {
        final scheduler = AnimationScheduler(tester);
        scheduler.resume(); // should not throw
        expect(scheduler.isPaused, isFalse);
        scheduler.dispose();
      });

      testWidgets('currentSegment is null when not running', (tester) async {
        final scheduler = AnimationScheduler(tester);
        expect(scheduler.currentSegment, isNull);

        scheduler.addSegment(Duration.zero, 'a');
        await scheduler.run();

        // After run completes, currentSegment is null
        expect(scheduler.currentSegment, isNull);
        scheduler.dispose();
      });

      testWidgets('currentSegment returns active segment during run',
          (tester) async {
        final scheduler = AnimationScheduler(tester);
        scheduler.addSegment(
          const Duration(milliseconds: 500),
          'active',
        );

        unawaited(scheduler.run());
        await tester.pump(const Duration(milliseconds: 100));

        expect(scheduler.currentSegment, isNotNull);
        expect(scheduler.currentSegment!.name, 'active');

        scheduler.dispose();
        await tester.pump();
      });

      testWidgets('value setter clamps to 0-1 range', (tester) async {
        final scheduler = AnimationScheduler(tester);
        final s = scheduler.addSegment(
          const Duration(milliseconds: 500),
          'clamp',
        );

        unawaited(scheduler.run());
        await tester.pump(const Duration(milliseconds: 50));
        scheduler.pause();

        scheduler.currentSegment!.value = -0.5;
        expect(s.value, 0.0);

        scheduler.currentSegment!.value = 1.5;
        expect(s.value, 1.0);

        scheduler.dispose();
        await tester.pump();
      });
    });

    // ── lag compensation ──────────────────────────────────────────────────────

    group('lag compensation', () {
      testWidgets('isSilent is false when no lag', (tester) async {
        final now = DateTime(2024);
        final scheduler = AnimationScheduler(tester, clock: () => now);

        expect(scheduler.isSilent, isFalse);

        scheduler.addSegment(Duration.zero, 'init');
        await scheduler.run();

        expect(scheduler.isSilent, isFalse);
        scheduler.dispose();
      });

      testWidgets('clock is called during run', (tester) async {
        var callCount = 0;
        final now = DateTime(2024);
        final scheduler = AnimationScheduler(tester, clock: () {
          callCount++;
          return now;
        });

        scheduler.addSegment(Duration.zero, 'test');
        await scheduler.run();

        expect(callCount, greaterThan(0));
        scheduler.dispose();
      });
    });
  });
}
