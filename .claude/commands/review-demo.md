Review a demo file for code quality, reuse opportunities, and magic numbers.

If the user specifies a demo file path, review that file. Otherwise, find the most recently modified .dart file under example/lib/demos/.

Perform these five checks and report findings for each:

## 1. Library extraction opportunities

Read the demo file and all files under lib/src/. Identify any code in the demo that:
- Implements a general-purpose graphics algorithm not already in the library
- Could be useful to other CustomPainter implementations
- Is a Canvas utility or Path utility not already provided by the library
- Contains reusable CustomPainter drawing operations that should be Canvas/Path extensions

Do NOT suggest extracting: demo-specific UI/layout code, standard Flutter widget usage, or data constants specific to one demo.

## 2. Primitive extraction opportunities

Read the demo file and lib/src/primitives.dart. Identify any data classes or records in the demo that:
- Represent a general-purpose graphics concept (like a shape with a color, a point with metadata, etc.)
- Could be reused across multiple demos or by library consumers
- Are not just groupings of demo-specific configuration

Do NOT suggest extracting records/classes that are tightly coupled to one demo's feature set.

## 3. Existing library/utility usage

Read the demo file, all files under lib/src/, example/lib/constants.dart, example/lib/utils.dart, and example/lib/widgets/. Identify any code in the demo that:
- Duplicates functionality already available in the library (lib/src/)
- Could be simplified by using shared constants from constants.dart
- Could use shared widgets from widgets/
- Repeats a pattern already handled by a library Canvas/Path extension (e.g. manual clip/fill/restore/stroke instead of drawFilledPath)

## 4. Magic numbers and constants

Scan every numeric literal in the demo file. For each one, determine if it is:
- A Flutter spacing idiom (EdgeInsets, SizedBox gaps) — these are OK inline
- Data values (e.g. point coordinates from VB source) — these are OK inline
- Anything else (sizes, font sizes, ratios, thresholds, stroke widths, colors) — these MUST be named static const fields

List any violations found.

## 5. Example utility extraction opportunities

Read the demo file and all files under example/lib/widgets/ and example/lib/constants.dart. Identify any code in the demo that:
- Contains a reusable widget pattern that appears in multiple demos (candidate for example/lib/widgets/)
- Defines constants that are shared across demos (candidate for example/lib/constants.dart)
- Has inline callbacks or widget builders that could use existing shared widgets like CompactRadioGroup or SliderControl

Report all findings concisely. If a check finds nothing, say so in one line.
