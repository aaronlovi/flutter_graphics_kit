import 'vec3.dart';

/// A 3D polygon face defined by a list of [Vec3] vertices.
///
/// Provides computed properties for the face normal, centroid, average Z
/// (for depth sorting), and backface culling. This class is extracted from
/// the recurring `_Face3D` / `_Face` patterns found across Ch13–Ch19 demos.
class Face3D {
  /// The vertices of this face, in winding order.
  final List<Vec3> vertices;

  /// Creates a face from the given [vertices].
  ///
  /// Throws [ArgumentError] if fewer than 3 vertices are provided.
  Face3D(this.vertices) {
    if (vertices.length < _minVertices) {
      throw ArgumentError(
        'A face requires at least $_minVertices vertices, '
        'got ${vertices.length}',
      );
    }
  }

  static const _minVertices = 3;

  /// The face normal computed via the cross product of the first two edges.
  ///
  /// The direction follows the right-hand rule for the vertex winding order.
  /// Returns [Vec3.zero] for degenerate faces where the first two edges are
  /// parallel.
  Vec3 get normal {
    final edge1 = vertices[1] - vertices[0];
    final edge2 = vertices[2] - vertices[0];
    final n = edge1.cross(edge2);
    final len = n.length;
    if (len == 0) return Vec3.zero;
    return n * (1.0 / len);
  }

  /// The centroid (average position) of all vertices.
  Vec3 get centroid {
    var sx = 0.0;
    var sy = 0.0;
    var sz = 0.0;
    for (final v in vertices) {
      sx += v.x;
      sy += v.y;
      sz += v.z;
    }
    final n = vertices.length.toDouble();
    return Vec3(sx / n, sy / n, sz / n);
  }

  /// The average Z coordinate of all vertices.
  ///
  /// Useful for simple depth sorting (painter's algorithm).
  double get averageZ {
    var sum = 0.0;
    for (final v in vertices) {
      sum += v.z;
    }
    return sum / vertices.length;
  }

  /// Returns `true` if this face is front-facing relative to the given
  /// [eyeDirection].
  ///
  /// A face is front-facing when its [normal] has a positive dot product
  /// with [eyeDirection] (i.e. the normal points towards the eye).
  bool isFrontFacing(Vec3 eyeDirection) => normal.dot(eyeDirection) > 0;

  @override
  String toString() => 'Face3D(${vertices.length} vertices)';
}
