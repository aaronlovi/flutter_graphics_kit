import 'dart:math';

import 'vec3.dart';

/// A 3D vertex/face representation of a polyhedron or tessellated surface.
///
/// Returned by the `build*` functions in this file. Vertices are [Vec3]
/// points, and faces are lists of vertex indices with outward-facing winding
/// order.
typedef SolidGeometry = ({
  List<Vec3> vertices,
  List<List<int>> faces,
});

// ---------------------------------------------------------------------------
// Tetrahedron
// ---------------------------------------------------------------------------

/// Builds a regular tetrahedron centred at the origin.
///
/// The tetrahedron has 4 vertices and 4 triangular faces. The geometry
/// is derived from the VB6 reference implementation by Rod Stephens,
/// shifted so the centroid sits at the origin.
SolidGeometry buildTetrahedron() {
  final s = sqrt(6.0);
  final a = s / sqrt(3.0);
  final b = -a / 2;
  final c = a * sqrt(2.0) - 1;
  final d = s / 2;

  // The raw VB6 centroid is at (0, (c - 3) / 4, 0). Shift y by the
  // negative of that to centre at the origin.
  final yShift = -(c - 3) / 4;

  final vertices = <Vec3>[
    Vec3(0, c + yShift, 0), // 0 — apex
    Vec3(a, -1 + yShift, 0), // 1
    Vec3(b, -1 + yShift, -d), // 2
    Vec3(b, -1 + yShift, d), // 3
  ];

  final faces = <List<int>>[
    [0, 1, 2], // front-right
    [0, 2, 3], // left
    [0, 3, 1], // back-right
    [1, 3, 2], // bottom
  ];

  return (vertices: vertices, faces: faces);
}

// ---------------------------------------------------------------------------
// Cube
// ---------------------------------------------------------------------------

/// Builds a cube centred at the origin with vertices at (+/-1, +/-1, +/-1).
///
/// The cube has 8 vertices and 6 quadrilateral faces with outward-facing
/// winding.
SolidGeometry buildCube() {
  final vertices = <Vec3>[
    Vec3(-1, -1, -1), // 0
    Vec3(1, -1, -1), // 1
    Vec3(1, 1, -1), // 2
    Vec3(-1, 1, -1), // 3
    Vec3(-1, -1, 1), // 4
    Vec3(1, -1, 1), // 5
    Vec3(1, 1, 1), // 6
    Vec3(-1, 1, 1), // 7
  ];

  final faces = <List<int>>[
    [6, 2, 3, 7], // top   (y+)
    [0, 1, 5, 4], // bottom (y-)
    [7, 4, 5, 6], // front  (z+)
    [2, 1, 0, 3], // back   (z-)
    [6, 5, 1, 2], // right  (x+)
    [3, 0, 4, 7], // left   (x-)
  ];

  return (vertices: vertices, faces: faces);
}

// ---------------------------------------------------------------------------
// Octahedron
// ---------------------------------------------------------------------------

/// Builds a regular octahedron centred at the origin with vertices on the
/// coordinate axes at distance 1.
///
/// The octahedron has 6 vertices and 8 triangular faces.
SolidGeometry buildOctahedron() {
  final vertices = <Vec3>[
    Vec3(0, 1, 0), // 0 — top
    Vec3(0, -1, 0), // 1 — bottom
    Vec3(1, 0, 0), // 2 — +x
    Vec3(-1, 0, 0), // 3 — -x
    Vec3(0, 0, 1), // 4 — +z
    Vec3(0, 0, -1), // 5 — -z
  ];

  final faces = <List<int>>[
    // Top faces
    [0, 2, 5], // top, +x, -z
    [0, 5, 3], // top, -z, -x
    [0, 3, 4], // top, -x, +z
    [0, 4, 2], // top, +z, +x
    // Bottom faces
    [1, 2, 4], // bot, +x, +z
    [1, 4, 3], // bot, +z, -x
    [1, 3, 5], // bot, -x, -z
    [1, 5, 2], // bot, -z, +x
  ];

  return (vertices: vertices, faces: faces);
}

// ---------------------------------------------------------------------------
// Dodecahedron
// ---------------------------------------------------------------------------

/// Pentagonal angle step for dodecahedron/icosahedron vertex computation.
const _pentagonAngle1 = pi * 0.4;

