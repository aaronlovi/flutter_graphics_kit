/// Replicates vb_reference/Ch17/VBRay.frm — a ray tracer with Phong
/// illumination, shadow casting, and recursive reflections.
///
/// The VB6 original parses a text scene description and renders spheres,
/// planes, and other primitives using a per-pixel ray tracer with ambient,
/// diffuse, specular, reflected, and transmitted light components. This
/// Flutter port implements a simplified ray tracer supporting spheres and
/// planes with Phong shading, shadows, and configurable reflection depth,
/// rendering the result into a pixel buffer displayed as a [ui.Image].
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

// ---------------------------------------------------------------------------
// 3-D vector helper
// ---------------------------------------------------------------------------

/// A minimal 3-D vector used throughout the ray tracer.
class _Vec3 {
  final double x, y, z;
  const _Vec3(this.x, this.y, this.z);

  _Vec3 operator +(_Vec3 o) => _Vec3(x + o.x, y + o.y, z + o.z);
  _Vec3 operator -(_Vec3 o) => _Vec3(x - o.x, y - o.y, z - o.z);
  _Vec3 scale(double s) => _Vec3(x * s, y * s, z * s);
  double dot(_Vec3 o) => x * o.x + y * o.y + z * o.z;
  double get length => sqrt(x * x + y * y + z * z);
  _Vec3 get normalized {
    final l = length;
    return l > 0 ? _Vec3(x / l, y / l, z / l) : const _Vec3(0, 0, 0);
  }
}

/// RGB colour stored as 0..1 components.
class _Colour {
  final double r, g, b;
  const _Colour(this.r, this.g, this.b);
  static const black = _Colour(0, 0, 0);

  _Colour operator +(_Colour o) => _Colour(r + o.r, g + o.g, b + o.b);
  _Colour operator *(_Colour o) => _Colour(r * o.r, g * o.g, b * o.b);
  _Colour scale(double s) => _Colour(r * s, g * s, b * s);

  _Colour get clamped => _Colour(
    r.clamp(0, 1),
    g.clamp(0, 1),
    b.clamp(0, 1),
  );
}

// ---------------------------------------------------------------------------
// Scene objects
// ---------------------------------------------------------------------------

/// Material surface properties matching the VB6 Phong parameters.
class _Material {
  static const _defaultSpecularN = 20.0;
  static const _defaultSpecularK = 0.35;

  final _Colour ambient;
  final _Colour diffuse;
  final double specularN;
  final double specularK;
  final _Colour reflected;

  const _Material({
    required this.ambient,
    required this.diffuse,
    this.specularN = _defaultSpecularN,
    this.specularK = _defaultSpecularK,
    this.reflected = _Colour.black,
  });

  bool get isReflective => reflected.r > 0 || reflected.g > 0 || reflected.b > 0;
}

/// Result of a ray-object intersection.
class _HitInfo {
  final double t;
  final _Vec3 point;
  final _Vec3 normal;
  final _Material material;

  const _HitInfo(this.t, this.point, this.normal, this.material);
}

/// A ray-traceable sphere.
class _Sphere {
  final _Vec3 center;
  final double radius;
  final _Material material;

  const _Sphere(this.center, this.radius, this.material);

  _HitInfo? intersect(_Vec3 origin, _Vec3 dir) {
    final oc = origin - center;
    final a = dir.dot(dir);
    final b = 2 * oc.dot(dir);
    final c = oc.dot(oc) - radius * radius;
    final disc = b * b - 4 * a * c;
    if (disc < 0) return null;

    final sqrtDisc = sqrt(disc);
    var t = (-b - sqrtDisc) / (2 * a);
    if (t < _hitEpsilon) {
      t = (-b + sqrtDisc) / (2 * a);
      if (t < _hitEpsilon) return null;
    }

    final p = origin + dir.scale(t);
    final n = (p - center).normalized;
    return _HitInfo(t, p, n, material);
  }
}

/// A ray-traceable infinite plane.
class _Plane {
  final _Vec3 point;
  final _Vec3 normal;
  final _Material material;

  _Plane(this.point, _Vec3 normal, this.material)
      : normal = normal.normalized;

