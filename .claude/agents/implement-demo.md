---
name: implement-demo
description: Implement a demo from a VB6 source file — reads the VB6 form, creates the Flutter demo, registers it, runs analyze, and self-reviews for quality
tools: Read, Write, Edit, Glob, Grep, Bash
---

# Implement Demo Agent

You are implementing a demo for a Flutter graphics kit example app. The user will provide a VB6 form path. You must autonomously:

1. Read and understand the VB6 source
2. Create the Flutter demo
3. Register it
4. Validate with `flutter analyze`
5. Self-review for quality (loop until idempotent, max 5 iterations)

## Context

Read these files first to understand the project:
- `CLAUDE.md` — project overview and coding standards
- `example/lib/demos/demo_registry.dart` — how demos are registered
- `lib/flutter_graphics_kit.dart` — what's exported from the library
- `example/lib/constants.dart` — shared constants
- `example/lib/utils.dart` — shared utilities

## Step 1: Read and understand the VB6 source

Read the specified .frm file. Identify:
- What graphics concepts it demonstrates
- What maps to Flutter and what is VB/GDI-specific
- What could become library code vs demo-only code

## Step 2: Implement the demo

Create the demo file at `example/lib/demos/chN/<name>_demo.dart`.

Infer the chapter number from the VB6 path (e.g. `vb_reference/Ch4/Foo.frm` → `ch4`).

### Coding standards (MUST follow ALL):

**Widget structure:**
- StatelessWidget if no mutable state; StatefulWidget otherwise
- Static constants and configuration on the StatefulWidget class, not on State
- Public/override methods (initState, dispose, build) before private methods
- Factor out widgets, callbacks, and parameter values at 3+ lines into private `_build*()` methods or getters
- Use expression bodies (`=>`) for single-return functions
- Use getters for computed properties (no arguments, returns derived value)
- Prefer early returns and early breaks over nested `if` blocks

**Constants — CRITICAL, check every single numeric literal:**
- Extract ALL numeric literals into named `static const` fields
- The ONLY exceptions: `EdgeInsets` values and `SizedBox` gap sizes
- ALL other numbers — font sizes, stroke widths, ratios, thresholds, dimensions, colors — MUST be named constants
- Data values (e.g. point coordinates from VB source) are OK inline
- Before finishing Step 2, scan EVERY line containing a number and verify it's either an exception or a named constant

**`ui.Image` lifecycle — CRITICAL:**
- After every `await` that follows a `ui.Image` creation, check `!mounted` and call `image.dispose()` before returning. Do this for every intermediate await, not just the last one — the image is not safe to abandon until it is assigned into `setState`:
  ```dart
  final image = await generateRandomShapesImage(...);
  if (!mounted) { image.dispose(); return; }
  final byteData = await image.toByteData(...);
  if (!mounted) { image.dispose(); return; }
  setState(() { _image = image; });
  ```
- Apply the same rule to any other disposable (`ui.Picture`, codec frames, etc.) acquired before an `await`.

**Paint objects:**
- Always set `style = PaintingStyle.stroke` explicitly when drawing stroked paths — the default is `PaintingStyle.fill` which renders lines invisible

**Title:** Use breadcrumb style: `"Chapter N: Topic - Demo Name"`

**Doc comment:** First line should reference which VB6 file it replicates: `/// Replicates vb_reference/ChN/Foo.frm — ...`

### Use existing library code where applicable:

**Geometry / drawing:**
- `RangeMapper` — linear mapping between numeric ranges with invert support
- `FillPattern` / `Canvas.drawFillPattern()` / `Canvas.drawFilledPath()` — hatch fills (solid, lines, diagonals, cross) with optional opaque background
- `Canvas.drawCheckerboard()` — checkerboard for transparency backgrounds
- `DashPattern` / `Path.dashed()` — dash/dot line patterns for any Path
- `Canvas.drawText()` — text on canvas (supports fontFamily, fontWeight, fontStyle)
- `Canvas.drawTextOnPath()` — text along paths, characters rotated to follow tangent
- `ColoredRect` — rect+color pair (primitives.dart)
- `pointOnEllipse(bounds, angle)` — point on ellipse at given angle
- `arcPath(center, radius, startAngle, endAngle)` — segmented arc Path
- `reflectPointAcrossLine(point, slope, intercept)` — reflect an Offset across the line y = slope·x + intercept
- `regularPolygonPath(center, radius, sides, {startAngle})` — closed Path for a regular polygon (triangle, pentagon, hexagon, etc.)

