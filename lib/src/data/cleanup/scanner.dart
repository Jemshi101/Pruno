import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/cleanup/rule_loader.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/fs/package_versions.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/utils/extensions.dart';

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
    List<String> projectFolders = const [],
    void Function(String message)? onProgress,
  }) async {
    _usage = null;
    final selected = allDrives
        .where((d) => selectedRoots.contains(d.root))
        .toList();
    final systemDrive = allDrives.where((d) => d.isSystem).firstOrNull;
    final results = <RuleResult>[];

    for (final rule in rules) {
      String? blocked;
      if (rule.requiresAdmin && !elevated && !platform.elevatesPerAction) {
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
          final r = await _command(rule, systemDrive, blocked);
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

        case RuleType.unusedVersions:
          final r = await _unusedVersions(
            rule,
            allDrives,
            selectedRoots,
            projectFolders,
            blocked,
            onProgress,
          );
          if (r != null) results.add(r);

        case RuleType.oldKernels:
          if (systemDrive == null ||
              !selectedRoots.contains(systemDrive.root)) {
            continue;
          }
          onProgress?.call('Looking for old Linux kernels…');
          final r = await _oldKernels(rule, systemDrive, blocked);
          if (r != null) results.add(r);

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

  /// What the project folders use; read once per scan.
  ProjectUsage? _usage;

  Future<RuleResult?> _unusedVersions(
    CleanupRule rule,
    List<DriveInfo> drives,
    Set<String> selectedRoots,
    List<String> projectFolders,
    String? blocked,
    void Function(String message)? onProgress,
  ) async {
    final ecosystem = rule.ecosystem;
    if (ecosystem == null) return null;
    final root = resolvePaths(
      rule.paths,
      expand: platform.expandVariables,
      caseInsensitive: platform.caseInsensitivePaths,
    ).where(FileSystemEntity.isDirectorySync).firstOrNull;
    if (root == null || platform.isExcluded(root)) return null;
    final drive = platform.driveOf(root, drives);
    if (drive == null || !selectedRoots.contains(drive)) return null;
    if (projectFolders.isEmpty) {
      return RuleResult(
        rule: rule,
        driveRoot: drive,
        items: const [],
        blockedReason: 'Add your project folders in Settings first',
      );
    }

    onProgress?.call('Reading lock files in your project folders…');
    final usage = _usage ??= await _readUsage(projectFolders);
    onProgress?.call('Measuring ${rule.name}…');
    final versions = await Isolate.run(
      () => versionFolders(ecosystem, root, usage),
    );
    final staleCutoff = DateTime.now().subtract(
      Duration(days: rule.staleDays ?? 30),
    );
    final kept = versions.where((v) => v.used);
    final items = [
      for (final v in versions)
        if (!v.used && v.bytes > 0 && !platform.touchesExclusion(v.path))
          ScanItem(
            path: v.path,
            sizeBytes: v.bytes,
            allowedRoot: root,
            lastModified: v.added,
            group: v.package,
            title: v.version,
            selected: v.added == null || v.added!.isBefore(staleCutoff),
            note: v.added != null && !v.added!.isBefore(staleCutoff)
                ? 'Downloaded recently, so left unticked'
                : null,
          ),
    ];
    final projects = usage.projectsFor(ecosystem);
    final keptBytes = kept.fold<int>(0, (s, v) => s + v.bytes);
    final folders = projectFolders.length;
    final noLock = usage.pubWithoutLock;
    final checked =
        'Checked $projects ${projects == 1 ? 'project' : 'projects'} in '
        '$folders project ${folders == 1 ? 'folder' : 'folders'}. Keeps '
        'the ${kept.length} versions they use (${formatBytes(keptBytes)}).';
    final lines = [checked];
    if (ecosystem == PackageEcosystem.pub && noLock.isNotEmpty) {
      lines.add(
        '${noLock.length} Dart/Flutter '
        '${noLock.length == 1 ? 'project has' : 'projects have'} no '
        'pubspec.lock, so what they need is unknown. Run pub get in them '
        'first: ${noLock.take(3).join(', ')}${noLock.length > 3 ? '…' : ''}',
      );
    }
    final info = lines.join('\n');
    if (items.isEmpty && projects == 0) return null;
    return RuleResult(
      rule: rule,
      driveRoot: drive,
      items: items,
      blockedReason: blocked,
      info: info,
    );
  }

  Future<ProjectUsage> _readUsage(List<String> projectFolders) {
    final pubCaches = resolvePaths(
      const [
        '%PUB_CACHE%',
        r'$PUB_CACHE',
        r'%LOCALAPPDATA%\Pub\Cache',
        '~/.pub-cache',
      ],
      expand: platform.expandVariables,
      caseInsensitive: platform.caseInsensitivePaths,
    ).where(FileSystemEntity.isDirectorySync).toList();
    final flutterRoot = _flutterRoot();
    return Isolate.run(
      () => findProjectUsage(
        projectFolders,
        extraPubLocks: [
          for (final c in pubCaches) ...alwaysUsedPubLocks(pubCache: c),
          if (flutterRoot != null)
            ...alwaysUsedPubLocks(flutterRoot: flutterRoot),
        ],
      ),
    );
  }

  /// The Flutter SDK in use: FLUTTER_ROOT, or the one `flutter` on PATH
  /// comes from.
  String? _flutterRoot() {
    final env = Platform.environment;
    final fromEnv = env['FLUTTER_ROOT'];
    if (fromEnv != null && isFlutterSdk(fromEnv)) return fromEnv;
    final path = env['PATH'] ?? env['Path'] ?? '';
    for (final dir in path.split(platform.pathListSeparator)) {
      for (final exe in const ['flutter', 'flutter.bat']) {
        final file = File(p.join(dir, exe));
        if (!file.existsSync()) continue;
        try {
          final sdk = p.dirname(p.dirname(file.resolveSymbolicLinksSync()));
          if (isFlutterSdk(sdk)) return sdk;
        } on FileSystemException {
          continue;
        }
      }
    }
    return null;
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

  Future<RuleResult?> _command(
    CleanupRule rule,
    DriveInfo systemDrive,
    String? blocked,
  ) async {
    final sizeFiles = resolvePaths(
      rule.sizeFrom,
      expand: platform.expandVariables,
      caseInsensitive: platform.caseInsensitivePaths,
    );
    if (rule.sizeFrom.isNotEmpty) {
      // e.g. hibernation already off: hiberfil.sys is gone.
      if (sizeFiles.isEmpty) return null;
      // Files count by size, folders by everything in them (apt's cache).
      final bytes = await Isolate.run(
        () => sizeFiles.fold(0, (s, f) => s + measure(f).bytes),
      );
      if (bytes == 0) return null; // nothing to free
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

  /// One unticked item per old kernel, sized by its files on disk.
  Future<RuleResult?> _oldKernels(
    CleanupRule rule,
    DriveInfo systemDrive,
    String? blocked,
  ) async {
    final kernels = await platform.oldKernels();
    if (kernels.isEmpty) return null;
    final measured = await Isolate.run(
      () => [
        for (final k in kernels)
          (
            k.paths.fold<int>(0, (s, path) => s + measure(path).bytes),
            () {
              final boot = File('/boot/vmlinuz-${k.version}');
              return boot.existsSync() ? boot.statSync().modified : null;
            }(),
          ),
      ],
    );
    return RuleResult(
      rule: rule,
      driveRoot: systemDrive.root,
      selected: false,
      info:
          'The running kernel and the newest one are always kept. Removes '
          'each ticked kernel with apt-get purge.',
      items: [
        for (final (i, k) in kernels.indexed)
          ScanItem(
            path: '/lib/modules/${k.version}',
            title: 'Linux ${k.version}',
            sizeBytes: measured[i].$1,
            lastModified: measured[i].$2,
            note: '${k.packages.length} packages',
            packages: k.packages,
            selected: false,
          ),
      ],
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
