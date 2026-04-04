import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';
import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch16/Phong.frm — Phong per-pixel shading of a
/// sphere. Renders a tessellated sphere using the Phong illumination model with
/// ambient, diffuse, and specular components. Per-pixel normals are interpolated
/// across each face for smooth shading. Supports toggling multiple coloured
/// light sources (white, red, green, blue) and choosing sphere tessellation
/// quality (coarse / medium / fine).
class PhongDemo extends StatefulWidget {
  const PhongDemo({super.key});

  static const _title = 'Chapter 16: Shading - Phong';

  // --- Sphere tessellation ---
  static const _sphereRadius = 1.0;
  static const _coarseDivisions = 10;
  static const _mediumDivisions = 30;
  static const _fineDivisions = 100;

  // --- Camera ---
  static const _defaultEyeR = 10.0;
  static const _defaultEyeTheta = pi * 0.2;
  static const _defaultEyePhi = pi * 0.05;

  // --- Lighting ---
  static const _ambientLight = 50.0;
  static const _defaultSpecK = 0.5;
  static const _defaultSpecN = 50.0;
  static const _diffuseCoeff = 1.0;
  static const _ambientCoeff = 1.0;

  // --- Render ---
  static const _renderSize = 400;
  static const _viewScale = 180.0; // pixels per world unit
  static const _zScale = 1.0;
  static const _spinnerSize = 16.0;
  static const _spinnerStrokeWidth = 2.0;
  static const _sliderWidth = 250.0;

  // --- Light source definitions ---
  static const _lightDefs = [
    _LightDef(-300, 500, 1000, 200, 200, 200, 'White'),
    _LightDef(-200, 200, 1000, 200, 0, 0, 'Red'),
    _LightDef(300, -500, 300, 0, 200, 0, 'Green'),
    _LightDef(1000, 300, -300, 0, 0, 200, 'Blue'),
  ];

  // --- Slider ranges ---
  static const _minSpecN = 1.0;
  static const _maxSpecN = 200.0;
  static const _minSpecK = 0.0;
  static const _maxSpecK = 2.0;
  static const _specKDivisions = 40;
  static const _specNDivisions = 199;

  // --- PointsToST thresholds ---
  static const _stEpsilon = 0.001;
  static const _stTolerance = 0.00001;

  @override
  State<PhongDemo> createState() => _PhongDemoState();
}

/// Scene names for the radio selector.
enum _SphereQuality {
  coarse('Coarse', PhongDemo._coarseDivisions),
  medium('Medium', PhongDemo._mediumDivisions),
  fine('Fine', PhongDemo._fineDivisions);

  const _SphereQuality(this.label, this.divisions);
  final String label;
  final int divisions;
}