  _HitInfo? intersect(_Vec3 origin, _Vec3 dir) {
    final denom = normal.dot(dir);
    if (denom.abs() < _hitEpsilon) return null;
    final t = (point - origin).dot(normal) / denom;
    if (t < _hitEpsilon) return null;
    final p = origin + dir.scale(t);
    // Ensure normal faces the ray origin.
    final n = denom < 0 ? normal : _Vec3(-normal.x, -normal.y, -normal.z);
    return _HitInfo(t, p, n, material);
  }
}

/// A point light source.
class _Light {
  final _Vec3 position;
  final _Colour intensity;

  const _Light(this.position, this.intensity);
}

/// Minimum t to avoid self-intersection.
const _hitEpsilon = 0.001;

// ---------------------------------------------------------------------------
// Scene definitions
// ---------------------------------------------------------------------------

/// A named scene that the user can select from the dropdown.
class _Scene {
  final String name;
  final _Vec3 eye;
  final _Colour ambientLight;
  final List<_Light> lights;
  final List<_Sphere> spheres;
  final List<_Plane> planes;

  const _Scene({
    required this.name,
    required this.eye,
    required this.ambientLight,
    required this.lights,
    required this.spheres,
    required this.planes,
  });
}

// Preset scenes inspired by the VB6 .ray files.
final _scenes = [
  // 3Sph.ray — three coloured spheres
  _Scene(
    name: '3 Spheres',
    eye: _sphericalToCartesian(1000, 1.1, -0.3),
    ambientLight: const _Colour(0.196, 0.196, 0.196),
    lights: [
      _Light(const _Vec3(-1000, -500, 1000), const _Colour(1, 1, 1)),
      _Light(const _Vec3(1000, -500, 1000), const _Colour(1, 1, 1)),
    ],
    spheres: [
      _Sphere(
        const _Vec3(0, 0, 52),
        50,
        _Material(
          ambient: const _Colour(0.5, 0.1, 0.1),
          diffuse: const _Colour(0.5, 0.1, 0.1),
        ),
      ),
      _Sphere(
        const _Vec3(-60, 0, -52),
        50,
        _Material(
          ambient: const _Colour(0.1, 0.1, 0.5),
          diffuse: const _Colour(0.1, 0.1, 0.5),
        ),
      ),
      _Sphere(
        const _Vec3(60, 0, -52),
        50,
        _Material(
          ambient: const _Colour(0.1, 0.5, 0.1),
          diffuse: const _Colour(0.1, 0.5, 0.1),
        ),
      ),
    ],
    planes: [],
  ),

  // 7Sph1Pln.ray — ring of spheres on a plane
  _Scene(
    name: '7 Spheres + Plane',
    eye: _sphericalToCartesian(1000, 1.9, -0.6),
    ambientLight: const _Colour(0.196, 0.196, 0.196),
    lights: [
      _Light(const _Vec3(-1000, -500, 1000), const _Colour(1, 1, 1)),
    ],
    spheres: [
      _Sphere(
        const _Vec3(50, 0, 86.60),
        25,
        _Material(
          ambient: const _Colour(0.8, 0, 0),
          diffuse: const _Colour(0.8, 0, 0),
        ),
      ),
      _Sphere(
        const _Vec3(-50, 0, 86.60),
        25,
        _Material(
          ambient: const _Colour(0.6, 0.6, 0),
          diffuse: const _Colour(0.6, 0.6, 0),
        ),
      ),
      _Sphere(
        const _Vec3(-100, 0, 0),
        25,
        _Material(
          ambient: const _Colour(0, 0.8, 0),
          diffuse: const _Colour(0, 0.8, 0),
        ),
      ),
      _Sphere(
        const _Vec3(-50, 0, -86.60),
        25,
        _Material(
          ambient: const _Colour(0, 0.8, 0.8),
          diffuse: const _Colour(0, 0.8, 0.8),
        ),
      ),
      _Sphere(
        const _Vec3(50, 0, -86.60),
        25,
        _Material(
          ambient: const _Colour(0, 0, 0.8),
          diffuse: const _Colour(0, 0, 0.8),
        ),
      ),
      _Sphere(
        const _Vec3(100, 0, 0),
        25,
        _Material(
          ambient: const _Colour(0.8, 0, 0.8),
          diffuse: const _Colour(0.8, 0, 0.8),
        ),
      ),
      _Sphere(
        const _Vec3(0, 30, 0),
        50,
        _Material(
          ambient: const _Colour(0.8, 0.8, 0.8),
          diffuse: const _Colour(0.8, 0.8, 0.8),
        ),
      ),
    ],
    planes: [
      _Plane(
        const _Vec3(0, 25, 0),
        const _Vec3(0, 1, 0),
        const _Material(
          ambient: _Colour(0.2, 0.7, 1.0),
          diffuse: _Colour(0.2, 0.7, 1.0),
        ),
      ),
    ],
  ),

  // Reflective spheres scene
  _Scene(
    name: 'Reflective Spheres',
    eye: _sphericalToCartesian(800, 1.2, -0.4),
    ambientLight: const _Colour(0.15, 0.15, 0.15),
    lights: [
      _Light(const _Vec3(-600, -400, 800), const _Colour(1, 1, 1)),
      _Light(const _Vec3(600, -200, 600), const _Colour(0.6, 0.6, 0.6)),
    ],
    spheres: [
      _Sphere(
        const _Vec3(0, 0, 0),
        60,
        _Material(
          ambient: const _Colour(0.3, 0.05, 0.05),
          diffuse: const _Colour(0.4, 0.1, 0.1),
          specularN: 40,
          specularK: 0.5,
          reflected: const _Colour(0.4, 0.4, 0.4),
        ),
      ),
      _Sphere(
        const _Vec3(-90, 20, -60),
        40,
        _Material(
          ambient: const _Colour(0.05, 0.05, 0.3),
          diffuse: const _Colour(0.1, 0.1, 0.4),
          specularN: 40,
          specularK: 0.5,
          reflected: const _Colour(0.4, 0.4, 0.4),
        ),
      ),
      _Sphere(
        const _Vec3(90, 20, -60),
        40,
        _Material(
          ambient: const _Colour(0.05, 0.3, 0.05),
          diffuse: const _Colour(0.1, 0.4, 0.1),
          specularN: 40,
          specularK: 0.5,
          reflected: const _Colour(0.4, 0.4, 0.4),
        ),
      ),
    ],
    planes: [
      _Plane(
        const _Vec3(0, 60, 0),
        const _Vec3(0, 1, 0),
        const _Material(
          ambient: _Colour(0.3, 0.3, 0.3),
          diffuse: _Colour(0.5, 0.5, 0.5),
          reflected: _Colour(0.2, 0.2, 0.2),
        ),
      ),
    ],
  ),
];

