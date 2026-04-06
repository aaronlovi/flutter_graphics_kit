import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

enum TestFlag with FlagEnum { read, write, execute }

enum Priority { low, medium, high }

void main() {
  // ── FlagEnum ──────────────────────────────────────────────────────────────

  group('FlagEnum', () {
    test('mask is power of two based on index', () {
      expect(TestFlag.read.mask, 1); // 1 << 0
      expect(TestFlag.write.mask, 2); // 1 << 1
      expect(TestFlag.execute.mask, 4); // 1 << 2
    });
  });

  // ── EnumComparisonExtensions ──────────────────────────────────────────────

  group('EnumComparisonExtensions', () {
    test('less than', () {
      expect(Priority.low < Priority.high, isTrue);
      expect(Priority.high < Priority.low, isFalse);
      expect(Priority.low < Priority.low, isFalse);
    });

    test('greater than', () {
      expect(Priority.high > Priority.low, isTrue);
      expect(Priority.low > Priority.high, isFalse);
    });

    test('less than or equal', () {
      expect(Priority.low <= Priority.low, isTrue);
      expect(Priority.low <= Priority.high, isTrue);
      expect(Priority.high <= Priority.low, isFalse);
    });

    test('greater than or equal', () {
      expect(Priority.high >= Priority.high, isTrue);
      expect(Priority.high >= Priority.low, isTrue);
      expect(Priority.low >= Priority.high, isFalse);
    });
  });

  // ── IntFlagExtensions ─────────────────────────────────────────────────────

  group('IntFlagExtensions', () {
    test('hasFlag checks individual flags', () {
      final flags = TestFlag.read.mask | TestFlag.execute.mask; // 5
      expect(flags.hasFlag(TestFlag.read), isTrue);
      expect(flags.hasFlag(TestFlag.write), isFalse);
      expect(flags.hasFlag(TestFlag.execute), isTrue);
    });

    test('hasFlags returns matching flags', () {
      final flags = TestFlag.read.mask | TestFlag.write.mask; // 3
      final matches = flags.hasFlags(TestFlag.values).toList();
      expect(matches, [TestFlag.read, TestFlag.write]);
    });

    test('zero has no flags', () {
      expect(0.hasFlag(TestFlag.read), isFalse);
      expect(0.hasFlags(TestFlag.values).toList(), isEmpty);
    });
  });

  // ── FlagIterableExtensions ────────────────────────────────────────────────

  group('FlagIterableExtensions', () {
    test('mask combines all flags', () {
      expect([TestFlag.read, TestFlag.write].mask, 3);
      expect(TestFlag.values.mask, 7);
    });

    test('empty iterable produces zero mask', () {
      expect(<TestFlag>[].mask, 0);
    });

    test('single flag produces its mask', () {
      expect([TestFlag.execute].mask, 4);
    });

    test('duplicate flags produce same mask', () {
      expect([TestFlag.read, TestFlag.read].mask, 1);
    });
  });
}
