/// Utilities for using Dart enums as bitwise flags and for enum comparison.
///
/// Mix [FlagEnum] into an enum to assign each value a unique power-of-two
/// bitmask, then combine and test flags with [IntFlagExtensions] and
/// [FlagIterableExtensions].
///
/// ```dart
/// enum Permission with FlagEnum { read, write, execute }
///
/// final flags = [Permission.read, Permission.write].mask; // 0x03
/// print(flags.hasFlag(Permission.read));    // true
/// print(flags.hasFlag(Permission.execute)); // false
/// ```
library;

/// Mixin that gives each enum value a unique bitmask based on its index.
///
/// The mask for value at index `i` is `1 << i`, supporting up to 63 flags
/// on 64-bit platforms.
mixin FlagEnum on Enum {
  /// The bitmask for this enum value: `1 << index`.
  int get mask => 1 << index;
}

/// Comparison operators for enums based on their declaration order.
extension EnumComparisonExtensions on Enum {
  /// Whether this enum value comes before [other] in declaration order.
  bool operator <(Enum other) => index < other.index;

  /// Whether this enum value comes after [other] in declaration order.
  bool operator >(Enum other) => index > other.index;

  /// Whether this enum value comes before or equals [other].
  bool operator <=(Enum other) => index <= other.index;

  /// Whether this enum value comes at or after [other].
  bool operator >=(Enum other) => index >= other.index;
}

/// Bitwise flag testing on [int] values.
extension IntFlagExtensions on int {
  /// Whether the bit for [flag] is set in this value.
  bool hasFlag(FlagEnum flag) => (this & flag.mask) == flag.mask;

  /// Returns all [flags] whose bits are set in this value.
  Iterable<T> hasFlags<T extends FlagEnum>(Iterable<T> flags) =>
      flags.where(hasFlag);
}

/// Combines an iterable of [FlagEnum] values into a single bitmask.
extension FlagIterableExtensions<T extends FlagEnum> on Iterable<T> {
  /// The combined bitmask of all values (bitwise OR).
  int get mask => fold(0, (flags, value) => flags | value.mask);
}
