import 'dart:math';

import 'vec3.dart';

/// The 14 mathematical surface types from "Visual Basic Graphics Programming"
/// (Rod Stephens), Chapters 14 and 16.
///
/// Each surface defines a height function Y = f(X, Z) that can be evaluated
/// with [evaluateSurface].
enum SurfaceType {
  /// Concentric ripples radiating from the origin, like a stone dropped in
  /// water.
  splash('Splash'),

  /// A grid of rounded bumps created by summing two cosine waves along X and Z.
  mounds('Mounds'),

  /// A parabolic bowl opening upward, offset below the origin.
  bowl('Bowl'),

  /// Parallel ridges along X, damped along Z.
  ridges('Ridges'),

  /// Ridges with additive random noise. Requires a [Random] instance passed
  /// via the `rng` parameter of [evaluateSurface].
  randomizedRidges('Randomized Ridges'),

  /// The upper half of a sphere centred at the origin. Returns 0 outside the
  /// sphere radius. Requires `sphereRadiusSquared` via [evaluateSurface].
  hemisphere('Hemisphere'),

  /// A flat surface with four gravitational-well depressions near the corners.
  holes('Holes'),

  /// An inverted cone rising to a point at the origin, clamped at the base.
  cone('Cone'),

  /// A classic saddle (hyperbolic paraboloid): rises along X, dips along Z.
  saddle('Saddle'),

  /// A saddle with three-fold rotational symmetry (cubic term in X).
  monkeySaddle('Monkey Saddle'),

  /// A hill on one side and a hole on the other, antisymmetric in X.
  hillAndHole('Hill and Hole'),

  /// Sinusoidal canyons whose depth grows with Z cubed.
  canyons('Canyons'),

  /// A pit at the origin with oscillating walls.
  pit('Pit'),

  /// A volcano-like ring depression centred at the origin.
  volcano('Volcano');

  const SurfaceType(this.label);

  /// Human-readable display name for this surface type.
  final String label;
}

// =============================================================================
// Surface function constants
// =============================================================================

// -- Splash --
const _splashAmplitude = 0.25;
const _splashCosFreq = 3.0;

// -- Mounds --
const _moundsAmplitude = 0.25;
const _moundsPeriod = 2 * pi / 4;

// -- Bowl --
const _bowlScale = 0.2;
const _bowlOffset = -5.0;

// -- Ridges / Randomized Ridges --
const _ridgesAmplitude1 = 1.0;
const _ridgesPeriod1 = 2 * pi / 16;
const _ridgesAmplitude2 = 2.0;
const _ridgesPeriod2 = 2 * pi / 4;
const _ridgesDampDiv = 3.0;
const _randomRidgesNoiseAmplitude = 0.25;

// -- Holes --
const _holesBaseAmplitude = 2.0;
const _holesDefaultOffset = -2.5;
const _holesSingularityGuard = 0.1;

// -- Cone --
const _coneAmplitude = 2.0;
const _coneScaleFactor = 2.0;

// -- Saddle --
const _saddleDivisor = 10.0;

// -- Monkey Saddle --
const _monkeySaddleInputScale = 1.5;
const _monkeySaddleCubicDiv = 3.0;
const _monkeySaddleDivisor = 50.0;

// -- Hill and Hole --
const _hillHoleNumerator = -5.0;

// -- Canyons --
const _canyonXFreq = 1.5;
const _canyonZCubeDiv = 30.0;

// -- Pit --
const _pitOffset = -3.0;
const _pitQuadDiv = 10.0;
const _pitSinFreq = 2.0;
const _pitSinAmplitude = 0.5;

// -- Volcano --
const _volcanoRadiusSquared = 9.0;
const _volcanoDivisor = 10.0;

// =============================================================================
// Public API
// =============================================================================

