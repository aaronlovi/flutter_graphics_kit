import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  const tolerance = 1e-10;

  group('surfaceOfRevolution — segment count', () {
    test('profile with N points produces correct segment count', () {
      // Profile with 3 points (2 edges), 4 divisions.
      // Profile segments: 4 * 2 = 8
      // Circle segments: 3 * 4 = 12
      // Total = 20
      final segments = surfaceOfRevolution(
        profile: [(1, 0), (1, 1), (1, 2)],
        divisions: 4,
      );
      const profileEdges = 2;
      const profilePoints = 3;
      const divisions = 4;
      const expected = divisions * profileEdges + profilePoints * divisions;
      expect(segments.length, expected);
    });

    test('single-point profile returns no segments', () {
      final segments = surfaceOfRevolution(
        profile: [(1, 0)],
        divisions: 8,
      );
      expect(segments, isEmpty);
    });

    test('empty profile returns no segments', () {
      final segments = surfaceOfRevolution(
        profile: [],
        divisions: 8,
      );
      expect(segments, isEmpty);
    });
  });

  group('surfaceOfRevolution — profile preserved at theta=0', () {
    test('first division reproduces original profile points', () {
      const profile = [(2.0, 0.0), (2.0, 3.0)];
      final segments = surfaceOfRevolution(
        profile: profile,
        divisions: 8,
      );

      // The first segment should be the profile at theta=0.
      // At theta=0, rotateAroundY(x,y,0) = (x,y,0).
      final first = segments[0];
      expect(first.x1, closeTo(2.0, tolerance));
      expect(first.y1, closeTo(0.0, tolerance));
      expect(first.z1, closeTo(0.0, tolerance));
      expect(first.x2, closeTo(2.0, tolerance));
      expect(first.y2, closeTo(3.0, tolerance));
      expect(first.z2, closeTo(0.0, tolerance));
    });
  });

  group('surfaceOfRevolution — validation', () {
    test('throws on divisions=0', () {
      expect(
        () => surfaceOfRevolution(profile: [(1, 0), (1, 1)], divisions: 0),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on negative divisions', () {
      expect(
        () => surfaceOfRevolution(profile: [(1, 0), (1, 1)], divisions: -1),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on NaN in profile', () {
      expect(
        () => surfaceOfRevolution(
          profile: [(double.nan, 0)],
          divisions: 4,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on infinity in profile', () {
      expect(
        () => surfaceOfRevolution(
          profile: [(1, double.infinity)],
          divisions: 4,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('surfaceOfRevolutionFaces — face count', () {
    test('profile with N points and D divisions produces correct count', () {
      // Profile with 4 points (3 edges), 6 divisions => 3 * 6 = 18 faces.
      final faces = surfaceOfRevolutionFaces(
        profile: [(1, 0), (1, 1), (1, 2), (1, 3)],
        divisions: 6,
      );
      expect(faces.length, 3 * 6);
    });

    test('each face has 4 vertices and a non-zero normal', () {
      final faces = surfaceOfRevolutionFaces(
        profile: [(2, 0), (2, 3)],
        divisions: 4,
      );
      for (final (vertices, normal) in faces) {
        expect(vertices.length, 4);
        expect(normal.length, greaterThan(0));
      }
    });
  });

  group('surfaceOfRevolutionFaces — profile preserved at theta=0', () {
    test('first face starts at profile points at theta=0', () {
      final faces = surfaceOfRevolutionFaces(
        profile: [(2.0, 0.0), (2.0, 3.0)],
        divisions: 8,
      );
      final (vertices, _) = faces.first;
      // First vertex: profile[0] at theta=0 => (2, 0, 0)
      expect(vertices[0].x, closeTo(2.0, tolerance));
      expect(vertices[0].y, closeTo(0.0, tolerance));
      expect(vertices[0].z, closeTo(0.0, tolerance));
      // Second vertex: profile[1] at theta=0 => (2, 3, 0)
      expect(vertices[1].x, closeTo(2.0, tolerance));
      expect(vertices[1].y, closeTo(3.0, tolerance));
      expect(vertices[1].z, closeTo(0.0, tolerance));
    });
  });

  group('surfaceOfRevolutionFaces — validation', () {
    test('throws on divisions=0', () {
      expect(
        () => surfaceOfRevolutionFaces(
          profile: [(1, 0), (1, 1)],
          divisions: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on NaN in profile', () {
      expect(
        () => surfaceOfRevolutionFaces(
          profile: [(double.nan, 0)],
          divisions: 4,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('surfaceOfRevolution — circle geometry', () {
    test('point on X axis traces a circle', () {
      // A single profile point at (r, 0) should produce segments forming
      // a circle of radius r in the XZ plane.
      const r = 3.0;
      const divisions = 8;
      final segments = surfaceOfRevolution(
        profile: [(r, 0.0), (r, 1.0)],
        divisions: divisions,
      );

      // The circle segments for the first profile point start after
      // the profile-curve segments. Profile segments: divisions * 1 = 8.
      // Circle segments for point 0 start at index 8.
      final dtheta = 2 * pi / divisions;
      for (var step = 0; step < divisions; step++) {
        final seg = segments[divisions + step];
        final theta1 = step * dtheta;
        final theta2 = (step + 1) * dtheta;
        expect(seg.x1, closeTo(r * cos(theta1), tolerance));
        expect(seg.z1, closeTo(r * sin(theta1), tolerance));
        expect(seg.y1, closeTo(0.0, tolerance));
        expect(seg.x2, closeTo(r * cos(theta2), tolerance));
        expect(seg.z2, closeTo(r * sin(theta2), tolerance));
        expect(seg.y2, closeTo(0.0, tolerance));
      }
    });
  });
}