/// Double pentagonal angle step for dodecahedron/icosahedron vertex
/// computation.
const _pentagonAngle2 = pi * 0.8;

/// Builds a regular dodecahedron centred at the origin.
///
/// The dodecahedron has 20 vertices and 12 pentagonal faces. The geometry
/// matches the VB6 reference implementation by Rod Stephens.
SolidGeometry buildDodecahedron() {
  final s1 = sin(_pentagonAngle1);
  final c1 = cos(_pentagonAngle1);
  final s2 = sin(_pentagonAngle2);
  final c2 = cos(_pentagonAngle2);

  final mVal = 1 - (2 - 2 * c1 - 4 * s1 * s1) / (2 * c1 - 2);
  final nVal =
      sqrt((2 - 2 * c1) - mVal * mVal) * (1 + (1 - c2) / (c1 - c2));
  final r = 2 / nVal;
  final sLen = r * sqrt(2 - 2 * c1);
  final a = r * s1;
  final b = r * s2;
  final c = r * c1;
  final d = r * c2;

  final x = (r * r * (2 - 2 * c1) - 4 * a * a) / (2 * c - 2 * r);
  final y = sqrt(sLen * sLen - (r - x) * (r - x));
  final y2 = y * (1 - c2) / (c1 - c2);

  final vertices = <Vec3>[
    // Top pentagon (indices 0-4)
    Vec3(r, 1, 0),
    Vec3(c, 1, a),
    Vec3(d, 1, b),
    Vec3(d, 1, -b),
    Vec3(c, 1, -a),
    // Upper ring (indices 5-9)
    Vec3(x, 1 - y, 0),
    Vec3(x * c1, 1 - y, x * s1),
    Vec3(x * c2, 1 - y, x * s2),
    Vec3(x * c2, 1 - y, -x * s2),
    Vec3(x * c1, 1 - y, -x * s1),
    // Lower ring (indices 10-14)
    Vec3(-x, 1 - y2, 0),
    Vec3(-x * c1, 1 - y2, x * s1),
    Vec3(-x * c2, 1 - y2, x * s2),
    Vec3(-x * c2, 1 - y2, -x * s2),
    Vec3(-x * c1, 1 - y2, -x * s1),
    // Bottom pentagon (indices 15-19)
    Vec3(-r, -1, 0),
    Vec3(-c, -1, a),
    Vec3(-d, -1, b),
    Vec3(-d, -1, -b),
    Vec3(-c, -1, -a),
  ];

  final faces = <List<int>>[
    // Top face (normal points +y, outward)
    [0, 4, 3, 2, 1],
    // 5 upper side faces
    [0, 1, 6, 12, 5],
    [1, 2, 7, 11, 6],
    [2, 3, 8, 10, 7],
    [3, 4, 9, 14, 8],
    [4, 0, 5, 13, 9],
    // 5 lower side faces (reversed winding for outward normals)
    [18, 13, 5, 12, 17],
    [17, 12, 6, 11, 16],
    [16, 11, 7, 10, 15],
    [15, 10, 8, 14, 19],
    [19, 14, 9, 13, 18],
    // Bottom face (normal points -y, outward)
    [19, 18, 17, 16, 15],
  ];

  return (vertices: vertices, faces: faces);
}

// ---------------------------------------------------------------------------
// Icosahedron
// ---------------------------------------------------------------------------

