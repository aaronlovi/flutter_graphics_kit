import 'dart:math';
import 'dart:ui';

import 'vec3.dart';

/// A point light source in 3D space with RGB intensity.
///
/// Each colour channel ([r], [g], [b]) represents the light's intensity in
/// that channel, typically in the range 0–255 but not clamped — higher values
/// produce brighter highlights.
///
/// Ported from the `_LightDef` / `_LightSource` patterns found across the
/// Ch16 demos (Light1–Light4, Gouraud, Phong).
class LightSource {
  /// Position of the light in world coordinates.
  final Vec3 position;

  /// Red intensity of the light.
  final double r;

  /// Green intensity of the light.
  final double g;

  /// Blue intensity of the light.
  final double b;

  /// Creates a light source at [position] with RGB intensity ([r], [g], [b]).
  ///
  /// All values must be finite. Throws [ArgumentError] otherwise.
  LightSource({
    required this.position,
    required this.r,
    required this.g,
    required this.b,
  }) {
    _validateFinite(r, 'r');
    _validateFinite(g, 'g');
    _validateFinite(b, 'b');
  }

  /// A light that produces no illumination.
  static final black = LightSource(
    position: Vec3.zero,
    r: 0,
    g: 0,
    b: 0,
  );
}

/// Surface material properties for the Phong illumination model.
///
/// Controls how a surface responds to ambient, diffuse, and specular light.
/// Each coefficient is per-channel (RGB) to allow coloured materials — e.g.
/// a red object that reflects mostly red light diffusely.
///
/// Ported from the per-solid material properties in `light4_demo.dart` and
/// the coefficient constants in `phong_demo.dart` / `gouraud_demo.dart`.
class Material {
  /// Ambient reflection coefficients (RGB), each typically in [0, 1].
  final Vec3 ambient;

  /// Diffuse reflection coefficients (RGB), each typically in [0, 1].
  final Vec3 diffuse;

  /// Specular reflection coefficient, typically in [0, 1].
  ///
  /// Unlike ambient and diffuse, specular reflection is not tinted by
  /// material colour — it reflects the light source colour directly.
  final double specularK;

  /// Specular exponent (shininess). Higher values produce tighter highlights.
  ///
  /// Must be non-negative. Typical values range from 1 (very rough) to
  /// 200+ (mirror-like).
  final double specularN;

  /// Creates a material with ambient, diffuse, and specular properties.
  ///
  /// All values must be finite. [specularN] must be non-negative.
  /// Throws [ArgumentError] otherwise.
  Material({
    required this.ambient,
    required this.diffuse,
    required this.specularK,
    required this.specularN,
  }) {
    _validateFinite(specularK, 'specularK');
    _validateFinite(specularN, 'specularN');
    if (specularN < 0) {
      throw ArgumentError(
        'specularN must be non-negative, got $specularN',
      );
    }
  }

  /// A default white material with moderate specular highlight.
  ///
  /// Ambient and diffuse coefficients are 1.0 for all channels;
  /// specular K = 0.5, specular N = 50.
  static const _defaultSpecularK = 0.5;
  static const _defaultSpecularN = 50.0;

  /// Creates a default white material with moderate specular highlight.
  static final defaultMaterial = Material(
    ambient: const Vec3(1, 1, 1),
    diffuse: const Vec3(1, 1, 1),
    specularK: _defaultSpecularK,
    specularN: _defaultSpecularN,
  );
}

/// Ambient light intensity used when no explicit value is provided.
const _defaultAmbientIntensity = 50.0;