/// Evaluates the surface height Y = f(X, Z) for the given [type].
///
/// Optional parameters:
/// - [rng]: required for [SurfaceType.randomizedRidges]. If omitted, the noise
///   term is zero.
/// - [sphereRadiusSquared]: the squared radius for [SurfaceType.hemisphere].
///   Defaults to `17.64` (matching a domain from -5 to 5 with 3 grid steps of
///   0.3 inset: `(-5 + 0.9)^2 = 16.81` — the VB6 default).
/// - [holeOffset]: half-domain offset for [SurfaceType.holes]. Defaults to
///   `-2.5` (half of a -5..5 domain).
///
/// All inputs must be finite. Throws [ArgumentError] for NaN or infinity.
double evaluateSurface(
  SurfaceType type,
  double x,
  double z, {
  Random? rng,
  double sphereRadiusSquared = _defaultSphereRadiusSq,
  double holeOffset = _holesDefaultOffset,
}) {
  _validateFinite(x, 'x');
  _validateFinite(z, 'z');
  _validateFinite(sphereRadiusSquared, 'sphereRadiusSquared');
  _validateFinite(holeOffset, 'holeOffset');

  switch (type) {
    case SurfaceType.splash:
      return _splash(x, z);
    case SurfaceType.mounds:
      return _mounds(x, z);
    case SurfaceType.bowl:
      return _bowl(x, z);
    case SurfaceType.ridges:
      return _ridges(x, z);
    case SurfaceType.randomizedRidges:
      return _randomizedRidges(x, z, rng);
    case SurfaceType.hemisphere:
      return _hemisphere(x, z, sphereRadiusSquared);
    case SurfaceType.holes:
      return _holes(x, z, holeOffset);
    case SurfaceType.cone:
      return _cone(x, z);
    case SurfaceType.saddle:
      return _saddle(x, z);
    case SurfaceType.monkeySaddle:
      return _monkeySaddle(x, z);
    case SurfaceType.hillAndHole:
      return _hillAndHole(x, z);
    case SurfaceType.canyons:
      return _canyons(x, z);
    case SurfaceType.pit:
      return _pit(x, z);
    case SurfaceType.volcano:
      return _volcano(x, z);
  }
}

// =============================================================================
// Default parameter values
// =============================================================================

/// Default hemisphere squared radius: `(-5 + 3 * 0.3)^2 = (-4.1)^2 = 16.81`.
const _defaultSphereRadiusSq = 16.81;

// =============================================================================
// Individual surface functions
// =============================================================================

double _splash(double x, double z) {
  final d = sqrt(x * x + z * z);
  return _splashAmplitude * cos(_splashCosFreq * d);
}

double _mounds(double x, double z) =>
    _moundsAmplitude * (cos(_moundsPeriod * x) + cos(_moundsPeriod * z));

double _bowl(double x, double z) =>
    _bowlScale * (x * x + z * z) + _bowlOffset;

double _ridges(double x, double z) =>
    _ridgesAmplitude1 * cos(_ridgesPeriod1 * x) +
    _ridgesAmplitude2 *
        cos(_ridgesPeriod2 * z) /
        (z.abs() / _ridgesDampDiv + 1);

double _randomizedRidges(double x, double z, Random? rng) =>
    _ridges(x, z) +
    _randomRidgesNoiseAmplitude * (rng?.nextDouble() ?? 0.0);

double _hemisphere(double x, double z, double sphereRadiusSquared) {
  final d = x * x + z * z;
  if (d >= sphereRadiusSquared) return 0;
  return sqrt(sphereRadiusSquared - d);
}

double _holes(double x, double z, double holeOffset) {
  final x1 = x + holeOffset;
  final z1 = z + holeOffset;
  final x2 = x - holeOffset;
  final z2 = z - holeOffset;
  return _holesBaseAmplitude -
      1 / (x1 * x1 + z1 * z1 + _holesSingularityGuard) -
      1 / (x2 * x2 + z1 * z1 + _holesSingularityGuard) -
      1 / (x1 * x1 + z2 * z2 + _holesSingularityGuard) -
      1 / (x2 * x2 + z2 * z2 + _holesSingularityGuard);
}

double _cone(double x, double z) {
  final d =
      _coneScaleFactor * (_coneAmplitude - sqrt(x * x + z * z));
  return max(d, -_coneAmplitude);
}

double _saddle(double x, double z) =>
    (x * x - z * z) / _saddleDivisor;

double _monkeySaddle(double x, double z) {
  final sx = _monkeySaddleInputScale * x;
  final sz = _monkeySaddleInputScale * z;
  return (sx * sx * sx / _monkeySaddleCubicDiv - sx * sz * sz) /
      _monkeySaddleDivisor;
}

double _hillAndHole(double x, double z) =>
    _hillHoleNumerator * x / (x * x + z * z + 1);

double _canyons(double x, double z) =>
    sin(x * _canyonXFreq) * z * z * z / _canyonZCubeDiv;

double _pit(double x, double z) =>
    _pitOffset +
    (x * x + z * z) / _pitQuadDiv +
    sin(_pitSinFreq * sqrt(x * x + z * z)) * _pitSinAmplitude;

double _volcano(double x, double z) =>
    -(x * x + z * z - _volcanoRadiusSquared).abs() / _volcanoDivisor;

// =============================================================================
// TerrainType enum
// =============================================================================