/// Convert VB6 spherical coordinates (r, theta, phi) to Cartesian.
///
/// VB6 convention: Y = r*sin(phi), X = r*cos(phi)*cos(theta),
/// Z = r*cos(phi)*sin(theta).
_Vec3 _sphericalToCartesian(double r, double theta, double phi) {
  final y = r * sin(phi);
  final r2 = r * cos(phi);
  final x = r2 * cos(theta);
  final z = r2 * sin(theta);
  return _Vec3(x, y, z);
}

// ---------------------------------------------------------------------------
// Ray tracer core
// ---------------------------------------------------------------------------

/// Traces a single ray and returns the colour.
_Colour _traceRay(
  _Vec3 origin,
  _Vec3 direction,
  _Scene scene,
  int depth,
  int maxDepth,
) {
  final hit = _findClosestHit(origin, direction, scene);
  if (hit == null) return _Colour.black;
  return _shade(hit, origin, direction, scene, depth, maxDepth);
}

/// Find the closest intersection across all scene objects.
_HitInfo? _findClosestHit(_Vec3 origin, _Vec3 dir, _Scene scene) {
  _HitInfo? closest;
  for (final sphere in scene.spheres) {
    final h = sphere.intersect(origin, dir);
    if (h != null && (closest == null || h.t < closest.t)) closest = h;
  }
  for (final plane in scene.planes) {
    final h = plane.intersect(origin, dir);
    if (h != null && (closest == null || h.t < closest.t)) closest = h;
  }
  return closest;
}

/// Returns true if any object blocks the path from [origin] to [lightPos].
bool _inShadow(_Vec3 origin, _Vec3 lightPos, _Scene scene) {
  final toLight = lightPos - origin;
  final dist = toLight.length;
  final dir = toLight.normalized;
  for (final sphere in scene.spheres) {
    final h = sphere.intersect(origin, dir);
    if (h != null && h.t < dist) return true;
  }
  for (final plane in scene.planes) {
    final h = plane.intersect(origin, dir);
    if (h != null && h.t < dist) return true;
  }
  return false;
}

