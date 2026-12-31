import 'dart:io';
import 'dart:isolate';

import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/platform/posix/system_info.dart';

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
    final chosen = [
      for (final r in results)
        if (r.selected && r.canClean && r.items.any((i) => i.selected)) r,
    ];

    // macOS / Linux: admin-only cleanups go through one password prompt.
    final viaPrompt =
        !dryRun &&
        platform.elevatesPerAction &&
        chosen.any((r) => r.rule.requiresAdmin) &&
        !await platform.isElevated();
    final adminOutcomes = viaPrompt
        ? await _runAdmin(
            [
              for (final r in chosen)
                if (r.rule.requiresAdmin) r,
            ],
            protected,
            ci,
            excluded,
            onProgress,
            log,
          )
        : const <RuleResult, CleanOutcome>{};

    for (final r in chosen) {
      final rule = r.rule;
      final items = r.items.where((i) => i.selected).toList();
      if (adminOutcomes[r] case final done?) {
        outcomes.add(done);
        log?.call(_summary(done));
        for (final e in done.errors.take(5)) {
          log?.call('  skipped: $e');
        }
        continue;
      }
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

        case RuleType.oldKernels:
          final packages = [for (final i in items) ...i.packages];
          if (dryRun) {
            outcome.freedBytes = r.selectedBytes;
            outcome.deletedCount = items.length;
            log?.call('Would run: apt-get purge -y ${packages.join(' ')}');
            break;
          }
          log?.call('Running: apt-get purge -y ${packages.join(' ')}');
          final p = await Process.run('apt-get', [
            'purge',
            '-y',
            '--',
            ...packages,
          ]);
          if (p.exitCode == 0) {
            outcome.freedBytes = r.selectedBytes;
            outcome.deletedCount = items.length;
          } else {
            outcome.failedCount = items.length;
            outcome.errors.add('apt-get exited with code ${p.exitCode}');
            log?.call(_tail('${p.stdout}\n${p.stderr}'.trim()));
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

  /// Builds one shell script per admin-only result, runs them all after a
  /// single password prompt, and measures what was freed.
  Future<Map<RuleResult, CleanOutcome>> _runAdmin(
    List<RuleResult> admin,
    List<String> protected,
    bool ci,
    List<String> excluded,
    void Function(String message)? onProgress,
    void Function(String message)? log,
  ) async {
    final scripts = <String>[];
    final owners = <RuleResult>[];
    final outcomes = <RuleResult, CleanOutcome>{};
    for (final r in admin) {
      final outcome = CleanOutcome(
        ruleName: r.rule.name,
        driveRoot: r.driveRoot,
      );
      outcomes[r] = outcome;
      final items = r.items.where((i) => i.selected).toList();
      switch (r.rule.type) {
        case RuleType.command:
          final cmd = r.rule.command!;
          scripts.add([cmd.exe, ...cmd.args].map(shellQuote).join(' '));
          owners.add(r);
        case RuleType.oldKernels:
          final packages = [for (final i in items) ...i.packages];
          if (packages.isEmpty) continue;
          scripts.add(
            'DEBIAN_FRONTEND=noninteractive apt-get purge -y -- '
            '${packages.map(shellQuote).join(' ')}',
          );
          owners.add(r);
          outcome.deletedCount = items.length;
        case RuleType.folderContents:
          final cutoff = cutoffFor(r.rule.olderThanDays);
          final jobs = [
            for (final i in items) (i.path, [...excluded, ...i.kept.keys]),
          ];
          final targets = await Isolate.run(
            () => [
              for (final (path, skip) in jobs)
                ...adminDeleteTargets(
                  path,
                  protectedPaths: protected,
                  caseInsensitive: ci,
                  cutoff: cutoff,
                  excludedPaths: skip,
                ),
            ],
          );
          if (targets.isEmpty) continue;
          scripts.add('rm -rf -- ${targets.map(shellQuote).join(' ')}');
          owners.add(r);
          outcome.deletedCount = targets.length;
        default:
          outcome.failedCount = items.length;
          outcome.errors.add('Not supported with a password prompt');
      }
    }
    if (scripts.isEmpty) return outcomes;

    onProgress?.call('Waiting for your password…');
    log?.call('Asking for an admin password for ${scripts.length} cleanups');
    final codes = await platform.runElevated(scripts);
    for (var i = 0; i < owners.length; i++) {
      final r = owners[i];
      final outcome = outcomes[r]!;
      final code = codes?[i];
      if (code == null) {
        outcome
          ..deletedCount = 0
          ..failedCount = 1
          ..errors.add('Admin password prompt was cancelled');
        continue;
      }
      if (code != 0) {
        outcome
          ..failedCount = 1
          ..errors.add('exited with code $code');
      }
      if (r.rule.type == RuleType.command) {
        if (code == 0) outcome.freedBytes = r.totalBytes;
        continue;
      }
      if (r.rule.type == RuleType.oldKernels) {
        if (code == 0) outcome.freedBytes = r.selectedBytes;
        if (code != 0) outcome.deletedCount = 0;
        continue;
      }
      final paths = [
        for (final item in r.items)
          if (item.selected) item.path,
      ];
      final after = await Isolate.run(
        () => paths.fold<int>(0, (sum, path) => sum + measure(path).bytes),
      );
      final before = r.items
          .where((i) => i.selected)
          .fold<int>(0, (sum, i) => sum + i.sizeBytes);
      outcome.freedBytes = (before - after).clamp(0, before);
    }
    return outcomes;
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
