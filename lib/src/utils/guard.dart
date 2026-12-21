import 'package:flutter/foundation.dart';
import 'package:pruno/src/utils/error_logger.dart';

class Guard {
  Guard._();

  static T withDefault<T>(
    T Function() fun, {
    required T defaultValue,
    Function(Object, StackTrace)? onError,
    bool canSkipErrorLog = false,
    String? prefix,
  }) {
    try {
      return fun();
    } catch (e, s) {
      _handle(e, s, onError, canSkipErrorLog, prefix);
    }
    return defaultValue;
  }

  static Future<T> withDefaultAsync<T>(
    Future<T> Function() fun, {
    required T defaultValue,
    Function(Object, StackTrace)? onError,
    bool canSkipErrorLog = false,
    String? prefix,
  }) async {
    try {
      return await fun();
    } catch (e, s) {
      _handle(e, s, onError, canSkipErrorLog, prefix);
    }
    return defaultValue;
  }

  static Future<T?> asNullableAsync<T>(
    Future<T?> Function() fun, {
    Function(Object, StackTrace)? onError,
    bool canSkipErrorLog = false,
    String? prefix,
  }) async {
    try {
      return await fun();
    } catch (e, s) {
      _handle(e, s, onError, canSkipErrorLog, prefix);
    }
    return null;
  }

  static Future<void> runAsync(
    Future<void> Function() fun, {
    Function(Object, StackTrace)? onError,
    bool canSkipErrorLog = false,
    String? prefix,
  }) async {
    try {
      await fun();
    } catch (e, s) {
      _handle(e, s, onError, canSkipErrorLog, prefix);
    }
  }

  static void _handle(
    Object e,
    StackTrace s,
    Function(Object, StackTrace)? onError,
    bool canSkipErrorLog,
    String? prefix,
  ) {
    debugPrint(prefix != null ? "$prefix: $e" : e.toString());
    if (!canSkipErrorLog) {
      ErrorLogger().recordError(exception: e, stackTrace: s);
    }
    onError?.call(e, s);
  }
}
