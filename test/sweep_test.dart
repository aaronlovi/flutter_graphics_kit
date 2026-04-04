import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  const tolerance = 1e-10;

  group('sweepCurve — identity transforms produce straight extrusion', () {
    test('single identity transform duplicates curve and connects', () {
      final curve = [(0.0, 0.0), (1.0, 0.0)];
      final transforms = [Matrix4x4.identity()];
      final segments = sweepCurve(curve: curve, transforms: transforms);

      // Expected segments:
      // 1. Original curve: 1 segment
      // 2. Lateral connectors: 2 segments (one per curve point)
      // 3. Transformed curve: 1 segment
      // Total: 4
      expect(segments.length, 4);

      // Original curve segment: (0,0,0) -> (1,0,0)
      expect(segments[0].x1, closeTo(0, tolerance));
      expect(segments[0].y1, closeTo(0, tolerance));
      expect(segments[0].z1, closeTo(0, tolerance));
      expect(segments[0].x2, closeTo(1, tolerance));
      expect(segments[0].y2, closeTo(0, tolerance));
      expect(segments[0].z2, closeTo(0, tolerance));

      // Identity transform produces same points, so lateral connectors
      // are zero-length.
      expect(segments[1].x1, closeTo(0, tolerance));
      expect(segments[1].x2, closeTo(0, tolerance));
      expect(segments[2].x1, closeTo(1, tolerance));
      expect(segments[2].x2, closeTo(1, tolerance));
    });
  });

  group('sweepCurve — translation transforms', () {
    test('translating up produces vertical connectors', () {
      final curve = [(0.0, 0.0), (2.0, 0.0)];
      final transforms = [
        Matrix4x4.translate(0, 1, 0),
        Matrix4x4.translate(0, 2, 0),
      ];
      final segments = sweepCurve(curve: curve, transforms: transforms);

      // Original: 1 segment
      // Step 1: 2 laterals + 1 curve = 3
      // Step 2: 2 laterals + 1 curve = 3
      // Total: 7
      expect(segments.length, 7);

      // After first transform, curve points should be at y=1.
      // Lateral from (0,0,0) to (0,1,0):
      expect(segments[1].y1, closeTo(0, tolerance));
      expect(segments[1].y2, closeTo(1, tolerance));

      // After second transform (applied to original, not cumulative),
      // curve points at y=2.
      // Lateral from (0,1,0) to (0,2,0):
      expect(segments[4].y1, closeTo(1, tolerance));
      expect(segments[4].y2, closeTo(2, tolerance));
    });
  });

  group('sweepCurve — segment count', () {
    test('N curve points and M transforms produce correct count', () {
      const nPoints = 5; // 4 edges
      const mTransforms = 3;
      final curve = List.generate(nPoints, (i) => (i.toDouble(), 0.0));
      final transforms = List.generate(
        mTransforms,
        (i) => Matrix4x4.translate(0, (i + 1).toDouble(), 0),
      );
      final segments = sweepCurve(curve: curve, transforms: transforms);

      // Original curve: nPoints - 1
      // Per transform: nPoints laterals + (nPoints - 1) new curve
      // Total: (nPoints-1) + mTransforms * (nPoints + nPoints - 1)
      const expected = (nPoints - 1) + mTransforms * (2 * nPoints - 1);
      expect(segments.length, expected);
    });
  });

  group('sweepCurve — edge cases', () {
    test('empty curve returns no segments', () {
      final segments = sweepCurve(
        curve: [],
        transforms: [Matrix4x4.identity()],
      );
      expect(segments, isEmpty);
    });

    test('single-point curve returns no segments', () {
      final segments = sweepCurve(
        curve: [(1.0, 2.0)],
        transforms: [Matrix4x4.identity()],
      );
      expect(segments, isEmpty);
    });

    test('no transforms returns only original curve', () {
      final curve = [(0.0, 0.0), (1.0, 0.0), (2.0, 0.0)];
      final segments = sweepCurve(curve: curve, transforms: []);

      // Only original curve segments.
      expect(segments.length, 2);
    });
  });

  group('sweepCurve — validation', () {
    test('throws on NaN in curve', () {
      expect(
        () => sweepCurve(
          curve: [(double.nan, 0)],
          transforms: [Matrix4x4.identity()],
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on infinity in curve', () {
      expect(
        () => sweepCurve(
          curve: [(0, double.infinity)],
          transforms: [Matrix4x4.identity()],
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('sweepCurve — rotation transform', () {
    test('90-degree Y rotation moves X to negative Z', () {
      final curve2 = [(1.0, 0.0), (2.0, 0.0)];
      final transforms = [Matrix4x4.rotateY(3.14159265358979 / 2)];
      final segments = sweepCurve(curve: curve2, transforms: transforms);

      // The library's rotateY convention: m[0][2] = -sin(theta),
      // so (1,0,0) rotated 90 deg around Y => (0, 0, -1).
      // Check lateral connector for first curve point.
      final lateral = segments[1]; // first lateral
      expect(lateral.x1, closeTo(1, tolerance)); // original
      expect(lateral.z1, closeTo(0, tolerance));
      expect(lateral.x2, closeTo(0, 1e-6)); // rotated x
      expect(lateral.z2, closeTo(-1, 1e-6)); // rotated z
    });
  });
}
