import 'dart:ui';

/// Predefined dash/gap patterns matching common line styles.
///
/// Use with [DashPathExtension.dashed]:
/// ```dart
/// final dashedPath = path.dashed(DashPattern.dashDot);
/// ```
abstract final class DashPattern {
  /// Short dashes: ── ── ──
  static const dash = [12.0, 6.0];

  /// Dots: · · · ·
  static const dot = [3.0, 4.0];

  /// Alternating dash and dot: ── · ── ·
  static const dashDot = [12.0, 4.0, 3.0, 4.0];

  /// Dash followed by two dots: ── · · ── · ·
  static const dashDotDot = [12.0, 4.0, 3.0, 4.0, 3.0, 4.0];
}

/// Extension on [Path] for creating dashed versions of paths.
extension DashPathExtension on Path {
  /// Returns a new [Path] that is a dashed version of this path.
  ///
  /// [pattern] is a list of alternating dash and gap lengths. For example,
  /// `[12, 6]` draws 12px dashes with 6px gaps, and `[12, 4, 3, 4]` draws
  /// a dash-dot pattern. Use [DashPattern] constants for common styles:
  ///
  /// ```dart
  /// path.dashed(DashPattern.dash)
  /// path.dashed(DashPattern.dot)
  /// path.dashed(DashPattern.dashDot)
  /// path.dashed([20, 5, 3, 5])  // custom pattern
  /// ```
  ///
  /// Throws [ArgumentError] if [pattern] is empty or contains non-positive
  /// values.
  Path dashed(List<double> pattern) {
    if (pattern.isEmpty) {
      throw ArgumentError('pattern must not be empty');
    }
    for (final value in pattern) {
      if (value <= 0) {
        throw ArgumentError(
          'pattern values must be positive, got $value',
        );
      }
    }

    final result = Path();
    for (final metric in computeMetrics()) {
      var distance = 0.0;
      var patternIndex = 0;
      var draw = true;

      while (distance < metric.length) {
        final segmentLength = pattern[patternIndex % pattern.length];
        final end = distance + segmentLength;
        final clampedEnd = end.clamp(0.0, metric.length);

        if (draw) {
          result.addPath(
            metric.extractPath(distance, clampedEnd),
            Offset.zero,
          );
        }

        distance = clampedEnd;
        patternIndex++;
        draw = !draw;
      }
    }
    return result;
  }
}
