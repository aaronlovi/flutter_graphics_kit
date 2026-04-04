import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  const tolerance = 1e-10;

  group('Matrix4x4 — identity', () {
    test('apply returns same x and y', () {
      final mat = Matrix4x4.identity();
      final (x, y) = mat.apply(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(5, tolerance));
    });

    test('apply3d returns same point', () {
      final mat = Matrix4x4.identity();
      final (x, y, z) = mat.apply3d(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(5, tolerance));
      expect(z, closeTo(7, tolerance));
    });
  });

  group('Matrix4x4 — translate', () {
    test('shifts point correctly', () {
      final mat = Matrix4x4.translate(10, 20, 30);
      final (x, y, z) = mat.apply3d(1, 2, 3);
      expect(x, closeTo(11, tolerance));
      expect(y, closeTo(22, tolerance));
      expect(z, closeTo(33, tolerance));
    });

    test('apply returns shifted x and y', () {
      final mat = Matrix4x4.translate(5, -3, 100);
      final (x, y) = mat.apply(1, 2, 3);
      expect(x, closeTo(6, tolerance));
      expect(y, closeTo(-1, tolerance));
    });
  });

  group('Matrix4x4 — scale', () {
    test('scales each axis independently', () {
      final mat = Matrix4x4.scale(2, 3, 4);
      final (x, y, z) = mat.apply3d(5, 6, 7);
      expect(x, closeTo(10, tolerance));
      expect(y, closeTo(18, tolerance));
      expect(z, closeTo(28, tolerance));
    });

    test('zero scale collapses axis', () {
      final mat = Matrix4x4.scale(0, 1, 1);
      final (x, y, z) = mat.apply3d(99, 5, 7);
      expect(x, closeTo(0, tolerance));
      expect(y, closeTo(5, tolerance));
      expect(z, closeTo(7, tolerance));
    });
  });

  group('Matrix4x4 — rotateX', () {
    test('90 degrees rotates Y to Z', () {
      final mat = Matrix4x4.rotateX(pi / 2);
      final (x, y, z) = mat.apply3d(0, 1, 0);
      expect(x, closeTo(0, tolerance));
      expect(y, closeTo(0, tolerance));
      expect(z, closeTo(1, tolerance));
    });

    test('360 degrees returns original point', () {
      final mat = Matrix4x4.rotateX(2 * pi);
      final (x, y, z) = mat.apply3d(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(5, tolerance));
      expect(z, closeTo(7, tolerance));
    });
  });

  group('Matrix4x4 — rotateY', () {
    test('90 degrees rotates Z to X', () {
      final mat = Matrix4x4.rotateY(pi / 2);
      final (x, y, z) = mat.apply3d(0, 0, 1);
      expect(x, closeTo(1, tolerance));
      expect(y, closeTo(0, tolerance));
      expect(z, closeTo(0, tolerance));
    });
  });

  group('Matrix4x4 — rotateZ', () {
    test('90 degrees rotates X to Y', () {
      final mat = Matrix4x4.rotateZ(pi / 2);
      final (x, y, z) = mat.apply3d(1, 0, 0);
      expect(x, closeTo(0, tolerance));
      expect(y, closeTo(1, tolerance));
      expect(z, closeTo(0, tolerance));
    });
  });

  group('Matrix4x4 — multiplication', () {
    test('(A * B).apply equals B.apply(A.apply3d(point))', () {
      final a = Matrix4x4.translate(10, 20, 30);
      final b = Matrix4x4.scale(2, 3, 4);
      final ab = a * b;

      // In row-vector convention, point * A * B means apply A first, then B.
      final (ax, ay, az) = a.apply3d(1, 2, 3);
      final (bx, by) = b.apply(ax, ay, az);

      final (abx, aby) = ab.apply(1, 2, 3);
      expect(abx, closeTo(bx, tolerance));
      expect(aby, closeTo(by, tolerance));
    });

    test('identity * M equals M', () {
      final m = Matrix4x4.translate(5, 10, 15);
      final result = Matrix4x4.identity() * m;
      final (x1, y1, z1) = m.apply3d(1, 2, 3);
      final (x2, y2, z2) = result.apply3d(1, 2, 3);
      expect(x2, closeTo(x1, tolerance));
      expect(y2, closeTo(y1, tolerance));
      expect(z2, closeTo(z1, tolerance));
    });

    test('M * identity equals M', () {
      final m = Matrix4x4.scale(2, 3, 4);
      final result = m * Matrix4x4.identity();
      final (x1, y1, z1) = m.apply3d(5, 6, 7);
      final (x2, y2, z2) = result.apply3d(5, 6, 7);
      expect(x2, closeTo(x1, tolerance));
      expect(y2, closeTo(y1, tolerance));
      expect(z2, closeTo(z1, tolerance));
    });
  });

  group('Matrix4x4 — orthographic projections', () {
    test('orthoTop drops Y and maps -Z to Y', () {
      final mat = Matrix4x4.orthoTop();
      final (x, y) = mat.apply(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(-7, tolerance)); // -Z maps to screen Y
    });

    test('orthoSide drops X and maps -Z to X', () {
      final mat = Matrix4x4.orthoSide();
      final (x, y) = mat.apply(3, 5, 7);
      expect(x, closeTo(-7, tolerance)); // -Z maps to screen X
      expect(y, closeTo(5, tolerance));
    });

    test('orthoFront drops Z', () {
      final mat = Matrix4x4.orthoFront();
      final (x, y) = mat.apply(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(5, tolerance));
    });

    test('orthoFront apply3d shows z=0', () {
      final mat = Matrix4x4.orthoFront();
      final (x, y, z) = mat.apply3d(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(5, tolerance));
      expect(z, closeTo(0, tolerance));
    });
  });

  group('Matrix4x4 — perspectiveZ', () {
    test('points farther from origin appear smaller', () {
      final mat = Matrix4x4.perspectiveZ(10);
      final (x1, _) = mat.apply(5, 0, 2);
      final (x2, _) = mat.apply(5, 0, 8);
      // Point at z=8 is closer to the COP at z=10, should appear larger.
      // Point at z=2 is farther from COP, should appear smaller.
      expect(x2.abs(), greaterThan(x1.abs()));
    });

    test('zero distance produces identity-like behaviour', () {
      final mat = Matrix4x4.perspectiveZ(0);
      final (x, y) = mat.apply(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(5, tolerance));
    });
  });

  group('Matrix4x4 — obliqueXY', () {
    test('projects z axis at specified angle', () {
      final mat = Matrix4x4.obliqueXY(0.5, 0);
      final (x, y) = mat.apply(0, 0, 10);
      // At angle 0: z offset goes to -scale * cos(0) = -0.5 in x.
      expect(x, closeTo(-5, tolerance));
      expect(y, closeTo(0, tolerance));
    });
  });

  group('Matrix4x4 — round-trip transforms', () {
    test('translate * inverse-translate returns original point', () {
      final t = Matrix4x4.translate(10, 20, 30);
      final ti = Matrix4x4.translate(-10, -20, -30);
      final roundTrip = t * ti;
      final (x, y, z) = roundTrip.apply3d(7, 11, 13);
      expect(x, closeTo(7, tolerance));
      expect(y, closeTo(11, tolerance));
      expect(z, closeTo(13, tolerance));
    });

    test('rotateZ * inverse rotateZ returns original point', () {
      const angle = 1.23;
      final r = Matrix4x4.rotateZ(angle);
      final ri = Matrix4x4.rotateZ(-angle);
      final roundTrip = r * ri;
      final (x, y, z) = roundTrip.apply3d(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(5, tolerance));
      expect(z, closeTo(7, tolerance));
    });

    test('scale * inverse-scale returns original point', () {
      final s = Matrix4x4.scale(2, 3, 4);
      final si = Matrix4x4.scale(0.5, 1 / 3, 0.25);
      final roundTrip = s * si;
      final (x, y, z) = roundTrip.apply3d(7, 11, 13);
      expect(x, closeTo(7, tolerance));
      expect(y, closeTo(11, tolerance));
      expect(z, closeTo(13, tolerance));
    });
  });

  group('Matrix4x4 — project (spherical)', () {
    test('known eye position produces finite result', () {
      final mat = Matrix4x4.project(
        r: 5,
        phi: pi / 6,
        theta: pi / 4,
      );
      final (x, y) = mat.apply(1, 1, 1);
      expect(x.isFinite, isTrue);
      expect(y.isFinite, isTrue);
    });

    test('parallel projection produces finite result', () {
      final mat = Matrix4x4.project(
        r: 5,
        phi: pi / 6,
        theta: pi / 4,
        perspective: false,
      );
      final (x, y) = mat.apply(1, 1, 1);
      expect(x.isFinite, isTrue);
      expect(y.isFinite, isTrue);
    });

    test('origin maps near screen origin', () {
      final mat = Matrix4x4.project(
        r: 10,
        phi: 0,
        theta: 0,
      );
      final (x, y) = mat.apply(0, 0, 0);
      expect(x, closeTo(0, tolerance));
      expect(y, closeTo(0, tolerance));
    });
  });

  group('Matrix4x4 — projectCartesian', () {
    test('equivalent to project with matching spherical coords', () {
      const r = 5.0;
      const phi = pi / 6;
      const theta = pi / 4;

      final cy = r * sin(phi);
      final r2 = r * cos(phi);
      final cx = r2 * cos(theta);
      final cz = r2 * sin(theta);

      final spherical = Matrix4x4.project(r: r, phi: phi, theta: theta);
      final cartesian = Matrix4x4.projectCartesian(
        cx: cx, cy: cy, cz: cz,
      );

      final (sx, sy) = spherical.apply(1, 2, 3);
      final (cx2, cy2) = cartesian.apply(1, 2, 3);
      expect(cx2, closeTo(sx, tolerance));
      expect(cy2, closeTo(sy, tolerance));
    });
  });

  group('Matrix4x4 — apply3d vs apply', () {
    test('apply drops z; apply3d preserves z', () {
      final mat = Matrix4x4.translate(1, 2, 3);
      final (ax, ay) = mat.apply(10, 20, 30);
      final (a3x, a3y, a3z) = mat.apply3d(10, 20, 30);
      expect(ax, closeTo(a3x, tolerance));
      expect(ay, closeTo(a3y, tolerance));
      expect(a3z, closeTo(33, tolerance));
    });

    test('perspective divides all three components in apply3d', () {
      final mat = Matrix4x4.perspectiveZ(10);
      final (ax, ay) = mat.apply(2, 3, 5);
      final (a3x, a3y, _) = mat.apply3d(2, 3, 5);
      expect(ax, closeTo(a3x, tolerance));
      expect(ay, closeTo(a3y, tolerance));
    });
  });

  group('Matrix4x4 — reflectAcrossPlane', () {
    test('reflect across XZ plane negates Y', () {
      // Plane through origin with normal (0, 1, 0).
      final mat = Matrix4x4.reflectAcrossPlane(0, 0, 0, 0, 1, 0);
      final (x, y, z) = mat.apply3d(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(-5, tolerance));
      expect(z, closeTo(7, tolerance));
    });

    test('reflect across XY plane negates Z', () {
      final mat = Matrix4x4.reflectAcrossPlane(0, 0, 0, 0, 0, 1);
      final (x, y, z) = mat.apply3d(3, 5, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(5, tolerance));
      expect(z, closeTo(-7, tolerance));
    });

    test('reflect across YZ plane negates X', () {
      final mat = Matrix4x4.reflectAcrossPlane(0, 0, 0, 1, 0, 0);
      final (x, y, z) = mat.apply3d(3, 5, 7);
      expect(x, closeTo(-3, tolerance));
      expect(y, closeTo(5, tolerance));
      expect(z, closeTo(7, tolerance));
    });

    test('double reflection is identity', () {
      final mat = Matrix4x4.reflectAcrossPlane(1, 2, 3, 1, 1, 1);
      final doubleReflect = mat * mat;
      final (x, y, z) = doubleReflect.apply3d(5, 7, 11);
      expect(x, closeTo(5, 1e-8));
      expect(y, closeTo(7, 1e-8));
      expect(z, closeTo(11, 1e-8));
    });

    test('reflect across offset plane', () {
      // Plane through (0, 5, 0) with normal (0, 1, 0).
      final mat = Matrix4x4.reflectAcrossPlane(0, 5, 0, 0, 1, 0);
      final (x, y, z) = mat.apply3d(3, 8, 7);
      expect(x, closeTo(3, tolerance));
      expect(y, closeTo(2, tolerance)); // 5 - (8 - 5) = 2
      expect(z, closeTo(7, tolerance));
    });
  });

  group('Matrix4x4 — rotateAroundLine', () {
    test('rotate around Y axis through origin matches rotateY', () {
      const theta = pi / 3;
      final ry = Matrix4x4.rotateY(theta);
      final ral = Matrix4x4.rotateAroundLine(0, 0, 0, 0, 1, 0, theta);

      final (rx1, ry1, rz1) = ry.apply3d(3, 5, 7);
      final (rx2, ry2, rz2) = ral.apply3d(3, 5, 7);
      expect(rx2, closeTo(rx1, 1e-8));
      expect(ry2, closeTo(ry1, 1e-8));
      expect(rz2, closeTo(rz1, 1e-8));
    });

    test('360-degree rotation returns original point', () {
      final mat = Matrix4x4.rotateAroundLine(1, 2, 3, 1, 1, 1, 2 * pi);
      final (x, y, z) = mat.apply3d(5, 7, 11);
      expect(x, closeTo(5, 1e-8));
      expect(y, closeTo(7, 1e-8));
      expect(z, closeTo(11, 1e-8));
    });

    test('point on the line is unchanged', () {
      // Point (1, 2, 3) lies on the line through (1, 2, 3).
      final mat = Matrix4x4.rotateAroundLine(1, 2, 3, 0, 0, 1, pi / 4);
      final (x, y, z) = mat.apply3d(1, 2, 3);
      expect(x, closeTo(1, 1e-8));
      expect(y, closeTo(2, 1e-8));
      expect(z, closeTo(3, 1e-8));
    });
  });

  group('Matrix4x4 — toString', () {
    test('produces readable output', () {
      final mat = Matrix4x4.identity();
      final s = mat.toString();
      expect(s, contains('Matrix4x4'));
      expect(s, contains('1.0000'));
      expect(s, contains('0.0000'));
    });
  });

  group('Matrix4x4 — input validation', () {
    for (final (desc, call) in [
      ('translate with NaN tx', () => Matrix4x4.translate(double.nan, 0, 0)),
      ('translate with inf ty', () => Matrix4x4.translate(0, double.infinity, 0)),
      ('translate with -inf tz', () => Matrix4x4.translate(0, 0, double.negativeInfinity)),
      ('scale with NaN sx', () => Matrix4x4.scale(double.nan, 1, 1)),
      ('scale with inf sy', () => Matrix4x4.scale(1, double.infinity, 1)),
      ('scale with -inf sz', () => Matrix4x4.scale(1, 1, double.negativeInfinity)),
      ('rotateX with NaN', () => Matrix4x4.rotateX(double.nan)),
      ('rotateX with inf', () => Matrix4x4.rotateX(double.infinity)),
      ('rotateY with NaN', () => Matrix4x4.rotateY(double.nan)),
      ('rotateY with -inf', () => Matrix4x4.rotateY(double.negativeInfinity)),
      ('rotateZ with NaN', () => Matrix4x4.rotateZ(double.nan)),
      ('rotateZ with inf', () => Matrix4x4.rotateZ(double.infinity)),
      ('perspectiveZ with NaN', () => Matrix4x4.perspectiveZ(double.nan)),
      ('perspectiveZ with inf', () => Matrix4x4.perspectiveZ(double.infinity)),
      ('obliqueXY with NaN scale', () => Matrix4x4.obliqueXY(double.nan, 0)),
      ('obliqueXY with inf angle', () => Matrix4x4.obliqueXY(0.5, double.infinity)),
    ]) {
      test('$desc throws ArgumentError', () {
        expect(call, throwsArgumentError);
      });
    }
  });

  group('Matrix4x4 — reflect edge cases', () {
    test('zero-length normal throws ArgumentError', () {
      expect(
        () => Matrix4x4.reflectAcrossPlane(0, 0, 0, 0, 0, 0),
        throwsArgumentError,
      );
    });

    test('NaN in normal throws ArgumentError', () {
      expect(
        () => Matrix4x4.reflectAcrossPlane(0, 0, 0, double.nan, 1, 0),
        throwsArgumentError,
      );
    });

    test('NaN in point throws ArgumentError', () {
      expect(
        () => Matrix4x4.reflectAcrossPlane(double.nan, 0, 0, 0, 1, 0),
        throwsArgumentError,
      );
    });
  });

  group('Matrix4x4 — rotateAroundLine edge cases', () {
    test('zero-length direction throws ArgumentError', () {
      expect(
        () => Matrix4x4.rotateAroundLine(0, 0, 0, 0, 0, 0, pi / 4),
        throwsArgumentError,
      );
    });

    test('NaN in direction throws ArgumentError', () {
      expect(
        () => Matrix4x4.rotateAroundLine(0, 0, 0, double.nan, 1, 0, pi / 4),
        throwsArgumentError,
      );
    });

    test('NaN theta throws ArgumentError', () {
      expect(
        () => Matrix4x4.rotateAroundLine(0, 0, 0, 0, 1, 0, double.nan),
        throwsArgumentError,
      );
    });

    test('infinity in point throws ArgumentError', () {
      expect(
        () => Matrix4x4.rotateAroundLine(
          double.infinity, 0, 0, 0, 1, 0, pi / 4,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Matrix4x4 — project validation', () {
    test('NaN r throws ArgumentError', () {
      expect(
        () => Matrix4x4.project(r: double.nan, phi: 0, theta: 0),
        throwsArgumentError,
      );
    });

    test('infinity phi throws ArgumentError', () {
      expect(
        () => Matrix4x4.project(r: 5, phi: double.infinity, theta: 0),
        throwsArgumentError,
      );
    });

    test('NaN focusX throws ArgumentError', () {
      expect(
        () => Matrix4x4.project(
          r: 5, phi: 0, theta: 0, focusX: double.nan,
        ),
        throwsArgumentError,
      );
    });

    test('NaN cx in projectCartesian throws ArgumentError', () {
      expect(
        () => Matrix4x4.projectCartesian(
          cx: double.nan, cy: 0, cz: 5,
        ),
        throwsArgumentError,
      );
    });

    test('infinity uy in projectCartesian throws ArgumentError', () {
      expect(
        () => Matrix4x4.projectCartesian(
          cx: 0, cy: 0, cz: 5, uy: double.infinity,
        ),
        throwsArgumentError,
      );
    });
  });
}
