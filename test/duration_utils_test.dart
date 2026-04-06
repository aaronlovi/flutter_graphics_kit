import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ── DurationExtensions ────────────────────────────────────────────────────

  group('Duration / Duration', () {
    test('equal durations produce 1.0', () {
      const d = Duration(seconds: 5);
      expect(d / d, 1.0);
    });

    test('double produces 2.0', () {
      const short = Duration(seconds: 2);
      const long = Duration(seconds: 4);
      expect(long / short, 2.0);
    });

    test('half produces 0.5', () {
      const short = Duration(seconds: 1);
      const long = Duration(seconds: 2);
      expect(short / long, 0.5);
    });

    test('division by zero produces infinity', () {
      expect(
        const Duration(seconds: 1) / Duration.zero,
        double.infinity,
      );
    });
  });

  group('inDoubleSeconds', () {
    test('converts milliseconds to seconds', () {
      expect(const Duration(milliseconds: 1500).inDoubleSeconds, 1.5);
      expect(const Duration(seconds: 3).inDoubleSeconds, 3.0);
      expect(Duration.zero.inDoubleSeconds, 0.0);
    });
  });

  group('humanize', () {
    for (final (desc, duration, expected) in [
      ('minutes only', const Duration(minutes: 5), '5 min'),
      ('minutes and seconds', const Duration(minutes: 5, seconds: 30), '5:30 min'),
      ('seconds only', const Duration(seconds: 45), '45 sec'),
      ('hours', const Duration(hours: 2), '2 hours'),
      ('1 hour', const Duration(hours: 1), '1 hour'),
      ('days', const Duration(days: 3), '3 days'),
      ('1 day', const Duration(days: 1), '1 day'),
      ('zero duration', Duration.zero, '0 sec'),
      (
        'complex',
        const Duration(days: 2, hours: 3, minutes: 15, seconds: 30),
        '2 days 3 hours 15 min 30 sec',
      ),
    ]) {
      test('$desc: $expected', () {
        expect(duration.humanize(), expected);
      });
    }
  });

  // ── DurationIterableExtensions ────────────────────────────────────────────

  group('DurationIterableExtensions', () {
    final durations = [
      const Duration(seconds: 3),
      const Duration(seconds: 1),
      const Duration(seconds: 5),
      const Duration(seconds: 2),
    ];

    test('min returns shortest', () {
      expect(durations.min, const Duration(seconds: 1));
    });

    test('max returns longest', () {
      expect(durations.max, const Duration(seconds: 5));
    });

    test('range returns max - min', () {
      expect(durations.range, const Duration(seconds: 4));
    });

    test('sum returns total', () {
      expect(durations.sum, const Duration(seconds: 11));
    });

    test('single element', () {
      final single = [const Duration(seconds: 7)];
      expect(single.min, const Duration(seconds: 7));
      expect(single.max, const Duration(seconds: 7));
      expect(single.range, Duration.zero);
      expect(single.sum, const Duration(seconds: 7));
    });
  });

  // ── Top-level functions ───────────────────────────────────────────────────

  group('minDuration / maxDuration', () {
    test('minDuration returns shorter', () {
      expect(
        minDuration(
          const Duration(seconds: 3),
          const Duration(seconds: 5),
        ),
        const Duration(seconds: 3),
      );
    });

    test('maxDuration returns longer', () {
      expect(
        maxDuration(
          const Duration(seconds: 3),
          const Duration(seconds: 5),
        ),
        const Duration(seconds: 5),
      );
    });

    test('equal durations return either', () {
      const d = Duration(seconds: 4);
      expect(minDuration(d, d), d);
      expect(maxDuration(d, d), d);
    });
  });
}
