import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── waveDistort ──────────────────────────────────────────────────────────

  group('waveDistort', () {
    test('zero amplitude returns original point', () {
      const p = Offset(10, 20);
      final result = waveDistort(p, amplitude: 0, frequency: 1);
      expect(result.dx, closeTo(p.dx, 1e-10));
      expect(result.dy, closeTo(p.dy, 1e-10));
    });

    test('zero frequency returns original point', () {
      const p = Offset(10, 20);
      final result = waveDistort(p, amplitude: 5, frequency: 0);
      // sin(0) = 0, so no displacement.
      expect(result.dx, closeTo(p.dx, 1e-10));
      expect(result.dy, closeTo(p.dy, 1e-10));
    });

    test('displacement is bounded by amplitude', () {
      const amplitude = 8.0;
      const frequency = 0.5;
      for (var i = 0; i < 100; i++) {
        final p = Offset(i * 3.7, i * 2.1);
        final r = waveDistort(p, amplitude: amplitude, frequency: frequency);
        expect((r.dx - p.dx).abs(), lessThanOrEqualTo(amplitude + 1e-10));
        expect((r.dy - p.dy).abs(), lessThanOrEqualTo(amplitude + 1e-10));
      }
    });

    test('applies sine wave to both axes', () {
      const p = Offset(0, pi / 2);
      final r = waveDistort(p, amplitude: 1, frequency: 1);
      // x' = 0 + 1 * sin(pi/2 * 1) = 1
      // y' = pi/2 + 1 * sin(0 * 1) = pi/2
      expect(r.dx, closeTo(1.0, 1e-10));
      expect(r.dy, closeTo(pi / 2, 1e-10));
    });

    test('origin with unit params', () {
      final r = waveDistort(Offset.zero, amplitude: 1, frequency: 1);
      expect(r.dx, closeTo(0, 1e-10));
      expect(r.dy, closeTo(0, 1e-10));
    });

    for (final (desc, point, amplitude, frequency) in [
      ('non-finite point', const Offset(double.nan, 0), 1.0, 1.0),
      ('non-finite amplitude', Offset.zero, double.infinity, 1.0),
      ('non-finite frequency', Offset.zero, 1.0, double.nan),
    ]) {
      test('rejects $desc', () {
        expect(
          () => waveDistort(point, amplitude: amplitude, frequency: frequency),
          throwsArgumentError,
        );
      });
    }
  });

  // ── twistDistort ─────────────────────────────────────────────────────────

  group('twistDistort', () {
    test('zero strength returns original point', () {
      const p = Offset(10, 20);
      final r = twistDistort(p, strength: 0);
      expect(r.dx, closeTo(p.dx, 1e-10));
      expect(r.dy, closeTo(p.dy, 1e-10));
    });

    test('point at centre is unchanged', () {
      const center = Offset(50, 50);
      final r = twistDistort(center, strength: 5, center: center);
      expect(r.dx, closeTo(center.dx, 1e-10));
      expect(r.dy, closeTo(center.dy, 1e-10));
    });

    test('preserves distance from centre', () {
      const center = Offset(100, 100);
      const p = Offset(130, 140);
      final r = twistDistort(p, strength: 0.01, center: center);
      final originalDist = (p - center).distance;
      final resultDist = (r - center).distance;
      expect(resultDist, closeTo(originalDist, 1e-10));
    });

    test('applies rotation proportional to distance', () {
      // Point 1 unit to the right of centre, strength = pi/2
      // => angle = 1 * pi/2 = 90 degrees
      const center = Offset(0, 0);
      const p = Offset(1, 0);
      final r = twistDistort(p, strength: pi / 2, center: center);
      // Rotated 90 degrees: (1, 0) -> (0, 1)
      expect(r.dx, closeTo(0, 1e-10));
      expect(r.dy, closeTo(1, 1e-10));
    });

    test('default centre is origin', () {
      const p = Offset(1, 0);
      final r = twistDistort(p, strength: pi);
      // angle = 1 * pi = 180 degrees, (1, 0) -> (-1, 0)
      expect(r.dx, closeTo(-1, 1e-10));
      expect(r.dy, closeTo(0, 1e-10));
    });

    for (final (desc, point, strength, center) in [
      ('non-finite point', const Offset(double.infinity, 0), 1.0, Offset.zero),
      ('non-finite strength', Offset.zero, double.nan, Offset.zero),
      ('non-finite centre', Offset.zero, 1.0, const Offset(0, double.infinity)),
    ]) {
      test('rejects $desc', () {
        expect(
          () => twistDistort(point, strength: strength, center: center),
          throwsArgumentError,
        );
      });
    }
  });

  // ── fishEyeDistort ───────────────────────────────────────────────────────

  group('fishEyeDistort', () {
    test('point very close to centre is unchanged', () {
      const center = Offset(100, 100);
      const p = Offset(100.5, 100);
      final r = fishEyeDistort(
        p,
        radius: 200,
        strength: 2,
        center: center,
      );
      expect(r.dx, closeTo(p.dx, 1e-10));
      expect(r.dy, closeTo(p.dy, 1e-10));
    });

    test('point at centre is unchanged', () {
      const center = Offset(50, 50);
      final r = fishEyeDistort(
        center,
        radius: 100,
        strength: 2,
        center: center,
      );
      expect(r.dx, closeTo(center.dx, 1e-10));
      expect(r.dy, closeTo(center.dy, 1e-10));
    });

    test('displaces point radially', () {
      const center = Offset(0, 0);
      const p = Offset(30, 0);
      final r = fishEyeDistort(
        p,
        radius: 100,
        strength: 2,
        center: center,
      );
      // Result should be along the same direction but different distance.
      expect(r.dy, closeTo(0, 1e-10));
      expect(r.dx, greaterThan(0));
      expect(r.dx, isNot(closeTo(30, 0.01)));
    });

    test('preserves direction from centre', () {
      const center = Offset(100, 100);
      const p = Offset(130, 140);
      final r = fishEyeDistort(
        p,
        radius: 200,
        strength: 2,
        center: center,
      );
      final origAngle = atan2(p.dy - center.dy, p.dx - center.dx);
      final resultAngle = atan2(r.dy - center.dy, r.dx - center.dx);
      expect(resultAngle, closeTo(origAngle, 1e-10));
    });

    test('default centre is origin', () {
      const p = Offset(50, 0);
      final r = fishEyeDistort(p, radius: 100, strength: 2);
      expect(r.dy, closeTo(0, 1e-10));
    });

    for (final (desc, call) in [
      ('zero strength', () => fishEyeDistort(Offset.zero, radius: 100, strength: 0)),
      ('negative strength', () => fishEyeDistort(Offset.zero, radius: 100, strength: -1)),
      ('non-finite point', () => fishEyeDistort(const Offset(double.nan, 0), radius: 100, strength: 2)),
      ('non-finite radius', () => fishEyeDistort(Offset.zero, radius: double.infinity, strength: 2)),
      ('non-finite strength', () => fishEyeDistort(Offset.zero, radius: 100, strength: double.nan)),
      ('non-finite centre', () => fishEyeDistort(Offset.zero, radius: 100, strength: 2, center: const Offset(double.infinity, 0))),
    ]) {
      test('rejects $desc', () {
        expect(call, throwsArgumentError);
      });
    }
  });
}
