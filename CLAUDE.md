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

**Library** (`lib/`): Flutter package exporting from `lib/flutter_graphics_kit.dart`. Pure graphics algorithms go here — math, geometry, curves, transformations — separated from rendering concerns where possible. Current exports:

- `RangeMapper` — linear mapping between numeric ranges with invert support
- `FillPattern` + `Canvas.drawFillPattern()` — hatch fill patterns (solid, lines, diagonals, cross) with optional opaque background
- `Canvas.drawCheckerboard()` — checkerboard pattern for visualizing transparency
- `Canvas.drawFilledPath()` — clip/fill/stroke convenience for hatch-filled shapes
- `DashPattern` + `Path.dashed()` — dash/dot line patterns for any Path
- `Canvas.drawText()` — simplified text drawing on Canvas (wraps ParagraphBuilder)
- `Canvas.drawTextOnPath()` — draw text along any Path, characters rotated to follow tangent
- `ColoredRect` — a Rect paired with a Color (in primitives.dart)
- `pointOnEllipse()` — compute a point on an ellipse at a given angle (in primitives.dart)
- `arcPath()` — build a segmented arc Path from center, radius, and angle range (in primitives.dart)
- `reflectPointAcrossLine()` — reflect an Offset across a line y = M*x + B (in primitives.dart)
- `floodFill()` — span-based flood fill on RGBA pixel buffers with tolerance support
- `computeRgbHistograms()` — compute R, G, B histograms from RGBA pixel buffers
- `computeBrightnessHistogram()` — compute brightness histogram from RGBA pixel buffers
- `binaryThreshold()` — convert RGBA pixels to black/white at a brightness cutoff
- `channelThreshold()` — convert RGBA pixels to black/white at a single-channel (R/G/B) cutoff
- `ColorChannel` — enum for selecting R, G, or B channel

**Example app** (`example/`): Runnable Flutter app that depends on the library via `path: ../`. Uses a demo registry pattern for hierarchical navigation:

- `example/lib/demos/demo_registry.dart` — defines `DemoChapter` and `Demo` classes; the `chapters` list drives the home page UI
- `example/lib/demos/chN/` — demo pages organized by book chapter
- To add a demo: create a widget in the appropriate `chN/` folder, then add a `Demo` entry to the `chapters` list in `demo_registry.dart`
- `example/lib/widgets/` — reusable UI widgets shared across demos (e.g. `CompactRadioGroup`, `SliderControl`, `HistogramChart`)
- `example/lib/constants.dart` — shared constants used across demos (e.g. `drawStyles`, `colorChoices`, `rubberBandDash`)
- `example/lib/utils.dart` — shared non-widget utilities (e.g. `rng`, `randomColor`, `imageFromBytes`, `generateRandomShapesImage`)

**VB6 reference** (`vb_reference/`): Git-ignored checkout of the original VB6 sample code, organized by chapter (Ch1–Ch19). Used as a reference when porting algorithms — not part of the package.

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
