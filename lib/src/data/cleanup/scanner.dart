import 'dart:io';
import 'dart:isolate';

import 'package:pruno/src/data/cleanup/rule_loader.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';

/// Scans the selected drives with every rule and returns what can be freed.
/// Nothing is changed on disk.
class Scanner {
  Scanner(this.platform);
  final PlatformService platform;

  Future<List<RuleResult>> scan({
    required List<CleanupRule> rules,
    required List<DriveInfo> allDrives,
    required Set<String> selectedRoots,
    required bool elevated,
    void Function(String message)? onProgress,
  }) async {
    final selected = allDrives
        .where((d) => selectedRoots.contains(d.root))
        .toList();
    final systemDrive = allDrives.where((d) => d.isSystem).firstOrNull;
    final results = <RuleResult>[];

    for (final rule in rules) {
      String? blocked;
      if (rule.requiresAdmin && !elevated) {
        blocked = 'Needs administrator rights';
      }
      if (rule.requiresTool != null &&
          !await platform.toolExists(rule.requiresTool!)) {
        continue; // tool not installed: nothing to clean
      }

      switch (rule.type) {
        case RuleType.folderContents:
          onProgress?.call('Measuring ${rule.name}…');
          results.addAll(
            await _folderContents(rule, allDrives, selectedRoots, blocked),
          );

        case RuleType.command:
          if (systemDrive == null ||
              !selectedRoots.contains(systemDrive.root)) {
            continue;
          }
          onProgress?.call('Checking ${rule.name}…');
          final r = _command(rule, systemDrive, blocked);
          if (r != null) results.add(r);

        case RuleType.recycleBin:
          for (final d in selected) {
            onProgress?.call('Checking Recycle Bin on ${d.label}…');
            final size = await platform.recycleBinSize(d);
            if (size == null || size == 0) continue;
            results.add(
              RuleResult(
                rule: rule,
                driveRoot: d.root,
                items: [
                  ScanItem(path: d.root, sizeBytes: size, note: 'Recycle Bin'),
                ],
                blockedReason: blocked,
              ),
            );
          }

        case RuleType.compactVhd:
          onProgress?.call('Looking for WSL / Docker disks…');
          results.addAll(
            _virtualDisks(rule, allDrives, selectedRoots, blocked),
          );

        case RuleType.projectArtifacts:
          for (final d in selected) {
            onProgress?.call(
              'Searching ${d.label} for leftover build folders…',
            );
            final r = await _projectArtifacts(rule, d, blocked);
            if (r != null) results.add(r);
          }
      }
    }
    return results;
  }

  Future<List<RuleResult>> _folderContents(
    CleanupRule rule,
    List<DriveInfo> drives,
    Set<String> selectedRoots,
    String? blocked,
  ) async {
    final paths =
        resolvePaths(
              rule.paths,
              expand: platform.expandVariables,
              caseInsensitive: platform.caseInsensitivePaths,
            )
            .where(
              (x) =>
                  FileSystemEntity.isDirectorySync(x) &&
                  !platform.isExcluded(x),
            )
            .toList();

    // Group by the drive each folder is really on (caches may be relocated).
    final byDrive = <String, List<String>>{};
    for (final path in paths) {
      final drive = platform.driveOf(path, drives);
      if (drive == null || !selectedRoots.contains(drive)) continue;
      byDrive.putIfAbsent(drive, () => []).add(path);
    }

    final out = <RuleResult>[];
    for (final MapEntry(key: drive, value: dirs) in byDrive.entries) {
      final days = rule.olderThanDays;
      final sizes = await Isolate.run(
        () => [for (final d in dirs) measure(d, cutoff: cutoffFor(days))],
      );
      final items = <ScanItem>[
        for (var i = 0; i < dirs.length; i++)
          if (sizes[i].bytes > 0)
            ScanItem(
              path: dirs[i],
              sizeBytes: sizes[i].bytes,
              note: '${sizes[i].files} files',
              allowedRoot: dirs[i],
              lastModified: sizes[i].newest,
            ),
      ];
      if (items.isEmpty) continue;
      out.add(
        RuleResult(
          rule: rule,
          driveRoot: drive,
          items: items,
          blockedReason: blocked,
        ),
      );
    }
    return out;
  }

