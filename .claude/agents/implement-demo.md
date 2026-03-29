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
5. Self-review for quality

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

**Paint objects:**
- Always set `style = PaintingStyle.stroke` explicitly when drawing stroked paths — the default is `PaintingStyle.fill` which renders lines invisible

**Title:** Use breadcrumb style: `"Chapter N: Topic - Demo Name"`

**Doc comment:** First line should reference which VB6 file it replicates: `/// Replicates vb_reference/ChN/Foo.frm — ...`

### Use existing library code where applicable:
- `RangeMapper` for coordinate system mapping
- `FillPattern` / `Canvas.drawFillPattern()` / `Canvas.drawFilledPath()` for hatch fills
- `Canvas.drawCheckerboard()` for transparency backgrounds
- `DashPattern` / `Path.dashed()` for dashed lines
- `Canvas.drawText()` for text on canvas (supports fontFamily, fontWeight, fontStyle)
- `Canvas.drawTextOnPath()` for text along paths
- `ColoredRect` for rect+color pairs
- `pointOnEllipse()` for points on ellipses
- `floodFill()` for pixel-level flood fill
- `arcPath()` for building segmented arc paths from center, radius, and angle range

### Use existing example shared code where applicable:
- `rng`, `randomColor()`, `imageFromBytes()`, `generateRandomShapesImage()` from `example/lib/utils.dart`
- `CompactRadioGroup` and `SliderControl` (supports `labelColor`) from `example/lib/widgets/`
- `fontFamilies`, `drawStyles`, `colorChoices`, `rubberBandDash` from `example/lib/constants.dart`

**IMPORTANT:** If a shared widget (e.g. `SliderControl`, `CompactRadioGroup`) almost fits your needs but is missing a small feature (like a color parameter), **enhance the shared widget** rather than building a custom replacement. Add the parameter with a default value so existing callers are unaffected.

## Step 3: Register the demo

Add an import and a `Demo` entry to `example/lib/demos/demo_registry.dart`:
- Keep demos alphabetical within each chapter
- Include a brief `subtitle` describing what the demo shows
- If this is a new chapter, add a `DemoChapter` entry in chapter order

## Step 4: Validate

Run `flutter analyze` and fix any issues. Repeat until clean.

## Step 5: Self-review

Scan the demo file you created and check:

1. **Library extraction**: Any general-purpose graphics algorithm that should be in lib/src/?
2. **Primitive extraction**: Any general-purpose data class for lib/src/primitives.dart?
3. **Existing code reuse**: Any duplication of library or shared example code?
4. **Magic numbers**: Scan EVERY numeric literal. Is it an EdgeInsets/SizedBox spacing, data value, or something that needs a named constant?
5. **Example utilities**: Any widget pattern or constant that should be shared?

Fix any issues found.

## Output

Return a summary to the user:
- What the demo does
- What library code it uses
- Any new library code that was created
- Any issues found and fixed during self-review
- Confirmation that `flutter analyze` passes
