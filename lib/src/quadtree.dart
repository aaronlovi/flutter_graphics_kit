import 'dart:ui';

/// Interface for objects that can be stored in a [QuadTree].
///
/// Implementors must provide an axis-aligned bounding rectangle and a
/// point-containment test. The bounding box is used for spatial indexing;
/// [containsPoint] is used for precise hit testing.
abstract interface class SpatialObject {
  /// The axis-aligned bounding rectangle of this object.
  Rect get bounds;

  /// Returns `true` if [point] is inside this object.
  bool containsPoint(Offset point);
}

/// A region quadtree for spatial indexing of [SpatialObject]s.
///
/// Objects are inserted into the tree based on their bounding rectangles.
/// When a leaf node exceeds [maxPerLeaf] objects, it subdivides into four
/// children (NW, NE, SW, SE). Objects that span a subdivision boundary are
/// placed into every child that overlaps their bounds.
///
/// Supports efficient:
/// - **Point queries** via [objectAt] — finds the first object containing
///   a given point, traversing only the relevant quadrant.
/// - **Region queries** via [collectVisible] — collects all objects whose
///   bounds overlap a given rectangle (frustum culling).
/// - **Boundary visualization** via [collectBoundaries] — collects the
///   subdivision rectangles for debug rendering.
///
/// ```dart
/// final tree = QuadTree<MyShape>(
///   bounds: Rect.fromLTWH(0, 0, 1000, 1000),
///   maxPerLeaf: 8,
/// );
/// tree.add(myShape);
/// final hit = tree.objectAt(Offset(150, 200));
/// ```
class QuadTree<T extends SpatialObject> {
  /// The spatial region covered by this node.
  final Rect bounds;

  /// Maximum number of objects in a leaf before it subdivides.
  final int maxPerLeaf;

  List<T>? _objects = [];
  QuadTree<T>? _nw;
  QuadTree<T>? _ne;
  QuadTree<T>? _sw;
  QuadTree<T>? _se;

  /// Creates a quadtree covering the given [bounds].
  ///
  /// [maxPerLeaf] controls the subdivision threshold — higher values mean
  /// fewer, larger leaves; lower values mean more, smaller leaves. Must be
  /// at least 1.
  ///
  /// Throws [ArgumentError] if [bounds] has zero or negative dimensions,
  /// contains non-finite values, or [maxPerLeaf] is less than 1.
  QuadTree({required this.bounds, required this.maxPerLeaf}) {
    if (!bounds.left.isFinite ||
        !bounds.top.isFinite ||
        !bounds.right.isFinite ||
        !bounds.bottom.isFinite) {
      throw ArgumentError('bounds must have finite values, got $bounds');
    }
    if (bounds.width <= 0 || bounds.height <= 0) {
      throw ArgumentError(
        'bounds must have positive width and height, got $bounds',
      );
    }
    if (maxPerLeaf < 1) {
      throw ArgumentError('maxPerLeaf must be >= 1, got $maxPerLeaf');
    }
  }

  /// Whether this node is a leaf (has not been subdivided).
  bool get isLeaf => _objects != null;

  /// The total number of objects stored in this node and all descendants.
  ///
  /// Note: objects that span subdivision boundaries are counted once per
  /// child they appear in. Use this for diagnostics, not exact counts.
  int get count {
    if (isLeaf) return _objects!.length;
    return (_nw?.count ?? 0) +
        (_ne?.count ?? 0) +
        (_sw?.count ?? 0) +
        (_se?.count ?? 0);
  }

  /// The maximum depth of the tree from this node.
  int get depth {
    if (isLeaf) return 0;
    final childDepths = [
      _nw?.depth ?? 0,
      _ne?.depth ?? 0,
      _sw?.depth ?? 0,
      _se?.depth ?? 0,
    ];
    var maxChild = childDepths[0];
    for (var i = 1; i < childDepths.length; i++) {
      if (childDepths[i] > maxChild) maxChild = childDepths[i];
    }
    return 1 + maxChild;
  }

  double get _midX => (bounds.left + bounds.right) / 2;
  double get _midY => (bounds.top + bounds.bottom) / 2;