/// Terrain height function types from "Visual Basic Graphics Programming"
/// (Rod Stephens), Chapter 14.
///
/// Each terrain type defines a height function Y = f(X, Z) that can be
/// evaluated with [evaluateTerrain]. These are typically used with fractal
/// midpoint displacement subdivision.
enum TerrainType {
  /// A double-peaked mountain with clamped floor.
  mountain('Mountain'),

  /// A hemisphere-based hill that falls off in the +Z direction.
  hill('Hill'),

  /// A cosine ridge along Z with random noise.
  ridge('Ridge'),

  /// A ridge with peaked sine modulation along X.
  peakedRidge('Peaked Ridge'),

  /// A rugged ridge with full-scale random noise.
  ruggedRidge('Rugged Ridge'),

  /// Purely random height (0..1).
  random('Random'),

  /// An inverted ridge with floor clamping, forming a valley.
  valley('Valley');

  const TerrainType(this.label);

  /// Human-readable display name for this terrain type.
  final String label;
}

// =============================================================================
// Terrain function constants
// =============================================================================

const _terrainMountainAmplitude = 2.0;
const _terrainMountainPeakOffset = 0.5;
const _terrainMountainSecondaryDrop = 0.5;
const _terrainRidgeAmplitude = 2.0;
const _terrainHillScaleFactor = 0.75;
const _terrainHillFalloffZ = 3.0;
const _terrainRidgePeriod = 10.0;
const _terrainRidgeFalloffRange = 5.0;
const _terrainRidgeRandomScale = 0.5;
const _terrainPeakedSinAmplitude = 0.25;
const _terrainPeakedSinFrequency = 2.0;
const _terrainValleyFloor = -1.0;
const _terrainHillSphereRadiusDxCount = 3.0;
const _terrainDefaultGridMin = -5.0;
const _terrainDefaultGridStep = 1.0;

// =============================================================================
// Terrain public API
// =============================================================================

/// Evaluates the terrain height Y at integer grid position ([x], [z]) for the
/// given [type].
///
/// The [gridSize] defines the number of grid cells along each axis (the grid
/// spans positions 0 to [gridSize]).
///
/// Optional parameters:
/// - [rng]: required for terrain types that use randomness ([TerrainType.ridge],
///   [TerrainType.peakedRidge], [TerrainType.ruggedRidge], [TerrainType.random],
///   [TerrainType.valley]). If omitted, random terms are zero (or 0.5 for
///   [TerrainType.random]).
/// - [gridMin]: the world-space minimum coordinate (default: -5.0).
/// - [gridStep]: the world-space grid spacing (default: 1.0).
///
/// All double inputs must be finite. Throws [ArgumentError] for NaN or infinity,
/// or negative [gridSize].
double evaluateTerrain(
  TerrainType type,
  int x,
  int z,
  int gridSize, {
  Random? rng,
  double gridMin = _terrainDefaultGridMin,
  double gridStep = _terrainDefaultGridStep,
}) {
  if (gridSize < 0) {
    throw ArgumentError.value(gridSize, 'gridSize', 'must be non-negative');
  }
  _validateFinite(gridMin, 'gridMin');
  _validateFinite(gridStep, 'gridStep');

  final worldX = gridMin + x * gridStep;
  final worldZ = gridMin + z * gridStep;

  switch (type) {
    case TerrainType.mountain:
      return _terrainMountain(worldX, worldZ);
    case TerrainType.hill:
      final offset = gridMin + _terrainHillSphereRadiusDxCount * gridStep;
      final sphereRadius = offset * offset;
      return _terrainHill(worldX, worldZ, sphereRadius);
    case TerrainType.ridge:
      return _terrainRidge(worldZ, rng);
    case TerrainType.peakedRidge:
      return _terrainPeakedRidge(worldX, worldZ, rng);
    case TerrainType.ruggedRidge:
      return _terrainRuggedRidge(worldZ, rng);
    case TerrainType.random:
      return rng?.nextDouble() ?? 0.5;
    case TerrainType.valley:
      return _terrainValley(worldX, worldZ, rng);
  }
}

// =============================================================================
// Terrain individual functions
// =============================================================================

double _terrainMountain(double x, double z) {
  final x1 = x + _terrainMountainPeakOffset;
  var d = _terrainRidgeAmplitude *
      (_terrainMountainAmplitude - sqrt(x1 * x1 + z * z));
  final x2 = x - _terrainMountainPeakOffset;
  final d2 = _terrainRidgeAmplitude *
          (_terrainMountainAmplitude - sqrt(x2 * x2 + z * z)) -
      _terrainMountainSecondaryDrop;
  if (d < d2) d = d2;
  if (d < -_terrainMountainAmplitude) d = -_terrainMountainAmplitude;
  return d;
}