/// Builds a regular icosahedron centred at the origin.
///
/// The icosahedron has 12 vertices and 20 triangular faces. The geometry
/// matches the VB6 reference implementation by Rod Stephens.
SolidGeometry buildIcosahedron() {
  final s1 = sin(_pentagonAngle1);
  final c1 = cos(_pentagonAngle1);
  final s2 = sin(_pentagonAngle2);
  final c2 = cos(_pentagonAngle2);

  final r = 2 /
      (2 * sqrt(1 - 2 * c1) +
          sqrt(3 / 4 * (2 - 2 * c1) - 2 * c2 - c2 * c2 - 1));
  final sLen = r * sqrt(2 - 2 * c1);
  final h = 1 - sqrt(sLen * sLen - r * r);
  final a = r * s1;
  final bVal = r * s2;
  final c = r * c1;
  final d = r * c2;

  final vertices = <Vec3>[
    Vec3(0, 1, 0), // 0 — top
    Vec3(0, -1, 0), // 1 — bottom
    // Upper ring (indices 2-6)
    Vec3(r, h, 0),
    Vec3(c, h, a),
    Vec3(d, h, bVal),
    Vec3(d, h, -bVal),
    Vec3(c, h, -a),
    // Lower ring (indices 7-11)
    Vec3(-r, -h, 0),
    Vec3(-c, -h, a),
    Vec3(-d, -h, bVal),
    Vec3(-d, -h, -bVal),
    Vec3(-c, -h, -a),
  ];

  final faces = <List<int>>[
    // Top cap (5 triangles)
    [0, 3, 2],
    [0, 2, 6],
    [0, 6, 5],
    [0, 5, 4],
    [0, 4, 3],
    // Upper middle band (5 triangles)
    [2, 3, 9],
    [3, 4, 8],
    [4, 5, 7],
    [5, 6, 11],
    [6, 2, 10],
    // Lower middle band (5 triangles)
    [2, 9, 10],
    [3, 8, 9],
    [4, 7, 8],
    [5, 11, 7],
    [6, 10, 11],
    // Bottom cap (5 triangles)
    [1, 9, 8],
    [1, 8, 7],
    [1, 7, 11],
    [1, 11, 10],
    [1, 10, 9],
  ];

  return (vertices: vertices, faces: faces);
}

// ---------------------------------------------------------------------------
// Stellate solid
// ---------------------------------------------------------------------------

/// Minimum number of vertices in a face.
const _minFaceVertices = 3;

/// Builds a stellate (spiked) solid from a base solid by replacing each face
/// with a pyramid whose apex is at [spikeLength] along the outward face
/// normal from the face centroid.
///
/// Each base face with N vertices produces N triangular faces. The total
/// number of faces in the result is the sum of the vertex counts of all
/// base faces.
///
/// Throws [ArgumentError] if [spikeLength] is not finite, or if [baseFaces]
/// is empty, or if any face has fewer than 3 vertices.
SolidGeometry buildStellateSolid(
  List<Vec3> baseVertices,
  List<List<int>> baseFaces,
  double spikeLength,
) {
  if (!spikeLength.isFinite) {
    throw ArgumentError('spikeLength must be finite, got $spikeLength');
  }
  if (baseFaces.isEmpty) {
    throw ArgumentError('baseFaces must not be empty');
  }

  final vertices = <Vec3>[...baseVertices];
  final faces = <List<int>>[];

  for (final face in baseFaces) {
    if (face.length < _minFaceVertices) {
      throw ArgumentError(
        'Each face must have at least $_minFaceVertices vertices, '
        'got ${face.length}',
      );
    }

    // Compute face centroid.
    var cx = 0.0, cy = 0.0, cz = 0.0;
    for (final idx in face) {
      final v = baseVertices[idx];
      cx += v.x;
      cy += v.y;
      cz += v.z;
    }
    final n = face.length.toDouble();
    cx /= n;
    cy /= n;
    cz /= n;

    // Compute face normal from first two edges.
    final v0 = baseVertices[face[0]];
    final v1 = baseVertices[face[1]];
    final v2 = baseVertices[face[2]];
    final edge1 = v1 - v0;
    final edge2 = v2 - v0;
    final normal = edge1.cross(edge2);
    final nLen = normal.length;

    Vec3 unitNormal;
    if (nLen > 0) {
      unitNormal = normal * (1 / nLen);
    } else {
      unitNormal = Vec3.zero;
    }

    // Apex point.
    final apexIdx = vertices.length;
    vertices.add(Vec3(
      cx + unitNormal.x * spikeLength,
      cy + unitNormal.y * spikeLength,
      cz + unitNormal.z * spikeLength,
    ));

    // Create triangular faces from each edge to the apex.
    for (var i = 0; i < face.length; i++) {
      final i1 = face[i];
      final i2 = face[(i + 1) % face.length];
      faces.add([i1, i2, apexIdx]);
    }
  }

  return (vertices: vertices, faces: faces);
}

// ---------------------------------------------------------------------------
// Sphere
// ---------------------------------------------------------------------------

/// Default number of latitude/longitude divisions for [buildSphere].
const _defaultSphereDivisions = 10;

/// Minimum number of divisions for sphere tessellation.
const _minSphereDivisions = 3;

