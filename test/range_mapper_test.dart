import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  group('RangeMapper', () {
    test('maps input range to output range', () {
      final mapper = RangeMapper(
        inputMin: 0,
        inputMax: 100,
        outputMin: 0,
        outputMax: 500,
      );
      expect(mapper.map(0), 0);
      expect(mapper.map(50), 250);
      expect(mapper.map(100), 500);
    });

    test('supports flipped output range', () {
      final mapper = RangeMapper(
        inputMin: -10,
        inputMax: 110,
        outputMin: 600,
        outputMax: 0,
      );
      expect(mapper.map(-10), 600);
      expect(mapper.map(110), 0);
      expect(mapper.map(50), 300);
    });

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

    test('handles offset ranges not starting at zero', () {
      final mapper = RangeMapper(
        inputMin: 200,
        inputMax: 300,
        outputMin: 50,
        outputMax: 150,
      );
      expect(mapper.map(200), 50);
      expect(mapper.map(250), 100);
      expect(mapper.map(300), 150);
    });

    test('identity mapping returns input unchanged', () {
      final mapper = RangeMapper(
        inputMin: 0,
        inputMax: 100,
        outputMin: 0,
        outputMax: 100,
      );
      expect(mapper.map(42), 42);
    });

    test('handles negative ranges', () {
      final mapper = RangeMapper(
        inputMin: -100,
        inputMax: -50,
        outputMin: -200,
        outputMax: -100,
      );
      expect(mapper.map(-100), -200);
      expect(mapper.map(-75), -150);
      expect(mapper.map(-50), -100);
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

    test('round-trip: invert(map(x)) returns x', () {
      final mapper = RangeMapper(
        inputMin: -50,
        inputMax: 200,
        outputMin: 10,
        outputMax: 500,
      );
      for (final x in [-50.0, 0.0, 75.0, 200.0, 125.5]) {
        expect(mapper.invert(mapper.map(x)), closeTo(x, 1e-10));
      }
    });

    test('fractional screen-coordinate range (stocks pattern)', () {
      // Mimics stocks demo: map data 0-100 to screen with padding fractions
      final mapper = RangeMapper(
        inputMin: 0,
        inputMax: 100,
        outputMin: 400 * 0.95, // bottom (high y = low data)
        outputMax: 400 * 0.05, // top (low y = high data)
      );
      // Midpoint data (50) should map to screen midpoint
      expect(mapper.map(50), closeTo(200, 1));
      // Min data (0) should map to bottom
      expect(mapper.map(0), closeTo(380, 1));
      // Max data (100) should map to top
      expect(mapper.map(100), closeTo(20, 1));
    });

    test('sequential mapping produces consistent results', () {
      final mapper = RangeMapper(
        inputMin: 0,
        inputMax: 100,
        outputMin: 0,
        outputMax: 500,
      );
      // Map many values in sequence (animation pattern)
      for (var i = 0; i <= 100; i++) {
        final value = i.toDouble();
        final mapped = mapper.map(value);
        expect(mapped, closeTo(value * 5, 1e-10));
      }
    });

    test('round-trip with flipped range', () {
      final mapper = RangeMapper(
        inputMin: 0,
        inputMax: 100,
        outputMin: 600,
        outputMax: 0,
      );
      for (final x in [0.0, 25.0, 50.0, 75.0, 100.0]) {
        expect(mapper.invert(mapper.map(x)), closeTo(x, 1e-10));
      }
    });
  });
}
