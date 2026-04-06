import 'package:flutter/foundation.dart';

/// A generic result type representing either a successful value or an error.
///
/// Use [Result.success] to wrap a return value, and [Result.failure] to
/// wrap an error message. Check [isSuccess] before accessing [value] or
/// [error].
///
/// ```dart
/// Result<int> divide(int a, int b) {
///   if (b == 0) return Result.failure('division by zero');
///   return Result.success(a ~/ b);
/// }
///
/// final r = divide(10, 3);
/// if (r.isSuccess) print(r.value); // 3
/// ```
@immutable
final class Result<T> {
  /// Whether the operation succeeded.
  final bool isSuccess;

  /// The error message. Empty when [isSuccess] is true.
  final String error;

  /// The result value. Null when [isSuccess] is false.
  final T? value;

  /// Creates a successful result wrapping [value].
  const Result.success(this.value)
      : isSuccess = true,
        error = '';

  /// Creates a failed result with an [error] message.
  const Result.failure(this.error)
      : isSuccess = false,
        value = null;

  /// Whether the operation failed.
  bool get isFailure => !isSuccess;

  @override
  String toString() =>
      isSuccess ? 'Result.success($value)' : 'Result.failure("$error")';
}
