import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/data/automation/auto_tasks.dart';
import 'package:pruno/src/data/cleanup/cleaner.dart';
import 'package:pruno/src/data/cleanup/rule_loader.dart';
import 'package:pruno/src/data/cleanup/scanner.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';
import 'package:pruno/src/utils/extensions.dart';

class CleanupRepository {
  CleanupRepository({
    required this.platformService,
    required this.settingsStore,
    required this.activityLog,
    this.rulesOverride,
  });

  final PlatformService platformService;
  final SettingsStore settingsStore;
  final ActivityLogRepository activityLog;

  /// Rules to use instead of the bundled ones (tests).
  final List<CleanupRule>? rulesOverride;
  List<CleanupRule>? _rules;

  Future<List<CleanupRule>> rules() async => _rules ??=
      rulesOverride ??
      parseRules(await rootBundle.loadString(platformService.rulesAsset));

  Future<List<RuleResult>> scan({
    required List<DriveInfo> drives,
    required Set<String> selectedRoots,
    required bool elevated,
    void Function(String message)? onProgress,
  }) async {
    activityLog.add('Scan started on ${selectedRoots.join(', ')}');
    try {
      final results = await Scanner(platformService).scan(
        rules: await rules(),
        allDrives: drives,
        selectedRoots: selectedRoots,
        elevated: elevated,
        projectFolders: await settingsStore.projectFolders(),
        onProgress: onProgress,
      );
      activityLog.add('Scan finished: ${results.length} items found');
      return results..sort((a, b) => b.totalBytes.compareTo(a.totalBytes));
    } catch (e) {
      activityLog.add('Scan failed: $e');
      rethrow;
    }
  }

  Future<CleanReport> clean({
    required List<RuleResult> results,
    required List<DriveInfo> drives,
    required bool dryRun,
    void Function(String message)? onProgress,
  }) async {
    activityLog.add(
      dryRun ? 'Dry run started (nothing will be deleted)' : 'Cleaning started',
    );
    try {
      return await Cleaner(platformService).clean(
        results: results,
        drives: drives,
        dryRun: dryRun,
        onProgress: onProgress,
        log: activityLog.add,
      );
    } catch (e) {
      activityLog.add('Cleaning failed: $e');
      rethrow;
    }
  }

  /// What is directly inside [path], counting only what [rule] would clean.
  Future<List<FolderEntry>> entriesOf(String path, CleanupRule rule) {
    final cutoff = cutoffFor(rule.olderThanDays);
    return Isolate.run(() => listEntries(path, cutoff: cutoff));
  }

  /// Deletes one [path] of [item] now (see [Cleaner.deleteOne]).
  Future<DeleteResult> deleteOne({
    required RuleResult result,
    required ScanItem item,
    required String path,
    required List<DriveInfo> drives,
  }) async {
    try {
      final r = await Cleaner(platformService).deleteOne(
        result: result,
        item: item,
        path: path,
        drives: drives,
      );
      activityLog.add(
        'Deleted $path (${result.rule.name}): ${formatBytes(r.freedBytes)} freed'
        '${r.failed > 0 ? ', ${r.failed} in use or locked' : ''}',
      );
      return r;
    } catch (e) {
      activityLog.add('Deleting $path failed: $e');
      rethrow;
    }
  }

  AutoTasks get _autoTasks => AutoTasks(
    platform: platformService,
    store: settingsStore,
    log: activityLog.add,
  );

  /// Runs exactly what the scheduled task runs.
  Future<CleanReport> runAutoClean() async =>
      await _autoTasks.runAutoClean(await rules());

  /// The low-space alert text, or null when no alert is due.
  Future<String?> checkSpace() => _autoTasks.checkSpace();
}
