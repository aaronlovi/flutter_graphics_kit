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

/// Standard color choices for demo control panels.
final colorChoices = [
  (name: 'Black', value: const Color(0xFF000000)),
  (name: 'Red', value: const Color(0xFFF44336)),
  (name: 'Green', value: const Color(0xFF4CAF50)),
  (name: 'Blue', value: const Color(0xFF2196F3)),
  (name: 'White', value: const Color(0xFFFFFFFF)),
];
