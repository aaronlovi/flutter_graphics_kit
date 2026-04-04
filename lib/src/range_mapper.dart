/// Maps values from one numeric range to another via linear interpolation.
///
/// Flipping is supported naturally — if [outputMin] > [outputMax], the
/// mapping reverses direction. This is useful for screen coordinates where
/// pixel Y increases downward but data Y increases upward.
///
/// ```dart
/// final yMapper = RangeMapper(
///   inputMin: -10, inputMax: 110,
///   outputMin: size.height, outputMax: 0,
/// );
/// final pixelY = yMapper.map(dataValue);
/// ```
class RangeMapper {
  /// The lower bound of the input range.
  final double inputMin;

  /// The upper bound of the input range.
  final double inputMax;

  /// The lower bound of the output range.
  final double outputMin;

  /// The upper bound of the output range.
  final double outputMax;

  /// Creates a mapper from the input range [[inputMin], [inputMax]] to the
  /// output range [[outputMin], [outputMax]].
  ///
  /// Throws [ArgumentError] if either range has zero width.
  RangeMapper({
    required this.inputMin,
    required this.inputMax,
    required this.outputMin,
    required this.outputMax,
  }) {
    if (inputMin == inputMax) {
      throw ArgumentError('inputMin and inputMax must not be equal');
    }
    if (outputMin == outputMax) {
      throw ArgumentError('outputMin and outputMax must not be equal');
    }
  }

  double get _inputRange => inputMax - inputMin;
  double get _outputRange => outputMax - outputMin;

  /// Maps [value] from the input range to the output range.
  double map(double value) =>
      outputMin + (value - inputMin) / _inputRange * _outputRange;

  /// Maps [value] from the output range back to the input range.
  double invert(double value) =>
      inputMin + (value - outputMin) / _outputRange * _inputRange;
}
