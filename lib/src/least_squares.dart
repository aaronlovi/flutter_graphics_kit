import 'dart:math';

/// Result of a polynomial least-squares fit.
///
/// Contains the polynomial coefficients and provides evaluation.
/// The polynomial is: `coefficients[0] + coefficients[1]*x +
/// coefficients[2]*x^2 + ...`
class PolynomialFit {
  /// Coefficients in ascending power order: `[a0, a1, a2, ...]`
  /// represents `a0 + a1*x + a2*x^2 + ...`
  final List<double> coefficients;

  /// Creates a polynomial fit result from the given coefficients.
  const PolynomialFit(this.coefficients);

  /// The degree of the polynomial (number of coefficients minus one).
  int get degree => coefficients.length - 1;

  /// Evaluates the polynomial at the given [x] value.
  double evaluate(double x) {
    var result = 0.0;
    var xPower = 1.0;
    for (final coeff in coefficients) {
      result += xPower * coeff;
      xPower *= x;
    }
    return result;
  }
}

/// Fits a polynomial of the given [degree] to the data points ([xs], [ys])
/// using the least-squares method with Gaussian elimination.
///
/// Returns a [PolynomialFit] containing the coefficients, or `null` if the
/// system is singular (no unique solution exists).
///
/// The [degree] must be at least 0 and less than the number of points.
/// Both [xs] and [ys] must have the same length and contain at least one point.
///
/// Example:
/// ```dart
/// final fit = polynomialLeastSquares(
///   xs: [1, 2, 3, 4],
///   ys: [2.1, 3.9, 6.2, 7.8],
///   degree: 1,
/// );
/// if (fit != null) {
///   print('y = ${fit.coefficients[0]} + ${fit.coefficients[1]} * x');
///   print('f(2.5) = ${fit.evaluate(2.5)}');
/// }
/// ```
PolynomialFit? polynomialLeastSquares({
  required List<double> xs,
  required List<double> ys,
  required int degree,
}) {
  if (xs.length != ys.length) {
    throw ArgumentError('xs and ys must have the same length '
        '(got ${xs.length} and ${ys.length})');
  }
  if (xs.isEmpty) {
    throw ArgumentError('xs and ys must not be empty');
  }
  if (degree < 0) {
    throw ArgumentError('degree must be non-negative (got $degree)');
  }
  for (var i = 0; i < xs.length; i++) {
    if (!xs[i].isFinite) {
      throw ArgumentError('xs[$i] is not finite (${xs[i]})');
    }
    if (!ys[i].isFinite) {
      throw ArgumentError('ys[$i] is not finite (${ys[i]})');
    }
  }
  if (degree >= xs.length) {
    throw ArgumentError('degree ($degree) must be less than the number of '
        'points (${xs.length})');
  }

  final numPoints = xs.length;
  final numCoeffs = degree + 1;

  // Build the augmented matrix for the normal equations.
  // Each row r, column c: sum(x_i^(r+c)) for i in 0..numPoints-1
  // Last column (augmented): sum(y_i * x_i^r)
  final coeff = List.generate(
    numCoeffs,
    (_) => List.filled(numCoeffs + 1, 0.0),
  );

  for (var row = 0; row < numCoeffs; row++) {
    for (var col = 0; col < numCoeffs; col++) {
      var total = 0.0;
      for (var i = 0; i < numPoints; i++) {
        total += pow(xs[i], row + col);
      }
      coeff[row][col] = total;
    }

    // Constant term (right-hand side).
    var total = 0.0;
    for (var i = 0; i < numPoints; i++) {
      total += ys[i] * pow(xs[i], row);
    }
    coeff[row][numCoeffs] = total;
  }

  // Gaussian elimination with partial pivoting.
  if (!_gaussianEliminate(coeff)) return null;

  // Extract solution from the last column.
  final coefficients = List.generate(numCoeffs, (row) => coeff[row][numCoeffs]);
  return PolynomialFit(coefficients);
}

/// Performs Gaussian elimination with partial pivoting on the augmented matrix.
///
/// Returns `true` if the system has a unique solution, `false` if singular.
bool _gaussianEliminate(List<List<double>> coeff) {
  final maxRow = coeff.length - 1;
  final maxCol = coeff[0].length - 1;
  const pivotTolerance = 1e-10;

  for (var row = 0; row <= maxRow; row++) {
    // Find the best pivot row.
    var factor = coeff[row][row];
    if (factor.abs() < pivotTolerance) {
      for (var i = row + 1; i <= maxRow; i++) {
        if (coeff[i][row].abs() > pivotTolerance) {
          // Swap rows i and row.
          for (var j = 0; j <= maxCol; j++) {
            final tmp = coeff[row][j];
            coeff[row][j] = coeff[i][j];
            coeff[i][j] = tmp;
          }
          factor = coeff[row][row];
          break;
        }
      }

      if (factor.abs() < pivotTolerance) return false;
    }

    // Normalize this row.
    for (var i = 0; i <= maxCol; i++) {
      coeff[row][i] /= factor;
    }

    // Eliminate this column from all other rows.
    for (var i = 0; i <= maxRow; i++) {
      if (i == row) continue;
      final f = coeff[i][row];
      for (var j = 0; j <= maxCol; j++) {
        coeff[i][j] -= f * coeff[row][j];
      }
    }
  }

  return true;
}
