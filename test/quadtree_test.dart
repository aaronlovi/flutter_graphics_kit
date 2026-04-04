import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Simple rectangular spatial object for testing.
class _TestRect implements SpatialObject {
  @override
  final Rect bounds;

  _TestRect(this.bounds);

  _TestRect.fromLTWH(double left, double top, double width, double height)
      : bounds = Rect.fromLTWH(left, top, width, height);

  @override
  bool containsPoint(Offset point) => bounds.contains(point);

  @override
  String toString() => '_TestRect($bounds)';
}

void main() {
  // ── Tree bounds and maxPerLeaf used by most tests ───────────────────────
  const treeBounds = Rect.fromLTWH(0, 0, 100, 100);
  const defaultMax = 4;

  QuadTree<_TestRect> makeTree({
    Rect bounds = treeBounds,
    int maxPerLeaf = defaultMax,
  }) =>
      QuadTree<_TestRect>(bounds: bounds, maxPerLeaf: maxPerLeaf);

  // ── Empty tree ──────────────────────────────────────────────────────────

  group('Empty tree', () {
    late QuadTree<_TestRect> tree;
    setUp(() => tree = makeTree());

    test('count is 0', () {
      expect(tree.count, 0);
    });

    test('depth is 0', () {
      expect(tree.depth, 0);
    });

    test('isLeaf is true', () {
      expect(tree.isLeaf, isTrue);
    });

    test('objectAt returns null', () {
      expect(tree.objectAt(const Offset(50, 50)), isNull);
    });

    test('collectVisible returns empty list', () {
      final out = <_TestRect>[];
      tree.collectVisible(out, treeBounds);
      expect(out, isEmpty);
    });

    test('collectBoundaries returns root rect for leaf', () {
      final out = <Rect>[];
      tree.collectBoundaries(out, treeBounds);
      expect(out, [treeBounds]);
    });
  });

  // ── Single object ──────────────────────────────────────────────────────

  group('Single object', () {
    late QuadTree<_TestRect> tree;
    late _TestRect obj;

    setUp(() {
      tree = makeTree();
      obj = _TestRect.fromLTWH(10, 10, 20, 20);
      tree.add(obj);
    });

    test('count is 1', () {
      expect(tree.count, 1);
    });

    test('isLeaf stays true', () {
      expect(tree.isLeaf, isTrue);
    });

    test('objectAt finds it inside', () {
      expect(tree.objectAt(const Offset(15, 15)), same(obj));
    });

    test('objectAt returns null outside the object', () {
      expect(tree.objectAt(const Offset(50, 50)), isNull);
    });

    test('objectAt returns null outside tree bounds', () {
      expect(tree.objectAt(const Offset(200, 200)), isNull);
    });
  });

  // ── Multiple objects below maxPerLeaf ──────────────────────────────────

  group('Multiple objects below maxPerLeaf', () {
    late QuadTree<_TestRect> tree;
    late List<_TestRect> objects;

    setUp(() {
      tree = makeTree();
      objects = [
        _TestRect.fromLTWH(5, 5, 10, 10),
        _TestRect.fromLTWH(60, 5, 10, 10),
        _TestRect.fromLTWH(5, 60, 10, 10),
        _TestRect.fromLTWH(60, 60, 10, 10),
      ];
      tree.addAll(objects);
    });

    test('stays a leaf', () {
      expect(tree.isLeaf, isTrue);
    });

    test('count equals number of objects', () {
      expect(tree.count, 4);
    });

    test('all objects are findable', () {
      expect(tree.objectAt(const Offset(10, 10)), same(objects[0]));
      expect(tree.objectAt(const Offset(65, 10)), same(objects[1]));
      expect(tree.objectAt(const Offset(10, 65)), same(objects[2]));
      expect(tree.objectAt(const Offset(65, 65)), same(objects[3]));
    });
  });

  // ── Subdivision ────────────────────────────────────────────────────────

  group('Subdivision', () {
    test('triggers at maxPerLeaf+1', () {
      final tree = makeTree(maxPerLeaf: 2);
      tree.add(_TestRect.fromLTWH(5, 5, 5, 5));
      tree.add(_TestRect.fromLTWH(60, 5, 5, 5));
      expect(tree.isLeaf, isTrue);

      tree.add(_TestRect.fromLTWH(5, 60, 5, 5));
      expect(tree.isLeaf, isFalse);
      expect(tree.depth, greaterThan(0));
    });

    test('objects remain findable after subdivision', () {
      final tree = makeTree(maxPerLeaf: 2);
      final objs = [
        _TestRect.fromLTWH(5, 5, 5, 5),
        _TestRect.fromLTWH(60, 5, 5, 5),
        _TestRect.fromLTWH(5, 60, 5, 5),
      ];
      tree.addAll(objs);
      expect(tree.objectAt(const Offset(7, 7)), same(objs[0]));
      expect(tree.objectAt(const Offset(62, 7)), same(objs[1]));
      expect(tree.objectAt(const Offset(7, 62)), same(objs[2]));
    });
  });

  // ── Point queries ──────────────────────────────────────────────────────

  group('Point queries', () {
    test('finds correct object among many', () {
      final tree = makeTree(maxPerLeaf: 2);
      final target = _TestRect.fromLTWH(70, 70, 10, 10);
      tree.add(_TestRect.fromLTWH(5, 5, 10, 10));
      tree.add(_TestRect.fromLTWH(5, 70, 10, 10));
      tree.add(_TestRect.fromLTWH(70, 5, 10, 10));
      tree.add(target);

      expect(tree.objectAt(const Offset(75, 75)), same(target));
    });

    test('returns null for point outside all objects but inside tree', () {
      final tree = makeTree();
      tree.add(_TestRect.fromLTWH(5, 5, 10, 10));
      expect(tree.objectAt(const Offset(90, 90)), isNull);
    });

    test('returns null for point outside tree bounds', () {
      final tree = makeTree();
      tree.add(_TestRect.fromLTWH(5, 5, 10, 10));
      expect(tree.objectAt(const Offset(150, 150)), isNull);
    });
  });

  // ── collectVisible ─────────────────────────────────────────────────────

  group('collectVisible', () {
    late QuadTree<_TestRect> tree;
    late List<_TestRect> objects;

    setUp(() {
      tree = makeTree(maxPerLeaf: 2);
      objects = [
        _TestRect.fromLTWH(5, 5, 10, 10),
        _TestRect.fromLTWH(60, 5, 10, 10),
        _TestRect.fromLTWH(5, 60, 10, 10),
        _TestRect.fromLTWH(60, 60, 10, 10),
      ];
      tree.addAll(objects);
    });

    test('full bounds returns all objects', () {
      final out = <_TestRect>[];
      tree.collectVisible(out, treeBounds);
      expect(out.length, objects.length);
      for (final obj in objects) {
        expect(out, contains(obj));
      }
    });

    test('partial bounds returns only overlapping objects', () {
      final out = <_TestRect>[];
      // Query top-left quadrant only
      tree.collectVisible(out, const Rect.fromLTWH(0, 0, 40, 40));
      expect(out.length, 1);
      expect(out.first, same(objects[0]));
    });

    test('non-overlapping region returns empty', () {
      final out = <_TestRect>[];
      tree.collectVisible(out, const Rect.fromLTWH(200, 200, 50, 50));
      expect(out, isEmpty);
    });
  });

  // ── collectBoundaries ──────────────────────────────────────────────────

  group('collectBoundaries', () {
    test('returns root rect for leaf', () {
      final tree = makeTree();
      final out = <Rect>[];
      tree.collectBoundaries(out, treeBounds);
      expect(out, [treeBounds]);
    });

    test('returns subdivision rects for subdivided tree', () {
      final tree = makeTree(maxPerLeaf: 1);
      tree.add(_TestRect.fromLTWH(5, 5, 5, 5));
      tree.add(_TestRect.fromLTWH(60, 60, 5, 5));

      final out = <Rect>[];
      tree.collectBoundaries(out, treeBounds);
      // Root + 4 children at minimum
      expect(out.length, greaterThanOrEqualTo(5));
      expect(out.first, treeBounds);
    });
  });

  // ── Object spanning subdivision boundary ───────────────────────────────

  group('Object spanning subdivision boundary', () {
    test('is findable from both quadrants', () {
      final tree = makeTree(maxPerLeaf: 1);
      // Object centered on the midpoint (50, 50), spanning all quadrants
      final spanning = _TestRect.fromLTWH(40, 40, 20, 20);
      tree.add(_TestRect.fromLTWH(5, 5, 5, 5));
      tree.add(spanning);

      // Should be found from NW quadrant side
      expect(tree.objectAt(const Offset(45, 45)), same(spanning));
      // Should be found from SE quadrant side
      expect(tree.objectAt(const Offset(55, 55)), same(spanning));
      // Should be found from NE quadrant side
      expect(tree.objectAt(const Offset(55, 45)), same(spanning));
      // Should be found from SW quadrant side
      expect(tree.objectAt(const Offset(45, 55)), same(spanning));
    });
  });

  // ── addAll ─────────────────────────────────────────────────────────────

  group('addAll', () {
    test('inserts all objects', () {
      final tree = makeTree();
      final objects = [
        _TestRect.fromLTWH(5, 5, 10, 10),
        _TestRect.fromLTWH(30, 30, 10, 10),
        _TestRect.fromLTWH(70, 70, 10, 10),
      ];
      tree.addAll(objects);
      expect(tree.count, 3);
      for (final obj in objects) {
        final center = obj.bounds.center;
        expect(tree.objectAt(center), same(obj));
      }
    });
  });

  // ── clear ──────────────────────────────────────────────────────────────

  group('clear', () {
    test('resets to empty leaf', () {
      final tree = makeTree(maxPerLeaf: 1);
      tree.add(_TestRect.fromLTWH(5, 5, 5, 5));
      tree.add(_TestRect.fromLTWH(60, 60, 5, 5));
      expect(tree.isLeaf, isFalse);

      tree.clear();
      expect(tree.count, 0);
      expect(tree.depth, 0);
      expect(tree.isLeaf, isTrue);
      expect(tree.objectAt(const Offset(7, 7)), isNull);
    });

    test('clear then add works correctly', () {
      final tree = makeTree();
      tree.add(_TestRect.fromLTWH(5, 5, 10, 10));
      tree.clear();

      final newObj = _TestRect.fromLTWH(70, 70, 10, 10);
      tree.add(newObj);
      expect(tree.count, 1);
      expect(tree.objectAt(const Offset(75, 75)), same(newObj));
    });
  });

  // ── Large number of objects ────────────────────────────────────────────

  group('Large number of objects', () {
    const objectCount = 120;
    const objectSize = 5.0;

    test('all findable, count correct', () {
      final tree = makeTree(maxPerLeaf: 4);
      final objects = <_TestRect>[];
      // Place objects in a grid pattern across the tree
      for (var i = 0; i < objectCount; i++) {
        final x = (i % 12) * 8.0 + 1;
        final y = (i ~/ 12) * 8.0 + 1;
        objects.add(_TestRect.fromLTWH(x, y, objectSize, objectSize));
      }
      tree.addAll(objects);

      // Count may be >= objectCount due to boundary duplication
      expect(tree.count, greaterThanOrEqualTo(objectCount));

      // Every object should be findable by its center
      for (final obj in objects) {
        final center = obj.bounds.center;
        final found = tree.objectAt(center);
        expect(found, isNotNull, reason: 'should find object at $center');
        expect(found, same(obj));
      }
    });
  });

  // ── Objects at exact boundary midpoints ────────────────────────────────

  group('Objects at exact boundary midpoints', () {
    test('object placed at midpoint is handled', () {
      final tree = makeTree(maxPerLeaf: 2);
      // Object exactly at the subdivision midpoint
      final midObj = _TestRect.fromLTWH(48, 48, 4, 4);
      tree.add(_TestRect.fromLTWH(5, 5, 5, 5));
      tree.add(_TestRect.fromLTWH(80, 80, 5, 5));
      tree.add(midObj);

      expect(tree.objectAt(const Offset(50, 50)), same(midObj));
    });
  });

  // ── Non-square bounds ──────────────────────────────────────────────────

  group('Non-square bounds', () {
    test('rectangular bounds work correctly', () {
      final rect = const Rect.fromLTWH(0, 0, 200, 50);
      final tree = QuadTree<_TestRect>(bounds: rect, maxPerLeaf: 2);
      final left = _TestRect.fromLTWH(5, 5, 10, 10);
      final right = _TestRect.fromLTWH(150, 5, 10, 10);

      tree.add(left);
      tree.add(right);

      expect(tree.objectAt(const Offset(10, 10)), same(left));
      expect(tree.objectAt(const Offset(155, 10)), same(right));
      expect(tree.objectAt(const Offset(100, 25)), isNull);
    });
  });

  // ── Edge cases ─────────────────────────────────────────────────────────

  group('Edge cases', () {
    test('maxPerLeaf=1 causes immediate subdivision on 2nd insert', () {
      final tree = makeTree(maxPerLeaf: 1);
      tree.add(_TestRect.fromLTWH(5, 5, 5, 5));
      expect(tree.isLeaf, isTrue);

      tree.add(_TestRect.fromLTWH(60, 60, 5, 5));
      expect(tree.isLeaf, isFalse);
      expect(tree.depth, greaterThan(0));
    });

    test('all objects at same position eventually throws on deep subdivision',
        () {
      // When all objects cluster at the same spot, subdivision recurses until
      // a child quadrant reaches zero width/height, which throws ArgumentError.
      final tree = makeTree(maxPerLeaf: 2);
      final objects = <_TestRect>[];
      for (var i = 0; i < 10; i++) {
        objects.add(_TestRect.fromLTWH(10, 10, 5, 5));
      }
      expect(() => tree.addAll(objects), throwsArgumentError);
    });

    test('zero-size bounds (point object)', () {
      final tree = makeTree();
      // Rect with zero width and height — a point
      final point = _TestRect(const Rect.fromLTWH(50, 50, 0, 0));
      tree.add(point);
      expect(tree.count, 1);
      // Offset(50,50) is the point location; Rect.contains may or may not
      // include it, but the object is in the tree
    });

    test('object larger than tree bounds', () {
      final tree = makeTree();
      final huge = _TestRect.fromLTWH(-50, -50, 300, 300);
      tree.add(huge);
      expect(tree.count, 1);
      expect(tree.objectAt(const Offset(50, 50)), same(huge));
    });
  });
}
