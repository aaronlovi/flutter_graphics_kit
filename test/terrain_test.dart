import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  const tolerance = 1e-10;

  group('midpointDisplacement — grid dimensions', () {
    for (final gridSize in [1, 2, 4, 8, 16]) {
      test('gridSize=$gridSize returns (${gridSize + 1}) x (${gridSize + 1})',
          () {
        final grid = midpointDisplacement(
          gridSize: gridSize,
          dy: 0.0,
          rng: Random(42),
        );
        expect(grid.length, gridSize + 1);
        for (final row in grid) {
          expect(row.length, gridSize + 1);
        }
      });
    }
  });

  group('midpointDisplacement — zero displacement', () {
    test('all heights are zero with dy=0 and no initial height', () {
      final grid = midpointDisplacement(
        gridSize: 4,
        dy: 0.0,
        rng: Random(0),
      );
      for (final row in grid) {
        for (final h in row) {
          expect(h, closeTo(0.0, tolerance));
        }
      }
    });

    test('flat initial height of 5.0 is preserved with dy=0', () {
      const flatHeight = 5.0;
      final grid = midpointDisplacement(
        gridSize: 4,
        dy: 0.0,
        rng: Random(0),
        initialHeight: (x, z, gs) => flatHeight,
      );
      for (final row in grid) {
        for (final h in row) {
          expect(h, closeTo(flatHeight, tolerance));
        }
      }
    });
  });

  group('midpointDisplacement — values within expected range', () {
    test('with dy=1.0, values stay bounded', () {
      const dy = 1.0;
      final grid = midpointDisplacement(
        gridSize: 8,
        dy: dy,
        rng: Random(123),
      );
      // Heights should be bounded. With initial height 0 and displacement
      // bounded by dy (halving each level), the theoretical max is
      // sum of geometric series of dy. Check a reasonable bound.
      const bound = 4.0; // generous bound
      for (final row in grid) {
        for (final h in row) {
          expect(h, greaterThanOrEqualTo(-bound));
          expect(h, lessThanOrEqualTo(bound));
        }
      }
    });
  });

  group('midpointDisplacement — symmetry with flat initial heights', () {
    test('grid is symmetric when dy=0 and initial heights are symmetric', () {
      final grid = midpointDisplacement(
        gridSize: 4,
        dy: 0.0,
        rng: Random(0),
        initialHeight: (x, z, gs) => (x - gs / 2).abs().toDouble(),
      );
      final size = grid.length;
      // Check left-right symmetry: grid[x] should equal grid[size-1-x]
      for (var x = 0; x < size; x++) {
        for (var z = 0; z < size; z++) {
          expect(
            grid[x][z],
            closeTo(grid[size - 1 - x][z], tolerance),
            reason: 'Symmetry broken at ($x, $z)',
          );
        }
      }
    });
  });

  group('midpointDisplacement — initial height callback', () {
    test('corners are seeded by initialHeight', () {
      const cornerHeight = 10.0;
      final grid = midpointDisplacement(
        gridSize: 2,
        dy: 0.0,
        rng: Random(0),
        initialHeight: (x, z, gs) => cornerHeight,
      );
      expect(grid[0][0], closeTo(cornerHeight, tolerance));
      expect(grid[0][2], closeTo(cornerHeight, tolerance));
      expect(grid[2][0], closeTo(cornerHeight, tolerance));
      expect(grid[2][2], closeTo(cornerHeight, tolerance));
    });
  });

  group('midpointDisplacement — validation', () {
    test('throws on gridSize=0', () {
      expect(
        () => midpointDisplacement(gridSize: 0, dy: 0.1, rng: Random(0)),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on gridSize=3 (not a power of 2)', () {
      expect(
        () => midpointDisplacement(gridSize: 3, dy: 0.1, rng: Random(0)),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on negative gridSize', () {
      expect(
        () => midpointDisplacement(gridSize: -4, dy: 0.1, rng: Random(0)),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on negative dy', () {
      expect(
        () => midpointDisplacement(gridSize: 4, dy: -0.1, rng: Random(0)),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on NaN dy', () {
      expect(
        () => midpointDisplacement(
          gridSize: 4,
          dy: double.nan,
          rng: Random(0),
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws on infinite dy', () {
      expect(
        () => midpointDisplacement(
          gridSize: 4,
          dy: double.infinity,
          rng: Random(0),
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('midpointDisplacement — deterministic with same seed', () {
    test('same seed produces identical grids', () {
      const seed = 42;
      final grid1 = midpointDisplacement(
        gridSize: 4,
        dy: 0.5,
        rng: Random(seed),
      );
      final grid2 = midpointDisplacement(
        gridSize: 4,
        dy: 0.5,
        rng: Random(seed),
      );
      for (var x = 0; x < grid1.length; x++) {
        for (var z = 0; z < grid1[x].length; z++) {
          expect(grid1[x][z], grid2[x][z]);
        }
      }
    });
  });
}