/// Computes the Phong illumination colour at a surface point.
///
/// Implements the full Phong reflection model:
///
///   colour = ambient + sum_i(diffuse_i + specular_i)
///
/// where for each light source _i_:
///
///   diffuse_i  = lightColour * material.diffuse * max(0, N . L)
///   specular_i = lightColour * material.specularK * max(0, R . V)^specularN
///
/// and the ambient term is:
///
///   ambient = ambientIntensity * material.ambient
///
/// **Parameters:**
/// - [point]: the surface point in world coordinates.
/// - [normal]: the surface normal at [point] (will be normalized internally).
/// - [eye]: the camera/viewer position in world coordinates.
/// - [lights]: list of [LightSource]s illuminating the scene.
/// - [material]: the surface [Material] properties.
/// - [ambientIntensity]: a uniform ambient light level added to all channels
///   (default 50.0, matching the VB6 demos).
///
/// Returns a Flutter [Color] with each channel clamped to [0, 255].
///
/// Throws [ArgumentError] if [ambientIntensity] is not finite.
Color computePhongLighting({
  required Vec3 point,
  required Vec3 normal,
  required Vec3 eye,
  required List<LightSource> lights,
  required Material material,
  double ambientIntensity = _defaultAmbientIntensity,
}) {
  _validateFinite(ambientIntensity, 'ambientIntensity');

  // Normalize the surface normal. Zero-length normals produce only ambient.
  final nLen = normal.length;
  if (nLen == 0) {
    final a = ambientIntensity;
    return Color.fromARGB(
      255,
      (a * material.ambient.x).round().clamp(0, 255),
      (a * material.ambient.y).round().clamp(0, 255),
      (a * material.ambient.z).round().clamp(0, 255),
    );
  }
  final n = normal * (1.0 / nLen);

  // Accumulate lighting contributions.
  var rAccum = 0.0;
  var gAccum = 0.0;
  var bAccum = 0.0;

  for (final light in lights) {
    // Unit vector from surface point toward the light.
    final toLight = light.position - point;
    final lDist = toLight.length;
    if (lDist == 0) continue;
    final l = toLight * (1.0 / lDist);

    // Lambertian diffuse: N . L
    final nDotL = n.dot(l);
    if (nDotL <= 0) continue;

    rAccum += light.r * material.diffuse.x * nDotL;
    gAccum += light.g * material.diffuse.y * nDotL;
    bAccum += light.b * material.diffuse.z * nDotL;

    // Specular: R = 2(N . L)N - L
    final r = n * (2 * nDotL) - l;

    // Unit vector from surface point toward the eye.
    final toEye = eye - point;
    final vLen = toEye.length;
    if (vLen == 0) continue;
    final v = toEye * (1.0 / vLen);

    final rDotV = r.dot(v);
    if (rDotV > 0) {
      final specular = material.specularK * pow(rDotV, material.specularN);
      rAccum += light.r * specular;
      gAccum += light.g * specular;
      bAccum += light.b * specular;
    }
  }

  // Ambient contribution.
  rAccum += ambientIntensity * material.ambient.x;
  gAccum += ambientIntensity * material.ambient.y;
  bAccum += ambientIntensity * material.ambient.z;

  return Color.fromARGB(
    255,
    rAccum.round().clamp(0, 255),
    gAccum.round().clamp(0, 255),
    bAccum.round().clamp(0, 255),
  );
}

/// Computes Lambert diffuse-only illumination at a surface point.
///
/// A simplified version of [computePhongLighting] that omits the specular
/// term. This matches the lighting model used in `light1_demo.dart`.
///
///   colour = sum_i(lightColour_i * diffuseCoeff * max(0, N . L_i))
///
/// **Parameters:**
/// - [point]: the surface point in world coordinates.
/// - [normal]: the surface normal at [point] (will be normalized internally).
/// - [lights]: list of [LightSource]s illuminating the scene.
/// - [diffuseCoefficients]: per-channel (RGB) diffuse reflection coefficients,
///   as a [Vec3]. Defaults to (1, 1, 1) for a white surface.
///
/// Returns a Flutter [Color] with each channel clamped to [0, 255].
Color computeDiffuseLighting({
  required Vec3 point,
  required Vec3 normal,
  required List<LightSource> lights,
  Vec3 diffuseCoefficients = const Vec3(1, 1, 1),
}) {
  // Normalize the surface normal. Zero-length normals produce black.
  final nLen = normal.length;
  if (nLen == 0) return const Color(0xFF000000);
  final n = normal * (1.0 / nLen);

  var rAccum = 0.0;
  var gAccum = 0.0;
  var bAccum = 0.0;

  for (final light in lights) {
    final toLight = light.position - point;
    final lDist = toLight.length;
    if (lDist == 0) continue;
    final l = toLight * (1.0 / lDist);

    final nDotL = n.dot(l);
    if (nDotL <= 0) continue;

    rAccum += light.r * diffuseCoefficients.x * nDotL;
    gAccum += light.g * diffuseCoefficients.y * nDotL;
    bAccum += light.b * diffuseCoefficients.z * nDotL;
  }

  return Color.fromARGB(
    255,
    rAccum.round().clamp(0, 255),
    gAccum.round().clamp(0, 255),
    bAccum.round().clamp(0, 255),
  );
}

/// Extracts 0–255 integer RGB components from a [Color].
///
/// This avoids the common pitfall of using [Color.r] / [Color.g] / [Color.b]
/// which return `double` values in [0.0, 1.0] in modern Flutter, not 0–255
/// integers. Using `.toInt()` on those doubles silently truncates to 0.
///
/// ```dart
/// final (r, g, b) = colorToRgb(myColor);
/// pixels[i] = r;
/// pixels[i + 1] = g;
/// pixels[i + 2] = b;
/// ```
(int, int, int) colorToRgb(Color color) => (
      (color.r * 255).round().clamp(0, 255),
      (color.g * 255).round().clamp(0, 255),
      (color.b * 255).round().clamp(0, 255),
    );

/// Computes the reflection of an incident vector about a surface normal.
///
///   R = 2(N . I)N - I
///
/// where both [incident] and [normal] should be unit vectors for correct
/// results. The returned vector will be unit length if the inputs are.
///
/// This is the standard reflection formula used in the Phong specular term.
Vec3 reflectVector(Vec3 incident, Vec3 normal) {
  final nDotI = normal.dot(incident);
  return normal * (2 * nDotI) - incident;
}

// ---------------------------------------------------------------------------
// Validation helpers
// ---------------------------------------------------------------------------

void _validateFinite(double value, String name) {
  if (!value.isFinite) {
    throw ArgumentError('$name must be finite, got $value');
  }
}