double _terrainHill(double x, double z, double sphereRadius) {
  final d = x * x + z * z;
  if (d >= sphereRadius) return 0;
  if (z < 0) return _terrainHillScaleFactor * sqrt(sphereRadius - d);
  return _terrainHillScaleFactor *
      sqrt(sphereRadius - d) *
      (_terrainHillFalloffZ - z) /
      _terrainHillFalloffZ;
}

double _terrainRidge(double z, Random? rng) =>
    _terrainRidgeAmplitude *
        cos(2 * pi / _terrainRidgePeriod * z) *
        (_terrainRidgeFalloffRange - z.abs()) /
        _terrainRidgeFalloffRange +
    _terrainRidgeRandomScale * (rng?.nextDouble() ?? 0.0);

double _terrainPeakedRidge(double x, double z, Random? rng) =>
    _terrainRidgeAmplitude *
        cos(2 * pi / _terrainRidgePeriod * z) *
        (_terrainRidgeFalloffRange - z.abs()) /
        _terrainRidgeFalloffRange +
    _terrainPeakedSinAmplitude * sin(_terrainPeakedSinFrequency * x) +
    _terrainPeakedSinAmplitude * sin(x) +
    _terrainRidgeRandomScale * (rng?.nextDouble() ?? 0.0);

double _terrainRuggedRidge(double z, Random? rng) =>
    _terrainRidgeAmplitude *
        cos(2 * pi / _terrainRidgePeriod * z) *
        (_terrainRidgeFalloffRange - z.abs()) /
        _terrainRidgeFalloffRange +
    (rng?.nextDouble() ?? 0.0);

double _terrainValley(double x, double z, Random? rng) {
  var y = -_terrainRidgeAmplitude *
          cos(2 * pi / _terrainRidgePeriod * z) *
          (_terrainRidgeFalloffRange - z.abs()) /
          _terrainRidgeFalloffRange +
      _terrainPeakedSinAmplitude * sin(_terrainPeakedSinFrequency * x) +
      _terrainPeakedSinAmplitude * sin(x) +
      _terrainRidgeRandomScale * (rng?.nextDouble() ?? 0.0);
  if (y < _terrainValleyFloor) y = _terrainValleyFloor;
  return y;
}

// =============================================================================
// Surface normal evaluation
// =============================================================================

