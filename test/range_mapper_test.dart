import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Shared tolerance for floating-point comparisons.
const _epsilon = 1e-10;

void main() {
  group('RangeMapper', () {
    for (final (desc, inMin, inMax, outMin, outMax, cases) in [
      (
        'simple 0-100 to 0-500',
        0.0,
        100.0,
        0.0,
        500.0,
        [(0.0, 0.0), (50.0, 250.0), (100.0, 500.0)],
      ),
      (
        'flipped output range',
        -10.0,
        110.0,
        600.0,
        0.0,
        [(-10.0, 600.0), (110.0, 0.0), (50.0, 300.0)],
      ),
      (
        'offset ranges not starting at zero',
        200.0,
        300.0,
        50.0,
        150.0,
        [(200.0, 50.0), (250.0, 100.0), (300.0, 150.0)],
      ),
      (
        'identity mapping',
        0.0,
        100.0,
        0.0,
        100.0,
        [(42.0, 42.0)],
      ),
      (
        'negative ranges',
        -100.0,
        -50.0,
        -200.0,
        -100.0,
        [(-100.0, -200.0), (-75.0, -150.0), (-50.0, -100.0)],
      ),
    ]) {
      test('maps $desc', () {
        final mapper = RangeMapper(
          inputMin: inMin,
          inputMax: inMax,
          outputMin: outMin,
          outputMax: outMax,
        );
        for (final (input, expected) in cases) {
          expect(mapper.map(input), closeTo(expected, _epsilon),
              reason: 'map($input)');
        }
      });
    }

    test('invert reverses the mapping', () {
      final mapper = RangeMapper(
        inputMin: 0,
        inputMax: 100,
        outputMin: 0,
        outputMax: 500,
      );
      expect(mapper.invert(250), 50);
      expect(mapper.invert(0), 0);
      expect(mapper.invert(500), 100);
    });

    test('invert reverses flipped mapping', () {
      final mapper = RangeMapper(
        inputMin: -10,
        inputMax: 110,
        outputMin: 600,
        outputMax: 0,
      );
      expect(mapper.invert(600), -10);
      expect(mapper.invert(0), 110);
      expect(mapper.invert(300), 50);
    });

    test('extrapolates values outside input range', () {
      final mapper = RangeMapper(
        inputMin: 0,
        inputMax: 100,
        outputMin: 0,
        outputMax: 500,
      );
      expect(mapper.map(-20), -100);
      expect(mapper.map(120), 600);
    });

    test('throws on zero-width input range', () {
      expect(
        () => RangeMapper(
          inputMin: 5,
          inputMax: 5,
          outputMin: 0,
          outputMax: 100,
        ),
        throwsArgumentError,
      );
    });

    test('throws on zero-width output range', () {
      expect(
        () => RangeMapper(
          inputMin: 0,
          inputMax: 100,
          outputMin: 5,
          outputMax: 5,
        ),
        throwsArgumentError,
      );
    });

    for (final (desc, inMin, inMax, outMin, outMax, values) in [
      (
        'standard range',
        -50.0,
        200.0,
        10.0,
        500.0,
        [-50.0, 0.0, 75.0, 200.0, 125.5],
      ),
      (
        'flipped range',
        0.0,
        100.0,
        600.0,
        0.0,
        [0.0, 25.0, 50.0, 75.0, 100.0],
      ),
    ]) {
      test('round-trip invert(map(x)) returns x ($desc)', () {
        final mapper = RangeMapper(
          inputMin: inMin,
          inputMax: inMax,
          outputMin: outMin,
          outputMax: outMax,
        );
        for (final x in values) {
          expect(mapper.invert(mapper.map(x)), closeTo(x, _epsilon));
        }
      });
    }

    test('fractional screen-coordinate range (stocks pattern)', () {
      final mapper = RangeMapper(
        inputMin: 0,
        inputMax: 100,
        outputMin: 400 * 0.95,
        outputMax: 400 * 0.05,
      );
      expect(mapper.map(50), closeTo(200, 1));
      expect(mapper.map(0), closeTo(380, 1));
      expect(mapper.map(100), closeTo(20, 1));
    });

    test('sequential mapping produces consistent results', () {
      final mapper = RangeMapper(
        inputMin: 0,
        inputMax: 100,
        outputMin: 0,
        outputMax: 500,
      );
      for (var i = 0; i <= 100; i++) {
        final value = i.toDouble();
        expect(mapper.map(value), closeTo(value * 5, _epsilon));
      }
    });
  });
}
