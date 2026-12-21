import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/data/core/repository_provider.dart';
import 'package:pruno/src/utils/guard.dart';

const kAutoCleanArg = '--auto-clean';
const kCheckSpaceArg = '--check-space';

/// Whether the OS scheduler started Pruno to run a job without a window.
bool isHeadless(List<String> args) =>
    args.contains(kAutoCleanArg) || args.contains(kCheckSpaceArg);

/// Runs a scheduled job without opening a window. On Windows the window
/// only appears after the first frame, and none is ever drawn here.
Future<void> runHeadless(List<String> args) async {
  await S.load(const Locale('en'));
  final log = provideActivityLogRepository();
  final cleanup = provideCleanupRepository();
  await Guard.runAsync(
    () async {
      await provideSettingsRepository().exclusions();
      if (args.contains(kAutoCleanArg)) await cleanup.runAutoClean();
      final message = await cleanup.checkSpace();
      if (message != null) await _notify(message);
    },
    canSkipErrorLog: true,
    onError: (e, _) => log.add('Scheduled task failed: $e'),
  );
  await log.flush();
}

/// Shows a desktop notification; clicking it opens Pruno. The process stays
/// alive for a minute so the click can be handled.
Future<void> _notify(String message) async {
  await localNotifier.setup(
    appName: S.current.labelAppName,
  );
  final done = Completer<void>();
  final notification =
      LocalNotification(title: S.current.titleLowDiskSpace, body: message)
        ..onClick = () async {
          await Process.start(
            Platform.resolvedExecutable,
            const [],
            mode: ProcessStartMode.detached,
          );
          if (!done.isCompleted) done.complete();
        }
        ..onClose = (_) {
          if (!done.isCompleted) done.complete();
        };
  await notification.show();
  await done.future.timeout(const Duration(seconds: 60), onTimeout: () {});
}
