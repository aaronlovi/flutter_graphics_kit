import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Extracts the integer red channel [0, 255] from a [Color].
int _red(Color c) => colorToRgb(c).$1;

/// Extracts the integer green channel [0, 255] from a [Color].
int _green(Color c) => colorToRgb(c).$2;

/// Extracts the integer blue channel [0, 255] from a [Color].
int _blue(Color c) => colorToRgb(c).$3;

void main() {
  group('colorToRgb', () {
    test('extracts opaque white', () {
      final (r, g, b) = colorToRgb(const Color(0xFFFFFFFF));
      expect(r, 255);
      expect(g, 255);
      expect(b, 255);
    });

    test('extracts opaque black', () {
      final (r, g, b) = colorToRgb(const Color(0xFF000000));
      expect(r, 0);
      expect(g, 0);
      expect(b, 0);
    });

    test('extracts specific channels', () {
      final (r, g, b) = colorToRgb(const Color(0xFFFF8040));
      expect(r, 255);
      expect(g, 128);
      expect(b, 64);
    });

    test('handles mid-grey', () {
      final (r, g, b) = colorToRgb(const Color(0xFF808080));
      expect(r, 128);
      expect(g, 128);
      expect(b, 128);
    });

    test('ignores alpha channel', () {
      final (r1, g1, b1) = colorToRgb(const Color(0x00FF0000));
      final (r2, g2, b2) = colorToRgb(const Color(0xFFFF0000));
      expect(r1, r2);
      expect(g1, g2);
      expect(b1, b2);
    });
  });
  // ── computeDiffuseLighting ────────────────────────────────────────────────

  group('computeDiffuseLighting', () {
    test('light directly facing surface produces max diffuse', () {
      // Surface at origin, normal pointing up (+Y), light directly above.
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: [light],
      );
      // N . L = 1.0, so colour = 200 * 1.0 * 1.0 = 200.
      expect(color, const Color.fromARGB(255, 200, 200, 200));
    });

    test('light behind surface produces no diffuse (clamped to 0)', () {
      // Normal points up, light is below the surface.
      final light = LightSource(
        position: const Vec3(0, -10, 0),
        r: 200,
        g: 200,
        b: 200,
      );
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: [light],
      );
      expect(color, const Color(0xFF000000));
    });

    test('light at 45 degrees produces cos(45) diffuse', () {
      // Light at (10, 10, 0), normal up. N.L = cos(45) ≈ 0.7071.
      final light = LightSource(
        position: const Vec3(10, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: [light],
      );
      final expected = (200 * cos(pi / 4)).round();
      expect(_red(color), expected);
      expect(_green(color), expected);
      expect(_blue(color), expected);
    });

    test('light at 90 degrees (grazing) produces no diffuse', () {
      // Light directly to the right, normal points up.
      final light = LightSource(
        position: const Vec3(10, 0, 0),
        r: 200,
        g: 200,
        b: 200,
      );
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: [light],
      );
      expect(color, const Color(0xFF000000));
    });

    test('diffuse coefficients tint the colour', () {
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: [light],
        diffuseCoefficients: const Vec3(1, 0.5, 0),
      );
      expect(_red(color), 200);
      expect(_green(color), 100);
      expect(_blue(color), 0);
    });

    test('multiple lights sum correctly', () {
      final lights = [
        LightSource(position: const Vec3(0, 10, 0), r: 100, g: 0, b: 0),
        LightSource(position: const Vec3(0, 10, 0), r: 0, g: 80, b: 0),
        LightSource(position: const Vec3(0, 10, 0), r: 0, g: 0, b: 60),
      ];
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: lights,
      );
      expect(color, const Color.fromARGB(255, 100, 80, 60));
    });

    test('black light produces no contribution', () {
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: [LightSource.black],
      );
      expect(color, const Color(0xFF000000));
    });

    test('zero-length normal produces black', () {
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: Vec3.zero,
        lights: [light],
      );
      expect(color, const Color(0xFF000000));
    });

    test('un-normalized normal gives same result as normalized', () {
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );
      final color1 = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: [light],
      );
      final color2 = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 5, 0), // not unit length
        lights: [light],
      );
      expect(color1, color2);
    });

    test('empty lights list produces black', () {
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: [],
      );
      expect(color, const Color(0xFF000000));
    });

    test('channels clamp to 255', () {
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 500,
        g: 500,
        b: 500,
      );
      final color = computeDiffuseLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        lights: [light],
      );
      expect(color, const Color.fromARGB(255, 255, 255, 255));
    });
  });

  // ── computePhongLighting ──────────────────────────────────────────────────

  group('computePhongLighting', () {
    test('ambient is constant regardless of geometry', () {
      const ambientIntensity = 80.0;
      final material = Material(
        ambient: const Vec3(1, 0.5, 0.25),
        diffuse: const Vec3(0, 0, 0), // no diffuse
        specularK: 0,
        specularN: 1,
      );

      // Light behind the surface — no diffuse/specular contribution.
      final light = LightSource(
        position: const Vec3(0, -10, 0),
        r: 200,
        g: 200,
        b: 200,
      );

      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(0, 5, 0),
        lights: [light],
        material: material,
        ambientIntensity: ambientIntensity,
      );

      expect(_red(color), (80.0 * 1.0).round());
      expect(_green(color), (80.0 * 0.5).round());
      expect(_blue(color), (80.0 * 0.25).round());
    });

    test('ambient is added even with no lights', () {
      const ambientIntensity = 100.0;
      final material = Material(
        ambient: const Vec3(1, 1, 1),
        diffuse: const Vec3(1, 1, 1),
        specularK: 0.5,
        specularN: 50,
      );

      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(0, 5, 0),
        lights: [],
        material: material,
        ambientIntensity: ambientIntensity,
      );

      expect(color, const Color.fromARGB(255, 100, 100, 100));
    });

    test('diffuse component matches Lambertian formula', () {
      final material = Material(
        ambient: const Vec3(0, 0, 0),
        diffuse: const Vec3(1, 1, 1),
        specularK: 0, // no specular
        specularN: 1,
      );
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );

      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(0, 5, 0),
        lights: [light],
        material: material,
        ambientIntensity: 0,
      );

      // N.L = 1.0, diffuseCoeff = 1.0 → 200.
      expect(color, const Color.fromARGB(255, 200, 200, 200));
    });

    test('specular highlight at reflection angle', () {
      // Set up so the reflection vector aligns perfectly with the view vector.
      // Normal = (0, 1, 0). Light at (0, 10, 0) → L = (0, 1, 0).
      // R = 2*1*(0,1,0) - (0,1,0) = (0, 1, 0).
      // Eye at (0, 10, 0) → V = (0, 1, 0). R.V = 1.0.
      final material = Material(
        ambient: const Vec3(0, 0, 0),
        diffuse: const Vec3(0, 0, 0), // isolate specular
        specularK: 1.0,
        specularN: 50,
      );
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );

      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(0, 10, 0),
        lights: [light],
        material: material,
        ambientIntensity: 0,
      );

      // R.V = 1.0, specular = 1.0 * pow(1.0, 50) = 1.0. Colour = 200.
      expect(color, const Color.fromARGB(255, 200, 200, 200));
    });

    test('specular falls off with angle from reflection', () {
      // Light directly above, eye off to the side.
      final material = Material(
        ambient: const Vec3(0, 0, 0),
        diffuse: const Vec3(0, 0, 0),
        specularK: 1.0,
        specularN: 50,
      );
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );

      // Eye off-axis so R.V < 1.
      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(5, 10, 0),
        lights: [light],
        material: material,
        ambientIntensity: 0,
      );

      // Should be dimmer than perfect reflection (200).
      expect(_red(color), lessThan(200));
    });

    test('no specular when reflection and view are opposite', () {
      // Light above, eye below — R.V is negative.
      final material = Material(
        ambient: const Vec3(0, 0, 0),
        diffuse: const Vec3(0, 0, 0),
        specularK: 1.0,
        specularN: 50,
      );
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );

      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(0, -10, 0),
        lights: [light],
        material: material,
        ambientIntensity: 0,
      );

      expect(color, const Color(0xFF000000));
    });

    test('multiple lights sum correctly', () {
      final material = Material(
        ambient: const Vec3(0, 0, 0),
        diffuse: const Vec3(1, 1, 1),
        specularK: 0,
        specularN: 1,
      );
      final lights = [
        LightSource(position: const Vec3(0, 10, 0), r: 80, g: 0, b: 0),
        LightSource(position: const Vec3(0, 10, 0), r: 0, g: 60, b: 0),
        LightSource(position: const Vec3(0, 10, 0), r: 0, g: 0, b: 40),
      ];

      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(0, 5, 0),
        lights: lights,
        material: material,
        ambientIntensity: 0,
      );

      expect(color, const Color.fromARGB(255, 80, 60, 40));
    });

    test('black light produces no contribution', () {
      final material = Material.defaultMaterial;
      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(0, 5, 0),
        lights: [LightSource.black],
        material: material,
        ambientIntensity: 0,
      );

      expect(color, const Color(0xFF000000));
    });

    test('zero-length normal produces ambient only', () {
      const ambientIntensity = 60.0;
      final material = Material(
        ambient: const Vec3(1, 1, 1),
        diffuse: const Vec3(1, 1, 1),
        specularK: 1,
        specularN: 50,
      );
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 200,
        g: 200,
        b: 200,
      );

      final color = computePhongLighting(
        point: Vec3.zero,
        normal: Vec3.zero,
        eye: const Vec3(0, 5, 0),
        lights: [light],
        material: material,
        ambientIntensity: ambientIntensity,
      );

      expect(color, const Color.fromARGB(255, 60, 60, 60));
    });

    test('channels clamp to 255 with bright lights', () {
      final material = Material(
        ambient: const Vec3(1, 1, 1),
        diffuse: const Vec3(1, 1, 1),
        specularK: 1,
        specularN: 1,
      );
      final light = LightSource(
        position: const Vec3(0, 10, 0),
        r: 500,
        g: 500,
        b: 500,
      );

      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(0, 10, 0),
        lights: [light],
        material: material,
        ambientIntensity: 100,
      );

      expect(_red(color), 255);
      expect(_green(color), 255);
      expect(_blue(color), 255);
    });

    test('default ambient intensity is 50', () {
      final material = Material(
        ambient: const Vec3(1, 1, 1),
        diffuse: const Vec3(0, 0, 0),
        specularK: 0,
        specularN: 1,
      );

      final color = computePhongLighting(
        point: Vec3.zero,
        normal: const Vec3(0, 1, 0),
        eye: const Vec3(0, 5, 0),
        lights: [],
        material: material,
      );

      expect(color, const Color.fromARGB(255, 50, 50, 50));
    });
  });

  // ── reflectVector ─────────────────────────────────────────────────────────

  group('reflectVector', () {
    test('reflection of vertical incident about vertical normal is vertical',
        () {
      final result = reflectVector(const Vec3(0, 1, 0), const Vec3(0, 1, 0));
      expect(result.x, closeTo(0, 1e-12));
      expect(result.y, closeTo(1, 1e-12));
      expect(result.z, closeTo(0, 1e-12));
    });

    test('reflection about X-axis normal', () {
      // Incident = (1, 1, 0) normalised, normal = (1, 0, 0).
      // N.I = 1/sqrt(2). R = 2 * 1/sqrt(2) * (1,0,0) - (1,1,0)/sqrt(2)
      //     = (2/sqrt(2) - 1/sqrt(2), -1/sqrt(2), 0) = (1/sqrt(2), -1/sqrt(2), 0).
      final incident = const Vec3(1, 1, 0).normalized;
      final result = reflectVector(incident, const Vec3(1, 0, 0));
      final s = 1 / sqrt(2);
      expect(result.x, closeTo(s, 1e-12));
      expect(result.y, closeTo(-s, 1e-12));
      expect(result.z, closeTo(0, 1e-12));
    });

    test('reflection preserves unit length', () {
      final incident = const Vec3(1, 2, 3).normalized;
      final normal = const Vec3(0, 1, 0);
      final result = reflectVector(incident, normal);
      expect(result.length, closeTo(1, 1e-12));
    });
  });

  // ── LightSource validation ────────────────────────────────────────────────

  group('LightSource validation', () {
    for (final (name, r, g, b) in [
      ('NaN r', double.nan, 0.0, 0.0),
      ('infinity g', 0.0, double.infinity, 0.0),
      ('-infinity b', 0.0, 0.0, double.negativeInfinity),
    ]) {
      test('throws ArgumentError for $name', () {
        expect(
          () => LightSource(position: Vec3.zero, r: r, g: g, b: b),
          throwsArgumentError,
        );
      });
    }
  });

  // ── Material validation ───────────────────────────────────────────────────

  group('Material validation', () {
    for (final (desc, specularK, specularN) in [
      ('NaN specularK', double.nan, 50.0),
      ('infinity specularN', 0.5, double.infinity),
      ('negative specularN', 0.5, -1.0),
    ]) {
      test('throws ArgumentError for $desc', () {
        expect(
          () => Material(
            ambient: const Vec3(1, 1, 1),
            diffuse: const Vec3(1, 1, 1),
            specularK: specularK,
            specularN: specularN,
          ),
          throwsArgumentError,
        );
      });
    }

    test('specularN = 0 is valid', () {
      expect(
        () => Material(
          ambient: const Vec3(1, 1, 1),
          diffuse: const Vec3(1, 1, 1),
          specularK: 0.5,
          specularN: 0,
        ),
        returnsNormally,
      );
    });
  });

  // ── computePhongLighting validation ───────────────────────────────────────

  group('computePhongLighting validation', () {
    for (final (desc, intensity) in [
      ('NaN ambientIntensity', double.nan),
      ('infinity ambientIntensity', double.infinity),
    ]) {
      test('throws ArgumentError for $desc', () {
        expect(
          () => computePhongLighting(
            point: Vec3.zero,
            normal: const Vec3(0, 1, 0),
            eye: const Vec3(0, 5, 0),
            lights: [],
            material: Material.defaultMaterial,
            ambientIntensity: intensity,
          ),
          throwsArgumentError,
        );
      });
    }
  });
}
