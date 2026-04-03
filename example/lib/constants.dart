import 'dart:ui';

import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Font families available on Windows.
const fontFamilies = [
  'Segoe UI',
  'Times New Roman',
  'Courier New',
  'Arial',
  'Georgia',
  'Comic Sans MS',
  'Consolas',
];

/// Dash pattern for rubber band selection rectangles.
const rubberBandDash = [4.0, 4.0];

/// Named draw styles pairing a label with a dash pattern.
/// A `null` pattern means solid, an empty list means invisible.
const drawStyles = [
  (name: 'Solid', pattern: null),
  (name: 'Dash', pattern: DashPattern.dash),
  (name: 'Dot', pattern: DashPattern.dot),
  (name: 'Dash-Dot', pattern: DashPattern.dashDot),
  (name: 'Dash-Dot-Dot', pattern: DashPattern.dashDotDot),
  (name: 'Invisible', pattern: <double>[]),
];

/// Playback mode for frame-based animation demos.
enum PlaybackMode {
  oneTime('One time'),
  reversing('Reversing'),
  looping('Looping');

  const PlaybackMode(this.label);

  /// Human-readable label for display in radio groups.
  final String label;
}

/// Standard color choices for demo control panels.
final colorChoices = [
  (name: 'Black', value: const Color(0xFF000000)),
  (name: 'Red', value: const Color(0xFFF44336)),
  (name: 'Green', value: const Color(0xFF4CAF50)),
  (name: 'Blue', value: const Color(0xFF2196F3)),
  (name: 'White', value: const Color(0xFFFFFFFF)),
];

/// VB6 QBColor palette (0-15), excluding index 7 (light gray) to ensure
/// visibility against white backgrounds. Used by bounce demos.
const qbColors = [
  Color(0xFF000000), // 0 - black
  Color(0xFF000080), // 1 - dark blue
  Color(0xFF008000), // 2 - dark green
  Color(0xFF008080), // 3 - dark cyan
  Color(0xFF800000), // 4 - dark red
  Color(0xFF800080), // 5 - dark magenta
  Color(0xFF808000), // 6 - dark yellow
  // index 7 skipped (light gray)
  Color(0xFF808080), // 8 - dark gray
  Color(0xFF0000FF), // 9 - blue
  Color(0xFF00FF00), // 10 - green
  Color(0xFF00FFFF), // 11 - cyan
  Color(0xFFFF0000), // 12 - red
  Color(0xFFFF00FF), // 13 - magenta
  Color(0xFFFFFF00), // 14 - yellow
  Color(0xFFFFFFFF), // 15 - white
];
