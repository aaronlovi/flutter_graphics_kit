import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── Matrix5x5 — identity ──────────────────────────────────────────────────

  group('Matrix5x5 — identity', () {
    test('apply returns same point', () {
      final id = Matrix5x5.identity();
      final (rx, ry, rz, rw) = id.apply(1, 2, 3, 4);
      expect(rx, 1);
      expect(ry, 2);
      expect(rz, 3);
      expect(rw, 4);
    });

    test('identity * M == M', () {
      final id = Matrix5x5.identity();
      final m = Matrix5x5.translate(5, 6, 7, 8);
      final result = id * m;
      for (var r = 0; r < 5; r++) {
        for (var c = 0; c < 5; c++) {
          expect(result.m[r][c], closeTo(m.m[r][c], 1e-10),
              reason: 'cell [$r][$c]');
        }
      }
    });

    test('M * identity == M', () {
      final id = Matrix5x5.identity();
      final m = Matrix5x5.scale(2, 3, 4, 5);
      final result = m * id;
      for (var r = 0; r < 5; r++) {
        for (var c = 0; c < 5; c++) {
          expect(result.m[r][c], closeTo(m.m[r][c], 1e-10),
              reason: 'cell [$r][$c]');
        }
      }
    });
  });

  // ── Matrix5x5 — translate ─────────────────────────────────────────────────

  group('Matrix5x5 — translate', () {
    test('shifts point correctly in all 4 dimensions', () {
      final t = Matrix5x5.translate(10, 20, 30, 40);
      final (rx, ry, rz, rw) = t.apply(1, 2, 3, 4);
      expect(rx, 11);
      expect(ry, 22);
      expect(rz, 33);
      expect(rw, 44);
    });

    test('translating the origin gives the translation vector', () {
      final t = Matrix5x5.translate(5, -3, 7, -1);
      final (rx, ry, rz, rw) = t.apply(0, 0, 0, 0);
      expect(rx, 5);
      expect(ry, -3);
      expect(rz, 7);
      expect(rw, -1);
    });
  });

  // ── Matrix5x5 — scale ─────────────────────────────────────────────────────

  group('Matrix5x5 — scale', () {
    test('scales each axis independently', () {
      final s = Matrix5x5.scale(2, 3, 4, 5);
      final (rx, ry, rz, rw) = s.apply(1, 1, 1, 1);
      expect(rx, 2);
      expect(ry, 3);
      expect(rz, 4);
      expect(rw, 5);
    });

    test('scale by 1 is identity-like', () {
      final s = Matrix5x5.scale(1, 1, 1, 1);
      final (rx, ry, rz, rw) = s.apply(7, 8, 9, 10);
      expect(rx, 7);
      expect(ry, 8);
      expect(rz, 9);
      expect(rw, 10);
    });

    test('scale by 0 collapses to origin', () {
      final s = Matrix5x5.scale(0, 0, 0, 0);
      final (rx, ry, rz, rw) = s.apply(7, 8, 9, 10);
      expect(rx, 0);
      expect(ry, 0);
      expect(rz, 0);
      expect(rw, 0);
    });
  });

  // ── Matrix5x5 — rotations ─────────────────────────────────────────────────

  group('Matrix5x5 — rotations', () {
    const halfPi = pi / 2;
    const tolerance = 1e-10;

    // Each rotation at 90 degrees is tested. The comment above each test
    // documents which axes are affected.

    test('rotateXY: 90 deg rotates Z->W, W->-Z', () {
      final r = Matrix5x5.rotateXY(halfPi);
      final (rx, ry, rz, rw) = r.apply(0, 0, 1, 0);
      expect(rx, closeTo(0, tolerance));
      expect(ry, closeTo(0, tolerance));
      expect(rz, closeTo(0, tolerance));
      expect(rw, closeTo(1, tolerance));
    });

    test('rotateXY: 90 deg on W axis gives -Z', () {
      final r = Matrix5x5.rotateXY(halfPi);
      final (rx, ry, rz, rw) = r.apply(0, 0, 0, 1);
      expect(rx, closeTo(0, tolerance));
      expect(ry, closeTo(0, tolerance));
      expect(rz, closeTo(-1, tolerance));
      expect(rw, closeTo(0, tolerance));
    });

    test('rotateXZ: 90 deg rotates Y->W, W->-Y', () {
      final r = Matrix5x5.rotateXZ(halfPi);
      final (rx, ry, rz, rw) = r.apply(0, 1, 0, 0);
      expect(rx, closeTo(0, tolerance));
      expect(ry, closeTo(0, tolerance));
      expect(rz, closeTo(0, tolerance));
      expect(rw, closeTo(1, tolerance));
    });

    test('rotateYZ: 90 deg rotates X->W, W->-X', () {
      final r = Matrix5x5.rotateYZ(halfPi);
      final (rx, ry, rz, rw) = r.apply(1, 0, 0, 0);
      expect(rx, closeTo(0, tolerance));
      expect(ry, closeTo(0, tolerance));
      expect(rz, closeTo(0, tolerance));
      expect(rw, closeTo(1, tolerance));
    });

    test('rotateXW: 90 deg rotates Y->Z, Z->-Y', () {
      final r = Matrix5x5.rotateXW(halfPi);
      final (rx, ry, rz, rw) = r.apply(0, 1, 0, 0);
      expect(rx, closeTo(0, tolerance));
      expect(ry, closeTo(0, tolerance));
      expect(rz, closeTo(1, tolerance));
      expect(rw, closeTo(0, tolerance));
    });

    test('rotateYW: 90 deg rotates Z->X, X->-Z', () {
      final r = Matrix5x5.rotateYW(halfPi);
      final (rx, ry, rz, rw) = r.apply(1, 0, 0, 0);
      expect(rx, closeTo(0, tolerance));
      expect(ry, closeTo(0, tolerance));
      expect(rz, closeTo(-1, tolerance));
      expect(rw, closeTo(0, tolerance));
    });

    test('rotateZW: 90 deg rotates X->Y, Y->-X', () {
      final r = Matrix5x5.rotateZW(halfPi);
      final (rx, ry, rz, rw) = r.apply(1, 0, 0, 0);
      expect(rx, closeTo(0, tolerance));
      expect(ry, closeTo(1, tolerance));
      expect(rz, closeTo(0, tolerance));
      expect(rw, closeTo(0, tolerance));
    });

    test('rotateZW: 90 deg on Y axis gives -X', () {
      final r = Matrix5x5.rotateZW(halfPi);
      final (rx, ry, rz, rw) = r.apply(0, 1, 0, 0);
      expect(rx, closeTo(-1, tolerance));
      expect(ry, closeTo(0, tolerance));
      expect(rz, closeTo(0, tolerance));
      expect(rw, closeTo(0, tolerance));
    });

    test('rotation by 0 is identity', () {
      final r = Matrix5x5.rotateXY(0);
      final (rx, ry, rz, rw) = r.apply(1, 2, 3, 4);
      expect(rx, closeTo(1, tolerance));
      expect(ry, closeTo(2, tolerance));
      expect(rz, closeTo(3, tolerance));
      expect(rw, closeTo(4, tolerance));
    });

    test('rotation leaves fixed axes unchanged', () {
      // rotateXY fixes X and Y; only Z and W change
      final r = Matrix5x5.rotateXY(halfPi);
      final (rx, ry, _, _) = r.apply(5, 7, 0, 0);
      expect(rx, closeTo(5, tolerance));
      expect(ry, closeTo(7, tolerance));
    });
  });

  // ── Matrix5x5 — multiplication ────────────────────────────────────────────

  group('Matrix5x5 — multiplication', () {
    test('(A*B).apply == applying B then A manually', () {
      final a = Matrix5x5.translate(10, 0, 0, 0);
      final b = Matrix5x5.scale(2, 1, 1, 1);
      final combined = b * a; // scale first, then translate
      final (rx, ry, rz, rw) = combined.apply(3, 0, 0, 0);
      // Manual: scale(3) = 6, then translate = 16
      expect(rx, closeTo(16, 1e-10));
      expect(ry, closeTo(0, 1e-10));
    });

    test('chained rotation: two 90-deg XY rotations = 180 deg', () {
      const halfPi = pi / 2;
      final r90 = Matrix5x5.rotateXY(halfPi);
      final r180 = r90 * r90;
      final (rx, ry, rz, rw) = r180.apply(0, 0, 1, 0);
      // 180 deg in ZW plane: Z -> -Z
      expect(rx, closeTo(0, 1e-10));
      expect(ry, closeTo(0, 1e-10));
      expect(rz, closeTo(-1, 1e-10));
      expect(rw, closeTo(0, 1e-10));
    });
  });

  // ── Matrix5x5 — perspectiveW ──────────────────────────────────────────────

  group('Matrix5x5 — perspectiveW', () {
    test('higher W projects larger (closer to projection centre)', () {
      const distance = 5.0;
      final p = Matrix5x5.perspectiveW(distance);

      // Point at W=1 (far from projection centre at W=distance)
      final (x1, _, _) = p.applyFull(10, 0, 0, 1);
      // Point at W=3 (closer to projection centre at W=distance)
      final (x2, _, _) = p.applyFull(10, 0, 0, 3);

      // Higher W is closer to the centre of projection, so it appears larger
      expect(x2.abs(), greaterThan(x1.abs()));
    });

    test('distance 0 produces identity-like matrix', () {
      final p = Matrix5x5.perspectiveW(0);
      final (rx, ry, rz) = p.applyFull(5, 6, 7, 8);
      expect(rx, 5);
      expect(ry, 6);
      expect(rz, 7);
    });
  });

  // ── Matrix5x5 — applyFull ─────────────────────────────────────────────────

  group('Matrix5x5 — applyFull', () {
    test('with h=1 no division needed', () {
      final id = Matrix5x5.identity();
      final (rx, ry, rz) = id.applyFull(3, 4, 5, 0);
      // h = m[4][4] = 1 (from identity), so no division
      expect(rx, 3);
      expect(ry, 4);
      expect(rz, 5);
    });

    test('with h=0 returns as-is', () {
      // Build a matrix where the homogeneous coordinate will be 0
      final mat = Matrix5x5.identity();
      mat.m[4][4] = 0; // force h to 0
      final (rx, ry, rz) = mat.applyFull(3, 4, 5, 0);
      expect(rx, 3);
      expect(ry, 4);
      expect(rz, 5);
    });

    test('divides by homogeneous coordinate', () {
      final mat = Matrix5x5.identity();
      mat.m[4][4] = 2; // h will be 2
      final (rx, ry, rz) = mat.applyFull(6, 8, 10, 0);
      expect(rx, 3);
      expect(ry, 4);
      expect(rz, 5);
    });
  });

  // ── Matrix5x5 — toString ──────────────────────────────────────────────────

  group('Matrix5x5 — toString', () {
    test('produces readable output', () {
      final id = Matrix5x5.identity();
      final s = id.toString();
      expect(s, contains('Matrix5x5('));
      expect(s, contains('1.0000'));
      expect(s, contains('0.0000'));
      // Should have 5 rows
      final lines = s.split('\n');
      // Header + 5 rows + closing paren
      expect(lines.length, 7);
    });
  });

  // ── Segment4D ─────────────────────────────────────────────────────────────

  group('Segment4D', () {
    test('constructor stores values', () {
      final seg = Segment4D(1, 2, 3, 4, 5, 6, 7, 8);
      expect(seg.x1, 1);
      expect(seg.y1, 2);
      expect(seg.z1, 3);
      expect(seg.w1, 4);
      expect(seg.x2, 5);
      expect(seg.y2, 6);
      expect(seg.z2, 7);
      expect(seg.w2, 8);
    });

    test('const instances work', () {
      const seg = Segment4D(0, 0, 0, 0, 1, 1, 1, 1);
      expect(seg.x1, 0);
      expect(seg.x2, 1);
    });
  });

  // ── projectSegments4D ─────────────────────────────────────────────────────

  group('projectSegments4D', () {
    test('empty list returns empty', () {
      final result = projectSegments4D([], Matrix5x5.identity());
      expect(result, isEmpty);
    });

    test('identity matrix: x,y preserved, z,w dropped', () {
      final segments = [Segment4D(1, 2, 3, 4, 5, 6, 7, 8)];
      final result = projectSegments4D(segments, Matrix5x5.identity());
      expect(result.length, 1);
      expect(result[0].x1, 1);
      expect(result[0].y1, 2);
      expect(result[0].x2, 5);
      expect(result[0].y2, 6);
    });

    test('result length matches input', () {
      final segments = [
        const Segment4D(0, 0, 0, 0, 1, 0, 0, 0),
        const Segment4D(0, 0, 0, 0, 0, 1, 0, 0),
        const Segment4D(0, 0, 0, 0, 0, 0, 1, 0),
      ];
      final result = projectSegments4D(segments, Matrix5x5.identity());
      expect(result.length, 3);
    });

    test('single segment with translation', () {
      final t = Matrix5x5.translate(10, 20, 0, 0);
      final segments = [const Segment4D(1, 2, 0, 0, 3, 4, 0, 0)];
      final result = projectSegments4D(segments, t);
      expect(result[0].x1, closeTo(11, 1e-10));
      expect(result[0].y1, closeTo(22, 1e-10));
      expect(result[0].x2, closeTo(13, 1e-10));
      expect(result[0].y2, closeTo(24, 1e-10));
    });
  });
}
