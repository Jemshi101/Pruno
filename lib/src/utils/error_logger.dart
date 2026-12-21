import 'package:flutter/foundation.dart';
import 'package:pruno/config.dart';
import 'package:pruno/src/core/app.dart';
import 'package:pruno/src/data/core/repository_provider.dart';
import 'package:pruno/src/presentation/widgets/dialog/app_dialog.dart';

/// Records errors in the activity log (Pruno has no crash reporting
/// service). In non-production builds a fatal error is also shown.
class ErrorLogger {
  static ErrorLogger? _instance;

  factory ErrorLogger() {
    return _instance ??= ErrorLogger._();
  }

  ///Should Only Be Used for writing Unit Test Cases
  ///[instance] needs to be a mocked instance of ErrorLogger
  @visibleForTesting
  factory ErrorLogger.fromMock(ErrorLogger instance) {
    return _instance = instance;
  }

  ErrorLogger._();

  void recordError({
    dynamic exception,
    StackTrace? stackTrace,
    bool fatal = false,
  }) {
    final context = navigatorKey.currentContext;
    if (fatal && Config.appFlavor is! Production && context != null) {
      openAppDialog(
        context,
        title: exception.toString(),
        content: stackTrace.toString(),
      ).then((_) => _logError(exception, stackTrace));
    } else {
      _logError(exception, stackTrace);
    }
  }

  void _logError(dynamic exception, StackTrace? stackTrace) {
    if (exception is StateError &&
        exception.message.contains(
          'Cannot add new events after calling close',
        )) {
      return;
    }
    debugPrint('$exception\n$stackTrace');
    provideActivityLogRepository().add('Error: $exception');
  }
}
