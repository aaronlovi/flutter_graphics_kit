import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Shared tolerance for floating-point comparisons.
const _epsilon = 1e-10;

/// Asserts that a [Vec3] is component-wise close to expected values.
void _expectVec3(Vec3 actual, double ex, double ey, double ez,
    {double tolerance = _epsilon}) {
  expect(actual.x, closeTo(ex, tolerance));
  expect(actual.y, closeTo(ey, tolerance));
  expect(actual.z, closeTo(ez, tolerance));
}

/// Standard triangle in the XY plane: vertices at origin, (1,0,0), (0,1,0).
/// Normal points along +Z.
Face3D _xyTriangle() => Face3D(const [
      Vec3(0, 0, 0),
      Vec3(1, 0, 0),
      Vec3(0, 1, 0),
    ]);

void main() {
  // ── Construction ──────────────────────────────────────────────────────────

  group('Face3D — construction', () {
    test('creates a face with 3 vertices', () {
      expect(_xyTriangle().vertices.length, 3);
    });

    test('creates a face with 4 vertices (quad)', () {
      final face = Face3D(const [
        Vec3(0, 0, 0),
        Vec3(1, 0, 0),
        Vec3(1, 1, 0),
        Vec3(0, 1, 0),
      ]);
      expect(face.vertices.length, 4);
    });

    for (final (desc, vertices) in [
      ('empty vertex list', <Vec3>[]),
      ('single vertex', [const Vec3(0, 0, 0)]),
      ('two vertices', [const Vec3(0, 0, 0), const Vec3(1, 0, 0)]),
    ]) {
      test('throws for $desc', () {
        expect(() => Face3D(vertices), throwsArgumentError);
      });
    }
  });

  // ── Normal ────────────────────────────────────────────────────────────────

  group('Face3D — normal', () {
    for (final (desc, vertices, ex, ey, ez) in [
      (
        'XY plane triangle has normal along +Z',
        [const Vec3(0, 0, 0), const Vec3(1, 0, 0), const Vec3(0, 1, 0)],
        0.0,
        0.0,
        1.0,
      ),
      (
        'XZ plane triangle has normal along -Y',
        [const Vec3(0, 0, 0), const Vec3(1, 0, 0), const Vec3(0, 0, 1)],
        0.0,
        -1.0,
        0.0,
      ),
      (
        'YZ plane triangle has normal along +X',
        [const Vec3(0, 0, 0), const Vec3(0, 1, 0), const Vec3(0, 0, 1)],
        1.0,
        0.0,
        0.0,
      ),
    ]) {
      test(desc, () {
        _expectVec3(Face3D(vertices).normal, ex, ey, ez);
      });
    }

    test('normal is unit length', () {
      final face = Face3D(const [
        Vec3(0, 0, 0),
        Vec3(1, 2, 0),
        Vec3(0, 1, 3),
      ]);
      expect(face.normal.length, closeTo(1.0, _epsilon));
    });

    test('reversed winding reverses the normal', () {
      final forward = _xyTriangle();
      final reversed = Face3D(const [
        Vec3(0, 0, 0),
        Vec3(0, 1, 0),
        Vec3(1, 0, 0),
      ]);
      final nf = forward.normal;
      final nr = reversed.normal;
      _expectVec3(nr, -nf.x, -nf.y, -nf.z);
    });

    for (final (desc, vertices) in [
      (
        'collinear vertices',
        [const Vec3(0, 0, 0), const Vec3(1, 0, 0), const Vec3(2, 0, 0)],
      ),
      (
        'duplicate vertices',
        [const Vec3(1, 1, 1), const Vec3(1, 1, 1), const Vec3(1, 1, 1)],
      ),
    ]) {
      test('degenerate face ($desc) returns zero normal', () {
        _expectVec3(Face3D(vertices).normal, 0, 0, 0);
      });
    }

    test('quad normal uses first three vertices', () {
      final face = Face3D(const [
        Vec3(0, 0, 0),
        Vec3(1, 0, 0),
        Vec3(0, 1, 0),
        Vec3(0, 0, 5),
      ]);
      _expectVec3(face.normal, 0, 0, 1);
    });
  });

  // ── Centroid ──────────────────────────────────────────────────────────────

  group('Face3D — centroid', () {
    for (final (desc, vertices, ex, ey, ez) in [
      (
        'triangle at origin',
        [const Vec3(0, 0, 0), const Vec3(3, 0, 0), const Vec3(0, 3, 0)],
        1.0,
        1.0,
        0.0,
      ),
      (
        'unit quad',
        [
          const Vec3(0, 0, 0),
          const Vec3(1, 0, 0),
          const Vec3(1, 1, 0),
          const Vec3(0, 1, 0),
        ],
        0.5,
        0.5,
        0.0,
      ),
      (
        'non-zero Z values',
        [const Vec3(0, 0, 1), const Vec3(1, 0, 2), const Vec3(0, 1, 3)],
        1.0 / 3,
        1.0 / 3,
        2.0,
      ),
    ]) {
      test('centroid of $desc', () {
        _expectVec3(Face3D(vertices).centroid, ex, ey, ez);
      });
    }
  });

  // ── Average Z ─────────────────────────────────────────────────────────────

  group('Face3D — averageZ', () {
    for (final (desc, zValues, expected) in [
      ('flat on Z=0', [0.0, 0.0, 0.0], 0.0),
      ('varying Z', [1.0, 2.0, 3.0], 2.0),
      ('negative Z', [-6.0, 0.0, 3.0], -1.0),
    ]) {
      test('face with $desc', () {
        final face = Face3D([
          Vec3(0, 0, zValues[0]),
          Vec3(0, 0, zValues[1]),
          Vec3(0, 0, zValues[2]),
        ]);
        expect(face.averageZ, expected);
      });
    }
  });

  // ── isFrontFacing ─────────────────────────────────────────────────────────

  group('Face3D — isFrontFacing', () {
    for (final (desc, eyeDir, expected) in [
      ('normal points towards eye', const Vec3(0, 0, 1), true),
      ('normal points away from eye', const Vec3(0, 0, -1), false),
      ('edge-on (dot == 0)', const Vec3(1, 0, 0), false),
      ('non-unit but positive Z', const Vec3(0, 0, 100), true),
    ]) {
      test(desc, () {
        expect(_xyTriangle().isFrontFacing(eyeDir), expected);
      });
    }

    test('degenerate face (zero normal) is never front-facing', () {
      final face = Face3D(const [
        Vec3(0, 0, 0),
        Vec3(1, 0, 0),
        Vec3(2, 0, 0),
      ]);
      expect(face.isFrontFacing(const Vec3(0, 0, 1)), isFalse);
      expect(face.isFrontFacing(const Vec3(1, 1, 1)), isFalse);
    });
  });

  // ── toString ──────────────────────────────────────────────────────────────

  group('Face3D — toString', () {
    test('includes vertex count', () {
      expect(_xyTriangle().toString(), 'Face3D(3 vertices)');
    });
  });
}
