import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pruno/src/data/automation/auto_tasks.dart';
import 'package:pruno/src/data/cleanup/rule_loader.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

/// Runs a scheduled job without opening a window. On Windows the window
/// only appears after the first frame, and none is ever drawn here.
Future<void> runHeadless(List<String> args) async {
  final platform = createPlatformService();
  final store = SettingsStore();
  platform.userExclusions.addAll(await store.exclusions());
  final logFile = File(p.join((await getApplicationSupportDirectory()).path, 'logs', 'activity.log'));
  await logFile.parent.create(recursive: true);
  void log(String m) =>
      logFile.writeAsStringSync('${DateTime.now().toIso8601String()}  $m\n', mode: FileMode.append);

  final tasks = AutoTasks(platform: platform, store: store, log: log);
  try {
    if (args.contains('--auto-clean')) {
      final rules = parseRules(await rootBundle.loadString(platform.rulesAsset));
      await tasks.runAutoClean(rules);
    }
    if (args.contains('--check-space') || args.contains('--auto-clean')) {
      final message = await tasks.checkSpace();
      if (message != null) await _notify(message);
    }
  } catch (e) {
    log('Scheduled task failed: $e');
  }
}

/// Shows a desktop notification; clicking it opens Pruno. The process stays
/// alive for a minute so the click can be handled.
Future<void> _notify(String message) async {
  await localNotifier.setup(appName: 'Pruno');
  final done = Completer<void>();
  final notification = LocalNotification(title: 'Low disk space', body: message)
    ..onClick = () async {
      await Process.start(Platform.resolvedExecutable, const [], mode: ProcessStartMode.detached);
      if (!done.isCompleted) done.complete();
    }
    ..onClose = (_) {
      if (!done.isCompleted) done.complete();
    };
  await notification.show();
  await done.future.timeout(const Duration(seconds: 60), onTimeout: () {});
}
