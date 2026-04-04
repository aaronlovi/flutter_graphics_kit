# flutter_graphics_kit

A graphics algorithms library for Flutter, porting techniques from
*Visual Basic Graphics Programming* by Rod Stephens into reusable Dart code.
Covers 2D/3D transformations, curves, fractals, image processing, lighting,
ray tracing, and more.

<!-- Badges (uncomment when published):
[![pub package](https://img.shields.io/pub/v/flutter_graphics_kit.svg)](https://pub.dev/packages/flutter_graphics_kit)
[![build](https://github.com/aaronlovi/flutter_graphics_kit/actions/workflows/ci.yml/badge.svg)](https://github.com/aaronlovi/flutter_graphics_kit/actions)
[![coverage](https://codecov.io/gh/aaronlovi/flutter_graphics_kit/branch/main/graph/badge.svg)](https://codecov.io/gh/aaronlovi/flutter_graphics_kit)
-->

## Table of Contents

- [Overview](#overview)
- [Installation](#installation)
- [Library Modules](#library-modules)
  - [Pixel Processing](#pixel-processing)
  - [Drawing](#drawing)
  - [Curves](#curves)
  - [Fractals](#fractals)
  - [3D Math](#3d-math)
  - [3D Transforms](#3d-transforms)
  - [3D Geometry](#3d-geometry)
  - [3D Rendering](#3d-rendering)
  - [4D Transforms](#4d-transforms)
  - [Spatial Indexing](#spatial-indexing)
  - [Utilities](#utilities)
- [Usage Examples](#usage-examples)
- [Demo App](#demo-app)
- [License](#license)

## Overview

This package reimplements the algorithms from Rod Stephens'
*Visual Basic Graphics Programming* (Wiley, 1999) as idiomatic Dart/Flutter
code. The original VB6 programs cover a wide range of computer graphics
techniques -- from image filters through 3D rendering and ray tracing. This
library makes those algorithms available as tested, documented functions and
classes for Flutter applications.

All public functions validate inputs and throw `ArgumentError` on invalid
data. No runtime dependencies beyond the Flutter SDK.

## Installation

Add the dependency to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_graphics_kit:
    git:
      url: https://github.com/aaronlovi/flutter_graphics_kit.git
      ref: main
```

Then import it:

```dart
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
```

## Library Modules

### Pixel Processing

Functions that operate on raw RGBA8888 pixel buffers (`Uint8List`).

| API | Description |
|-----|-------------|
| `computeRgbHistograms` | Per-channel (R, G, B) brightness histograms |
| `binaryThreshold` | Black/white threshold by average brightness |
| `channelThreshold` | Threshold on a single colour channel |
| `subtractiveEdge` | Edge detection by subtracting shifted copies |
| `neighborhoodEdge` | Edge detection using 3x3 neighbourhood differences |
| `amplifyEdges` | Amplify edge contrast by a configurable factor |
| `chromaKeyMask` | Generate a chroma-key transparency mask |
| `chromaKeyCompose` | Composite foreground over background using chroma key |
| `chromaKeyComposeAntiAliased` | Anti-aliased chroma-key compositing |
| `averageImages` | Average multiple pixel buffers to reduce noise |
| `applyUnsharpMask` | Sharpen via unsharp masking with a 3x3 blur |
| `applyKernel` | Apply an arbitrary convolution kernel |
| `applyRankFilter` | Rank (median, min, max) filter on a 3x3 neighbourhood |
| `applyErosion` / `applyDilation` | Morphological erosion and dilation |
| `remapChannelRange` | Remap channel values to a new output range |
| `blendWithMask` / `dissolveImages` | Blend two images using a mask or cross-dissolve |
| `resizePixels` | Resize with area-averaging (shrink) or bilinear interpolation (enlarge) |
| `applyFisheyeWarp` | Barrel/pincushion fisheye distortion |
| `reflectImage` | Reflect across a line through the image |
| `applyWarpTransform` | Apply affine warp (rotate, scale, shear) |
| `cropPixels` | Extract a rectangular sub-region |
| `gridWarpPixels` | Deformable grid warp using bilinear control points |
| `morphImages` | Morph between two images using paired control grids |
| `floodFill` | Span-based flood fill with configurable tolerance |

### Drawing

Canvas extensions and pattern utilities for 2D rendering.

| API | Description |
|-----|-------------|
| `FillPattern` / `FillPatternExtension` | Hatch fill patterns (horizontal, vertical, diagonal, cross) |
| `DashPattern` / `DashPathExtension` | Predefined dash/gap patterns and `Path.dashed()` extension |
| `CanvasTextExtension` | Simplified text drawing on `Canvas` with alignment and styling |

### Curves

Parametric curve evaluation and fitting.

| API | Description |
|-----|-------------|
| `bezierPoint` / `bezierCurve` | Bezier curve evaluation via Bernstein polynomials |
| `bsplinePoint` | Periodic uniform B-spline evaluation |
| `clampedBsplinePoint` | Clamped (non-periodic) B-spline evaluation |
| `HermiteCurve` / `HermiteCoefficients` | Cubic Hermite curve with coefficient computation |
| `PolynomialFit` | Polynomial least-squares fitting with evaluation |

### Fractals

Escape-time fractal computation.

| API | Description |
|-----|-------------|
| `computeFractal` | Compute Mandelbrot or Julia set iteration counts |
| `renderFractal` | Render a `FractalResult` to an RGBA pixel buffer |
| `FractalResult` | Iteration counts and magnitude data for smooth colouring |
| `FractalType` | Enum: `mandelbrot`, `julia` |

### 3D Math

Core 3D vector and distance calculations.

| API | Description |
|-----|-------------|
| `Vec3` | Immutable 3D vector with arithmetic, dot/cross product, normalization |
| `distancePointToPoint` | Euclidean distance between two 3D points |
| `distancePointToLine` | Shortest distance from a point to a line |
| `distancePointToPlane` | Shortest distance from a point to a plane |
| `distanceLineToLine` | Shortest distance between two skew lines |

### 3D Transforms

4x4 matrix transformations for 3D graphics.

| API | Description |
|-----|-------------|
| `Matrix4x4` | 4x4 transform matrix with translate, scale, rotate, perspective, reflect |
| `Segment3D` / `Segment2D` | 3D and projected 2D line segments |
| `projectSegments` | Batch-project 3D segments to 2D via a transformation matrix |

### 3D Geometry

Solid geometry construction and surface generation.

| API | Description |
|-----|-------------|
| `buildTetrahedron` / `buildCube` / `buildOctahedron` | Platonic solid geometry |
| `buildDodecahedron` / `buildIcosahedron` | Platonic solid geometry (continued) |
| `buildStellateSolid` | Stellated polyhedra from any base solid |
| `buildSphere` | Tessellated sphere via icosahedron subdivision |
| `SolidGeometry` | Typedef: vertices and face index lists |
| `Face3D` | 3D polygon face with normal, centroid, and backface culling |
| `SurfaceType` / `evaluateSurface` | 14 parametric height-field surfaces (splash, mounds, saddle, etc.) |
| `generateTerrain` | Fractal terrain via midpoint displacement |
| `surfaceOfRevolution` | Rotate a 2D profile around Y to create a wireframe surface |
| `sweepCurve` | Sweep a 2D curve through 3D transformations |
| `bsplineSurface` | Clamped B-spline tensor-product surface |

### 3D Rendering

Lighting, shading, and ray tracing.

| API | Description |
|-----|-------------|
| `LightSource` | Point light with RGB intensity |
| `Material` | Surface material with ambient, diffuse, and specular properties |
| `reflectVector` | Reflect an incident vector about a surface normal |
| `Ray` | Ray defined by origin and direction |
| `raySphereIntersect` | Ray-sphere intersection test |
| `sphereNormalAt` | Surface normal on a sphere |
| `WireframePainter` | `CustomPainter` that auto-fits and draws projected wireframes |

### 4D Transforms

5x5 matrix transformations for 4D (hyper)graphics.

| API | Description |
|-----|-------------|
| `Matrix5x5` | 5x5 transform matrix with 4D translate, scale, six rotation planes, perspective |
| `Segment4D` | 4D line segment |
| `hypercubeVertices` | 16 vertices of a unit tesseract |
| `hypercubeEdges` | 32 edges of a unit tesseract |

### Spatial Indexing

Efficient spatial queries for 2D scenes.

| API | Description |
|-----|-------------|
| `QuadTree` | Region quadtree with point queries, region queries, and boundary visualization |
| `SpatialObject` | Interface for objects stored in a `QuadTree` |

### Utilities

Coordinate mapping, input handling, and 2D primitives.

| API | Description |
|-----|-------------|
| `WorldViewport` | World-to-screen coordinate mapping with Y-flip |
| `RangeMapper` | Linear interpolation between arbitrary numeric ranges |
| `KeyInterceptor` | Widget that intercepts keyboard events to prevent focus traversal |
| `reflectPointAcrossLine` | Reflect a 2D point across a line |
| `rotatePointAround` | Rotate a 2D point around a pivot |
| `scalePointAround` | Scale a 2D point relative to a pivot |
| `pointOnEllipse` | Point on an axis-aligned ellipse at a given angle |
| `stretchCentreCrop` | Magnify the centre of a `ui.Image` via nearest-neighbour sampling |

## Usage Examples

### Computing a Mandelbrot fractal

```dart
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

final result = computeFractal(
  type: FractalType.mandelbrot,
  width: 800,
  height: 600,
  xMin: -2.0, xMax: 1.0,
  yMin: -1.2, yMax: 1.2,
  maxIterations: 256,
);

// Render to an RGBA pixel buffer for display
final pixels = renderFractal(result);
```

### Projecting a 3D solid

```dart
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

// Build an icosahedron and create wireframe segments
final solid = buildIcosahedron();
final segments = <Segment3D>[];
for (final face in solid.faces) {
  for (var i = 0; i < face.length; i++) {
    final a = solid.vertices[face[i]];
    final b = solid.vertices[face[(i + 1) % face.length]];
    segments.add(Segment3D(a.x, a.y, a.z, b.x, b.y, b.z));
  }
}

// Apply rotation and perspective projection
final transform = Matrix4x4.identity()
    .times(Matrix4x4.rotateY(0.5))
    .times(Matrix4x4.rotateX(0.3))
    .times(Matrix4x4.perspective(5.0));

final projected = projectSegments(segments, transform);
// Use WireframePainter(projected: projected) to draw on a CustomPaint widget
```

### Applying an image filter

```dart
import 'dart:typed_data';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

// Given an RGBA pixel buffer from a ui.Image:
Uint8List processed = applyUnsharpMask(pixels, width, height, amount: 1.5);

// Or apply a custom 3x3 convolution kernel (e.g. emboss):
processed = applyKernel(
  pixels, width, height,
  kernel: [-2, -1, 0, -1, 1, 1, 0, 1, 2],
  divisor: 1,
);
```

## Demo App

The `example/` directory contains a Flutter application with **171 interactive
demos** organized by book chapter, covering topics from basic drawing through
ray tracing and 4D hypercube visualization.

To run the demo app:

```bash
cd example
flutter run -d windows   # Windows desktop
flutter run -d chrome     # Web browser
```

Each demo documents which VB6 source file it replicates.

## License

See [LICENSE](LICENSE) for details.
