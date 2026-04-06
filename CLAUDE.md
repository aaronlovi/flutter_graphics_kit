# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Flutter package porting graphics algorithms from "Visual Basic Graphics Programming" (Rod Stephens) into reusable Dart/Flutter code. The VB6 sample code lives in `vb_reference/` (git-ignored, cloned from GitHub) as a reference for porting.

## Commands

```bash
# Library (run from repo root)
flutter analyze                    # Lint
flutter test                       # Run all library tests
flutter test test/some_test.dart   # Run a single test

# Example app (run from example/)
cd example
flutter test                       # Run example tests
flutter run -d windows             # Run on Windows
flutter run -d chrome              # Run on web
```

## Architecture

**Library** (`lib/`): Flutter package exporting from `lib/flutter_graphics_kit.dart`. Pure graphics algorithms go here — math, geometry, curves, transformations — separated from rendering concerns where possible. Library modules:

- **Pixel processing**: `filters.dart` (kernels, blur, sharpen, rank, morphological, dissolve, rotate, fish-eye, reflect), `threshold.dart` (binary/channel threshold, edge detection, chroma key, amplify), `histogram.dart` (RGB/brightness histograms), `resize.dart` (bilinear enlarge, area-average reduce), `warp.dart` (grid warp, morph), `image_utils.dart` (stretch/crop)
- **Drawing**: `fill_pattern.dart` (hatch fills), `dash_path.dart` (dashed/dotted paths), `canvas_text.dart` (text on path), `flood_fill.dart`, `primitives.dart` (regularPolygonPath, reflectPointAcrossLine, pointOnEllipse, arcPath, leastSquaresLine, ColoredRect)
- **Curves**: `bezier.dart` (Bezier evaluation), `bspline.dart` (periodic B-spline), `hermite.dart` (cubic Hermite), `least_squares.dart` (polynomial fitting)
- **Fractals**: `fractal.dart` (Mandelbrot/Julia computation + rendering), `fractal_curves.dart` (Koch snowflake, Hilbert/Peano curves, chaos game, Pickover attractor)
- **2D geometry**: `distortions.dart` (wave, twist, fish-eye coordinate transforms)
- **3D math**: `vec3.dart` (Vec3 — arithmetic, dot/cross product, normalize, fromSpherical), `face3d.dart` (Face3D — normal, centroid, backface culling), `distance3d.dart` (point/line/plane distances)
- **3D transforms**: `transform3d.dart` (Matrix4x4 — projection, rotation, reflection, applyWithZ, Segment3D/2D, projectSegments), `wireframe_painter.dart` (auto-fitting wireframe CustomPainter, computeAutoFit)
- **3D geometry**: `platonic_solids.dart` (5 Platonic solids + stellate + sphere + uniqueEdges), `surface_of_revolution.dart` (2D profile rotation), `sweep.dart` (2D curve swept through transforms), `bezier_surface.dart` (Bezier surface tessellation), `bspline_surface.dart` (clamped B-spline surfaces), `terrain.dart` (midpoint displacement fractal terrain), `surfaces.dart` (14 mathematical surfaces + 7 terrain types + surface normals)
- **3D rendering**: `lighting.dart` (Phong illumination — LightSource, Material, diffuse + specular + ambient), `ray_tracing.dart` (Ray, sphere/plane intersection, Snell's law refraction)
- **4D transforms**: `transform4d.dart` (Matrix5x5 — 4D rotations, perspective, Segment4D, projectSegments4D), `hypercube.dart` (tesseract vertices/edges)
- **Spatial**: `quadtree.dart` (generic QuadTree with SpatialObject interface), `world_viewport.dart` (WorldViewport, clampWorldRect, fitWorldRectToAspect)
- **Animation**: `animation_scheduler.dart` (AnimationSegment, AnimationScheduler — sequential animation orchestration with lag compensation, flush/dispose lifecycle, injectable Clock for testability), `animation_widgets.dart` (FadingSwitcher, SlidingUnveiler, IlluminatingUnveiler, OffsetTween, Blender/BlendingRender)
- **Widgets**: `widget_utils.dart` (zeroWidget sentinel, maybeWrapInInkWell, maybeColorFilter, Color.toColorFilter, WidgetStateMixin)
- **Utilities**: `range_mapper.dart` (linear range mapping with invert), `key_interceptor.dart` (keyboard event interception widget), `numeric_utils.dart` (equalsWithinTolerance, bankersRound, roundToZero, hasBit/hasBits), `enum_utils.dart` (FlagEnum mixin, enum comparison operators, bitmask combination), `duration_utils.dart` (Duration division/humanize, Iterable min/max/sum/range, minDuration/maxDuration), `result.dart` (Result<T> success/failure type), `primitives.dart` also includes distancePointToSegment2D, isInsidePolygon, lerpAngle, starPolygonPath

**Example app** (`example/`): Runnable Flutter app that depends on the library via `path: ../`. Uses a demo registry pattern for hierarchical navigation:

- `example/lib/demos/demo_registry.dart` — defines `DemoChapter` and `Demo` classes; the `chapters` list drives the home page UI
- `example/lib/demos/chN/` — demo pages organized by book chapter
- To add a demo: create a widget in the appropriate `chN/` folder, then add a `Demo` entry to the `chapters` list in `demo_registry.dart`
- `example/lib/widgets/` — reusable UI widgets shared across demos (e.g. `CompactRadioGroup`, `SliderControl`, `HistogramChart`)
- `example/lib/constants.dart` — shared constants used across demos (e.g. `drawStyles`, `colorChoices`, `rubberBandDash`)
- `example/lib/utils.dart` — shared non-widget utilities (e.g. `rng`, `randomColor`, `imageFromBytes`, `generateRandomShapesImage`)

**VB6 reference** (`vb_reference/`): Git-ignored checkout of the original VB6 sample code, organized by chapter (Ch1–Ch19). All chapters have been ported except Ch3 (Windows-specific bitmaps) and Ch5 (printing). Used as a reference — not part of the package.

## Conventions

- Line endings normalized to LF via `.gitattributes`
- Demo widgets use `CustomPaint` / `CustomPainter` for graphics rendering
- Each demo file documents which VB6 source file it replicates
- Demo page titles use breadcrumb style: `"Chapter N: Topic - Demo Name"`

## Flutter/Dart Coding Standards

- **Factor out widgets, callbacks, and parameters at 3+ lines.** If an inline widget, callback, or parameter value (e.g. a `BoxDecoration`) spans 3 or more lines, extract it into a private `_build*()` method (for widgets), a private method (for callbacks), or a private method/getter (for parameter values). This keeps layout code readable as a high-level description.
- **Public members before private members.** Within a class, place public/override methods (e.g. `initState`, `build`) before private methods (`_randomize`, `_buildFoo`).
- **Constants and configuration on the StatefulWidget, not the State.** Static constants, configuration values, and anything that doesn't change at runtime belongs on the `StatefulWidget` class. The `State` class should only hold mutable state and methods that act on it.
- **Use expression bodies for single-return functions.** If a function or method body is just a single `return` statement, use `=>` instead of `{ return ...; }`.
- **Use getters for computed properties.** If it takes no arguments and returns a derived value, use a getter (`double get foo => ...`), not a method (`double foo() => ...`). Methods imply action; getters imply computation.
- **Prefer early returns and early breaks.** Use guard clauses (`if (x == null) return;`) rather than wrapping the main logic in an `if` block. Same for `break` and `continue` in loops.
- **No magic numbers or other unnamed constants.** Extract numeric literals, string literals, color values, and other constants into named `static const` fields. Standard Flutter spacing idioms (`EdgeInsets`, `SizedBox` for gaps between widgets) are fine inline. All other numeric literals — sizes, font sizes, ratios, thresholds — must be named constants.
- **Don't recreate stateful resources.** Objects like `Random` that maintain internal state should be created once and reused, not reconstructed on each call. In the example app, shared instances live in `example/lib/utils.dart`.
- **Dispose `ui.Image` on every early return after an async gap.** Any `ui.Image` created before an `await` must be disposed if the widget is no longer mounted when execution resumes. Check `!mounted` after every `await` that follows image creation, and dispose before returning:
  ```dart
  final image = await generateRandomShapesImage(...);
  if (!mounted) {
    image.dispose();
    return;
  }
  final byteData = await image.toByteData(...);
  if (!mounted) {
    image.dispose(); // still needed — image not yet assigned to state
    return;
  }
  ```
  The same applies to any other disposable resource (`ui.Picture`, etc.) acquired before an `await`.

## Library Input Validation

Every public library function must validate its inputs and throw `ArgumentError` with a descriptive message on invalid input. Never use `assert()` for input validation — asserts are stripped in release builds, causing silent corruption or unhelpful `RangeError`s.

Validate in this order:
1. **Pixel buffer alignment** — `pixels.length % 4 != 0` → throw.
2. **Dimension matching** — `pixels.length != width * height * 4` → throw.
3. **Non-negative dimensions** — width, height, cols, rows < 0 → throw.
4. **Finite doubles** — NaN or infinity for angles, factors, scales → throw.
5. **Range constraints** — rank ∈ [1, 9], factor ≥ 0, spacing > 0, etc. → throw.
6. **Buffer pair matching** — two buffers that must be the same length → throw.
7. **Non-empty buffers** — functions that read pixel[0] on an empty buffer → throw.

Shared validation helpers (`_validatePixelBuffer`, `_validateDimensions`, `_validateBufferPair`) live in each library file. Keep them private — they are implementation details, not public API.

## Testing Standards

- **Shared test helpers live in `test/test_helpers.dart`.** Common pixel buffer construction (`makeBuffer`, `getPixelAt`, `drawHLine`, `drawVLine`) and `ui.Image` helpers (`createImage`, `createUniformImage`, `readPixels`). Import this in every test file — do not duplicate helpers.
- **Use data-driven tests for repetitive patterns.** When 3+ tests follow the same structure with different inputs/outputs, use a `for` loop over a list of `(description, ...params, expected)` tuples. Each iteration calls `test(description, () { ... })`. This reduces boilerplate and makes it easy to add new cases.
- **Test edge cases and degenerate inputs for every public function.** This is a library — users will pass unexpected values. Every public function should have tests for:
  - Empty buffers (`Uint8List(0)`)
  - Zero dimensions (width=0, height=0)
  - Minimum-size inputs (1×1 image, single pixel)
  - Boundary values (0 and 255 for channels, exact cutoff thresholds)
  - NaN and infinity for all `double` parameters
  - Negative values for parameters that should be non-negative
  - Mismatched buffer lengths where pairs are expected
  - Non-aligned buffers (length not divisible by 4)
- **Robustness tests live in `test/robustness_test.dart`.** Adversarial input tests that verify `ArgumentError` is thrown for invalid inputs. Separate from functional tests so the validation behavior is easy to find.
- **Golden tests use `tester.runAsync` for real async operations.** `ui.Image` creation and `picture.toImage()` require the Flutter engine's rasterizer, which doesn't work in `testWidgets`' fake async zone. Wrap these calls in `tester.runAsync(() async { ... })`, then pump the widget and call `matchesGoldenFile` outside the `runAsync` block.
- **Golden reference files are tracked in git.** The `test/golden/stretch_*.png` files are needed by `matchesGoldenFile` tests. Update them with `flutter test --update-goldens` when the expected output changes. Manual render outputs (e.g. `curve_text_output.png`) are git-ignored.
