import 'dart:math';

/// Generates a 2D height grid using recursive midpoint displacement
/// subdivision, a standard fractal terrain generation technique.
///
/// The algorithm starts with a coarse grid whose corner/edge values are
/// determined by [initialHeight] (defaults to 0), then recursively bisects
/// each cell, setting midpoint heights to the average of their neighbours
/// plus a random displacement. The displacement is scaled by [dy] at the
/// first level and halved at each subsequent level, producing self-similar
/// roughness.
///
/// [gridSize] must be a positive power of 2 (1, 2, 4, 8, ...).
/// The returned grid has dimensions `(gridSize + 1) x (gridSize + 1)`.
///
/// [dy] is the initial displacement amplitude. Must be finite and non-negative.
///
/// [rng] is the random number generator used for displacement values.
///
/// [initialHeight] optionally seeds each grid point. It receives the grid
/// indices `(x, z)` and the [gridSize], and returns the initial height.
/// When `null`, all initial heights are 0.
List<List<double>> midpointDisplacement({
  required int gridSize,
  required double dy,
  required Random rng,
  double Function(int x, int z, int gridSize)? initialHeight,
}) {
  _validateGridSize(gridSize);
  _validateDy(dy);

  final size = gridSize + 1;

  // Initialise the grid with the initial height function.
  final grid = List.generate(
    size,
    (x) => List.generate(
      size,
      (z) => initialHeight != null ? initialHeight(x, z, gridSize) : 0.0,
    ),
  );

  // Recursively subdivide the entire grid.
  _subdivide(grid, 0, gridSize, 0, gridSize, dy, rng);

  return grid;
}

// ---------------------------------------------------------------------------
// Validation
// ---------------------------------------------------------------------------

void _validateGridSize(int gridSize) {
  if (gridSize <= 0) {
    throw ArgumentError('gridSize must be positive, got $gridSize');
  }
  if (gridSize & (gridSize - 1) != 0) {
    throw ArgumentError(
      'gridSize must be a power of 2, got $gridSize',
    );
  }
}

void _validateDy(double dy) {
  if (dy.isNaN || dy.isInfinite) {
    throw ArgumentError('dy must be finite, got $dy');
  }
  if (dy < 0) {
    throw ArgumentError('dy must be non-negative, got $dy');
  }
}

// ---------------------------------------------------------------------------
// Recursive subdivision
// ---------------------------------------------------------------------------

void _subdivide(
  List<List<double>> grid,
  int x1,
  int x2,
  int z1,
  int z2,
  double dy,
  Random rng,
) {
  if (x2 - x1 <= 1 || z2 - z1 <= 1) return;

  final y11 = grid[x1][z1];
  final y12 = grid[x1][z2];
  final y21 = grid[x2][z1];
  final y22 = grid[x2][z2];

  final xMid = (x1 + x2) ~/ 2;
  final zMid = (z1 + z2) ~/ 2;

  // Edge midpoints.
  grid[x1][zMid] = (y11 + y12) / 2 + _displacement(dy, rng);
  grid[x2][zMid] = (y21 + y22) / 2 + _displacement(dy, rng);
  grid[xMid][z1] = (y11 + y21) / 2 + _displacement(dy, rng);
  grid[xMid][z2] = (y12 + y22) / 2 + _displacement(dy, rng);

  // Centre point.
  grid[xMid][zMid] = (y11 + y12 + y21 + y22) / 4 + _displacement(dy, rng);

  // Recurse into four quadrants with halved displacement.
  final halfDy = dy / 2;
  _subdivide(grid, x1, xMid, z1, zMid, halfDy, rng);
  _subdivide(grid, xMid, x2, z1, zMid, halfDy, rng);
  _subdivide(grid, x1, xMid, zMid, z2, halfDy, rng);
  _subdivide(grid, xMid, x2, zMid, z2, halfDy, rng);
}

double _displacement(double dy, Random rng) => 2 * dy * rng.nextDouble() - dy;
