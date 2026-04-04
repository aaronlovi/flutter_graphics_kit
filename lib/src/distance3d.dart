import 'dart:math';

/// Computes the Euclidean distance between two 3D points.
///
/// Throws [ArgumentError] if any coordinate is not finite.
double distancePointToPoint(
  double x1,
  double y1,
  double z1,
  double x2,
  double y2,
  double z2,
) {
  _validateFinite(x1, 'x1');
  _validateFinite(y1, 'y1');
  _validateFinite(z1, 'z1');
  _validateFinite(x2, 'x2');
  _validateFinite(y2, 'y2');
  _validateFinite(z2, 'z2');

  final dx = x2 - x1;
  final dy = y2 - y1;
  final dz = z2 - z1;
  return sqrt(dx * dx + dy * dy + dz * dz);
}

/// Computes the distance from a point to a line in 3D.
///
/// The line is defined by a point ([lineX], [lineY], [lineZ]) and a direction
/// vector ([dirX], [dirY], [dirZ]).
///
/// Throws [ArgumentError] if any parameter is not finite, or if the direction
/// vector has zero length.
double distancePointToLine(
  double pointX,
  double pointY,
  double pointZ,
  double lineX,
  double lineY,
  double lineZ,
  double dirX,
  double dirY,
  double dirZ,
) {
  _validateFinite(pointX, 'pointX');
  _validateFinite(pointY, 'pointY');
  _validateFinite(pointZ, 'pointZ');
  _validateFinite(lineX, 'lineX');
  _validateFinite(lineY, 'lineY');
  _validateFinite(lineZ, 'lineZ');
  _validateFinite(dirX, 'dirX');
  _validateFinite(dirY, 'dirY');
  _validateFinite(dirZ, 'dirZ');

  final lenV = sqrt(dirX * dirX + dirY * dirY + dirZ * dirZ);
  if (lenV == 0) {
    throw ArgumentError('Direction vector must have non-zero length.');
  }

  final ax = lineX - pointX;
  final ay = lineY - pointY;
  final az = lineZ - pointZ;

  final lenASquared = ax * ax + ay * ay + az * az;
  final aDotV = ax * dirX + ay * dirY + az * dirZ;
  final aDotVOverLenV = aDotV / lenV;

  // Guard against floating-point rounding producing a tiny negative value.
  final diff = lenASquared - aDotVOverLenV * aDotVOverLenV;
  return sqrt(max(0.0, diff));
}

/// Computes the distance from a point to a plane in 3D.
///
/// The plane is defined by a point ([planeX], [planeY], [planeZ]) and a normal
/// vector ([normalX], [normalY], [normalZ]).
///
/// Throws [ArgumentError] if any parameter is not finite, or if the normal
/// vector has zero length.
double distancePointToPlane(
  double pointX,
  double pointY,
  double pointZ,
  double planeX,
  double planeY,
  double planeZ,
  double normalX,
  double normalY,
  double normalZ,
) {
  _validateFinite(pointX, 'pointX');
  _validateFinite(pointY, 'pointY');
  _validateFinite(pointZ, 'pointZ');
  _validateFinite(planeX, 'planeX');
  _validateFinite(planeY, 'planeY');
  _validateFinite(planeZ, 'planeZ');
  _validateFinite(normalX, 'normalX');
  _validateFinite(normalY, 'normalY');
  _validateFinite(normalZ, 'normalZ');

  final lenN = sqrt(normalX * normalX + normalY * normalY + normalZ * normalZ);
  if (lenN == 0) {
    throw ArgumentError('Normal vector must have non-zero length.');
  }

  final ax = planeX - pointX;
  final ay = planeY - pointY;
  final az = planeZ - pointZ;

  final aDotN = ax * normalX + ay * normalY + az * normalZ;
  return (aDotN / lenN).abs();
}

/// Computes the distance between two lines in 3D.
///
/// Each line is defined by a point and a direction vector. Line 1 passes
/// through ([x1], [y1], [z1]) in direction ([dirX1], [dirY1], [dirZ1]).
/// Line 2 passes through ([x2], [y2], [z2]) in direction
/// ([dirX2], [dirY2], [dirZ2]).
///
/// If the lines are parallel, the point-to-line distance is returned.
///
/// Throws [ArgumentError] if any parameter is not finite, or if either
/// direction vector has zero length.
double distanceLineToLine(
  double x1,
  double y1,
  double z1,
  double x2,
  double y2,
  double z2,
  double dirX1,
  double dirY1,
  double dirZ1,
  double dirX2,
  double dirY2,
  double dirZ2,
) {
  _validateFinite(x1, 'x1');
  _validateFinite(y1, 'y1');
  _validateFinite(z1, 'z1');
  _validateFinite(x2, 'x2');
  _validateFinite(y2, 'y2');
  _validateFinite(z2, 'z2');
  _validateFinite(dirX1, 'dirX1');
  _validateFinite(dirY1, 'dirY1');
  _validateFinite(dirZ1, 'dirZ1');
  _validateFinite(dirX2, 'dirX2');
  _validateFinite(dirY2, 'dirY2');
  _validateFinite(dirZ2, 'dirZ2');

  final lenA = sqrt(dirX1 * dirX1 + dirY1 * dirY1 + dirZ1 * dirZ1);
  if (lenA == 0) {
    throw ArgumentError('Direction vector 1 must have non-zero length.');
  }
  final lenB = sqrt(dirX2 * dirX2 + dirY2 * dirY2 + dirZ2 * dirZ2);
  if (lenB == 0) {
    throw ArgumentError('Direction vector 2 must have non-zero length.');
  }

  final aDotB = dirX1 * dirX2 + dirY1 * dirY2 + dirZ1 * dirZ2;
  if (aDotB == lenA * lenB) {
    // Lines are parallel — use point-to-line distance.
    return distancePointToLine(x1, y1, z1, x2, y2, z2, dirX2, dirY2, dirZ2);
  }

  // Cross product of the two direction vectors gives the common normal.
  final nx = dirY1 * dirZ2 - dirZ1 * dirY2;
  final ny = dirZ1 * dirX2 - dirX1 * dirZ2;
  final nz = dirX1 * dirY2 - dirY1 * dirX2;

  return distancePointToPlane(x1, y1, z1, x2, y2, z2, nx, ny, nz);
}

void _validateFinite(double value, String name) {
  if (!value.isFinite) {
    throw ArgumentError('$name must be finite, got $value.');
  }
}
