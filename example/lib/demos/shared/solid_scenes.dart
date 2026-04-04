import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// A positioned solid with uniform scale and offset applied to a
/// [SolidGeometry]. Each face is stored as a list of `(x, y, z)` triples
/// (vertices already transformed by scale/offset), ready for demos to
/// convert into their local face/solid data structures.
class SceneSolid {
  /// Faces, each a list of `(x, y, z)` vertex positions.
  final List<List<(double, double, double)>> faces;

  /// Whether this solid is convex (affects depth-sort strategy in some demos).
  final bool isConvex;

  const SceneSolid({required this.faces, this.isConvex = true});
}

/// Builds a [SceneSolid] from a [SolidGeometry] with uniform [scale] and
/// offset ([cx], [cy], [cz]).
SceneSolid solidFromGeometry(
  SolidGeometry geometry, {
  double scale = 1.0,
  double cx = 0.0,
  double cy = 0.0,
  double cz = 0.0,
  bool isConvex = true,
}) {
  final verts = geometry.vertices;
  return SceneSolid(
    faces: [
      for (final face in geometry.faces)
        [
          for (final i in face)
            (
              cx + verts[i].x * scale,
              cy + verts[i].y * scale,
              cz + verts[i].z * scale,
            ),
        ],
    ],
    isConvex: isConvex,
  );
}

// ---------------------------------------------------------------------------
// Shared geometry constants used across Ch15 and Ch16 solid scene demos.
//
// These are the "standard" placement offsets and sizes that the VB6 demos use
// for the recurring 10-scene arrangement.
// ---------------------------------------------------------------------------

/// Axis offset for placing 6 copies along +/- x, y, z.
const sceneAxisOffset = 0.75;

/// Tetrahedron scale and Y shift.
const sceneTetraScale = 0.4;
const sceneTetraYShift = 0.5;

/// Cube scale and offset (8 cubes scene).
const sceneCubeScale = 0.4;
const sceneCubeOffset = 0.5;

/// Octahedron scale.
const sceneOctaScale = 0.4;

/// Dodecahedron scale.
const sceneDodecaScale = 0.3;

/// Icosahedron scale.
const sceneIcosaScale = 0.4;

/// Platonic solids scene placement.
const scenePlatonicTetraY = 1.35;
const scenePlatonicTetraScale = 0.4;
const scenePlatonicCubeScale = 0.6;
const scenePlatonicOctaScale = 0.5;
const scenePlatonicDodecaScale = 0.4;
const scenePlatonicIcosaScale = 0.5;

/// Stellate octahedron scale.
const sceneStellateScale = 0.75;

/// Sphere defaults.
const sceneSphereRadius = 1.0;
const sceneCoarseSphereDiv = 10;
const sceneMediumSphereDiv = 30;
const sceneFineSphereDiv = 100;

// ---------------------------------------------------------------------------
// Scene builders — return List<SceneSolid> for each standard arrangement.
// ---------------------------------------------------------------------------

/// Builds 6 tetrahedra placed along +/- x, +/- y, +/- z axes.
List<SceneSolid> buildTetrahedraScene({
  double scale = sceneTetraScale,
  double offset = sceneAxisOffset,
  double yShift = sceneTetraYShift,
}) {
  final g = buildTetrahedron();
  return [
    solidFromGeometry(g, scale: scale, cx: offset, cy: yShift),
    solidFromGeometry(g, scale: scale, cy: yShift + offset),
    solidFromGeometry(g, scale: scale, cy: yShift, cz: offset),
    solidFromGeometry(g, scale: scale, cx: -offset, cy: yShift),
    solidFromGeometry(g, scale: scale, cy: yShift - offset),
    solidFromGeometry(g, scale: scale, cy: yShift, cz: -offset),
  ];
}

