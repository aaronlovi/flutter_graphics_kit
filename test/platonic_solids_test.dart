import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Vertex and face count tests
  // ---------------------------------------------------------------------------

  group('vertex and face counts', () {
    final countCases = [
      ('tetrahedron', buildTetrahedron, 4, 4),
      ('cube', buildCube, 8, 6),
      ('octahedron', buildOctahedron, 6, 8),
      ('dodecahedron', buildDodecahedron, 20, 12),
      ('icosahedron', buildIcosahedron, 12, 20),
    ];

    for (final (name, builder, expectedVerts, expectedFaces) in countCases) {
      test('$name has $expectedVerts vertices and $expectedFaces faces', () {
        final (:vertices, :faces) = builder();
        expect(vertices.length, expectedVerts);
        expect(faces.length, expectedFaces);
      });
    }
  });

  // ---------------------------------------------------------------------------
  // All vertices equidistant from origin (regular solids)
  // ---------------------------------------------------------------------------

  group('vertices equidistant from origin', () {
    final distanceCases = [
      ('tetrahedron', buildTetrahedron),
      ('cube', buildCube),
      ('octahedron', buildOctahedron),
      ('dodecahedron', buildDodecahedron),
      ('icosahedron', buildIcosahedron),
    ];

    for (final (name, builder) in distanceCases) {
      test('$name vertices are equidistant from origin', () {
        final (:vertices, faces: _) = builder();
        final distances = vertices.map((v) => v.length).toList();
        final firstDist = distances.first;
        for (var i = 1; i < distances.length; i++) {
          expect(
            distances[i],
            closeTo(firstDist, 1e-10),
            reason: '$name vertex $i distance ${distances[i]} != $firstDist',
          );
        }
      });
    }
  });

  // ---------------------------------------------------------------------------
  // All edges same length
  // ---------------------------------------------------------------------------

  group('all edges same length', () {
    final edgeCases = [
      ('tetrahedron', buildTetrahedron),
      ('octahedron', buildOctahedron),
      ('icosahedron', buildIcosahedron),
    ];

    for (final (name, builder) in edgeCases) {
      test('$name has uniform edge lengths', () {
        final (:vertices, :faces) = builder();
        final edgeLengths = _uniqueEdgeLengths(vertices, faces);
        final firstLen = edgeLengths.first;
        for (final len in edgeLengths) {
          expect(
            len,
            closeTo(firstLen, 1e-10),
            reason: '$name edge length $len != $firstLen',
          );
        }
      });
    }

    test('cube has uniform edge lengths', () {
      final (:vertices, :faces) = buildCube();
      final edgeLengths = _uniqueEdgeLengths(vertices, faces);
      final firstLen = edgeLengths.first;
      for (final len in edgeLengths) {
        expect(len, closeTo(firstLen, 1e-10));
      }
    });

    test('dodecahedron has uniform edge lengths', () {
      final (:vertices, :faces) = buildDodecahedron();
      final edgeLengths = _uniqueEdgeLengths(vertices, faces);
      final firstLen = edgeLengths.first;
      for (final len in edgeLengths) {
        expect(len, closeTo(firstLen, 1e-10));
      }
    });
  });

  // ---------------------------------------------------------------------------
  // Face normals point outward
  // ---------------------------------------------------------------------------

  group('face normals point outward', () {
    final normalCases = [
      ('tetrahedron', buildTetrahedron),
      ('cube', buildCube),
      ('octahedron', buildOctahedron),
      ('dodecahedron', buildDodecahedron),
      ('icosahedron', buildIcosahedron),
    ];

    for (final (name, builder) in normalCases) {
      test('$name face normals point away from origin', () {
        final (:vertices, :faces) = builder();
        for (var fi = 0; fi < faces.length; fi++) {
          final face = faces[fi];
          final normal = _faceNormal(vertices, face);
          final centroid = _faceCentroid(vertices, face);

          // The dot product of the normal with the centroid vector should
          // be positive (both point away from origin).
          final dot = normal.dot(centroid);
          expect(
            dot,
            greaterThan(0),
            reason: '$name face $fi normal points inward '
                '(dot=$dot, normal=$normal, centroid=$centroid)',
          );
        }
      });
    }
  });

  // ---------------------------------------------------------------------------
  // Stellate solid
  // ---------------------------------------------------------------------------

  group('buildStellateSolid', () {
    test('stellate octahedron has correct counts', () {
      final octa = buildOctahedron();
      final (:vertices, :faces) = buildStellateSolid(
        octa.vertices,
        octa.faces,
        1.0,
      );

      // 6 base vertices + 8 apex vertices (one per face)
      expect(vertices.length, 6 + 8);
      // Each triangular face produces 3 sub-faces
      expect(faces.length, 8 * 3);
    });

    test('stellate cube has correct counts', () {
      final cube = buildCube();
      final (:vertices, :faces) = buildStellateSolid(
        cube.vertices,
        cube.faces,
        1.0,
      );

      // 8 base vertices + 6 apex vertices (one per face)
      expect(vertices.length, 8 + 6);
      // Each quad face produces 4 sub-faces
      expect(faces.length, 6 * 4);
    });

    test('apex is at spikeLength along face normal', () {
      final octa = buildOctahedron();
      const spikeLength = 2.5;
      final (:vertices, faces: _) = buildStellateSolid(
        octa.vertices,
        octa.faces,
        spikeLength,
      );

      // Check that each apex is at spikeLength from the centroid of its
      // base face.
      for (var fi = 0; fi < octa.faces.length; fi++) {
        final face = octa.faces[fi];
        final centroid = _faceCentroid(octa.vertices, face);
        final apexIdx = octa.vertices.length + fi;
        final apex = vertices[apexIdx];
        final dist = (apex - centroid).length;
        expect(dist, closeTo(spikeLength, 1e-10));
      }
    });

    test('throws on non-finite spikeLength', () {
      final octa = buildOctahedron();
      expect(
        () => buildStellateSolid(octa.vertices, octa.faces, double.nan),
        throwsArgumentError,
      );
      expect(
        () => buildStellateSolid(octa.vertices, octa.faces, double.infinity),
        throwsArgumentError,
      );
    });

    test('throws on empty baseFaces', () {
      expect(
        () => buildStellateSolid([Vec3(0, 0, 0)], [], 1.0),
        throwsArgumentError,
      );
    });

    test('throws on face with fewer than 3 vertices', () {
      final verts = [Vec3(0, 0, 0), Vec3(1, 0, 0)];
      expect(
        () => buildStellateSolid(verts, [[0, 1]], 1.0),
        throwsArgumentError,
      );
    });
  });

  // ---------------------------------------------------------------------------
  // Sphere
  // ---------------------------------------------------------------------------

  group('buildSphere', () {
    test('default sphere has correct topology', () {
      final (:vertices, :faces) = buildSphere();

      // With 10 lat and 10 lon divisions:
      // Vertices: 2 poles + 10 * 9 interior = 92
      const expectedVertices = 2 + 10 * 9;
      expect(vertices.length, expectedVertices);

      // Faces: 10 south triangles + 10 north triangles + 10 * 8 middle quads
      const expectedFaces = 10 + 10 + 10 * 8;
      expect(faces.length, expectedFaces);
    });

    test('all vertices are at the given radius', () {
      const radius = 2.5;
      final (:vertices, faces: _) = buildSphere(radius: radius);
      for (var i = 0; i < vertices.length; i++) {
        expect(
          vertices[i].length,
          closeTo(radius, 1e-10),
          reason: 'vertex $i distance ${vertices[i].length} != $radius',
        );
      }
    });

    test('face normals point outward', () {
      final (:vertices, :faces) = buildSphere(latDivisions: 4, lonDivisions: 4);
      for (var fi = 0; fi < faces.length; fi++) {
        final face = faces[fi];
        final normal = _faceNormal(vertices, face);
        final centroid = _faceCentroid(vertices, face);
        final dot = normal.dot(centroid);
        expect(
          dot,
          greaterThan(0),
          reason: 'sphere face $fi normal points inward (dot=$dot)',
        );
      }
    });

    test('custom divisions', () {
      final (:vertices, :faces) = buildSphere(
        latDivisions: 5,
        lonDivisions: 8,
      );
      // 2 poles + 8 * 4 interior = 34
      expect(vertices.length, 2 + 8 * 4);
      // 8 south + 8 north + 8 * 3 middle = 40
      expect(faces.length, 8 + 8 + 8 * 3);
    });

    test('throws on negative radius', () {
      expect(() => buildSphere(radius: -1), throwsArgumentError);
    });

    test('throws on NaN radius', () {
      expect(() => buildSphere(radius: double.nan), throwsArgumentError);
    });

    test('throws on infinite radius', () {
      expect(
        () => buildSphere(radius: double.infinity),
        throwsArgumentError,
      );
    });

    test('throws on latDivisions < 3', () {
      expect(() => buildSphere(latDivisions: 2), throwsArgumentError);
    });

    test('throws on lonDivisions < 3', () {
      expect(() => buildSphere(lonDivisions: 2), throwsArgumentError);
    });

    test('zero radius produces degenerate sphere at origin', () {
      final (:vertices, :faces) = buildSphere(
        radius: 0,
        latDivisions: 3,
        lonDivisions: 3,
      );
      expect(vertices.isNotEmpty, isTrue);
      expect(faces.isNotEmpty, isTrue);
      for (final v in vertices) {
        expect(v.length, closeTo(0, 1e-15));
      }
    });

    test('every face has at least 3 vertices', () {
      final (:vertices, :faces) = buildSphere();
      for (final face in faces) {
        expect(face.length, greaterThanOrEqualTo(3));
      }
      // Verify no index is out of range.
      for (final face in faces) {
        for (final idx in face) {
          expect(idx, greaterThanOrEqualTo(0));
          expect(idx, lessThan(vertices.length));
        }
      }
    });

    test('sphere is watertight (each edge shared by exactly 2 faces)', () {
      final (:vertices, :faces) = buildSphere(
        latDivisions: 4,
        lonDivisions: 6,
      );
      final edgeCounts = <String, int>{};
      for (final face in faces) {
        for (var i = 0; i < face.length; i++) {
          final a = face[i];
          final b = face[(i + 1) % face.length];
          final key = a < b ? '$a-$b' : '$b-$a';
          edgeCounts[key] = (edgeCounts[key] ?? 0) + 1;
        }
      }
      for (final entry in edgeCounts.entries) {
        expect(
          entry.value,
          2,
          reason: 'edge ${entry.key} is shared by ${entry.value} faces',
        );
      }
    });
  });

  // ---------------------------------------------------------------------------
  // Euler's formula: V - E + F = 2 for convex polyhedra
  // ---------------------------------------------------------------------------

  group('Euler formula V - E + F = 2', () {
    final eulerCases = [
      ('tetrahedron', buildTetrahedron),
      ('cube', buildCube),
      ('octahedron', buildOctahedron),
      ('dodecahedron', buildDodecahedron),
      ('icosahedron', buildIcosahedron),
    ];

    for (final (name, builder) in eulerCases) {
      test('$name satisfies Euler formula', () {
        final (:vertices, :faces) = builder();
        final edges = _uniqueEdges(faces);
        final euler = vertices.length - edges.length + faces.length;
        expect(euler, 2, reason: '$name: V=${vertices.length} E=${edges.length} F=${faces.length}');
      });
    }
  });

  // ---------------------------------------------------------------------------
  // Watertight mesh (each edge shared by exactly 2 faces) for Platonic solids
  // ---------------------------------------------------------------------------

  group('watertight mesh', () {
    final watertightCases = [
      ('tetrahedron', buildTetrahedron),
      ('cube', buildCube),
      ('octahedron', buildOctahedron),
      ('dodecahedron', buildDodecahedron),
      ('icosahedron', buildIcosahedron),
    ];

    for (final (name, builder) in watertightCases) {
      test('$name has each edge shared by exactly 2 faces', () {
        final (:vertices, :faces) = builder();
        final edgeCounts = <String, int>{};
        for (final face in faces) {
          for (var i = 0; i < face.length; i++) {
            final a = face[i];
            final b = face[(i + 1) % face.length];
            final key = a < b ? '$a-$b' : '$b-$a';
            edgeCounts[key] = (edgeCounts[key] ?? 0) + 1;
          }
        }
        for (final entry in edgeCounts.entries) {
          expect(
            entry.value,
            2,
            reason: '$name edge ${entry.key} shared by ${entry.value} faces',
          );
        }
      });
    }
  });

  // uniqueEdges tests are in a helper function to keep main() readable.
  _uniqueEdgesTests();
}