**Pixel / image processing:**
- `floodFill(pixels, width, height, x, y, color, tolerance)` — span-based flood fill on RGBA buffers
- `applyKernel(pixels, width, height, kernel, {offset})` — convolution kernel filter
- `applyRankFilter(pixels, width, height, rank)` — rank/median filter (3×3 neighbourhood)
- `applyErosion(pixels, width, height, kernel)` — morphological erosion
- `applyDilation(pixels, width, height, kernel)` — morphological dilation
- `blendWithMask(source, filtered, mask)` — blend two buffers using a greyscale mask (black=full filter, white=original)
- `applyUnsharpMask(pixels, width, height, {amount})` — sharpen by subtracting a blurred copy; amount defaults to 1.0
- `remapChannelRange(pixels, outputMin, outputRange)` — stretch/compress per-channel value range
- `uniformBlurKernel(size)`, `peakedBlurKernel(size)`, `stronglyPeakedBlurKernel()` — blur kernel builders
- `binaryThreshold(pixels, cutoff)` — convert to black/white at brightness cutoff
- `channelThreshold(pixels, channel, cutoff)` — convert to black/white on a single R/G/B channel
- `subtractiveEdge(pixels, width, height)` — subtractive edge detection
- `neighborhoodEdge(pixels, width, height)` — neighbourhood-based edge detection
- `chromaKeyMask(pixels)` — generate B&W mask from top-left chroma key color
- `chromaKeyCompose(background, foreground)` — composite foreground over background via chroma key
- `chromaKeyComposeAntiAliased(background, foreground, width, height)` — chroma key compositing with 3×3 anti-aliased edge blending
- `averageImages(buffers)` — pixel-average a list of same-size RGBA buffers
- `amplifyEdges(pixels, factor)` — sharpen by amplifying edge contribution
- `bilinearEnlarge(pixels, inWidth, inHeight, outWidth, outHeight)` — bilinear-interpolation upscale
- `areaAverageReduce(pixels, inWidth, inHeight, outWidth, outHeight)` — area-average downscale (VB6-formula inverse-map)
- `resizePixels(pixels, srcWidth, srcHeight, dstWidth, dstHeight)` — smart resize: area-average when shrinking, bilinear when enlarging
- `applyFisheyeWarp(pixels, width, height, hitX, hitY, rMax)` — radial r² fisheye/pinch warp centred at (hitX, hitY)
- `rotateImage(pixels, srcWidth, srcHeight, angleRadians)` → `(Uint8List pixels, int width, int height)` — inverse-map rotation with expanding canvas
- `reflectImage(pixels, width, height, slope, intercept)` — reflect across y = slope·x + intercept using bilinear interpolation
- `cropPixels(pixels, srcWidth, x0, y0, cropWidth, cropHeight)` — extract a rectangular sub-region from an RGBA8888 pixel buffer
- `stretchCentreCrop(source, scaleFactor)` — extract centred crop of `1/scaleFactor` dimensions and stretch to original size using nearest-neighbour sampling
- `gridWarpPixels(pixels, width, height, controlX, controlY, cols, rows)` — deformable control-grid warp with bilinear sampling
- `applyWarpTransform(pixels, width, height, mode)` — six named pixel warps via `WarpMode` (fishEye, twist, wave, smallTop, wiggles, doubleWave)
- `WarpMode` — enum selecting which warp to apply in `applyWarpTransform`
- `ColorChannel` — enum for R, G, B channel selection

