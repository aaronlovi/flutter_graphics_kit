import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  group('bezierPoint/bezierCurve invalid inputs', () {
    final validPts = [const Offset(0, 0), const Offset(10, 10)];

    test('bezierPoint rejects too few control points', () {
      expect(() => bezierPoint(<Offset>[], 0.5), throwsArgumentError);
      expect(
        () => bezierPoint([const Offset(0, 0)], 0.5),
        throwsArgumentError,
      );
    });

    test('bezierPoint rejects non-finite control points', () {
      expect(
        () => bezierPoint(
          [const Offset(double.nan, 0), const Offset(1, 1)],
          0.5,
        ),
        throwsArgumentError,
      );
      expect(
        () => bezierPoint(
          [const Offset(0, 0), const Offset(double.infinity, 1)],
          0.5,
        ),
        throwsArgumentError,
      );
    });

    for (final t in [double.nan, double.infinity, double.negativeInfinity]) {
      test('bezierPoint rejects non-finite t=$t', () {
        expect(() => bezierPoint(validPts, t), throwsArgumentError);
      });
    }

    test('bezierCurve rejects too few control points', () {
      expect(() => bezierCurve(<Offset>[], 0.5), throwsArgumentError);
      expect(
        () => bezierCurve([const Offset(0, 0)], 0.5),
        throwsArgumentError,
      );
    });

    for (final dt in [0.0, -1.0, double.nan, double.infinity, double.negativeInfinity]) {
      test('bezierCurve rejects invalid dt=$dt', () {
        expect(() => bezierCurve(validPts, dt), throwsArgumentError);
      });
    }
  });

  group('clampedBsplinePoint/clampedBsplineCurve invalid inputs', () {
    final validPts = [const Offset(0, 0), const Offset(10, 10)];

    test('clampedBsplinePoint rejects invalid control point counts', () {
      expect(() => clampedBsplinePoint(<Offset>[], 2, 0), throwsArgumentError);
      expect(
        () => clampedBsplinePoint([const Offset(0, 0)], 2, 0),
        throwsArgumentError,
      );
    });

    test('clampedBsplinePoint rejects non-finite control points', () {
      expect(
        () => clampedBsplinePoint(
          [const Offset(double.nan, 0), const Offset(1, 1)],
          2,
          0,
        ),
        throwsArgumentError,
      );
      expect(
        () => clampedBsplinePoint(
          [const Offset(0, 0), const Offset(double.infinity, 1)],
          2,
          0,
        ),
        throwsArgumentError,
      );
    });

    test('clampedBsplinePoint rejects invalid order', () {
      expect(() => clampedBsplinePoint(validPts, 1, 0), throwsArgumentError);
      expect(() => clampedBsplinePoint(validPts, 3, 0), throwsArgumentError);
    });

    for (final t in [double.nan, double.infinity, double.negativeInfinity]) {
      test('clampedBsplinePoint rejects non-finite t=$t', () {
        expect(() => clampedBsplinePoint(validPts, 2, t), throwsArgumentError);
      });
    }

    test('clampedBsplinePoint rejects out-of-range t', () {
      expect(() => clampedBsplinePoint(validPts, 2, -0.1), throwsArgumentError);
      expect(() => clampedBsplinePoint(validPts, 2, 1.1), throwsArgumentError);
    });

    test('clampedBsplineCurve rejects invalid control point counts', () {
      expect(() => clampedBsplineCurve(<Offset>[], 2, 0.5), throwsArgumentError);
      expect(
        () => clampedBsplineCurve([const Offset(0, 0)], 2, 0.5),
        throwsArgumentError,
      );
    });

    test('clampedBsplineCurve rejects invalid order', () {
      expect(() => clampedBsplineCurve(validPts, 1, 0.5), throwsArgumentError);
      expect(() => clampedBsplineCurve(validPts, 3, 0.5), throwsArgumentError);
    });

    for (final dt in [0.0, -1.0, double.nan, double.infinity, double.negativeInfinity]) {
      test('clampedBsplineCurve rejects invalid dt=$dt', () {
        expect(() => clampedBsplineCurve(validPts, 2, dt), throwsArgumentError);
      });
    }
  });

  group('bsplinePoint invalid inputs', () {
    final validPts = [const Offset(0, 0), const Offset(10, 10)];

    test('rejects non-finite control points', () {
      expect(
        () => bsplinePoint(
          [const Offset(double.nan, 0), const Offset(1, 1)],
          2,
          0,
        ),
        throwsArgumentError,
      );
      expect(
        () => bsplinePoint(
          [const Offset(0, 0), const Offset(double.infinity, 1)],
          2,
          0,
        ),
        throwsArgumentError,
      );
    });

    test('rejects out-of-range t', () {
      expect(() => bsplinePoint(validPts, 2, -0.1), throwsArgumentError);
      expect(() => bsplinePoint(validPts, 2, 2.1), throwsArgumentError);
    });
  });
}
