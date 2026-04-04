import 'dart:math';

import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ---------------------------------------------------------------------------
  // All surfaces return finite values for typical inputs
  // ---------------------------------------------------------------------------

  group('evaluateSurface returns finite values for typical inputs', () {
    const typicalPoints = [
      (0.0, 0.0),
      (1.0, 1.0),
      (-1.0, -1.0),
      (3.0, -2.0),
      (-4.5, 4.5),
      (0.1, 0.1),
    ];

    for (final type in SurfaceType.values) {
      test('${type.label} returns finite for all typical points', () {
        final rng = Random(42);
        for (final (x, z) in typicalPoints) {
          final y = evaluateSurface(type, x, z, rng: rng);
          expect(y.isFinite, isTrue,
              reason: '${type.label} at ($x, $z) returned $y');
        }
      });
    }
  });

  // ---------------------------------------------------------------------------
  // Known values at origin
  // ---------------------------------------------------------------------------

  group('known values at origin (0, 0)', () {
    final cases = [
      ('splash', SurfaceType.splash, 0.25), // 0.25 * cos(0) = 0.25
      ('mounds', SurfaceType.mounds, 0.5), // 0.25 * (cos(0) + cos(0)) = 0.5
      ('bowl', SurfaceType.bowl, -5.0), // 0.2 * 0 - 5 = -5
      ('saddle', SurfaceType.saddle, 0.0), // (0 - 0) / 10 = 0
      ('monkeySaddle', SurfaceType.monkeySaddle, 0.0), // all terms zero
      ('hillAndHole', SurfaceType.hillAndHole, 0.0), // -5 * 0 / 1 = 0
      ('canyons', SurfaceType.canyons, 0.0), // sin(0) * 0 = 0
      ('volcano', SurfaceType.volcano, -0.9), // -|0 - 9| / 10 = -0.9
    ];

    for (final (name, type, expected) in cases) {
      test('$name at origin = $expected', () {
        final y = evaluateSurface(type, 0, 0);
        expect(y, closeTo(expected, 1e-10));
      });
    }
  });

  // ---------------------------------------------------------------------------
  // Pit at origin
  // ---------------------------------------------------------------------------

  test('pit at origin', () {
    // -3 + 0/10 + sin(0) * 0.5 = -3
    final y = evaluateSurface(SurfaceType.pit, 0, 0);
    expect(y, closeTo(-3.0, 1e-10));
  });

  // ---------------------------------------------------------------------------
  // Cone at origin
  // ---------------------------------------------------------------------------

  test('cone at origin is peak', () {
    // 2 * (2 - 0) = 4
    final y = evaluateSurface(SurfaceType.cone, 0, 0);
    expect(y, closeTo(4.0, 1e-10));
  });

  test('cone is clamped at floor', () {
    // 2 * (2 - sqrt(100)) = 2 * (2 - 10) = -16, clamped to -2
    final y = evaluateSurface(SurfaceType.cone, 6, 8);
    expect(y, closeTo(-2.0, 1e-10));
  });

  // ---------------------------------------------------------------------------
  // Hemisphere
  // ---------------------------------------------------------------------------

  group('hemisphere', () {
    const radiusSq = 16.0; // radius = 4

    test('returns 0 outside radius', () {
      final y = evaluateSurface(
        SurfaceType.hemisphere, 5, 0,
        sphereRadiusSquared: radiusSq,
      );
      expect(y, 0.0);
    });

    test('returns 0 exactly at radius', () {
      // x=4, z=0 => d=16 >= 16 => 0
      final y = evaluateSurface(
        SurfaceType.hemisphere, 4, 0,
        sphereRadiusSquared: radiusSq,
      );
      expect(y, 0.0);
    });

    test('returns sqrt(radiusSq) at origin', () {
      final y = evaluateSurface(
        SurfaceType.hemisphere, 0, 0,
        sphereRadiusSquared: radiusSq,
      );
      expect(y, closeTo(4.0, 1e-10));
    });

    test('returns correct value inside radius', () {
      // x=2, z=0 => d=4 => sqrt(16-4) = sqrt(12)
      final y = evaluateSurface(
        SurfaceType.hemisphere, 2, 0,
        sphereRadiusSquared: radiusSq,
      );
      expect(y, closeTo(sqrt(12), 1e-10));
    });

    test('is always non-negative', () {
      for (var x = -5.0; x <= 5.0; x += 0.5) {
        for (var z = -5.0; z <= 5.0; z += 0.5) {
          final y = evaluateSurface(
            SurfaceType.hemisphere, x, z,
            sphereRadiusSquared: radiusSq,
          );
          expect(y >= 0, isTrue, reason: 'hemisphere($x, $z) = $y < 0');
        }
      }
    });
  });

  // ---------------------------------------------------------------------------
  // Ridges at specific points
  // ---------------------------------------------------------------------------

  test('ridges at z=0', () {
    // At z=0: amp1 * cos(period1 * x) + amp2 * cos(0) / (0/3 + 1)
    //       = 1.0 * cos(pi/8 * 2) + 2.0 * 1.0 / 1.0
    //       = cos(pi/4) + 2.0
    final y = evaluateSurface(SurfaceType.ridges, 2, 0);
    expect(y, closeTo(cos(pi / 4) + 2.0, 1e-10));
  });

  // ---------------------------------------------------------------------------
  // Randomized ridges with and without rng
  // ---------------------------------------------------------------------------

  test('randomizedRidges without rng equals ridges', () {
    final yRidges = evaluateSurface(SurfaceType.ridges, 1, 1);
    final yRandom = evaluateSurface(SurfaceType.randomizedRidges, 1, 1);
    // Without rng, noise term is 0, so should equal ridges.
    expect(yRandom, closeTo(yRidges, 1e-10));
  });

  test('randomizedRidges with rng adds noise', () {
    final rng = Random(42);
    final yRidges = evaluateSurface(SurfaceType.ridges, 1, 1);
    final yRandom = evaluateSurface(
      SurfaceType.randomizedRidges, 1, 1,
      rng: rng,
    );
    // The noise term is 0.25 * rng.nextDouble(), so the difference should be
    // in [0, 0.25].
    final diff = yRandom - yRidges;
    expect(diff, greaterThanOrEqualTo(0));
    expect(diff, lessThanOrEqualTo(0.25));
  });

  // ---------------------------------------------------------------------------
  // Saddle symmetry
  // ---------------------------------------------------------------------------

  test('saddle is antisymmetric swapping x and z', () {
    final y1 = evaluateSurface(SurfaceType.saddle, 3, 2);
    final y2 = evaluateSurface(SurfaceType.saddle, 2, 3);
    // (9 - 4)/10 = 0.5; (4 - 9)/10 = -0.5
    expect(y1, closeTo(-y2, 1e-10));
  });

  // ---------------------------------------------------------------------------
  // Holes with custom offset
  // ---------------------------------------------------------------------------

  test('holes with custom holeOffset', () {
    final y1 = evaluateSurface(SurfaceType.holes, 0, 0);
    final y2 = evaluateSurface(SurfaceType.holes, 0, 0, holeOffset: -1.0);
    // Different offsets should give different values.
    expect(y1, isNot(closeTo(y2, 1e-10)));
  });

  // ---------------------------------------------------------------------------
  // Volcano symmetry
  // ---------------------------------------------------------------------------

  test('volcano is radially symmetric', () {
    final y1 = evaluateSurface(SurfaceType.volcano, 3, 0);
    final y2 = evaluateSurface(SurfaceType.volcano, 0, 3);
    expect(y1, closeTo(y2, 1e-10));
  });

  test('volcano peak at radius sqrt(9) = 3', () {
    // At distance 3 from origin: -(9 - 9).abs() / 10 = 0
    final y = evaluateSurface(SurfaceType.volcano, 3, 0);
    expect(y, closeTo(0.0, 1e-10));
  });

  // ---------------------------------------------------------------------------
  // Edge cases: x=0, z=0
  // ---------------------------------------------------------------------------

  group('edge cases at axes', () {
    for (final type in SurfaceType.values) {
      test('${type.label} at x=0, z=1', () {
        final y = evaluateSurface(type, 0, 1, rng: Random(0));
        expect(y.isFinite, isTrue);
      });

      test('${type.label} at x=1, z=0', () {
        final y = evaluateSurface(type, 1, 0, rng: Random(0));
        expect(y.isFinite, isTrue);
      });
    }
  });

  // ---------------------------------------------------------------------------
  // Large values
  // ---------------------------------------------------------------------------

  group('large coordinate values', () {
    for (final type in SurfaceType.values) {
      test('${type.label} at large values', () {
        final y = evaluateSurface(type, 1000, 1000, rng: Random(0));
        expect(y.isFinite, isTrue,
            reason: '${type.label} at (1000, 1000) returned $y');
      });
    }
  });

  // ---------------------------------------------------------------------------
  // Input validation: NaN and infinity
  // ---------------------------------------------------------------------------

  group('throws ArgumentError for non-finite inputs', () {
    test('x is NaN', () {
      expect(
        () => evaluateSurface(SurfaceType.splash, double.nan, 0),
        throwsArgumentError,
      );
    });

    test('z is NaN', () {
      expect(
        () => evaluateSurface(SurfaceType.splash, 0, double.nan),
        throwsArgumentError,
      );
    });

    test('x is infinity', () {
      expect(
        () => evaluateSurface(SurfaceType.splash, double.infinity, 0),
        throwsArgumentError,
      );
    });

    test('z is negative infinity', () {
      expect(
        () => evaluateSurface(SurfaceType.splash, 0, double.negativeInfinity),
        throwsArgumentError,
      );
    });

    test('sphereRadiusSquared is NaN', () {
      expect(
        () => evaluateSurface(
          SurfaceType.hemisphere, 0, 0,
          sphereRadiusSquared: double.nan,
        ),
        throwsArgumentError,
      );
    });

    test('holeOffset is infinity', () {
      expect(
        () => evaluateSurface(
          SurfaceType.holes, 0, 0,
          holeOffset: double.infinity,
        ),
        throwsArgumentError,
      );
    });
  });

  // ---------------------------------------------------------------------------
  // SurfaceType.label
  // ---------------------------------------------------------------------------

  test('all surface types have non-empty labels', () {
    for (final type in SurfaceType.values) {
      expect(type.label.isNotEmpty, isTrue);
    }
  });

  test('surface type count is 14', () {
    expect(SurfaceType.values.length, 14);
  });
}
