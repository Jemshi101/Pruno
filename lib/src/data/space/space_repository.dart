import 'dart:isolate';

import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/data/cleanup/project_usage.dart';
import 'package:pruno/src/data/fs/background.dart';
import 'package:pruno/src/data/fs/cold_folders.dart';
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/fs/package_versions.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/utils/extensions.dart';
import 'package:tuple/tuple.dart';

/// Space analysis, duplicates, rarely used folders and the Recycle Bin.
class SpaceRepository {
  SpaceRepository({required this.platformService, required this.activityLog});

  final PlatformService platformService;
  final ActivityLogRepository activityLog;

  Future<SpaceReport> analyze(
    String root,
    void Function(ScanProgress) onProgress,
  ) async {
    activityLog.add('Analyzing space in $root');
    final report = await analyzeSpaceInBackground(root, onProgress);
    final unreadable = report.unreadableFolders;
    activityLog.add(
      'Analyzed $root: ${formatBytes(report.root.size)}'
      '${unreadable > 0 ? ', $unreadable folders not readable' : ''}',
    );
    return report;
  }

  Future<List<DuplicateGroup>> findDuplicates(
    String root,
    void Function(ScanProgress) onProgress,
  ) async {
    activityLog.add('Looking for duplicate files in $root');
    final groups = await findDuplicatesInBackground(
      roots: [root],
      excludes: platformService.walkExcludes,
      caseInsensitive: platformService.caseInsensitivePaths,
      onProgress: onProgress,
    );
    final wasted = groups.fold(0, (s, g) => s + g.wastedBytes);
    activityLog.add(
      'Found ${groups.length} duplicate groups (${formatBytes(wasted)} reclaimable)',
    );
    return groups;
  }

  /// Whether paths compare without case (Windows).
  bool get caseInsensitivePaths => platformService.caseInsensitivePaths;

  bool isUserDeletable(String path, List<DriveInfo> drives) =>
      platformService.isUserDeletable(path, drives);

  /// Moves [paths] to the Recycle Bin. Returns the paths moved and the
  /// number that could not be moved.
  Future<Tuple2<Set<String>, int>> trash(
    List<String> paths,
    List<DriveInfo> drives,
  ) async {
    final allowed = paths
        .where((x) => platformService.isUserDeletable(x, drives))
        .toList();
    for (final blocked in paths.where((x) => !allowed.contains(x))) {
      activityLog.add('Not moved (protected system location): $blocked');
    }
    final failures = await platformService.moveToTrash(allowed);
    final moved = allowed.where((x) => !failures.containsKey(x)).toSet();
    for (final x in moved) {
      activityLog.add('Moved to Recycle Bin: $x');
    }
    for (final MapEntry(key: x, value: why) in failures.entries) {
      activityLog.add('Could not move $x: $why');
    }
    return Tuple2(moved, paths.length - moved.length);
  }

  /// Big folders on [systemDrive] unchanged for [days] days.
  Future<List<ColdFolder>> findColdFolders(
    DriveInfo systemDrive,
    List<DriveInfo> drives,
    int days,
  ) async {
    final p = platformService;
    final folders = await _findCold(
      p.walkRoots(systemDrive),
      p.walkExcludes,
      p.caseInsensitivePaths,
      DateTime.now().subtract(Duration(days: days)),
      [...p.protectedPaths(drives), ...p.userExclusions],
      p.systemRoots(),
    );
    activityLog.add('Found ${folders.length} folders unused for $days+ days');
    return [
      for (final f in folders)
        if (!p.touchesExclusion(f.path)) f,
    ];
  }

  /// What is directly inside [path], biggest first, without anything the
  /// user excluded.
  Future<List<FolderEntry>> folderEntries(String path) async {
    final entries = await Isolate.run(() => listEntries(path));
    return [
      for (final e in entries)
        if (!platformService.touchesExclusion(e.path)) e,
    ];
  }

  /// Which package versions the projects in [projectFolders] use.
  Future<ProjectUsage> projectUsage(List<String> projectFolders) =>
      readProjectUsage(platformService, projectFolders);
}

Future<List<ColdFolder>> _findCold(
  List<String> roots,
  Set<String> excludes,
  bool ci,
  DateTime cutoff,
  List<String> protectedPaths,
  List<String> systemRoots,
) => Isolate.run(
  () => findColdFolders(
    roots: roots,
    excludeNames: excludes,
    caseInsensitive: ci,
    cutoff: cutoff,
    protectedPaths: protectedPaths,
    systemRoots: systemRoots,
  ),
);