  List<RuleResult> _virtualDisks(
    CleanupRule rule,
    List<DriveInfo> drives,
    Set<String> selectedRoots,
    String? blocked,
  ) {
    final files = resolvePaths(
      rule.paths,
      expand: platform.expandVariables,
      caseInsensitive: platform.caseInsensitivePaths,
    ).where((f) => FileSystemEntity.isFileSync(f));
    final byDrive = <String, List<ScanItem>>{};
    for (final f in files) {
      final drive = platform.driveOf(f, drives);
      if (drive == null || !selectedRoots.contains(drive)) continue;
      final size = File(f).lengthSync();
      // What compaction frees is only known afterwards, so it is not counted.
      byDrive
          .putIfAbsent(drive, () => [])
          .add(
            ScanItem(
              path: f,
              sizeBytes: 0,
              note:
                  'Disk file is ${(size / (1 << 30)).toStringAsFixed(1)} GB; compaction returns unused space inside it',
            ),
          );
    }
    return [
      for (final MapEntry(key: drive, value: items) in byDrive.entries)
        RuleResult(
          rule: rule,
          driveRoot: drive,
          items: items,
          sizeUnknown: true,
          blockedReason: blocked,
        ),
    ];
  }

  RuleResult? _command(
    CleanupRule rule,
    DriveInfo systemDrive,
    String? blocked,
  ) {
    final sizeFiles = resolvePaths(
      rule.sizeFrom,
      expand: platform.expandVariables,
      caseInsensitive: platform.caseInsensitivePaths,
    );
    if (rule.sizeFrom.isNotEmpty) {
      // e.g. hibernation already off: hiberfil.sys is gone.
      if (sizeFiles.isEmpty) return null;
      final bytes = sizeFiles.fold(0, (s, f) => s + FileStat.statSync(f).size);
      return RuleResult(
        rule: rule,
        driveRoot: systemDrive.root,
        items: [
          ScanItem(
            path: sizeFiles.join(', '),
            sizeBytes: bytes,
            note: rule.command.toString(),
          ),
        ],
        blockedReason: blocked,
      );
    }
    return RuleResult(
      rule: rule,
      driveRoot: systemDrive.root,
      items: [
        ScanItem(
          path: rule.command.toString(),
          sizeBytes: 0,
          note: 'Size known after running',
        ),
      ],
      sizeUnknown: true,
      blockedReason: blocked,
    );
  }

  Future<RuleResult?> _projectArtifacts(
    CleanupRule rule,
    DriveInfo drive,
    String? blocked,
  ) async {
    final roots = platform.walkRoots(drive);
    final artifacts = rule.artifacts;
    final excludes = platform.walkExcludes;
    final ci = platform.caseInsensitivePaths;
    final hits = await Isolate.run(
      () => findProjectArtifacts(
        roots: roots,
        artifacts: artifacts,
        excludeNames: excludes,
        caseInsensitive: ci,
      ),
    );
    if (hits.isEmpty) return null;

    final staleCutoff = DateTime.now().subtract(
      Duration(days: rule.staleDays ?? 30),
    );
    hits.sort((a, b) => b.bytes.compareTo(a.bytes));
    final items = [
      for (final h in hits)
        if (h.bytes > 0 && !platform.touchesExclusion(h.path))
          ScanItem(
            path: h.path,
            sizeBytes: h.bytes,
            allowedRoot: h.projectDir,
            lastModified: h.lastActivity,
            selected: h.lastActivity.isBefore(staleCutoff),
            note: h.lastActivity.isBefore(staleCutoff)
                ? 'Project idle for ${DateTime.now().difference(h.lastActivity).inDays} days'
                : 'Active project (edited ${DateTime.now().difference(h.lastActivity).inDays} days ago)',
          ),
    ];
    if (items.isEmpty) return null;
    return RuleResult(
      rule: rule,
      driveRoot: drive.root,
      items: items,
      blockedReason: blocked,
    );
  }
}