class _PhongDemoState extends State<PhongDemo> {
  _SphereQuality _quality = _SphereQuality.medium;
  final _lightsEnabled = [true, false, false, false];
  double _specularK = PhongDemo._defaultSpecK;
  double _specularN = PhongDemo._defaultSpecN;
  ui.Image? _image;
  bool _rendering = false;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(PhongDemo._title)),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildControls(),
              const SizedBox(height: 12),
              Expanded(child: _buildImageArea()),
            ],
          ),
        ),
      );

  // ---------------------------------------------------------------------------
  // Controls
  // ---------------------------------------------------------------------------

  Widget _buildControls() => Wrap(
        spacing: 24,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _buildQualitySelector(),
          _buildLightToggles(),
          _buildSpecularControls(),
          _buildDrawButton(),
        ],
      );

  Widget _buildQualitySelector() => CompactRadioGroup<_SphereQuality>(
        label: 'Sphere',
        value: _quality,
        items: _SphereQuality.values,
        nameOf: (q) => q.label,
        onChanged: (v) => setState(() => _quality = v),
      );

  Widget _buildLightToggles() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Lights: ',
              style: TextStyle(fontWeight: FontWeight.bold)),
          for (var i = 0; i < PhongDemo._lightDefs.length; i++)
            _buildLightCheckbox(i),
        ],
      );

  Widget _buildLightCheckbox(int index) {
    final def = PhongDemo._lightDefs[index];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Checkbox(
          value: _lightsEnabled[index],
          onChanged: (v) {
            setState(() => _lightsEnabled[index] = v ?? false);
          },
        ),
        Text(def.label),
      ],
    );
  }

  Widget _buildSpecularControls() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: PhongDemo._sliderWidth,
            child: SliderControl(
              label: 'Spec K',
              value: _specularK,
              min: PhongDemo._minSpecK,
              max: PhongDemo._maxSpecK,
              divisions: PhongDemo._specKDivisions,
              displayValue: _specularK.toStringAsFixed(2),
              onChanged: (v) => setState(() => _specularK = v),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: PhongDemo._sliderWidth,
            child: SliderControl(
              label: 'Spec N',
              value: _specularN,
              min: PhongDemo._minSpecN,
              max: PhongDemo._maxSpecN,
              divisions: PhongDemo._specNDivisions,
              displayValue: _specularN.round().toString(),
              onChanged: (v) => setState(() => _specularN = v),
            ),
          ),
        ],
      );

  Widget _buildDrawButton() => ElevatedButton(
        onPressed: _rendering ? null : _render,
        child: _rendering
            ? const SizedBox(
                width: PhongDemo._spinnerSize,
                height: PhongDemo._spinnerSize,
                child: CircularProgressIndicator(
                    strokeWidth: PhongDemo._spinnerStrokeWidth),
              )
            : const Text('Draw'),
      );

  // ---------------------------------------------------------------------------
  // Image area
  // ---------------------------------------------------------------------------

  Widget _buildImageArea() {
    if (_image == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: RawImage(
        image: _image,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Rendering
  // ---------------------------------------------------------------------------

  Future<void> _render() async {
    setState(() => _rendering = true);

    final pixels = _renderPhongSphere();
    final image = await imageFromBytes(
      pixels,
      PhongDemo._renderSize,
      PhongDemo._renderSize,
    );
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _image?.dispose();
      _image = image;
      _rendering = false;
    });
  }

  /// Renders the Phong-shaded sphere into a pixel buffer.
  ///
  /// Tessellates the sphere into quadrilateral patches, projects each patch,
  /// then for every pixel inside the patch, interpolates the surface normal
  /// and position from the vertices and computes Phong lighting.
  Uint8List _renderPhongSphere() {
    final size = PhongDemo._renderSize;
    final pixels = Uint8List(size * size * 4);

    // Camera in Cartesian coordinates.
    const eyeR = PhongDemo._defaultEyeR;
    const eyeTheta = PhongDemo._defaultEyeTheta;
    const eyePhi = PhongDemo._defaultEyePhi;
    final eyeY = eyeR * sin(eyePhi);
    final eyeR2 = eyeR * cos(eyePhi);
    final eyeX = eyeR2 * cos(eyeTheta);
    final eyeZ = eyeR2 * sin(eyeTheta);

    // Build projection matrix (same pipeline as the VB6 code).
    final projector = Matrix4x4.project(
      r: eyeR,
      phi: eyePhi,
      theta: eyeTheta,
    );
    // Scale and translate into pixel coordinates.
    final scaleM = Matrix4x4.scale(
        PhongDemo._viewScale, -PhongDemo._viewScale, PhongDemo._zScale);
    final halfSize = size / 2;
    final translateM = Matrix4x4.translate(halfSize, halfSize, 0);
    final fullMatrix = projector * scaleM * translateM;

    // Collect enabled lights.
    final lights = <_LightDef>[];
    for (var i = 0; i < PhongDemo._lightDefs.length; i++) {
      if (_lightsEnabled[i]) lights.add(PhongDemo._lightDefs[i]);
    }

    // Tessellate the sphere and render each patch.
    final divisions = _quality.divisions;
    const radius = PhongDemo._sphereRadius;
    final dTheta = 2 * pi / divisions;
    final dPhi = pi / divisions;

    for (var t = 0; t < divisions; t++) {
      final theta1 = t * dTheta;
      final theta2 = theta1 + dTheta;

      var phi1 = -pi / 2;
      // Bottom-most row starts at south pole.
      var x11 = 0.0, y11 = -radius, z11 = 0.0;
      var x21 = 0.0, y21 = -radius, z21 = 0.0;

      for (var p = 0; p < divisions; p++) {
        final phi2 = phi1 + dPhi;

        final y12 = radius * sin(phi2);
        final rr2 = radius * cos(phi2);
        final x12 = rr2 * cos(theta1);
        final z12 = rr2 * sin(theta1);

        final y22 = radius * sin(phi2);
        final x22 = rr2 * cos(theta2);
        final z22 = rr2 * sin(theta2);

        // Build the quad (or triangle at poles).
        // Vertices in original (world) coords; normals = vertex / radius.
        _Face face;
        if (p == 0) {
          // Bottom triangle: v1=pole, v2=(theta1,phi2), v3=(theta2,phi2)
          // Duplicate v3 as v4 to form a degenerate quad.
          face = _Face(
            x11, y11, z11, x11, y11, z11,
            x12, y12, z12, x12, y12, z12,
            x22, y22, z22, x22, y22, z22,
            x22, y22, z22, x22, y22, z22,
          );
        } else if (p == divisions - 1) {
          // Top triangle: v1=(theta1,phi1), v2=pole, v3=(theta2,phi1)
          // Duplicate v3 as v4.
          face = _Face(
            x11, y11, z11, x11, y11, z11,
            x12, y12, z12, x12, y12, z12,
            x21, y21, z21, x21, y21, z21,
            x21, y21, z21, x21, y21, z21,
          );
        } else {
          face = _Face(
            x11, y11, z11, x11, y11, z11,
            x12, y12, z12, x12, y12, z12,
            x22, y22, z22, x22, y22, z22,
            x21, y21, z21, x21, y21, z21,
          );
        }

        // Back-face cull: if dot(normal, view) >= 0, face points away.
        final faceNx = face.nx1 + face.nx2 + face.nx3 + face.nx4;
        final faceNy = face.ny1 + face.ny2 + face.ny3 + face.ny4;
        final faceNz = face.nz1 + face.nz2 + face.nz3 + face.nz4;
        final viewDx = face.x1 - eyeX;
        final viewDy = face.y1 - eyeY;
        final viewDz = face.z1 - eyeZ;
        if (viewDx * faceNx + viewDy * faceNy + viewDz * faceNz >= 0) {
          // Face points away from camera — skip.
          x11 = x12;
          y11 = y12;
          z11 = z12;
          x21 = x22;
          y21 = y22;
          z21 = z22;
          phi1 = phi2;
          continue;
        }

        // Project the four corners to screen coordinates.
        final (tx1, ty1) = fullMatrix.apply(face.x1, face.y1, face.z1);
        final (tx2, ty2) = fullMatrix.apply(face.x2, face.y2, face.z2);
        final (tx3, ty3) = fullMatrix.apply(face.x3, face.y3, face.z3);
        final (tx4, ty4) = fullMatrix.apply(face.x4, face.y4, face.z4);

        // Rasterise the projected quad.
        _rasteriseQuad(
          pixels, size, face, lights, eyeX, eyeY, eyeZ,
          tx1, ty1, tx2, ty2, tx3, ty3, tx4, ty4,
        );

        x11 = x12;
        y11 = y12;
        z11 = z12;
        x21 = x22;
        y21 = y22;
        z21 = z22;
        phi1 = phi2;
      }
    }

    return pixels;
  }

  /// Rasterises a single projected quadrilateral with Phong shading.
  void _rasteriseQuad(
    Uint8List pixels,
    int size,
    _Face face,
    List<_LightDef> lights,
    double eyeX,
    double eyeY,
    double eyeZ,
    double tx1,
    double ty1,
    double tx2,
    double ty2,
    double tx3,
    double ty3,
    double tx4,
    double ty4,
  ) {
    // Bounding box of the projected quad.
    final minX =
        [tx1, tx2, tx3, tx4].reduce(min).floor().clamp(0, size - 1);
    final maxX =
        [tx1, tx2, tx3, tx4].reduce(max).ceil().clamp(0, size - 1);
    final minY =
        [ty1, ty2, ty3, ty4].reduce(min).floor().clamp(0, size - 1);
    final maxY =
        [ty1, ty2, ty3, ty4].reduce(max).ceil().clamp(0, size - 1);

    for (var py = minY; py <= maxY; py++) {
      for (var px = minX; px <= maxX; px++) {
        // Find (s, t) parameters for this pixel in the quad.
        // The VB6 code maps: pt3->pt2 along s=0..1, pt4->pt1 along s=0..1
        // with t interpolating between those edges.
        final st = _pointToST(
          px.toDouble(), py.toDouble(),
          tx3, ty3, tx2, ty2, tx4, ty4, tx1, ty1,
        );
        if (st == null) continue;
        final (s, t) = st;

        // Interpolate normal.
        var nx = _bilinear(s, t, face.nx3, face.nx2, face.nx4, face.nx1);
        var ny = _bilinear(s, t, face.ny3, face.ny2, face.ny4, face.ny1);
        var nz = _bilinear(s, t, face.nz3, face.nz2, face.nz4, face.nz1);
        final nLen = sqrt(nx * nx + ny * ny + nz * nz);
        if (nLen == 0) continue;
        nx /= nLen;
        ny /= nLen;
        nz /= nLen;

        // Interpolate world position.
        final ptx = _bilinear(s, t, face.x3, face.x2, face.x4, face.x1);
        final pty = _bilinear(s, t, face.y3, face.y2, face.y4, face.y1);
        final ptz = _bilinear(s, t, face.z3, face.z2, face.z4, face.z1);

        // Phong lighting.
        final (r, g, b) =
            _phongColor(ptx, pty, ptz, nx, ny, nz, lights, eyeX, eyeY, eyeZ);

        final idx = (py * size + px) * 4;
        pixels[idx] = r;
        pixels[idx + 1] = g;
        pixels[idx + 2] = b;
        pixels[idx + 3] = 255;
      }
    }
  }

  /// Bilinear interpolation: s goes from v1->v3, t goes from v1->v2.
  static double _bilinear(
          double s, double t, double v1, double v2, double v3, double v4) {
    final va = v1 + t * (v2 - v1);
    final vb = v3 + t * (v4 - v3);
    return va + s * (vb - va);
  }

  /// Finds bilinear (s, t) coordinates for point (px, py) inside the quad
  /// defined by (x1,y1)..(x4,y4). Returns null if outside.
  ///
  /// Port of VB6 PointsToST.
  static (double, double)? _pointToST(
    double px,
    double py,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
    double x4,
    double y4,
  ) {
    final ax = x2 - x1;
    final ay = y2 - y1;
    final bx = x4 - x3;
    final by = y4 - y3;
    final cx = x3 - x1;
    final cy = y3 - y1;
    final dx = px - x1;
    final dy = py - y1;
    final ex = bx - ax;
    final ey = by - ay;

    final a = -ax * ey + ay * ex;
    final b = ey * dx - dy * ex + ay * cx - ax * cy;
    final c = dx * cy - dy * cx;

    final det = b * b - 4 * a * c;
    if (det < 0 || b.abs() <= PhongDemo._stEpsilon) return null;

    double t;
    if (a.abs() < PhongDemo._stEpsilon) {
      t = -c / b;
    } else {
      t = (-b - sqrt(det)) / (2 * a);
    }

    double s;
    var denom = cx + ex * t;
    if (denom.abs() > PhongDemo._stEpsilon) {
      s = (dx - ax * t) / denom;
    } else {
      denom = cy + ey * t;
      if (denom.abs() > PhongDemo._stEpsilon) {
        s = (dy - ay * t) / denom;
      } else {
        return null;
      }
    }

    if (t < -PhongDemo._stTolerance ||
        t > 1 + PhongDemo._stTolerance ||
        s < -PhongDemo._stTolerance ||
        s > 1 + PhongDemo._stTolerance) {
      return null;
    }

    return (s, t);
  }

  /// Computes Phong illumination colour at a surface point.
  (int, int, int) _phongColor(
    double hitX,
    double hitY,
    double hitZ,
    double nx,
    double ny,
    double nz,
    List<_LightDef> lights,
    double eyeX,
    double eyeY,
    double eyeZ,
  ) {
    var rAccum = 0.0;
    var gAccum = 0.0;
    var bAccum = 0.0;

    for (final light in lights) {
      // Diffuse: unit vector toward light.
      var lx = light.x - hitX;
      var ly = light.y - hitY;
      var lz = light.z - hitZ;
      final lLen = sqrt(lx * lx + ly * ly + lz * lz);
      lx /= lLen;
      ly /= lLen;
      lz /= lLen;

      final nDotL = nx * lx + ny * ly + nz * lz;
      if (nDotL <= 0) continue;

      final diffuse = nDotL * PhongDemo._diffuseCoeff;
      rAccum += light.r * diffuse;
      gAccum += light.g * diffuse;
      bAccum += light.b * diffuse;

      // Specular: reflection vector R = 2 * N * (N.L) - L.
      final rx = 2 * nx * nDotL - lx;
      final ry = 2 * ny * nDotL - ly;
      final rz = 2 * nz * nDotL - lz;

      // View vector toward eye.
      var vx = eyeX - hitX;
      var vy = eyeY - hitY;
      var vz = eyeZ - hitZ;
      final vLen = sqrt(vx * vx + vy * vy + vz * vz);
      vx /= vLen;
      vy /= vLen;
      vz /= vLen;

      final rDotV = rx * vx + ry * vy + rz * vz;
      if (rDotV > 0) {
        final specular = _specularK * pow(rDotV, _specularN);
        rAccum += light.r * specular;
        gAccum += light.g * specular;
        bAccum += light.b * specular;
      }
    }

    // Ambient.
    rAccum += PhongDemo._ambientLight * PhongDemo._ambientCoeff;
    gAccum += PhongDemo._ambientLight * PhongDemo._ambientCoeff;
    bAccum += PhongDemo._ambientLight * PhongDemo._ambientCoeff;

    return (
      rAccum.round().clamp(0, 255),
      gAccum.round().clamp(0, 255),
      bAccum.round().clamp(0, 255),
    );
  }
}

