import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ── roundToZero ───────────────────────────────────────────────────────────

  group('roundToZero', () {
    for (final (desc, input, expected) in [
      ('positive rounds down', 2.7, 2),
      ('negative rounds up', -2.7, -2),
      ('positive exact int', 3.0, 3),
      ('negative exact int', -3.0, -3),
      ('zero', 0.0, 0),
      ('small positive', 0.9, 0),
      ('small negative', -0.9, 0),
    ]) {
      test('$desc: $input → $expected', () {
        expect(input.roundToZero(), expected);
      });
    }
  });

  // ── equalsWithinTolerance ─────────────────────────────────────────────────

  group('equalsWithinTolerance', () {
    test('values within default tolerance are equal', () {
      expect(1.0000001.equalsWithinTolerance(1.0), isTrue);
    });

    test('values outside default tolerance are not equal', () {
      expect(1.01.equalsWithinTolerance(1.0), isFalse);
    });

    test('exact equality', () {
      expect(1.0.equalsWithinTolerance(1.0), isTrue);
    });

    test('custom tolerance', () {
      expect(1.05.equalsWithinTolerance(1.0, tolerance: 0.1), isTrue);
      expect(1.15.equalsWithinTolerance(1.0, tolerance: 0.1), isFalse);
    });

    test('zero tolerance requires exact match', () {
      expect(1.0.equalsWithinTolerance(1.0, tolerance: 0), isTrue);
      expect(
        (1.0 + 1e-15).equalsWithinTolerance(1.0, tolerance: 0),
        isFalse,
      );
    });

    test('negative values', () {
      expect((-1.0000001).equalsWithinTolerance(-1.0), isTrue);
    });
  });

  // ── bankersRound ──────────────────────────────────────────────────────────

  group('bankersRound', () {
    for (final (desc, input, expected) in [
      ('2.5 rounds to even (2)', 2.5, 2),
      ('3.5 rounds to even (4)', 3.5, 4),
      ('2.6 rounds up', 2.6, 3),
      ('2.4 rounds down', 2.4, 2),
      ('-2.5 rounds to even (-2)', -2.5, -2),
      ('-3.5 rounds to even (-4)', -3.5, -4),
      ('0.5 rounds to even (0)', 0.5, 0),
      ('1.5 rounds to even (2)', 1.5, 2),
      ('exact integer', 3.0, 3),
      ('negative exact', -3.0, -3),
      ('zero', 0.0, 0),
    ]) {
      test('$desc: $input → $expected', () {
        expect(input.bankersRound(), expected);
      });
    }

    test('NaN returns 0', () {
      expect(double.nan.bankersRound(), 0);
    });

    test('infinity throws ArgumentError', () {
      expect(() => double.infinity.bankersRound(), throwsArgumentError);
      expect(
        () => double.negativeInfinity.bankersRound(),
        throwsArgumentError,
      );
    });
  });

  // ── hasBit / hasBits ──────────────────────────────────────────────────────

  group('hasBit / hasBits', () {
    test('individual bit positions', () {
      const value = 0x05; // bits 0 and 2 set
      expect(value.hasBit(0), isTrue);
      expect(value.hasBit(1), isFalse);
      expect(value.hasBit(2), isTrue);
      expect(value.hasBit(3), isFalse);
    });

    test('hasBits checks all bits in mask', () {
      const value = 0x0F; // bits 0-3 set
      expect(value.hasBits(0x03), isTrue); // bits 0 and 1
      expect(value.hasBits(0x0F), isTrue); // all four
      expect(value.hasBits(0x1F), isFalse); // bit 4 not set
    });

    test('zero has no bits set', () {
      expect(0.hasBit(0), isFalse);
      expect(0.hasBits(0xFF), isFalse);
    });

    test('hasBits with zero mask is always true', () {
      expect(0.hasBits(0), isTrue);
      expect(42.hasBits(0), isTrue);
    });
  });
}
