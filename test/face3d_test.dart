import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── Construction ──────────────────────────────────────────────────────────

  group('Face3D — construction', () {
    test('creates a face with 3 vertices', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
      ]);
      expect(face.vertices.length, 3);
    });

    test('creates a face with 4 vertices (quad)', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(1, 1, 0),
        const Vec3(0, 1, 0),
      ]);
      expect(face.vertices.length, 4);
    });

    test('throws if fewer than 3 vertices', () {
      expect(
        () => Face3D([const Vec3(0, 0, 0), const Vec3(1, 0, 0)]),
        throwsArgumentError,
      );
    });

    test('throws for empty vertex list', () {
      expect(() => Face3D([]), throwsArgumentError);
    });

    test('throws for single vertex', () {
      expect(
        () => Face3D([const Vec3(0, 0, 0)]),
        throwsArgumentError,
      );
    });
  });

  // ── Normal ────────────────────────────────────────────────────────────────

  group('Face3D — normal', () {
    test('XY plane triangle has normal along +Z', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
      ]);
      final n = face.normal;
      expect(n.x, closeTo(0, 1e-10));
      expect(n.y, closeTo(0, 1e-10));
      expect(n.z, closeTo(1, 1e-10));
    });

    test('XZ plane triangle has normal along -Y', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 0, 1),
      ]);
      final n = face.normal;
      expect(n.x, closeTo(0, 1e-10));
      expect(n.y, closeTo(-1, 1e-10));
      expect(n.z, closeTo(0, 1e-10));
    });

    test('YZ plane triangle has normal along +X', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(0, 1, 0),
        const Vec3(0, 0, 1),
      ]);
      final n = face.normal;
      expect(n.x, closeTo(1, 1e-10));
      expect(n.y, closeTo(0, 1e-10));
      expect(n.z, closeTo(0, 1e-10));
    });

    test('normal is unit length', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 2, 0),
        const Vec3(0, 1, 3),
      ]);
      expect(face.normal.length, closeTo(1.0, 1e-10));
    });

    test('reversed winding reverses the normal', () {
      final forward = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
      ]);
      final reversed = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(0, 1, 0),
        const Vec3(1, 0, 0),
      ]);
      final nf = forward.normal;
      final nr = reversed.normal;
      expect(nf.x, closeTo(-nr.x, 1e-10));
      expect(nf.y, closeTo(-nr.y, 1e-10));
      expect(nf.z, closeTo(-nr.z, 1e-10));
    });

    test('degenerate face (collinear vertices) returns zero normal', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(2, 0, 0),
      ]);
      final n = face.normal;
      expect(n.x, 0.0);
      expect(n.y, 0.0);
      expect(n.z, 0.0);
    });

    test('degenerate face (duplicate vertices) returns zero normal', () {
      final face = Face3D([
        const Vec3(1, 1, 1),
        const Vec3(1, 1, 1),
        const Vec3(1, 1, 1),
      ]);
      final n = face.normal;
      expect(n.x, 0.0);
      expect(n.y, 0.0);
      expect(n.z, 0.0);
    });

    test('quad normal uses first three vertices', () {
      // First three form XY plane; fourth is out of plane.
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
        const Vec3(0, 0, 5),
      ]);
      final n = face.normal;
      expect(n.x, closeTo(0, 1e-10));
      expect(n.y, closeTo(0, 1e-10));
      expect(n.z, closeTo(1, 1e-10));
    });
  });

  // ── Centroid ──────────────────────────────────────────────────────────────

  group('Face3D — centroid', () {
    test('centroid of triangle at origin', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(3, 0, 0),
        const Vec3(0, 3, 0),
      ]);
      final c = face.centroid;
      expect(c.x, closeTo(1, 1e-10));
      expect(c.y, closeTo(1, 1e-10));
      expect(c.z, closeTo(0, 1e-10));
    });

    test('centroid of unit quad', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(1, 1, 0),
        const Vec3(0, 1, 0),
      ]);
      final c = face.centroid;
      expect(c.x, closeTo(0.5, 1e-10));
      expect(c.y, closeTo(0.5, 1e-10));
      expect(c.z, closeTo(0, 1e-10));
    });

    test('centroid with non-zero Z values', () {
      final face = Face3D([
        const Vec3(0, 0, 1),
        const Vec3(1, 0, 2),
        const Vec3(0, 1, 3),
      ]);
      final c = face.centroid;
      expect(c.x, closeTo(1.0 / 3, 1e-10));
      expect(c.y, closeTo(1.0 / 3, 1e-10));
      expect(c.z, closeTo(2, 1e-10));
    });
  });

  // ── Average Z ─────────────────────────────────────────────────────────────

  group('Face3D — averageZ', () {
    test('flat face on Z=0 plane', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
      ]);
      expect(face.averageZ, 0.0);
    });

    test('face with varying Z', () {
      final face = Face3D([
        const Vec3(0, 0, 1),
        const Vec3(0, 0, 2),
        const Vec3(0, 0, 3),
      ]);
      expect(face.averageZ, 2.0);
    });

    test('face with negative Z', () {
      final face = Face3D([
        const Vec3(0, 0, -6),
        const Vec3(0, 0, 0),
        const Vec3(0, 0, 3),
      ]);
      expect(face.averageZ, -1.0);
    });
  });

  // ── isFrontFacing ─────────────────────────────────────────────────────────

  group('Face3D — isFrontFacing', () {
    test('front-facing when normal points towards eye', () {
      // Normal is +Z.
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
      ]);
      // Eye looking from +Z direction.
      expect(face.isFrontFacing(const Vec3(0, 0, 1)), isTrue);
    });

    test('not front-facing when normal points away from eye', () {
      // Normal is +Z.
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
      ]);
      // Eye looking from -Z direction.
      expect(face.isFrontFacing(const Vec3(0, 0, -1)), isFalse);
    });

    test('edge-on face is not front-facing (dot == 0)', () {
      // Normal is +Z.
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
      ]);
      // Eye direction perpendicular to normal.
      expect(face.isFrontFacing(const Vec3(1, 0, 0)), isFalse);
    });

    test('degenerate face (zero normal) is never front-facing', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(2, 0, 0),
      ]);
      expect(face.isFrontFacing(const Vec3(0, 0, 1)), isFalse);
      expect(face.isFrontFacing(const Vec3(1, 1, 1)), isFalse);
    });

    test('works with non-unit eye direction', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
      ]);
      // Non-unit but still positive Z.
      expect(face.isFrontFacing(const Vec3(0, 0, 100)), isTrue);
    });
  });

  // ── toString ──────────────────────────────────────────────────────────────

  group('Face3D — toString', () {
    test('includes vertex count', () {
      final face = Face3D([
        const Vec3(0, 0, 0),
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
      ]);
      expect(face.toString(), 'Face3D(3 vertices)');
    });
  });
}