// ---------------------------------------------------------------------------
// Test helpers
// ---------------------------------------------------------------------------

/// Computes the outward face normal from the first two edges of a face.
Vec3 _faceNormal(List<Vec3> vertices, List<int> face) {
  final v0 = vertices[face[0]];
  final v1 = vertices[face[1]];
  final v2 = vertices[face[2]];
  final edge1 = v1 - v0;
  final edge2 = v2 - v0;
  return edge1.cross(edge2);
}

/// Computes the centroid of a face.
Vec3 _faceCentroid(List<Vec3> vertices, List<int> face) {
  var cx = 0.0, cy = 0.0, cz = 0.0;
  for (final idx in face) {
    cx += vertices[idx].x;
    cy += vertices[idx].y;
    cz += vertices[idx].z;
  }
  final n = face.length.toDouble();
  return Vec3(cx / n, cy / n, cz / n);
}

/// Collects unique edge lengths from a solid.
List<double> _uniqueEdgeLengths(List<Vec3> vertices, List<List<int>> faces) {
  final seen = <String>{};
  final lengths = <double>[];
  for (final face in faces) {
    for (var i = 0; i < face.length; i++) {
      final a = face[i];
      final b = face[(i + 1) % face.length];
      final key = a < b ? '$a-$b' : '$b-$a';
      if (seen.add(key)) {
        lengths.add((vertices[a] - vertices[b]).length);
      }
    }
  }
  return lengths;
}

