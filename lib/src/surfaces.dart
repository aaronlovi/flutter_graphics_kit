import 'dart:math';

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
// Validation helpers
// =============================================================================

void _validateFinite(double value, String name) {
  if (!value.isFinite) {
    throw ArgumentError.value(value, name, 'must be finite');
  }
}
