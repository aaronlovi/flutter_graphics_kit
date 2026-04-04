import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  group('polynomialLeastSquares — degree 1 (linear)', () {
    test('fits y = 2x + 1 exactly', () {
      final fit = polynomialLeastSquares(
        xs: [0, 1, 2, 3, 4],
        ys: [1, 3, 5, 7, 9],
        degree: 1,
      );
      expect(fit, isNotNull);
      expect(fit!.coefficients[0], closeTo(1, 1e-10)); // intercept
      expect(fit.coefficients[1], closeTo(2, 1e-10)); // slope
    });

    test('fits horizontal line y = 5', () {
      final fit = polynomialLeastSquares(
        xs: [0, 1, 2, 3],
        ys: [5, 5, 5, 5],
        degree: 1,
      );
      expect(fit, isNotNull);
      expect(fit!.coefficients[0], closeTo(5, 1e-10));
      expect(fit.coefficients[1], closeTo(0, 1e-10));
    });

    test('fits negative slope y = -3x + 7', () {
      final fit = polynomialLeastSquares(
        xs: [0, 1, 2, 3, 4],
        ys: [7, 4, 1, -2, -5],
        degree: 1,
      );
      expect(fit, isNotNull);
      expect(fit!.coefficients[0], closeTo(7, 1e-10));
      expect(fit.coefficients[1], closeTo(-3, 1e-10));
    });
  });

  group('polynomialLeastSquares — degree 2 (quadratic)', () {
    test('fits y = x^2 exactly with 3 points', () {
      final fit = polynomialLeastSquares(
        xs: [0, 1, 2],
        ys: [0, 1, 4],
        degree: 2,
      );
      expect(fit, isNotNull);
      expect(fit!.coefficients[0], closeTo(0, 1e-10)); // constant
      expect(fit.coefficients[1], closeTo(0, 1e-10)); // linear
      expect(fit.coefficients[2], closeTo(1, 1e-10)); // quadratic
    });

    test('fits y = x^2 exactly with many points', () {
      final xs = [for (var x = -3; x <= 3; x++) x.toDouble()];
      final ys = [for (final x in xs) x * x];
      final fit = polynomialLeastSquares(xs: xs, ys: ys, degree: 2);
      expect(fit, isNotNull);
      expect(fit!.coefficients[0], closeTo(0, 1e-10));
      expect(fit.coefficients[1], closeTo(0, 1e-10));
      expect(fit.coefficients[2], closeTo(1, 1e-10));
    });

    test('fits y = 2x^2 - 3x + 1', () {
      final xs = [for (var x = 0; x <= 5; x++) x.toDouble()];
      final ys = [for (final x in xs) 2 * x * x - 3 * x + 1];
      final fit = polynomialLeastSquares(xs: xs, ys: ys, degree: 2);
      expect(fit, isNotNull);
      expect(fit!.coefficients[0], closeTo(1, 1e-8));   // constant
      expect(fit.coefficients[1], closeTo(-3, 1e-8));    // linear
      expect(fit.coefficients[2], closeTo(2, 1e-8));     // quadratic
    });
  });

  group('polynomialLeastSquares — degree 0 (constant)', () {
    test('returns average of y values', () {
      final fit = polynomialLeastSquares(
        xs: [1, 2, 3, 4, 5],
        ys: [10, 20, 30, 40, 50],
        degree: 0,
      );
      expect(fit, isNotNull);
      expect(fit!.coefficients.length, 1);
      expect(fit.coefficients[0], closeTo(30, 1e-10));
    });

    test('returns constant for uniform data', () {
      final fit = polynomialLeastSquares(
        xs: [0, 1, 2],
        ys: [7, 7, 7],
        degree: 0,
      );
      expect(fit, isNotNull);
      expect(fit!.coefficients[0], closeTo(7, 1e-10));
    });
  });

  group('polynomialLeastSquares — perfect fit', () {
    test('n points with degree n-1 passes through all points', () {
      // 4 points, degree 3 → cubic passes through all 4
      final xs = [1.0, 2.0, 3.0, 4.0];
      final ys = [2.0, -1.0, 5.0, 3.0];
      final fit = polynomialLeastSquares(xs: xs, ys: ys, degree: 3);
      expect(fit, isNotNull);
      for (var i = 0; i < xs.length; i++) {
        expect(
          fit!.evaluate(xs[i]),
          closeTo(ys[i], 1e-6),
          reason: 'f(${xs[i]}) should equal ${ys[i]}',
        );
      }
    });

    test('2 points with degree 1 passes through both', () {
      final xs = [0.0, 5.0];
      final ys = [3.0, 13.0];
      final fit = polynomialLeastSquares(xs: xs, ys: ys, degree: 1);
      expect(fit, isNotNull);
      expect(fit!.evaluate(0), closeTo(3, 1e-10));
      expect(fit.evaluate(5), closeTo(13, 1e-10));
    });
  });

  group('PolynomialFit.evaluate', () {
    test('evaluates constant polynomial', () {
      final fit = PolynomialFit([42]);
      expect(fit.evaluate(0), closeTo(42, 1e-10));
      expect(fit.evaluate(100), closeTo(42, 1e-10));
      expect(fit.evaluate(-5), closeTo(42, 1e-10));
    });

    test('evaluates linear polynomial 3 + 2x', () {
      final fit = PolynomialFit([3, 2]);
      expect(fit.evaluate(0), closeTo(3, 1e-10));
      expect(fit.evaluate(1), closeTo(5, 1e-10));
      expect(fit.evaluate(-1), closeTo(1, 1e-10));
      expect(fit.evaluate(10), closeTo(23, 1e-10));
    });

    test('evaluates quadratic 1 - 2x + 3x^2', () {
      final fit = PolynomialFit([1, -2, 3]);
      // f(0) = 1, f(1) = 1-2+3 = 2, f(2) = 1-4+12 = 9
      expect(fit.evaluate(0), closeTo(1, 1e-10));
      expect(fit.evaluate(1), closeTo(2, 1e-10));
      expect(fit.evaluate(2), closeTo(9, 1e-10));
    });

    for (final (desc, x, expected) in [
      ('f(0) = 5', 0.0, 5.0),
      ('f(1) = 5 + 3 + 1 = 9', 1.0, 9.0),
      ('f(-1) = 5 - 3 + 1 = 3', -1.0, 3.0),
      ('f(2) = 5 + 6 + 4 = 15', 2.0, 15.0),
    ]) {
      test('data-driven evaluate 5 + 3x + x^2: $desc', () {
        final fit = PolynomialFit([5, 3, 1]);
        expect(fit.evaluate(x), closeTo(expected, 1e-10));
      });
    }
  });

  group('PolynomialFit.degree', () {
    for (final (desc, coeffs, expectedDegree) in [
      ('constant (degree 0)', [1.0], 0),
      ('linear (degree 1)', [1.0, 2.0], 1),
      ('quadratic (degree 2)', [1.0, 2.0, 3.0], 2),
      ('cubic (degree 3)', [1.0, 2.0, 3.0, 4.0], 3),
    ]) {
      test(desc, () {
        final fit = PolynomialFit(coeffs);
        expect(fit.degree, expectedDegree);
      });
    }
  });

  group('polynomialLeastSquares — singular system', () {
    test('duplicate x values with high degree returns null', () {
      // All x values are the same → singular normal equations for degree >= 1
      final fit = polynomialLeastSquares(
        xs: [1, 1, 1, 1, 1],
        ys: [1, 2, 3, 4, 5],
        degree: 2,
      );
      expect(fit, isNull);
    });

    test('two distinct x values with degree 2 returns null', () {
      // Only 2 distinct x-values but degree 2 needs 3 → singular
      final fit = polynomialLeastSquares(
        xs: [1, 1, 2, 2, 1],
        ys: [1, 2, 3, 4, 5],
        degree: 2,
      );
      expect(fit, isNull);
    });
  });

  group('polynomialLeastSquares — noisy data', () {
    test('noisy quadratic data produces reasonable fit', () {
      // y = x^2 with small noise
      final xs = [0.0, 1.0, 2.0, 3.0, 4.0, 5.0];
      final ys = [0.1, 0.9, 4.2, 8.8, 16.1, 25.2];
      final fit = polynomialLeastSquares(xs: xs, ys: ys, degree: 2);
      expect(fit, isNotNull);
      expect(fit!.coefficients[2], closeTo(1, 0.2));
    });
  });
}