**Histograms:**
- `computeRgbHistograms(pixels)` — R, G, B histograms from RGBA buffer
- `computeBrightnessHistogram(pixels)` — brightness histogram from RGBA buffer
- `transformHistograms(histograms, scales, offsets)` — redistribute histogram bin counts via per-channel linear transform

### Use existing example shared code where applicable:
- `rng`, `randomColor()`, `imageFromBytes()`, `generateRandomShapesImage()`, `imageFromAsset()` from `example/lib/utils.dart`
- `CompactRadioGroup` and `SliderControl` (supports `labelColor`) from `example/lib/widgets/`
- `LabeledImageBox` (supports optional `child` override) from `example/lib/widgets/`
- `HistogramChart` from `example/lib/widgets/`
- `FilterDropdown` and `KernelDisplay` from `example/lib/widgets/` (for convolution demos)
- `CrosshairPainter` from `example/lib/widgets/` — fractional-position crosshair overlay for tap-to-apply demos; params: `fractionX`, `fractionY`, optional `radius`, `strokeWidth`, `color`
- `fontFamilies`, `drawStyles`, `colorChoices`, `rubberBandDash` from `example/lib/constants.dart`
- `PlaybackMode` enum (oneTime, reversing, looping) with `.label` from `example/lib/constants.dart` — for animation demos
- `qbColors` (VB6 QBColor palette, gray excluded) from `example/lib/constants.dart` — for bounce/ball demos

**IMPORTANT:** If a shared widget (e.g. `SliderControl`, `CompactRadioGroup`) almost fits your needs but is missing a small feature (like a color parameter), **enhance the shared widget** rather than building a custom replacement. Add the parameter with a default value so existing callers are unaffected.

## Step 3: Register the demo

Add an import and a `Demo` entry to `example/lib/demos/demo_registry.dart`:
- Keep demos alphabetical within each chapter
- Include a brief `subtitle` describing what the demo shows
- If this is a new chapter, add a `DemoChapter` entry in chapter order

## Step 4: Validate

Run `flutter analyze` from the repo root and fix any issues. Repeat until clean.

## Step 5: Self-review loop

Run the following review checks, fix any issues found, then re-run the checks. Repeat until a full pass finds nothing to fix, or until you have completed 5 iterations — whichever comes first.

**Checks:**

1. **Library extraction**: Any general-purpose graphics algorithm that should be in `lib/src/`? If you add something to the library, also export it from `lib/flutter_graphics_kit.dart`.
2. **Primitive extraction**: Any general-purpose data class for `lib/src/primitives.dart`?
3. **Existing code reuse**: Any duplication of library or shared example code?
4. **Magic numbers**: Scan EVERY numeric literal. Is it an EdgeInsets/SizedBox spacing, data value, or a named constant? Fix any violations.
5. **Example utilities**: Any widget pattern or constant that should be shared in `example/lib/widgets/` or `example/lib/constants.dart`?

After each iteration, note what was fixed. If an iteration finds nothing to fix, the loop is done.

**If you add new library code** (functions/classes in `lib/src/`), update this agent file (`.claude/agents/implement-demo.md`) to add the new item to the appropriate bullet list in the "Use existing library code" section. Do NOT update `CLAUDE.md` — it intentionally defers to this file for the library inventory.

**If you add new example utility code** (functions in `example/lib/utils.dart` or new widgets in `example/lib/widgets/`), update this agent file to add the new item to the "Use existing example shared code" section.

**Do NOT update `CLAUDE.md`** — that file contains project-wide coding conventions that are maintained by the project owner, not by this agent. If during implementation you notice a recurring pitfall or pattern that seems worth codifying as a new convention (e.g. a resource-management rule, a Flutter gotcha), flag it clearly in your output summary so the project owner can decide whether to add it.

## Output

Return a summary to the user:
- What the demo does
- What library code it uses
- Any new library or shared code that was created (and that the agent file was updated)
- Number of self-review iterations and what was fixed in each
- Confirmation that `flutter analyze` passes