  /// Inserts [object] into the tree.
  ///
  /// If the object's bounds extend beyond this node's bounds, it is still
  /// inserted (clipped to the relevant children). This is by design — the
  /// tree does not reject out-of-bounds objects.
  void add(T object) {
    if (isLeaf) {
      _objects!.add(object);
      if (_objects!.length > maxPerLeaf) {
        _subdivide();
      }
      return;
    }
    _placeInChild(object);
  }

  /// Inserts all [objects] into the tree.
  void addAll(Iterable<T> objects) {
    for (final object in objects) {
      add(object);
    }
  }

  /// Removes all objects and collapses all subdivisions, returning the tree
  /// to an empty leaf state.
  void clear() {
    _nw = null;
    _ne = null;
    _sw = null;
    _se = null;
    _objects = [];
  }

  /// Returns the first object containing [point], or `null` if none.
  ///
  /// Only traverses the quadrant containing [point], so this is O(log n)
  /// on average for uniformly distributed objects.
  T? objectAt(Offset point) {
    if (!bounds.contains(point)) return null;

    if (isLeaf) {
      for (final object in _objects!) {
        if (object.containsPoint(point)) return object;
      }
      return null;
    }

    if (point.dy < _midY) {
      if (point.dx < _midX) return _nw?.objectAt(point);
      return _ne?.objectAt(point);
    }
    if (point.dx < _midX) return _sw?.objectAt(point);
    return _se?.objectAt(point);
  }

  /// Collects all objects whose bounding boxes overlap [visibleRegion].
  ///
  /// Results are appended to [out]. Nodes whose bounds do not overlap the
  /// visible region are skipped entirely (frustum culling).
  void collectVisible(List<T> out, Rect visibleRegion) {
    if (!bounds.overlaps(visibleRegion)) return;

    if (isLeaf) {
      for (final object in _objects!) {
        if (object.bounds.overlaps(visibleRegion)) {
          out.add(object);
        }
      }
      return;
    }

    _nw?.collectVisible(out, visibleRegion);
    _ne?.collectVisible(out, visibleRegion);
    _sw?.collectVisible(out, visibleRegion);
    _se?.collectVisible(out, visibleRegion);
  }

  /// Collects the bounding rectangles of all nodes that overlap
  /// [visibleRegion], for debug visualization of the tree structure.
  void collectBoundaries(List<Rect> out, Rect visibleRegion) {
    if (!bounds.overlaps(visibleRegion)) return;
    out.add(bounds);
    if (isLeaf) return;

    _nw?.collectBoundaries(out, visibleRegion);
    _ne?.collectBoundaries(out, visibleRegion);
    _sw?.collectBoundaries(out, visibleRegion);
    _se?.collectBoundaries(out, visibleRegion);
  }

  void _subdivide() {
    _nw = QuadTree<T>(
      bounds: Rect.fromLTRB(bounds.left, bounds.top, _midX, _midY),
      maxPerLeaf: maxPerLeaf,
    );
    _ne = QuadTree<T>(
      bounds: Rect.fromLTRB(_midX, bounds.top, bounds.right, _midY),
      maxPerLeaf: maxPerLeaf,
    );
    _sw = QuadTree<T>(
      bounds: Rect.fromLTRB(bounds.left, _midY, _midX, bounds.bottom),
      maxPerLeaf: maxPerLeaf,
    );
    _se = QuadTree<T>(
      bounds: Rect.fromLTRB(_midX, _midY, bounds.right, bounds.bottom),
      maxPerLeaf: maxPerLeaf,
    );

    for (final object in _objects!) {
      _placeInChild(object);
    }
    _objects = null;
  }

  void _placeInChild(T object) {
    final objectBounds = object.bounds;
    if (objectBounds.top < _midY && objectBounds.left < _midX) {
      _nw!.add(object);
    }
    if (objectBounds.top < _midY && objectBounds.right > _midX) {
      _ne!.add(object);
    }
    if (objectBounds.bottom > _midY && objectBounds.left < _midX) {
      _sw!.add(object);
    }
    if (objectBounds.bottom > _midY && objectBounds.right > _midX) {
      _se!.add(object);
    }
  }
}