/// Builds 8 cubes at the corners of a cube.
List<SceneSolid> buildCubesScene({
  double scale = sceneCubeScale,
  double offset = sceneCubeOffset,
}) {
  final g = buildCube();
  // The cube from buildCube() has vertices at +/-1, so halving the scale
  // gives the expected half-side.
  final halfScale = scale / 2;
  return [
    solidFromGeometry(g, scale: halfScale, cx: offset, cy: offset, cz: offset),
    solidFromGeometry(g,
        scale: halfScale, cx: offset, cy: offset, cz: -offset),
    solidFromGeometry(g,
        scale: halfScale, cx: offset, cy: -offset, cz: offset),
    solidFromGeometry(g,
        scale: halfScale, cx: -offset, cy: offset, cz: offset),
    solidFromGeometry(g,
        scale: halfScale, cx: offset, cy: -offset, cz: -offset),
    solidFromGeometry(g,
        scale: halfScale, cx: -offset, cy: offset, cz: -offset),
    solidFromGeometry(g,
        scale: halfScale, cx: -offset, cy: -offset, cz: offset),
    solidFromGeometry(g,
        scale: halfScale, cx: -offset, cy: -offset, cz: -offset),
  ];
}

/// Builds 6 octahedra placed along +/- x, y, z axes.
List<SceneSolid> buildOctahedraScene({
  double scale = sceneOctaScale,
  double offset = sceneAxisOffset,
}) {
  final g = buildOctahedron();
  return [
    solidFromGeometry(g, scale: scale, cx: offset),
    solidFromGeometry(g, scale: scale, cy: offset),
    solidFromGeometry(g, scale: scale, cz: offset),
    solidFromGeometry(g, scale: scale, cx: -offset),
    solidFromGeometry(g, scale: scale, cy: -offset),
    solidFromGeometry(g, scale: scale, cz: -offset),
  ];
}

/// Builds 6 dodecahedra placed along +/- x, y, z axes.
List<SceneSolid> buildDodecahedraScene({
  double scale = sceneDodecaScale,
  double offset = sceneAxisOffset,
}) {
  final g = buildDodecahedron();
  return [
    solidFromGeometry(g, scale: scale, cx: offset),
    solidFromGeometry(g, scale: scale, cy: offset),
    solidFromGeometry(g, scale: scale, cz: offset),
    solidFromGeometry(g, scale: scale, cx: -offset),
    solidFromGeometry(g, scale: scale, cy: -offset),
    solidFromGeometry(g, scale: scale, cz: -offset),
  ];
}

/// Builds 6 icosahedra placed along +/- x, y, z axes.
List<SceneSolid> buildIcosahedraScene({
  double scale = sceneIcosaScale,
  double offset = sceneAxisOffset,
}) {
  final g = buildIcosahedron();
  return [
    solidFromGeometry(g, scale: scale, cx: offset),
    solidFromGeometry(g, scale: scale, cy: offset),
    solidFromGeometry(g, scale: scale, cz: offset),
    solidFromGeometry(g, scale: scale, cx: -offset),
    solidFromGeometry(g, scale: scale, cy: -offset),
    solidFromGeometry(g, scale: scale, cz: -offset),
  ];
}

/// Builds the 5 Platonic solids arranged in a scene.
List<SceneSolid> buildPlatonicSolidsScene({
  double offset = sceneAxisOffset,
}) =>
    [
      solidFromGeometry(buildTetrahedron(),
          scale: scenePlatonicTetraScale, cy: scenePlatonicTetraY),
      solidFromGeometry(buildCube(),
          scale: scenePlatonicCubeScale / 2, cx: offset),
      solidFromGeometry(buildOctahedron(),
          scale: scenePlatonicOctaScale, cz: offset),
      solidFromGeometry(buildDodecahedron(),
          scale: scenePlatonicDodecaScale, cx: -offset),
      solidFromGeometry(buildIcosahedron(),
          scale: scenePlatonicIcosaScale, cz: -offset),
    ];

/// Builds a stellate octahedron scene.
List<SceneSolid> buildStellateOctahedronScene({
  double scale = sceneStellateScale,
}) {
  final base = buildOctahedron();
  final scaledVertices = [for (final v in base.vertices) v * scale];
  final stellate = buildStellateSolid(scaledVertices, base.faces, scale);
  return [solidFromGeometry(stellate, isConvex: false)];
}

/// Builds a single sphere scene.
List<SceneSolid> buildSphereScene({
  double radius = sceneSphereRadius,
  int divisions = sceneCoarseSphereDiv,
}) =>
    [
      solidFromGeometry(buildSphere(
        radius: radius,
        latDivisions: divisions,
        lonDivisions: divisions,
      )),
    ];
