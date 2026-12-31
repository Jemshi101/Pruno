import 'dart:io';
import 'dart:isolate';

import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';

/// Runs the cleanups the user selected. With [dryRun] it only reports what
/// would be removed.
class Cleaner {
  Cleaner(this.platform);
  final PlatformService platform;

  Future<CleanReport> clean({
    required List<RuleResult> results,
    required List<DriveInfo> drives,
    required bool dryRun,
    void Function(String message)? onProgress,
    void Function(String message)? log,
  }) async {
    final protected = platform.protectedPaths(drives);
    final ci = platform.caseInsensitivePaths;
    final excluded = [...platform.userExclusions];
    final outcomes = <CleanOutcome>[];

    for (final r in results.where((r) => r.selected && r.canClean)) {
      final rule = r.rule;
      final items = r.items.where((i) => i.selected).toList();
      if (items.isEmpty) continue;
      onProgress?.call('${dryRun ? 'Previewing' : 'Cleaning'} ${rule.name}…');
      final outcome = CleanOutcome(
        ruleName: rule.name,
        driveRoot: r.driveRoot,
        dryRun: dryRun,
      );

      switch (rule.type) {
        case RuleType.folderContents:
        case RuleType.projectArtifacts:
        case RuleType.unusedVersions:
          final days = rule.olderThanDays;
          final contentsOnly = rule.type == RuleType.folderContents;
          final jobs = [
            for (final i in items)
              (i.path, i.allowedRoot ?? i.path, [...excluded, ...i.kept.keys]),
          ];
          final deleteResults = await Isolate.run(
            () => [
              for (final (path, root, skip) in jobs)
                if (contentsOnly)
                  deleteContents(
                    path,
                    cutoff: cutoffFor(days),
                    protectedPaths: protected,
                    caseInsensitive: ci,
                    dryRun: dryRun,
                    excludedPaths: skip,
                  )
                else
                  deleteTree(
                    path,
                    allowedRoot: root,
                    protectedPaths: protected,
                    caseInsensitive: ci,
                    dryRun: dryRun,
                    excludedPaths: skip,
                  ),
            ],
          );
          for (final d in deleteResults) {
            outcome.freedBytes += d.freedBytes;
            outcome.deletedCount += d.deleted;
            outcome.failedCount += d.failed;
            outcome.errors.addAll(d.errors);
          }

        case RuleType.recycleBin:
          final drive = drives.where((d) => d.root == r.driveRoot).firstOrNull;
          if (drive != null) {
            if (!dryRun) await platform.emptyRecycleBin(drive);
            outcome.freedBytes = r.totalBytes;
          }

        case RuleType.compactVhd:
          if (dryRun) {
            log?.call(
              'Would shut down WSL and compact ${items.length} disk(s)',
            );
            break;
          }
          log?.call('Shutting down WSL…');
          final prepError = await platform.prepareVirtualDiskCompaction();
          if (prepError != null) {
            outcome.failedCount = items.length;
            outcome.errors.add(prepError);
            break;
          }
          for (final item in items) {
            onProgress?.call('Compacting ${item.path}…');
            final before = File(item.path).lengthSync();
            final error = await platform.compactVirtualDisk(item.path);
            if (error != null) {
              outcome.failedCount++;
              outcome.errors.add('${item.path}: $error');
            } else {
              outcome.freedBytes += before - File(item.path).lengthSync();
              outcome.deletedCount++;
            }
          }

        case RuleType.command:
          final cmd = rule.command!;
          if (dryRun) {
            outcome.freedBytes = r.totalBytes;
            log?.call('Would run: $cmd');
          } else {
            log?.call('Running: $cmd');
            final p = await Process.run(cmd.exe, cmd.args, runInShell: true);
            final output = '${p.stdout}\n${p.stderr}'.trim();
            if (output.isNotEmpty) log?.call(_tail(output));
            if (p.exitCode == 0) {
              outcome.freedBytes = r.totalBytes;
            } else {
              outcome.failedCount = 1;
              outcome.errors.add('$cmd exited with code ${p.exitCode}');
            }
          }
      }

      outcomes.add(outcome);
      log?.call(_summary(outcome));
      for (final e in outcome.errors.take(5)) {
        log?.call('  skipped: $e');
      }
    }
    return CleanReport(outcomes, dryRun: dryRun);
  }

  static String _tail(String s, [int lines = 15]) {
    final l = s.split('\n');
    return l.length <= lines
        ? s
        : '…\n${l.sublist(l.length - lines).join('\n')}';
  }

  static String _summary(CleanOutcome o) {
    final verb = o.dryRun ? 'Would free' : 'Freed';
    final mb = (o.freedBytes / (1024 * 1024)).toStringAsFixed(1);
    final failed = o.failedCount > 0
        ? ', ${o.failedCount} skipped (in use or no access)'
        : '';
    return '${o.ruleName} [${o.driveRoot}]: $verb $mb MB$failed';
  }

  /// Deletes one [path] of [item] right away: the item itself (its
  /// contents, for a folder-contents rule) or anything inside it. Parts the
  /// user kept, exclusions and protected folders are left alone.
  Future<DeleteResult> deleteOne({
    required RuleResult result,
    required ScanItem item,
    required String path,
    required List<DriveInfo> drives,
  }) {
    final protected = platform.protectedPaths(drives);
    final ci = platform.caseInsensitivePaths;
    final skip = [...platform.userExclusions, ...item.kept.keys];
    final root = item.allowedRoot ?? item.path;
    final cutoff = cutoffFor(result.rule.olderThanDays);
    final contentsOnly =
        path == item.path && result.rule.type == RuleType.folderContents;
    return Isolate.run(
      () => contentsOnly
          ? deleteContents(
              path,
              cutoff: cutoff,
              protectedPaths: protected,
              caseInsensitive: ci,
              excludedPaths: skip,
            )
          : deleteTree(
              path,
              allowedRoot: root,
              protectedPaths: protected,
              caseInsensitive: ci,
              excludedPaths: skip,
            ),
    );
  }
}
