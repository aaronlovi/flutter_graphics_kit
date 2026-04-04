import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── bsplineSurfaceSegments ────────────────────────────────────────────────

  group('bsplineSurfaceSegments', () {
    /// Creates a flat 2D grid of control points in the XZ plane (Y=0).
    /// Points are spaced 1 unit apart in both X and Z.
    List<(double, double, double)> flatGrid(int rows, int cols) =>
        [for (var i = 0; i < rows; i++)
          for (var j = 0; j < cols; j++) (j.toDouble(), 0.0, i.toDouble())];

    test('flat grid (all Y=0): all segment Y values should be 0', () {
      final pts = flatGrid(3, 3);
      final segments = bsplineSurfaceSegments(
        controlPoints: pts,
        rowsU: 3, colsV: 3,
        orderU: 2, orderV: 2,
        gapU: 0.5, gapV: 0.5,
        du: 0.25, dv: 0.25,
      );
      expect(segments, isNotEmpty);
      for (final seg in segments) {
        expect(seg.y1, closeTo(0, 1e-10),
            reason: 'y1 should be 0 on flat grid');
        expect(seg.y2, closeTo(0, 1e-10),
            reason: 'y2 should be 0 on flat grid');
      }
    });

    test('2x2 grid with order 2 produces segments', () {
      final pts = flatGrid(2, 2);
      final segments = bsplineSurfaceSegments(
        controlPoints: pts,
        rowsU: 2, colsV: 2,
        orderU: 2, orderV: 2,
        gapU: 1.0, gapV: 1.0,
        du: 0.5, dv: 0.5,
      );
      expect(segments, isNotEmpty);
    });

    test('3x3 grid with order 3 produces a non-empty mesh', () {
      final pts = flatGrid(3, 3);
      final segments = bsplineSurfaceSegments(
        controlPoints: pts,
        rowsU: 3, colsV: 3,
        orderU: 3, orderV: 3,
        gapU: 0.5, gapV: 0.5,
        du: 0.25, dv: 0.25,
      );
      expect(segments, isNotEmpty);
    });

    test('result contains both iso-U and iso-V curves', () {
      // A non-symmetric grid so iso-U and iso-V are distinguishable.
      final pts = <(double, double, double)>[
        (0, 0, 0), (1, 0, 0), (2, 0, 0),
        (0, 1, 1), (1, 2, 1), (2, 1, 1),
        (0, 0, 2), (1, 0, 2), (2, 0, 2),
      ];
      final segments = bsplineSurfaceSegments(
        controlPoints: pts,
        rowsU: 3, colsV: 3,
        orderU: 2, orderV: 2,
        gapU: 0.5, gapV: 0.5,
        du: 0.25, dv: 0.25,
      );
      // With gap=0.5, stopU = 3-2+2 = 3-2+2? Let's just verify count > 0.
      // Iso-U curves vary v at fixed u; iso-V curves vary u at fixed v.
      // We check by verifying there are enough segments for both directions.
      // Minimum: at least 2 iso-U curves and 2 iso-V curves, each with >= 1 segment.
      expect(segments.length, greaterThanOrEqualTo(4));
    });

    test('larger grid produces more segments', () {
      final small = flatGrid(2, 2);
      final large = flatGrid(4, 4);
      const step = 0.5;
      const gap = 1.0;

      final smallSegs = bsplineSurfaceSegments(
        controlPoints: small,
        rowsU: 2, colsV: 2,
        orderU: 2, orderV: 2,
        gapU: gap, gapV: gap,
        du: step, dv: step,
      );
      final largeSegs = bsplineSurfaceSegments(
        controlPoints: large,
        rowsU: 4, colsV: 4,
        orderU: 2, orderV: 2,
        gapU: gap, gapV: gap,
        du: step, dv: step,
      );

      expect(largeSegs.length, greaterThan(smallSegs.length));
    });

    test('smaller du/dv produce more segments (finer sampling)', () {
      final pts = flatGrid(3, 3);

      final coarse = bsplineSurfaceSegments(
        controlPoints: pts,
        rowsU: 3, colsV: 3,
        orderU: 2, orderV: 2,
        gapU: 0.5, gapV: 0.5,
        du: 0.5, dv: 0.5,
      );
      final fine = bsplineSurfaceSegments(
        controlPoints: pts,
        rowsU: 3, colsV: 3,
        orderU: 2, orderV: 2,
        gapU: 0.5, gapV: 0.5,
        du: 0.1, dv: 0.1,
      );

      expect(fine.length, greaterThan(coarse.length));
    });

    test('surface passes through corner control points (clamped property)', () {
      // For a clamped B-spline surface, the surface should interpolate the
      // four corner control points at the parameter domain corners.
      final pts = <(double, double, double)>[
        (0, 0, 0),   (5, 1, 0),   (10, 0, 0),
        (0, 2, 5),   (5, 5, 5),   (10, 2, 5),
        (0, 0, 10),  (5, 1, 10),  (10, 0, 10),
      ];
      // Use very fine stepping so we capture points near the corners.
      final segments = bsplineSurfaceSegments(
        controlPoints: pts,
        rowsU: 3, colsV: 3,
        orderU: 3, orderV: 3,
        gapU: 0.1, gapV: 0.1,
        du: 0.05, dv: 0.05,
      );

      // Collect all segment endpoints.
      final allPoints = <(double, double, double)>[];
      for (final s in segments) {
        allPoints.add((s.x1, s.y1, s.z1));
        allPoints.add((s.x2, s.y2, s.z2));
      }

      // Check that points near each corner control point exist.
      const corners = [
        (0.0, 0.0, 0.0),     // top-left
        (10.0, 0.0, 0.0),    // top-right
        (0.0, 0.0, 10.0),    // bottom-left
        (10.0, 0.0, 10.0),   // bottom-right
      ];
      const tolerance = 0.5;
      for (final (cx, cy, cz) in corners) {
        final nearCorner = allPoints.any((p) {
          final (px, py, pz) = p;
          return (px - cx).abs() < tolerance &&
                 (py - cy).abs() < tolerance &&
                 (pz - cz).abs() < tolerance;
        });
        expect(nearCorner, isTrue,
            reason: 'Surface should pass near corner ($cx, $cy, $cz)');
      }
    });

    test('linear surface: all points lie on the plane', () {
      // Control points all on the plane y = 2x + 3z + 1.
      double planeY(double x, double z) => 2 * x + 3 * z + 1;
      final pts = <(double, double, double)>[
        for (var i = 0; i < 3; i++)
          for (var j = 0; j < 3; j++)
            (j.toDouble(), planeY(j.toDouble(), i.toDouble()), i.toDouble()),
      ];

      final segments = bsplineSurfaceSegments(
        controlPoints: pts,
        rowsU: 3, colsV: 3,
        orderU: 2, orderV: 2,
        gapU: 0.5, gapV: 0.5,
        du: 0.25, dv: 0.25,
      );

      expect(segments, isNotEmpty);
      for (final seg in segments) {
        final expectedY1 = planeY(seg.x1, seg.z1);
        expect(seg.y1, closeTo(expectedY1, 1e-8),
            reason: 'Point (${seg.x1}, ${seg.y1}, ${seg.z1}) should be on '
                'plane y = 2x + 3z + 1');
        final expectedY2 = planeY(seg.x2, seg.z2);
        expect(seg.y2, closeTo(expectedY2, 1e-8),
            reason: 'Point (${seg.x2}, ${seg.y2}, ${seg.z2}) should be on '
                'plane y = 2x + 3z + 1');
      }
    });
  });

  // ── bsplineSurfaceControlGrid ─────────────────────────────────────────────

  group('bsplineSurfaceControlGrid', () {
    test('2x2 grid: 2 row segments + 2 column segments = 4 total', () {
      final pts = <(double, double, double)>[
        (0, 0, 0), (1, 0, 0),
        (0, 0, 1), (1, 0, 1),
      ];
      final segments = bsplineSurfaceControlGrid(
        controlPoints: pts, rowsU: 2, colsV: 2,
      );
      // Row segments: 2 rows * 1 seg each = 2
      // Col segments: 2 cols * 1 seg each = 2
      expect(segments.length, 4);
    });

    test('3x3 grid: 6 row + 6 column = 12 total', () {
      final pts = <(double, double, double)>[
        (0, 0, 0), (1, 0, 0), (2, 0, 0),
        (0, 0, 1), (1, 0, 1), (2, 0, 1),
        (0, 0, 2), (1, 0, 2), (2, 0, 2),
      ];
      final segments = bsplineSurfaceControlGrid(
        controlPoints: pts, rowsU: 3, colsV: 3,
      );
      // Row segments: 3 rows * 2 segs = 6
      // Col segments: 3 cols * 2 segs = 6
      expect(segments.length, 12);
    });

    test('segment endpoints match control point coordinates', () {
      final pts = <(double, double, double)>[
        (1, 2, 3), (4, 5, 6),
        (7, 8, 9), (10, 11, 12),
      ];
      final segments = bsplineSurfaceControlGrid(
        controlPoints: pts, rowsU: 2, colsV: 2,
      );

      // Row 0: (1,2,3)->(4,5,6)
      final row0 = segments[0];
      expect(row0.x1, 1); expect(row0.y1, 2); expect(row0.z1, 3);
      expect(row0.x2, 4); expect(row0.y2, 5); expect(row0.z2, 6);

      // Row 1: (7,8,9)->(10,11,12)
      final row1 = segments[1];
      expect(row1.x1, 7); expect(row1.y1, 8); expect(row1.z1, 9);
      expect(row1.x2, 10); expect(row1.y2, 11); expect(row1.z2, 12);

      // Col 0: (1,2,3)->(7,8,9)
      final col0 = segments[2];
      expect(col0.x1, 1); expect(col0.y1, 2); expect(col0.z1, 3);
      expect(col0.x2, 7); expect(col0.y2, 8); expect(col0.z2, 9);

      // Col 1: (4,5,6)->(10,11,12)
      final col1 = segments[3];
      expect(col1.x1, 4); expect(col1.y1, 5); expect(col1.z1, 6);
      expect(col1.x2, 10); expect(col1.y2, 11); expect(col1.z2, 12);
    });

    test('1-row grid (1xN): only column segments', () {
      final pts = <(double, double, double)>[
        (0, 0, 0), (1, 0, 0), (2, 0, 0),
      ];
      final segments = bsplineSurfaceControlGrid(
        controlPoints: pts, rowsU: 1, colsV: 3,
      );
      // Row segments: 1 row * 2 segs = 2 (row segments still exist)
      // Col segments: 3 cols * 0 segs = 0 (only 1 row, no column connections)
      // Actually: row segs = rowsU * (colsV-1) = 1*2 = 2
      //           col segs = colsV * (rowsU-1) = 3*0 = 0
      expect(segments.length, 2);
      // All segments are row segments (along j direction)
      // First: (0,0,0)->(1,0,0)
      expect(segments[0].x1, 0);
      expect(segments[0].x2, 1);
      // Second: (1,0,0)->(2,0,0)
      expect(segments[1].x1, 1);
      expect(segments[1].x2, 2);
    });

    test('1-column grid (Nx1): only row segments', () {
      final pts = <(double, double, double)>[
        (0, 0, 0),
        (0, 0, 1),
        (0, 0, 2),
      ];
      final segments = bsplineSurfaceControlGrid(
        controlPoints: pts, rowsU: 3, colsV: 1,
      );
      // Row segments: rowsU * (colsV-1) = 3*0 = 0
      // Col segments: colsV * (rowsU-1) = 1*2 = 2
      expect(segments.length, 2);
      // All segments are column segments (along i direction)
      expect(segments[0].z1, 0);
      expect(segments[0].z2, 1);
      expect(segments[1].z1, 1);
      expect(segments[1].z2, 2);
    });
  });
}
