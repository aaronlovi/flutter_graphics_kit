import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result', () {
    group('success', () {
      test('isSuccess is true', () {
        final r = Result.success(42);
        expect(r.isSuccess, isTrue);
        expect(r.isFailure, isFalse);
      });

      test('value holds the provided value', () {
        expect(Result.success(42).value, 42);
        expect(Result.success('hello').value, 'hello');
        expect(Result.success(null).value, isNull);
      });

      test('error is empty', () {
        expect(Result.success(42).error, '');
      });

      test('toString includes value', () {
        expect(Result.success(42).toString(), 'Result.success(42)');
      });
    });

    group('failure', () {
      test('isSuccess is false', () {
        final r = Result<int>.failure('oops');
        expect(r.isSuccess, isFalse);
        expect(r.isFailure, isTrue);
      });

      test('value is null', () {
        expect(Result<int>.failure('oops').value, isNull);
      });

      test('error holds the provided message', () {
        expect(Result<int>.failure('oops').error, 'oops');
        expect(Result<int>.failure('').error, '');
      });

      test('toString includes error', () {
        expect(
          Result<int>.failure('oops').toString(),
          'Result.failure("oops")',
        );
      });
    });

    test('generic type is preserved', () {
      final intResult = Result.success(1);
      final stringResult = Result.success('a');
      final listResult = Result.success([1, 2, 3]);

      expect(intResult.value, isA<int>());
      expect(stringResult.value, isA<String>());
      expect(listResult.value, isA<List<int>>());
    });
  });
}
