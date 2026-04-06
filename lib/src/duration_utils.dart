/// Extensions on [Duration] and [Iterable<Duration>] for timing utilities.
///
/// Includes duration arithmetic, human-readable formatting, and aggregate
/// operations (min, max, sum, range).
library;

/// Extensions on [Duration] for arithmetic and formatting.
extension DurationExtensions on Duration {
  /// The ratio of this duration to [other] as a double.
  ///
  /// ```dart
  /// const Duration(seconds: 3) / const Duration(seconds: 2)  // 1.5
  /// ```
  double operator /(Duration other) =>
      inMilliseconds / other.inMilliseconds.toDouble();

  /// This duration in seconds as a double (millisecond precision).
  double get inDoubleSeconds => inMilliseconds.toDouble() / 1000;

  /// Formats this duration as a human-readable string.
  ///
  /// Examples: `"5 min 30 sec"`, `"2 days 3 hours"`, `"1:05 min"`.
  String humanize() {
    String result = switch (inDays) {
      0 => '',
      1 => '1 day',
      _ => '$inDays days',
    };

    final hours = inHours.remainder(24);
    final minutes = inMinutes.remainder(60);
    final seconds = inSeconds.remainder(60);
    final strSeconds = seconds.toString().padLeft(2, '0');

    result += switch (hours) {
      0 => '',
      1 => ' 1 hour',
      _ => ' $hours hours',
    };

    if (result == '' && minutes > 0) {
      return seconds == 0 ? '$minutes min' : '$minutes:$strSeconds min';
    }

    if (minutes > 0) result += ' $minutes min';
    if (seconds > 0) result += ' $seconds sec';

    final trimmed = result.trim();
    return trimmed.isEmpty ? '0 sec' : trimmed;
  }
}

/// Aggregate operations on iterables of [Duration].
extension DurationIterableExtensions on Iterable<Duration> {
  /// The shortest duration in this iterable.
  ///
  /// Throws [StateError] if the iterable is empty.
  Duration get min => fold(first, minDuration);

  /// The longest duration in this iterable.
  ///
  /// Throws [StateError] if the iterable is empty.
  Duration get max => fold(first, maxDuration);

  /// The difference between the longest and shortest durations.
  ///
  /// Throws [StateError] if the iterable is empty.
  Duration get range => max - min;

  /// The sum of all durations.
  ///
  /// Returns [Duration.zero] for an empty iterable.
  Duration get sum => fold(Duration.zero, (p, d) => p + d);
}

/// Returns the shorter of [l] and [r].
Duration minDuration(Duration l, Duration r) => (l.compareTo(r) <= 0) ? l : r;

/// Returns the longer of [l] and [r].
Duration maxDuration(Duration l, Duration r) => (0 <= l.compareTo(r)) ? l : r;
