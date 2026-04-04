import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── Basic functionality ────────────────────────────────────────────────────

  group('bezierSurfaceSegments', () {
    test('flat 2x2 grid produces segments', () {
      // A 2x2 grid of control points forming a flat plane.
      final controlPoints = <(double, double, double)>[
        (0, 0, 0), (1, 0, 0),
        (0, 0, 1), (1, 0, 1),
      ];

      final segments = bezierSurfaceSegments(
        controlPoints: controlPoints,
        rowsU: 2,
        colsV: 2,
        gapU: 0.5,
        gapV: 0.5,
        du: 0.5,
        dv: 0.5,
      );

      expect(segments, isNotEmpty);
      // All segments should lie in the Y=0 plane.
      for (final s in segments) {
        expect(s.y1, closeTo(0, 1e-10));
        expect(s.y2, closeTo(0, 1e-10));
      }
    });

    test('corners of surface match corner control points', () {
      // For a Bezier surface, the corners at (0,0), (0,1), (1,0), (1,1)
      // should exactly equal the four corner control points.
      final controlPoints = <(double, double, double)>[
        (0, 0, 0), (3, 0, 0),
        (0, 0, 5), (3, 0, 5),
      ];

      // Use small step size so we get segments near the corners.
      final segments = bezierSurfaceSegments(
        controlPoints: controlPoints,
        rowsU: 2,
        colsV: 2,
        gapU: 1.0,
        gapV: 1.0,
        du: 1.0,
        dv: 1.0,
      );

      expect(segments, isNotEmpty);
      // The first segment along each iso-curve should start at a corner.
      // Check that the (0,0) corner is present.
      final hasOrigin = segments.any(
        (s) =>
            (s.x1.abs() < 1e-10 && s.y1.abs() < 1e-10 && s.z1.abs() < 1e-10),
      );
      expect(hasOrigin, isTrue);
    });

    test('4x4 grid produces non-empty wireframe', () {
      // A typical 4x4 grid.
      final controlPoints = <(double, double, double)>[
        for (var i = 0; i < 4; i++)
          for (var j = 0; j < 4; j++) (i.toDouble(), 0, j.toDouble()),
      ];

      final segments = bezierSurfaceSegments(
        controlPoints: controlPoints,
        rowsU: 4,
        colsV: 4,
        gapU: 0.25,
        gapV: 0.25,
        du: 0.1,
        dv: 0.1,
      );

      expect(segments, isNotEmpty);
      // Should have both iso-U and iso-V curves, so plenty of segments.
      expect(segments.length, greaterThan(10));
    });

    test('hill surface produces segments with non-zero Y', () {
      // 4x4 grid with raised center points (like the demo's hill preset).
      final controlPoints = <(double, double, double)>[
        (-3, 0, -3), (-1, 0, -3), (1, 0, -3), (3, 0, -3),
        (-3, 0, -1), (-1, 7, -1), (1, 7, -1), (3, 0, -1),
        (-3, 0, 1), (-1, 7, 1), (1, 7, 1), (3, 0, 1),
        (-3, 0, 3), (-1, 0, 3), (1, 0, 3), (3, 0, 3),
      ];

      final segments = bezierSurfaceSegments(
        controlPoints: controlPoints,
        rowsU: 4,
        colsV: 4,
        gapU: 0.5,
        gapV: 0.5,
        du: 0.1,
        dv: 0.1,
      );

      // Some segments should have non-zero Y values from the raised hill.
      final hasRaisedPoints =
          segments.any((s) => s.y1.abs() > 0.1 || s.y2.abs() > 0.1);
      expect(hasRaisedPoints, isTrue);
    });

    test('segments are continuous along iso-curves', () {
      // Verify that each iso-curve's segments connect end-to-end.
      final controlPoints = <(double, double, double)>[
        (0, 0, 0), (1, 0, 0),
        (0, 0, 1), (1, 0, 1),
      ];

      final segments = bezierSurfaceSegments(
        controlPoints: controlPoints,
        rowsU: 2,
        colsV: 2,
        gapU: 1.0,
        gapV: 1.0,
        du: 0.25,
        dv: 0.25,
      );

      // For segments from the same iso-curve, consecutive segments should
      // share endpoints. Check that at least some pairs are connected.
      var connectedPairs = 0;
      for (var i = 0; i < segments.length - 1; i++) {
        final s1 = segments[i];
        final s2 = segments[i + 1];
        if ((s1.x2 - s2.x1).abs() < 1e-10 &&
            (s1.y2 - s2.y1).abs() < 1e-10 &&
            (s1.z2 - s2.z1).abs() < 1e-10) {
          connectedPairs++;
        }
      }
      expect(connectedPairs, greaterThan(0));
    });
  });

  // ── Input validation ─────────────────────────────────────────────────────

  group('bezierSurfaceSegments validation', () {
    final validPoints = <(double, double, double)>[
      (0, 0, 0), (1, 0, 0),
      (0, 0, 1), (1, 0, 1),
    ];

    test('throws on rowsU < 2', () {
      expect(
        () => bezierSurfaceSegments(
          controlPoints: [(0, 0, 0), (1, 0, 0)],
          rowsU: 1,
          colsV: 2,
          gapU: 0.5,
          gapV: 0.5,
          du: 0.5,
          dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('throws on colsV < 2', () {
      expect(
        () => bezierSurfaceSegments(
          controlPoints: [(0, 0, 0), (1, 0, 0)],
          rowsU: 2,
          colsV: 1,
          gapU: 0.5,
          gapV: 0.5,
          du: 0.5,
          dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('throws on mismatched controlPoints length', () {
      expect(
        () => bezierSurfaceSegments(
          controlPoints: [(0, 0, 0), (1, 0, 0), (0, 0, 1)],
          rowsU: 2,
          colsV: 2,
          gapU: 0.5,
          gapV: 0.5,
          du: 0.5,
          dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('throws on non-positive gapU', () {
      expect(
        () => bezierSurfaceSegments(
          controlPoints: validPoints,
          rowsU: 2,
          colsV: 2,
          gapU: 0,
          gapV: 0.5,
          du: 0.5,
          dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('throws on non-positive dv', () {
      expect(
        () => bezierSurfaceSegments(
          controlPoints: validPoints,
          rowsU: 2,
          colsV: 2,
          gapU: 0.5,
          gapV: 0.5,
          du: 0.5,
          dv: -0.1,
        ),
        throwsArgumentError,
      );
    });

    test('throws on NaN in gapU', () {
      expect(
        () => bezierSurfaceSegments(
          controlPoints: validPoints,
          rowsU: 2,
          colsV: 2,
          gapU: double.nan,
          gapV: 0.5,
          du: 0.5,
          dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('throws on infinity in du', () {
      expect(
        () => bezierSurfaceSegments(
          controlPoints: validPoints,
          rowsU: 2,
          colsV: 2,
          gapU: 0.5,
          gapV: 0.5,
          du: double.infinity,
          dv: 0.5,
        ),
        throwsArgumentError,
      );
    });

    test('throws on NaN in control point', () {
      expect(
        () => bezierSurfaceSegments(
          controlPoints: [
            (0, 0, 0), (double.nan, 0, 0),
            (0, 0, 1), (1, 0, 1),
          ],
          rowsU: 2,
          colsV: 2,
          gapU: 0.5,
          gapV: 0.5,
          du: 0.5,
          dv: 0.5,
        ),
        throwsArgumentError,
      );
    });
  });
}