// -----------------------------------------------------------------------------
// Data classes
// -----------------------------------------------------------------------------

/// Light source definition with position and RGB intensity.
class _LightDef {
  final double x, y, z;
  final double r, g, b;
  final String label;

  const _LightDef(
      this.x, this.y, this.z, this.r, this.g, this.b, this.label);
}

/// A quadrilateral face with four vertices and four vertex normals.
class _Face {
  final double x1, y1, z1, nx1, ny1, nz1;
  final double x2, y2, z2, nx2, ny2, nz2;
  final double x3, y3, z3, nx3, ny3, nz3;
  final double x4, y4, z4, nx4, ny4, nz4;

  _Face(
    this.x1, this.y1, this.z1, double nx1, double ny1, double nz1,
    this.x2, this.y2, this.z2, double nx2, double ny2, double nz2,
    this.x3, this.y3, this.z3, double nx3, double ny3, double nz3,
    this.x4, this.y4, this.z4, double nx4, double ny4, double nz4,
  )   : nx1 = _unitX(nx1, ny1, nz1),
        ny1 = _unitY(nx1, ny1, nz1),
        nz1 = _unitZ(nx1, ny1, nz1),
        nx2 = _unitX(nx2, ny2, nz2),
        ny2 = _unitY(nx2, ny2, nz2),
        nz2 = _unitZ(nx2, ny2, nz2),
        nx3 = _unitX(nx3, ny3, nz3),
        ny3 = _unitY(nx3, ny3, nz3),
        nz3 = _unitZ(nx3, ny3, nz3),
        nx4 = _unitX(nx4, ny4, nz4),
        ny4 = _unitY(nx4, ny4, nz4),
        nz4 = _unitZ(nx4, ny4, nz4);

  static double _len(double x, double y, double z) =>
      sqrt(x * x + y * y + z * z);

  static double _unitX(double x, double y, double z) {
    final l = _len(x, y, z);
    return l == 0 ? 0 : x / l;
  }

  static double _unitY(double x, double y, double z) {
    final l = _len(x, y, z);
    return l == 0 ? 0 : y / l;
  }

  static double _unitZ(double x, double y, double z) {
    final l = _len(x, y, z);
    return l == 0 ? 0 : z / l;
  }
}
