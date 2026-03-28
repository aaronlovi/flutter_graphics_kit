Review a demo file for code quality, reuse opportunities, and magic numbers.

If the user specifies a demo file path, review that file. Otherwise, find the most recently modified .dart file under example/lib/demos/.

Perform these three checks and report findings for each:

## 1. Library extraction opportunities

Read the demo file and all files under lib/src/. Identify any code in the demo that:
- Implements a general-purpose graphics algorithm not already in the library
- Could be useful to other CustomPainter implementations
- Is a Canvas utility or Path utility not already provided by the library

Do NOT suggest extracting: demo-specific UI/layout code, standard Flutter widget usage, or data constants specific to one demo.

## 2. Existing library/utility usage

Read the demo file, all files under lib/src/, example/lib/constants.dart, example/lib/utils.dart, and example/lib/widgets/. Identify any code in the demo that:
- Duplicates functionality already available in the library (lib/src/)
- Could be simplified by using shared constants from constants.dart
- Could use shared widgets from widgets/

## 3. Magic numbers and constants

Scan every numeric literal in the demo file. For each one, determine if it is:
- A Flutter spacing idiom (EdgeInsets, SizedBox gaps) — these are OK inline
- Data values (e.g. point coordinates from VB source) — these are OK inline
- Anything else (sizes, font sizes, ratios, thresholds, stroke widths, colors) — these MUST be named static const fields

List any violations found.

Report all findings concisely. If a check finds nothing, say so in one line.