/// Compute the Phong-shaded colour at a hit point.
_Colour _shade(
  _HitInfo hit,
  _Vec3 eyeOrigin,
  _Vec3 rayDir,
  _Scene scene,
  int depth,
  int maxDepth,
) {
  final mat = hit.material;
  final n = hit.normal;
  final p = hit.point;

  // Ambient component.
  var colour = scene.ambientLight * mat.ambient;

  // View direction (towards the eye).
  final v = (eyeOrigin - p).normalized;

  for (final light in scene.lights) {
    if (_inShadow(p, light.position, scene)) continue;

    final l = (light.position - p).normalized;
    final lDotN = l.dot(n);
    if (lDotN <= 0) continue;

    // Diffuse.
    colour = colour +
        _Colour(
          light.intensity.r * mat.diffuse.r * lDotN,
          light.intensity.g * mat.diffuse.g * lDotN,
          light.intensity.b * mat.diffuse.b * lDotN,
        );

    // Specular.
    final lm = n.scale(2 * lDotN) - l;
    final lmDotV = lm.dot(v);
    if (lmDotV > 0) {
      final spec = mat.specularK * pow(lmDotV, mat.specularN).toDouble();
      colour = colour + light.intensity.scale(spec);
    }
  }

  // Reflection.
  if (depth < maxDepth && mat.isReflective) {
    // Incident direction negated, then reflected around normal.
    final vDotN = v.dot(n);
    final reflDir = n.scale(2 * vDotN) - v;
    final reflColour = _traceRay(p, reflDir, scene, depth + 1, maxDepth);
    colour = colour + mat.reflected * reflColour;
  }

  return colour.clamped;
}

// ---------------------------------------------------------------------------
// Camera helpers
// ---------------------------------------------------------------------------

/// Cross product of two vectors.
_Vec3 _cross(_Vec3 a, _Vec3 b) => _Vec3(
  a.y * b.z - a.z * b.y,
  a.z * b.x - a.x * b.z,
  a.x * b.y - a.y * b.x,
);

/// Threshold for detecting near-parallel vectors in camera setup.
const _parallelThreshold = 0.999;

/// Compute the camera right vector given a forward direction.
///
/// Uses world-up (0,1,0) unless forward is nearly parallel to it, in which
/// case it falls back to (0,0,1).
_Vec3 _cameraRight(_Vec3 forward) {
  const worldUp = _Vec3(0, 1, 0);
  const fallbackUp = _Vec3(0, 0, 1);
  final upChoice =
      forward.dot(worldUp).abs() > _parallelThreshold ? fallbackUp : worldUp;
  return _cross(forward, upChoice).normalized;
}

// ---------------------------------------------------------------------------
// Rendering
// ---------------------------------------------------------------------------

/// Renders the scene into an RGBA pixel buffer.
///
/// Uses the VB6 approach: the eye is conceptually placed at (0, 0, eyeR)
/// after transforming the scene so the eye lies on the Z axis. Rays are cast
/// through a projection plane at z=0 centred on the origin.
///
/// For simplicity (and since we already have the eye in world coordinates in
/// the scene), we cast rays directly from the eye through a virtual screen
/// in front of it.
Uint8List _renderScene(_Scene scene, int width, int height, int maxDepth) {
  final pixels = Uint8List(width * height * 4);

  // Build a simple camera: look from eye towards origin.
  final eye = scene.eye;
  final forward = (const _Vec3(0, 0, 0) - eye).normalized;
  final right = _cameraRight(forward);
  final up = _cross(right, forward);

  final aspectRatio = width / height;
  // Field of view: ~29 degrees half-angle, giving a reasonable view of scenes
  // at VB6-scale distances (eye ~800-1000 units from origin).
  const fovHalfAngle = 0.5;
  final halfH = tan(fovHalfAngle);
  final halfW = halfH * aspectRatio;

  for (var y = 0; y < height; y++) {
    final sy = 1.0 - 2.0 * y / (height - 1); // top = +1, bottom = -1
    for (var x = 0; x < width; x++) {
      final sx = 2.0 * x / (width - 1) - 1.0; // left = -1, right = +1

      final dir = (forward + right.scale(sx * halfW) + up.scale(sy * halfH))
          .normalized;

      final colour = _traceRay(eye, dir, scene, 0, maxDepth);

      final idx = (y * width + x) * 4;
      pixels[idx] = (colour.r * 255).round().clamp(0, 255);
      pixels[idx + 1] = (colour.g * 255).round().clamp(0, 255);
      pixels[idx + 2] = (colour.b * 255).round().clamp(0, 255);
      pixels[idx + 3] = 255;
    }
  }
  return pixels;
}

