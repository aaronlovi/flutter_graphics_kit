import 'transform4d.dart';

/// Returns the 16 vertices of a unit tesseract (4D hypercube).
///
/// Each vertex has coordinates in {-1, +1} for all four dimensions (x, y, z, w),
/// giving 2^4 = 16 vertices. The vertices are returned as (x, y, z, w) tuples.
List<(double, double, double, double)> hypercubeVertices() {
  final vertices = <(double, double, double, double)>[];
  for (final x in [-1.0, 1.0]) {
    for (final y in [-1.0, 1.0]) {
      for (final z in [-1.0, 1.0]) {
        for (final w in [-1.0, 1.0]) {
          vertices.add((x, y, z, w));
        }
      }
    }
  }
  return vertices;
}

/// Returns the 32 edges of a unit tesseract (4D hypercube).
///
/// A tesseract has 16 vertices and 32 edges. Each edge connects two vertices
/// that differ in exactly one coordinate. Each [Segment4D] stores the
/// start and end point of an edge.
List<Segment4D> hypercubeEdges() {
  final edges = <Segment4D>[];
  for (final x in [-1.0, 1.0]) {
    for (final y in [-1.0, 1.0]) {
      for (final z in [-1.0, 1.0]) {
        for (final w in [-1.0, 1.0]) {
          // Connect to the vertex that differs only in the given axis,
          // but only when the current coordinate is -1 to avoid duplicates.
          if (x == -1) edges.add(Segment4D(x, y, z, w, 1, y, z, w));
          if (y == -1) edges.add(Segment4D(x, y, z, w, x, 1, z, w));
          if (z == -1) edges.add(Segment4D(x, y, z, w, x, y, 1, w));
          if (w == -1) edges.add(Segment4D(x, y, z, w, x, y, z, 1));
        }
      }
    }
  }
  return edges;
}
