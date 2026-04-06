/// Extensions on [double] and [int] for common numeric operations in
/// graphics and game code.
///
/// Includes fuzzy floating-point comparison, banker's rounding, and
/// bitwise flag helpers.
library;

/// Extensions on [double] for tolerance-based comparison and rounding.
extension DoubleNumericExtensions on double {
  /// Rounds towards zero: negative values round up, positive values round down.
  ///
  /// ```dart
  /// 2.7.roundToZero()   // 2
  /// -2.7.roundToZero()  // -2
  /// ```
  int roundToZero() => isNegative ? ceil() : floor();

  /// Whether this value equals [other] within [tolerance].
  ///
  /// Throws [ArgumentError] if [tolerance] is negative, NaN, or infinite.
  ///
  /// ```dart
  /// 1.0000001.equalsWithinTolerance(1.0)  // true (default tolerance 1e-6)
  /// 1.01.equalsWithinTolerance(1.0)        // false
  /// ```
  bool equalsWithinTolerance(
    double other, {
    double tolerance = 0.000001,
  }) {
    _validateTolerance(tolerance);
    return (this - other).abs() <= tolerance;
  }

  /// Banker's rounding (round half to even).
  ///
  /// When a value is exactly halfway between two integers, it rounds to
  /// the nearest **even** integer. This reduces cumulative rounding bias
  /// in financial and statistical calculations.
  ///
  /// Throws [ArgumentError] if [tolerance] is negative, NaN, or infinite.
  ///
  /// ```dart
  /// 2.5.bankersRound()  // 2 (rounds to even)
  /// 3.5.bankersRound()  // 4 (rounds to even)
  /// 2.6.bankersRound()  // 3
  /// ```
  int bankersRound({double tolerance = 0.000001}) {
    _validateTolerance(tolerance);
    if (isNaN) return 0;
    if (isInfinite) {
      throw ArgumentError.value(this, 'value', 'must be finite');
    }
    if (isNegative) return -(-this).bankersRound(tolerance: tolerance);

    final ipart = toInt();
    if (equalsWithinTolerance(ipart + 0.5, tolerance: tolerance)) {
      return ipart.isEven ? ipart : ipart + 1;
    }

    return round();
  }
}

/// Extensions on [int] for bitwise flag operations.
extension IntBitExtensions on int {
  /// Whether bit at position [nBit] (0-indexed from LSB) is set.
  ///
  /// ```dart
  /// 0x05.hasBit(0)  // true  (bit 0 is set)
  /// 0x05.hasBit(1)  // false (bit 1 is not set)
  /// 0x05.hasBit(2)  // true  (bit 2 is set)
  /// ```
  bool hasBit(int nBit) => hasBits(1 << nBit);

  /// Whether all bits in [mask] are set in this value.
  ///
  /// ```dart
  /// 0x0F.hasBits(0x03)  // true  (bits 0 and 1 are set)
  /// 0x05.hasBits(0x03)  // false (bit 1 is not set)
  /// ```
  bool hasBits(int mask) => (this & mask) == mask;
}

void _validateTolerance(double tolerance) {
  if (tolerance < 0 || !tolerance.isFinite) {
    throw ArgumentError.value(
      tolerance,
      'tolerance',
      'must be non-negative and finite',
    );
  }
}
