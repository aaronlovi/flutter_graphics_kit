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

  // ===========================================================================
  // evaluateTerrain
  // ===========================================================================

  group('evaluateTerrain', () {
    test('terrain type count is 7', () {
      expect(TerrainType.values.length, 7);
    });

    test('all terrain types have non-empty labels', () {
      for (final type in TerrainType.values) {
        expect(type.label.isNotEmpty, isTrue);
      }
    });

    group('returns finite values for typical grid positions', () {
      for (final type in TerrainType.values) {
        test(type.label, () {
          final rng = Random(42);
          for (var x = 0; x <= 10; x += 2) {
            for (var z = 0; z <= 10; z += 2) {
              final y = evaluateTerrain(type, x, z, 10, rng: rng);
              expect(y.isFinite, isTrue,
                  reason: '${type.label} at ($x, $z) returned $y');
            }
          }
        });
      }
    });

    test('mountain has peak near origin', () {
      // Mountain peaks around x=0 (world x near -5 + 5*1 = 0)
      final yPeak = evaluateTerrain(TerrainType.mountain, 5, 5, 10);
      final yEdge = evaluateTerrain(TerrainType.mountain, 0, 0, 10);
      expect(yPeak, greaterThan(yEdge));
    });

    test('hill returns zero at far edges', () {
      // Default gridMin=-5, gridStep=1, hillSphereRadiusDxCount=3
      // sphereRadius = (-5 + 3*1)^2 = 4. At grid (0, 0) => world (-5, -5)
      // dist = 25+25 = 50 > 4 => 0
      final y = evaluateTerrain(TerrainType.hill, 0, 0, 10);
      expect(y, 0.0);
    });

    test('random without rng returns 0.5', () {
      final y = evaluateTerrain(TerrainType.random, 3, 3, 10);
      expect(y, 0.5);
    });

    test('random with rng returns value in [0, 1)', () {
      final rng = Random(42);
      for (var i = 0; i < 20; i++) {
        final y = evaluateTerrain(TerrainType.random, 0, 0, 10, rng: rng);
        expect(y, greaterThanOrEqualTo(0.0));
        expect(y, lessThan(1.0));
      }
    });

    test('valley is clamped at floor', () {
      // The valley function clamps at -1.0
      final rng = Random(42);
      for (var x = 0; x <= 10; x++) {
        for (var z = 0; z <= 10; z++) {
          final y = evaluateTerrain(TerrainType.valley, x, z, 10, rng: rng);
          expect(y, greaterThanOrEqualTo(-1.0),
              reason: 'valley at ($x, $z) = $y < -1.0');
        }
      }
    });

    test('ridge without rng has zero noise term', () {
      final y1 = evaluateTerrain(TerrainType.ridge, 5, 5, 10);
      final y2 = evaluateTerrain(TerrainType.ridge, 5, 5, 10);
      expect(y1, y2); // Deterministic without rng.
    });

    test('custom gridMin and gridStep', () {
      final y = evaluateTerrain(
        TerrainType.mountain,
        0,
        0,
        10,
        gridMin: -3.0,
        gridStep: 0.5,
      );
      expect(y.isFinite, isTrue);
    });

    // --- Input validation ---

    test('throws for negative gridSize', () {
      expect(
        () => evaluateTerrain(TerrainType.mountain, 0, 0, -1),
        throwsArgumentError,
      );
    });

    test('throws for NaN gridMin', () {
      expect(
        () => evaluateTerrain(
          TerrainType.mountain, 0, 0, 10,
          gridMin: double.nan,
        ),
        throwsArgumentError,
      );
    });

    test('throws for infinite gridStep', () {
      expect(
        () => evaluateTerrain(
          TerrainType.mountain, 0, 0, 10,
          gridStep: double.infinity,
        ),
        throwsArgumentError,
      );
    });
  });

  // ===========================================================================
  // evaluateSurfaceNormal
  // ===========================================================================

  group('evaluateSurfaceNormal', () {
    group('returns unit-length vectors for all surface types', () {
      const testPoints = [
        (0.5, 0.5),
        (1.0, 1.0),
        (-1.0, -1.0),
        (3.0, -2.0),
        (0.1, 0.1),
      ];

      for (final type in SurfaceType.values) {
        test(type.label, () {
          for (final (x, z) in testPoints) {
            final n = evaluateSurfaceNormal(type, x, z);
            expect(n.x.isFinite, isTrue,
                reason: '${type.label} at ($x, $z): nx = ${n.x}');
            expect(n.y.isFinite, isTrue,
                reason: '${type.label} at ($x, $z): ny = ${n.y}');
            expect(n.z.isFinite, isTrue,
                reason: '${type.label} at ($x, $z): nz = ${n.z}');
            final len = sqrt(n.x * n.x + n.y * n.y + n.z * n.z);
            expect(len, closeTo(1.0, 1e-6),
                reason: '${type.label} at ($x, $z): length = $len');
          }
        });
      }
    });

    test('flat surface has upward normal', () {
      // Saddle at origin: dY/dX = 0, dY/dZ = 0 => normal = (0, 1, 0)
      final n = evaluateSurfaceNormal(SurfaceType.saddle, 0, 0);
      expect(n.x, closeTo(0, 1e-10));
      expect(n.y, closeTo(1, 1e-10));
      expect(n.z, closeTo(0, 1e-10));
    });

    test('bowl normal points outward', () {
      // Bowl: Y = 0.2*(x^2 + z^2) - 5
      // dY/dX = 0.4*x, at x=2 => dY/dX = 0.8
      // Normal x component should be negative (pointing away from slope)
      final n = evaluateSurfaceNormal(SurfaceType.bowl, 2, 0);
      expect(n.x, lessThan(0));
    });

    test('hemisphere normal at origin points straight up', () {
      final n = evaluateSurfaceNormal(SurfaceType.hemisphere, 0, 0);
      expect(n.x, closeTo(0, 1e-10));
      expect(n.y, closeTo(1, 1e-10));
      expect(n.z, closeTo(0, 1e-10));
    });

    test('volcano normal flips at radius boundary', () {
      // Inside radius sqrt(9) = 3
      final nInside = evaluateSurfaceNormal(SurfaceType.volcano, 1, 0);
      // Outside radius
      final nOutside = evaluateSurfaceNormal(SurfaceType.volcano, 4, 0);
      // X components should have opposite signs
      expect(nInside.x * nOutside.x, lessThan(0));
    });

    test('numerical fallback for bowl matches finite differences', () {
      // Bowl has a clean derivative: dY/dX = 0.4*x, dY/dZ = 0.4*z
      // At (1, 1): dY/dX = 0.4, dY/dZ = 0.4
      // Normal = (-0.4, 1, -0.4) normalized
      final n = evaluateSurfaceNormal(SurfaceType.bowl, 1, 1);
      final expectedNx = -0.4;
      const expectedNy = 1.0;
      final expectedNz = -0.4;
      final len = sqrt(
          expectedNx * expectedNx + expectedNy * expectedNy + expectedNz * expectedNz);
      expect(n.x, closeTo(expectedNx / len, 1e-4));
      expect(n.y, closeTo(expectedNy / len, 1e-4));
      expect(n.z, closeTo(expectedNz / len, 1e-4));
    });

    // --- Input validation ---

    test('throws for NaN x', () {
      expect(
        () => evaluateSurfaceNormal(SurfaceType.splash, double.nan, 0),
        throwsArgumentError,
      );
    });

    test('throws for infinite z', () {
      expect(
        () => evaluateSurfaceNormal(SurfaceType.splash, 0, double.infinity),
        throwsArgumentError,
      );
    });

    test('throws for non-positive epsilon', () {
      expect(
        () => evaluateSurfaceNormal(SurfaceType.splash, 0, 0, epsilon: 0),
        throwsArgumentError,
      );
      expect(
        () => evaluateSurfaceNormal(SurfaceType.splash, 0, 0, epsilon: -0.1),
        throwsArgumentError,
      );
    });

    test('throws for NaN epsilon', () {
      expect(
        () =>
            evaluateSurfaceNormal(SurfaceType.splash, 0, 0, epsilon: double.nan),
        throwsArgumentError,
      );
    });

    test('throws for NaN sphereRadiusSquared', () {
      expect(
        () => evaluateSurfaceNormal(
          SurfaceType.hemisphere, 0, 0,
          sphereRadiusSquared: double.nan,
        ),
        throwsArgumentError,
      );
    });

    test('throws for infinite holeOffset', () {
      expect(
        () => evaluateSurfaceNormal(
          SurfaceType.holes, 0, 0,
          holeOffset: double.infinity,
        ),
        throwsArgumentError,
      );
    });
  });
}
