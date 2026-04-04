import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── hypercubeVertices ─────────────────────────────────────────────────────

  group('hypercubeVertices', () {
    test('returns exactly 16 vertices', () {
      expect(hypercubeVertices(), hasLength(16));
    });

    test('all vertices are at distance 2 from origin', () {
      for (final (x, y, z, w) in hypercubeVertices()) {
        final dist = sqrt(x * x + y * y + z * z + w * w);
        expect(dist, closeTo(2, 1e-10),
            reason: 'vertex ($x, $y, $z, $w) should be at distance 2');
      }
    });

    test('all coordinates are +/-1', () {
      for (final (x, y, z, w) in hypercubeVertices()) {
        expect(x.abs(), equals(1.0));
        expect(y.abs(), equals(1.0));
        expect(z.abs(), equals(1.0));
        expect(w.abs(), equals(1.0));
      }
    });

    test('no duplicate vertices', () {
      final vertices = hypercubeVertices();
      final unique = vertices.toSet();
      expect(unique, hasLength(16));
    });
  });

  // ── hypercubeEdges ────────────────────────────────────────────────────────

  group('hypercubeEdges', () {
    test('returns exactly 32 edges', () {
      expect(hypercubeEdges(), hasLength(32));
    });

    test('each edge connects vertices differing in exactly 1 coordinate', () {
      for (final edge in hypercubeEdges()) {
        final p1 = (edge.x1, edge.y1, edge.z1, edge.w1);
        final p2 = (edge.x2, edge.y2, edge.z2, edge.w2);

        var differCount = 0;
        if (p1.$1 != p2.$1) differCount++;
        if (p1.$2 != p2.$2) differCount++;
        if (p1.$3 != p2.$3) differCount++;
        if (p1.$4 != p2.$4) differCount++;

        expect(differCount, equals(1),
            reason: 'edge ($p1) -> ($p2) should differ in exactly 1 coordinate');
      }
    });

    test('all edge endpoints are valid hypercube vertices', () {
      final vertices = hypercubeVertices().toSet();
      for (final edge in hypercubeEdges()) {
        final p1 = (edge.x1, edge.y1, edge.z1, edge.w1);
        final p2 = (edge.x2, edge.y2, edge.z2, edge.w2);
        expect(vertices.contains(p1), isTrue,
            reason: 'start $p1 should be a valid vertex');
        expect(vertices.contains(p2), isTrue,
            reason: 'end $p2 should be a valid vertex');
      }
    });

    test('no duplicate edges', () {
      final edges = hypercubeEdges();
      final edgeSet = <String>{};
      for (final e in edges) {
        // Normalize edge representation so (a,b) == (b,a).
        final p1 = '${e.x1},${e.y1},${e.z1},${e.w1}';
        final p2 = '${e.x2},${e.y2},${e.z2},${e.w2}';
        final key = p1.compareTo(p2) <= 0 ? '$p1-$p2' : '$p2-$p1';
        edgeSet.add(key);
      }
      expect(edgeSet, hasLength(32));
    });

    test('each vertex has exactly 4 edges', () {
      // In a tesseract, each vertex connects to exactly 4 neighbours.
      final vertexDegree = <String, int>{};
      for (final e in hypercubeEdges()) {
        final p1 = '${e.x1},${e.y1},${e.z1},${e.w1}';
        final p2 = '${e.x2},${e.y2},${e.z2},${e.w2}';
        vertexDegree[p1] = (vertexDegree[p1] ?? 0) + 1;
        vertexDegree[p2] = (vertexDegree[p2] ?? 0) + 1;
      }

      expect(vertexDegree, hasLength(16));
      for (final entry in vertexDegree.entries) {
        expect(entry.value, equals(4),
            reason: 'vertex ${entry.key} should have degree 4');
      }
    });
  });
}
