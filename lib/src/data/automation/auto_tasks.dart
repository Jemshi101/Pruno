import 'package:pruno/src/data/cleanup/cleaner.dart';
import 'package:pruno/src/data/cleanup/scanner.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';
import 'package:pruno/src/utils/extensions.dart';

/// The unattended jobs started by the OS scheduler: a cautious cleanup and
/// the low-space check.
class AutoTasks {
  AutoTasks({required this.platform, required this.store, required this.log});

  final PlatformService platform;
  final SettingsStore store;
  final void Function(String) log;

  /// Rules allowed to run unattended: folder cleanups and unused versions
  /// marked [autoClean], developer caches only when the user opted in,
  /// never commands, the Recycle Bin, or project build folders (those need
  /// a person to decide).
  static List<CleanupRule> eligibleRules(
    List<CleanupRule> rules,
    AutomationSettings settings, {
    required bool elevated,
  }) => [
    for (final r in rules)
      if ((r.type == RuleType.folderContents ||
              r.type == RuleType.unusedVersions) &&
          r.scope == RuleScope.system &&
          r.autoClean &&
          (r.risk == Risk.safe || settings.includeDevCaches) &&
          (!r.requiresAdmin || elevated))
        r,
  ];

  Future<CleanReport> runAutoClean(List<CleanupRule> allRules) async {
    final settings = await store.automation();
    final elevated = await platform.isElevated();
    final drives = await platform.listDrives();
    final rules = eligibleRules(allRules, settings, elevated: elevated);
    log(
      'Scheduled cleanup started (${rules.length} rules${elevated ? ', as administrator' : ''})',
    );

    final results = await Scanner(platform).scan(
      rules: rules,
      allDrives: drives,
      selectedRoots: {
        for (final d in drives)
          if (d.isSystem) d.root,
      },
      elevated: elevated,
      projectFolders: await store.projectFolders(),
    );
    for (final r in results) {
      r.selected = r.canClean;
    }
    final report = await Cleaner(platform)
        .clean(results: results, drives: drives, dryRun: false, log: log);
    log('Scheduled cleanup freed ${formatBytes(report.freedBytes)}');
    return report;
  }

  /// Returns a message to show when the system drive is low on space, at
  /// most once every 12 hours; otherwise null.
  Future<String?> checkSpace({DateTime? now}) async {
    final settings = await store.automation();
    if (!settings.lowSpaceAlert) return null;
    final drives = await platform.listDrives();
    final system = drives.where((d) => d.isSystem).firstOrNull;
    if (system == null) return null;
    if (system.freeBytes >= settings.thresholdGb * (1 << 30)) return null;

    final time = now ?? DateTime.now();
    final last = await store.lastLowSpaceAlert();
    if (last != null && time.difference(last) < const Duration(hours: 12)) {
      return null;
    }
    await store.setLastLowSpaceAlert(time);
    final message =
        '${system.label} has only ${formatBytes(system.freeBytes)} free. Open Pruno to clean up.';
    log('Low space alert: $message');
    return message;
  }
}