/// Returns the unit surface normal at ([x], [z]) for the given [type].
///
/// Uses analytical partial derivatives for surfaces that have clean closed-form
/// derivatives. Falls back to numerical central differences (with step size
/// [epsilon]) for [SurfaceType.bowl], [SurfaceType.ridges], and
/// [SurfaceType.randomizedRidges].
///
/// Optional parameters:
/// - [epsilon]: step size for numerical central differences (default: 0.01).
///   Must be finite and positive.
/// - [sphereRadiusSquared]: squared radius for [SurfaceType.hemisphere].
///   Defaults to `16.81`.
/// - [holeOffset]: half-domain offset for [SurfaceType.holes].
///   Defaults to `-2.5`.
///
/// All inputs must be finite. Throws [ArgumentError] for NaN or infinity.
Vec3 evaluateSurfaceNormal(
  SurfaceType type,
  double x,
  double z, {
  double epsilon = _defaultNormalEpsilon,
  double sphereRadiusSquared = _defaultSphereRadiusSq,
  double holeOffset = _holesDefaultOffset,
}) {
  _validateFinite(x, 'x');
  _validateFinite(z, 'z');
  _validateFinite(epsilon, 'epsilon');
  if (epsilon <= 0) {
    throw ArgumentError.value(epsilon, 'epsilon', 'must be positive');
  }
  _validateFinite(sphereRadiusSquared, 'sphereRadiusSquared');
  _validateFinite(holeOffset, 'holeOffset');

  var nx = 0.0;
  var ny = 1.0;
  var nz = 0.0;

  switch (type) {
    case SurfaceType.splash:
      final d2 = x * x + z * z;
      final d = sqrt(d2);
      if (d > 0) {
        final sinFactor = _splashCosFreq *
            _splashAmplitude *
            sin(_splashCosFreq * d) /
            d;
        nx = sinFactor * x;
        nz = sinFactor * z;
      }

    case SurfaceType.mounds:
      nx = _moundsAmplitude * _moundsPeriod * sin(_moundsPeriod * x);
      nz = _moundsAmplitude * _moundsPeriod * sin(_moundsPeriod * z);

    case SurfaceType.hemisphere:
      final d = x * x + z * z;
      if (d < sphereRadiusSquared) {
        final sq = sqrt(sphereRadiusSquared - d);
        nx = x / sq;
        nz = z / sq;
      }

    case SurfaceType.holes:
      final x1 = x + holeOffset;
      final z1 = z + holeOffset;
      final x2 = x - holeOffset;
      final z2 = z - holeOffset;
      final s = _holesSingularityGuard;
      double inv2(double a, double b) =>
          1 / ((a * a + b * b + s) * (a * a + b * b + s));
      nx = 2 * x1 * inv2(x1, z1) -
          2 * x2 * inv2(x2, z1) -
          2 * x1 * inv2(x1, z2) -
          2 * x2 * inv2(x2, z2);
      nz = 2 * z1 * inv2(x1, z1) -
          2 * z1 * inv2(x2, z1) -
          2 * z2 * inv2(x1, z2) -
          2 * z2 * inv2(x2, z2);

    case SurfaceType.cone:
      final d = sqrt(x * x + z * z);
      final yVal = _coneScaleFactor * (_coneAmplitude - d);
      if (yVal >= -_coneAmplitude && d > 0) {
        nx = _coneScaleFactor * x / d;
        nz = _coneScaleFactor * z / d;
      }

    case SurfaceType.saddle:
      nx = -2 * x / _saddleDivisor;
      nz = 2 * z / _saddleDivisor;

    case SurfaceType.monkeySaddle:
      final sx = _monkeySaddleInputScale * x;
      final sz = _monkeySaddleInputScale * z;
      nx = -(_monkeySaddleInputScale * 3 * sx * sx / _monkeySaddleCubicDiv -
              _monkeySaddleInputScale * sz * sz) /
          _monkeySaddleDivisor;
      nz = (2 * sx * sz) / _monkeySaddleDivisor;

    case SurfaceType.hillAndHole:
      final denom = x * x + z * z + 1;
      final denom2 = denom * denom;
      nx = -(_hillHoleNumerator * denom - _hillHoleNumerator * x * 2 * x) /
          denom2;
      nz = _hillHoleNumerator * x / denom2 * 2 * z;

    case SurfaceType.canyons:
      nx = -_canyonXFreq *
          cos(x * _canyonXFreq) *
          z *
          z *
          z /
          _canyonZCubeDiv;
      nz = 3 * z * z * sin(x * _canyonXFreq) / _canyonZCubeDiv;

    case SurfaceType.pit:
      final r = sqrt(x * x + z * z);
      if (r > 0) {
        final common = -2.0 / _pitQuadDiv -
            cos(_pitSinFreq * r) * _pitSinFreq / r * _pitSinAmplitude;
        nx = common * x;
        nz = common * z;
      } else {
        nx = -2 * x / _pitQuadDiv;
        nz = -2 * z / _pitQuadDiv;
      }

    case SurfaceType.volcano:
      final v = x * x + z * z - _volcanoRadiusSquared;
      if (v < 0) {
        nx = 2 * x / _volcanoDivisor;
        nz = 2 * z / _volcanoDivisor;
      } else {
        nx = -2 * x / _volcanoDivisor;
        nz = -2 * z / _volcanoDivisor;
      }

    case SurfaceType.bowl:
    case SurfaceType.ridges:
    case SurfaceType.randomizedRidges:
      return _numericalSurfaceNormal(type, x, z, epsilon);
  }

  // Normalize.
  final len = sqrt(nx * nx + ny * ny + nz * nz);
  if (len > 0) {
    return Vec3(nx / len, ny / len, nz / len);
  }
  return const Vec3(0, 1, 0);
}

/// Numerical normal via central differences for surfaces lacking analytical
/// normals.
Vec3 _numericalSurfaceNormal(
  SurfaceType type,
  double x,
  double z,
  double h,
) {
  final dydx =
      (evaluateSurface(type, x + h, z) - evaluateSurface(type, x - h, z)) /
          (2 * h);
  final dydz =
      (evaluateSurface(type, x, z + h) - evaluateSurface(type, x, z - h)) /
          (2 * h);
  final nx = -dydx;
  const ny = 1.0;
  final nz = -dydz;
  final len = sqrt(nx * nx + ny * ny + nz * nz);
  return Vec3(nx / len, ny / len, nz / len);
}

const _defaultNormalEpsilon = 0.01;

// =============================================================================
// Validation helpers
// =============================================================================

void _validateFinite(double value, String name) {
  if (!value.isFinite) {
    throw ArgumentError.value(value, name, 'must be finite');
  }
}
