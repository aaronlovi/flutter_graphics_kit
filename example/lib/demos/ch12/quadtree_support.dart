import 'dart:ui';

abstract interface class SpatialObject {
  Rect get bounds;
  bool containsPoint(Offset point);
}

class QuadTree<T extends SpatialObject> {
  final Rect bounds;
  final int maxPerLeaf;

  List<T>? _objects = [];
  QuadTree<T>? _nw;
  QuadTree<T>? _ne;
  QuadTree<T>? _sw;
  QuadTree<T>? _se;

  QuadTree({required this.bounds, required this.maxPerLeaf});

  bool get _isLeaf => _objects != null;

  double get _midX => (bounds.left + bounds.right) / 2;
  double get _midY => (bounds.top + bounds.bottom) / 2;

  void add(T object) {
    if (_isLeaf) {
      _objects!.add(object);
      if (_objects!.length > maxPerLeaf) {
        _subdivide();
      }
      return;
    }

    _placeInChild(object);
  }

  T? objectAt(Offset point) {
    if (!bounds.contains(point)) return null;

    if (_isLeaf) {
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

  void collectVisible(List<T> out, Rect visibleRegion) {
    if (!bounds.overlaps(visibleRegion)) return;

    if (_isLeaf) {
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

  void collectBoundaries(List<Rect> out, Rect visibleRegion) {
    if (!bounds.overlaps(visibleRegion)) return;
    out.add(bounds);
    if (_isLeaf) return;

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
    if (objectBounds.top < _midY && objectBounds.left < _midX) _nw!.add(object);
    if (objectBounds.top < _midY && objectBounds.right > _midX) _ne!.add(object);
    if (objectBounds.bottom > _midY && objectBounds.left < _midX) _sw!.add(object);
    if (objectBounds.bottom > _midY && objectBounds.right > _midX) _se!.add(object);
  }
}