/// Collects unique edges as a set of string keys.
Set<String> _uniqueEdges(List<List<int>> faces) {
  final edges = <String>{};
  for (final face in faces) {
    for (var i = 0; i < face.length; i++) {
      final a = face[i];
      final b = face[(i + 1) % face.length];
      edges.add(a < b ? '$a-$b' : '$b-$a');
    }
  }
  return edges;
}

// ---------------------------------------------------------------------------
// uniqueEdges() library function tests
// ---------------------------------------------------------------------------

void _uniqueEdgesTests() {
  group('uniqueEdges', () {
    final edgeCountCases = [
      ('tetrahedron', buildTetrahedron, 6),
      ('cube', buildCube, 12),
      ('octahedron', buildOctahedron, 12),
      ('dodecahedron', buildDodecahedron, 30),
      ('icosahedron', buildIcosahedron, 30),
    ];

    for (final (name, builder, expectedEdges) in edgeCountCases) {
      test('$name has $expectedEdges unique edges', () {
        final geometry = builder();
        final edges = uniqueEdges(geometry);
        expect(edges.length, expectedEdges);
      });
    }

    test('all edges have a < b', () {
      final geometry = buildCube();
      final edges = uniqueEdges(geometry);
      for (final (a, b) in edges) {
        expect(a, lessThan(b));
      }
    });

    test('matches _uniqueEdges helper for all solids', () {
      for (final builder in [
        buildTetrahedron,
        buildCube,
        buildOctahedron,
        buildDodecahedron,
        buildIcosahedron,
      ]) {
        final geometry = builder();
        final libraryEdges = uniqueEdges(geometry);
        final helperEdges = _uniqueEdges(geometry.faces);
        // Both should report the same number of unique edges.
        expect(libraryEdges.length, helperEdges.length);
        // Every library edge should exist in the helper set.
        for (final (a, b) in libraryEdges) {
          expect(helperEdges.contains('$a-$b'), isTrue);
        }
      }
    });

    test('no duplicate edges', () {
      final geometry = buildIcosahedron();
      final edges = uniqueEdges(geometry);
      final asStrings = edges.map((e) => '${e.$1}-${e.$2}').toSet();
      expect(asStrings.length, edges.length);
    });

    test('empty faces returns empty list', () {
      final geometry = (vertices: <Vec3>[], faces: <List<int>>[]);
      expect(uniqueEdges(geometry), isEmpty);
    });

    test('sphere edge count', () {
      final geometry = buildSphere(latDivisions: 4, lonDivisions: 4);
      final edges = uniqueEdges(geometry);
      // Should have no duplicates — just verify positive count.
      expect(edges.length, greaterThan(0));
      final asStrings = edges.map((e) => '${e.$1}-${e.$2}').toSet();
      expect(asStrings.length, edges.length);
    });
  });
}