/// Builds a tessellated sphere centred at the origin with the given [radius].
///
/// The sphere is divided into [latDivisions] stacks (latitude) and
/// [lonDivisions] slices (longitude). The poles produce triangular faces
/// and the middle rows produce quadrilateral faces.
///
/// Throws [ArgumentError] if [radius] is not finite or is negative, or if
/// either division count is less than 3.
SolidGeometry buildSphere({
  double radius = 1.0,
  int latDivisions = _defaultSphereDivisions,
  int lonDivisions = _defaultSphereDivisions,
}) {
  if (!radius.isFinite || radius < 0) {
    throw ArgumentError('radius must be finite and non-negative, got $radius');
  }
  if (latDivisions < _minSphereDivisions) {
    throw ArgumentError(
      'latDivisions must be >= $_minSphereDivisions, got $latDivisions',
    );
  }
  if (lonDivisions < _minSphereDivisions) {
    throw ArgumentError(
      'lonDivisions must be >= $_minSphereDivisions, got $lonDivisions',
    );
  }

  final vertices = <Vec3>[];
  final faces = <List<int>>[];

  final dTheta = 2 * pi / lonDivisions;
  final dPhi = pi / latDivisions;

  // Pre-generate all unique vertices in a grid.
  // vertexAt(t, p) where t in [0..lonDivisions-1], p in [0..latDivisions].
  // p=0 is south pole, p=latDivisions is north pole.
  final grid = List.generate(
    lonDivisions,
    (t) => List.generate(latDivisions + 1, (p) {
      final phi = -pi / 2 + p * dPhi;
      final theta = t * dTheta;
      final y = radius * sin(phi);
      final rr = radius * cos(phi);
      final x = rr * cos(theta);
      final z = rr * sin(theta);
      return Vec3(x, y, z);
    }),
  );

  // Deduplicate vertices and build index map.
  final indexMap = List.generate(
    lonDivisions,
    (_) => List.filled(latDivisions + 1, 0),
  );

  // South pole — all grid[t][0] are the same point.
  vertices.add(grid[0][0]);
  final southIdx = 0;
  for (var t = 0; t < lonDivisions; t++) {
    indexMap[t][0] = southIdx;
  }

  // North pole — all grid[t][latDivisions] are the same point.
  vertices.add(grid[0][latDivisions]);
  final northIdx = 1;
  for (var t = 0; t < lonDivisions; t++) {
    indexMap[t][latDivisions] = northIdx;
  }

  // Interior rows: each (t, p) is unique.
  for (var t = 0; t < lonDivisions; t++) {
    for (var p = 1; p < latDivisions; p++) {
      indexMap[t][p] = vertices.length;
      vertices.add(grid[t][p]);
    }
  }

  // Build faces.
  for (var t = 0; t < lonDivisions; t++) {
    final tNext = (t + 1) % lonDivisions;

    for (var p = 0; p < latDivisions; p++) {
      final i00 = indexMap[t][p];
      final i01 = indexMap[t][p + 1];
      final i10 = indexMap[tNext][p];
      final i11 = indexMap[tNext][p + 1];

      if (p == 0) {
        // South pole triangle.
        faces.add([i00, i01, i11]);
      } else if (p == latDivisions - 1) {
        // North pole triangle.
        faces.add([i00, i01, i10]);
      } else {
        // Middle quad.
        faces.add([i00, i01, i11, i10]);
      }
    }
  }

  return (vertices: vertices, faces: faces);
}

// ---------------------------------------------------------------------------
// Edge extraction
// ---------------------------------------------------------------------------

/// Returns the deduplicated list of edge index pairs from a [SolidGeometry].
///
/// Each edge is represented as `(a, b)` where `a < b`. Adjacent vertices in
/// each face form an edge, and the last vertex wraps around to the first.
/// Duplicate edges shared between faces are included only once.
List<(int, int)> uniqueEdges(SolidGeometry geometry) {
  final edgeSet = <int>{};
  final edges = <(int, int)>[];
  final vertexCount = geometry.vertices.length;

  for (final face in geometry.faces) {
    for (var i = 0; i < face.length; i++) {
      final a = face[i];
      final b = face[(i + 1) % face.length];
      final lo = a < b ? a : b;
      final hi = a < b ? b : a;
      final key = lo * vertexCount + hi;
      if (edgeSet.add(key)) {
        edges.add((lo, hi));
      }
    }
  }

  return edges;
}