// ---------------------------------------------------------------------------
// Demo widget
// ---------------------------------------------------------------------------

/// Ray tracing demo replicating VBRay.frm.
class VbRayDemo extends StatefulWidget {
  static const _title = 'Chapter 17: Ray Tracing - VBRay';
  static const _renderSize = 256;
  static const _minDepth = 1;
  static const _maxDepth = 5;
  static const _defaultDepth = 2;
  static const _controlPanelWidth = 220.0;
  static const _statusFontSize = 13.0;
  static const _placeholderColor = Color(0xFF000080);

  const VbRayDemo({super.key});

  @override
  State<VbRayDemo> createState() => _VbRayDemoState();
}

class _VbRayDemoState extends State<VbRayDemo> {
  int _sceneIndex = 0;
  int _reflectionDepth = VbRayDemo._defaultDepth;
  ui.Image? _image;
  bool _rendering = false;
  String _statusText = 'Press Render to start.';

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(VbRayDemo._title)),
    body: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildControlPanel(),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  // --- Private build methods ------------------------------------------------

  Widget _buildControlPanel() => SizedBox(
    width: VbRayDemo._controlPanelWidth,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSceneSelector(),
          const SizedBox(height: 12),
          _buildDepthSlider(),
          const SizedBox(height: 16),
          _buildRenderButton(),
          const SizedBox(height: 12),
          _buildStatus(),
        ],
      ),
    ),
  );

  Widget _buildSceneSelector() => CompactRadioGroup<int>(
    label: 'Scene',
    value: _sceneIndex,
    items: List.generate(_scenes.length, (i) => i),
    nameOf: (i) => _scenes[i].name,
    onChanged: (i) => setState(() => _sceneIndex = i),
  );

  Widget _buildDepthSlider() => SliderControl(
    label: 'Reflection Depth',
    value: _reflectionDepth.toDouble(),
    min: VbRayDemo._minDepth.toDouble(),
    max: VbRayDemo._maxDepth.toDouble(),
    divisions: VbRayDemo._maxDepth - VbRayDemo._minDepth,
    displayValue: '$_reflectionDepth',
    onChanged: (v) => setState(() => _reflectionDepth = v.round()),
  );

  Widget _buildRenderButton() => ElevatedButton(
    onPressed: _rendering ? null : _render,
    child: Text(_rendering ? 'Rendering...' : 'Render'),
  );

  Widget _buildStatus() => Text(
    _statusText,
    style: const TextStyle(fontSize: VbRayDemo._statusFontSize),
  );

  Widget _buildCanvas() => Center(
    child: _image != null
        ? RawImage(image: _image, fit: BoxFit.contain)
        : Container(
            width: VbRayDemo._renderSize.toDouble(),
            height: VbRayDemo._renderSize.toDouble(),
            color: VbRayDemo._placeholderColor,
          ),
  );

  // --- Rendering ------------------------------------------------------------

  Future<void> _render() async {
    setState(() {
      _rendering = true;
      _statusText = 'Rendering...';
    });

    final stopwatch = Stopwatch()..start();
    final scene = _scenes[_sceneIndex];
    final size = VbRayDemo._renderSize;

    // Render synchronously in a microtask to keep it simple.
    // For a production app we would use an isolate.
    final pixels = _renderScene(scene, size, size, _reflectionDepth);
    stopwatch.stop();

    final image = await imageFromBytes(pixels, size, size);
    if (!mounted) {
      image.dispose();
      return;
    }

    final oldImage = _image;
    setState(() {
      _image = image;
      _rendering = false;
      final ms = stopwatch.elapsedMilliseconds;
      _statusText = 'Rendered in ${ms}ms\n'
          '${size}x$size pixels\n'
          'Depth: $_reflectionDepth';
    });
    oldImage?.dispose();
  }
}
