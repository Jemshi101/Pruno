import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart' show ScanProgress;
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/relocation/copy_ops.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

typedef StepCallback = void Function(String step);

/// Where a developer cache lives right now.
class CacheStatus {
  const CacheStatus({
    required this.def,
    required this.currentPath,
    required this.exists,
    required this.isDefault,
    this.record,
  });

  final CacheLocationDef def;
  final String currentPath;
  final bool exists;

  /// True when the environment variable is not set by the user.
  final bool isDefault;

  /// Pruno's record when Pruno moved this cache.
  final RelocationRecord? record;
}

// Isolate entry points kept apart so they only capture plain values.
Future<CopyResult> _copy(
  String src,
  String dst,
  bool skipExisting,
  SendPort port,
) => Isolate.run(
  () => copyTree(src, dst, skipExisting: skipExisting, progress: port),
);
Future<VerifyResult> _verify(String src, String dst) =>
    Isolate.run(() => verifyCopy(src, dst));
Future<SizeResult> _measure(String path) => Isolate.run(() => measure(path));
Future<DeleteResult> _deleteTree(
  String target,
  String root,
  List<String> protectedPaths,
  bool ci,
) => Isolate.run(
  () => deleteTree(
    target,
    allowedRoot: root,
    protectedPaths: protectedPaths,
    caseInsensitive: ci,
  ),
);

/// Moves developer caches (via environment variables) and folders (with an
/// optional link left behind) between drives, and undoes those moves.
///
/// Every move follows the same safe order: check, copy, verify, record,
/// switch, test, and only then remove the original.
class Relocator {
  Relocator(this.platform, this.store, {this.log});

  final PlatformService platform;
  final SettingsStore store;
  final void Function(String)? log;

  bool _same(String a, String b) {
    String n(String s) {
      final x = p.normalize(p.absolute(s));
      return platform.caseInsensitivePaths ? x.toLowerCase() : x;
    }

    return n(a) == n(b);
  }

  bool _within(String parent, String child) {
    String n(String s) {
      final x = p.normalize(p.absolute(s));
      return platform.caseInsensitivePaths ? x.toLowerCase() : x;
    }

    return p.isWithin(n(parent), n(child));
  }

  Future<List<CacheStatus>> cacheStatuses(List<CacheLocationDef> defs) async {
    final env = await platform.getUserEnvironment([
      for (final d in defs) d.envVar,
    ]);
    final records = await store.relocations();
    return [
      for (final d in defs)
        () {
          // A user-level value wins; otherwise a machine-level or shell value
          // the app inherited; otherwise the tool's default folder.
          final raw = env[d.envVar] ?? Platform.environment[d.envVar];
          final current =
              (raw != null ? platform.expandVariables(raw) : null) ??
              platform.expandVariables(d.defaultPath) ??
              d.defaultPath;
          return CacheStatus(
            def: d,
            currentPath: current,
            exists: Directory(current).existsSync(),
            isDefault: raw == null,
            record: records.lastWhereOrNull(
              (r) => r.cacheId == d.id && r.state == RelocationState.moved,
            ),
          );
        }(),
    ];
  }

  Future<void> _checkPrograms(List<String> names, bool force) async {
    if (force || names.isEmpty) return;
    final running = await platform.runningProcessNames();
    final open = [
      for (final n in names)
        if (running.contains(n.toLowerCase())) n,
    ];
    if (open.isNotEmpty) throw ProgramsRunningException(open);
  }

  Future<void> _checkSpace(
    String targetDir,
    int bytes,
    List<DriveInfo> drives,
  ) async {
    final root = platform.driveOf(targetDir, drives);
    final drive = drives.where((d) => d.root == root).firstOrNull;
    if (drive == null) {
      throw RelocationException('The target folder is not on a known drive.');
    }
    if (drive.health == DriveHealth.unhealthy) {
      throw RelocationException(
        '${drive.label} reports an unhealthy disk. Pick another drive.',
      );
    }
    if (drive.freeBytes < bytes * 1.05 + 512 * 1024 * 1024) {
      throw RelocationException('Not enough free space on ${drive.label}.');
    }
  }

  /// Copies [src] to [dst] and verifies the copy, removing [dst] on failure.
  Future<int> _copyVerified(
    String src,
    String dst,
    StepCallback onStep, {
    bool skipExisting = false,
  }) async {
    final port = ReceivePort();
    port.listen((m) {
      if (m is ScanProgress) {
        onStep(
          'Copying… ${m.files} files, ${(m.bytes / (1 << 20)).toStringAsFixed(0)} MB',
        );
      }
    });
    final CopyResult copied;
    try {
      copied = await _copy(src, dst, skipExisting, port.sendPort);
    } finally {
      port.close();
    }
    onStep('Checking the copy…');
    final check = await _verify(src, dst);
    if (copied.errors.isNotEmpty || !check.ok) {
      if (!skipExisting) await _removeQuietly(dst);
      final why = [...copied.errors, ...check.problems].take(5).join('\n');
      throw RelocationException(
        'The copy could not be verified, nothing was changed.\n$why',
      );
    }
    log?.call(
      'Copied and verified ${check.checked} files (${check.hashed} content-checked): $src → $dst',
    );
    return copied.bytes;
  }

  Future<void> _removeQuietly(String dir) async {
    try {
      await Directory(dir).delete(recursive: true);
    } catch (_) {}
  }

  /// Renames [path] aside so Windows proves no file in it is open, then
  /// deletes it. Returns a warning if something could not be removed.
  Future<String?> _removeOriginal(String path, List<DriveInfo> drives) async {
    final aside = '$path.pruno-old';
    try {
      Directory(path).renameSync(aside);
    } on FileSystemException {
      return 'The original folder is in use and was left in place: $path';
    }
    final result = await _deleteTree(
      aside,
      p.dirname(aside),
      platform.protectedPaths(drives),
      platform.caseInsensitivePaths,
    );
    if (result.failed > 0) {
      return '${result.failed} files could not be removed from $aside';
    }
    return null;
  }

  Future<RelocationRecord> _saveRecord(RelocationRecord record) async {
    final all = await store.relocations();
    final i = all.indexWhere((r) => r.id == record.id);
    i >= 0 ? all[i] = record : all.add(record);
    await store.saveRelocations(all);
    return record;
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

  /// Rewrites PATH entries `<from>\<sub>` to `<to>\<sub>`. Returns the subs
  /// that were rewritten.
  Future<List<String>> _rewritePath(
    String from,
    String to,
    List<String> subs,
  ) async {
    if (subs.isEmpty) return const [];
    final name = platform.pathVariable;
    final raw = (await platform.getUserEnvironment([name]))[name];
    if (raw == null) return const [];
    final sep = platform.pathListSeparator;
    final moved = <String>[];
    final entries = [
      for (final entry in raw.split(sep))
        () {
          final expanded = platform.expandVariables(entry) ?? entry;
          for (final sub in subs) {
            if (entry.isNotEmpty && _same(expanded, p.join(from, sub))) {
              moved.add(sub);
              return p.join(to, sub);
            }
          }
          return entry;
        }(),
    ];
    if (moved.isNotEmpty) {
      await platform.setUserEnvironment({name: entries.join(sep)});
    }
    return moved;
  }

  Future<RelocationRecord> moveCache(
    CacheStatus status,
    String targetRoot,
    List<DriveInfo> drives, {
    bool force = false,
    required StepCallback onStep,
  }) async {
    final def = status.def;
    final source = status.currentPath;
    final target = p.join(targetRoot, 'caches', def.folderName);

    onStep('Checking…');
    if (!status.exists) {
      throw RelocationException('${def.name} was not found at $source.');
    }
    if (platform.touchesExclusion(source)) {
      throw RelocationException('$source is in your exclusions (Settings).');
    }
    if (_same(source, target) ||
        _within(source, target) ||
        _within(target, source)) {
      throw RelocationException('The target folder overlaps the cache folder.');
    }
    if (platform.driveOf(source, drives) == platform.driveOf(target, drives)) {
      throw RelocationException('${def.name} is already on that drive.');
    }
    if (Directory(target).existsSync() &&
        Directory(target).listSync().isNotEmpty) {
      throw RelocationException('$target already exists and is not empty.');
    }
    await _checkPrograms(def.processes, force);
    final size = (await _measure(source)).bytes;
    await _checkSpace(targetRoot, size, drives);

    final bytes = await _copyVerified(source, target, onStep);

    onStep('Recording the move…');
    final envBefore = await platform.getUserEnvironment([def.envVar]);
    final record = await _saveRecord(
      RelocationRecord(
        id: _newId(),
        kind: RelocationKind.cache,
        cacheId: def.id,
        source: source,
        target: target,
        movedAt: DateTime.now(),
        envBefore: envBefore,
        bytes: bytes,
      ),
    );

    onStep('Setting ${def.envVar}…');
    final movedPathEntries = <String>[];
    try {
      await platform.setUserEnvironment({def.envVar: target});
      movedPathEntries.addAll(
        await _rewritePath(source, target, def.pathEntries),
      );
      if (def.verify != null) {
        onStep('Testing ${def.verify}…');
        await _runVerify(def, target);
      }
    } catch (e) {
      onStep('Undoing…');
      await platform.setUserEnvironment(envBefore);
      await _rewritePath(target, source, movedPathEntries);
      await _removeQuietly(target);
      record.state = RelocationState.restored;
      record.warning = 'Rolled back: $e';
      await _saveRecord(record);
      throw RelocationException('${def.name} was not moved: $e');
    }

    onStep('Removing the old copy…');
    final warning = await _removeOriginal(source, drives);
    final done = RelocationRecord(
      id: record.id,
      kind: record.kind,
      cacheId: def.id,
      source: source,
      target: target,
      movedAt: record.movedAt,
      envBefore: envBefore,
      pathEntriesMoved: movedPathEntries,
      bytes: bytes,
      state: RelocationState.moved,
      warning: warning,
    );
    await _saveRecord(done);
    log?.call(
      'Moved ${def.name} to $target and set ${def.envVar}'
      '${movedPathEntries.isEmpty ? '' : ' (PATH updated)'}${warning == null ? '' : '. $warning'}',
    );
    return done;
  }

  Future<void> _runVerify(CacheLocationDef def, String target) async {
    final cmd = def.verify!;
    final ProcessResult r;
    try {
      r = await Process.run(
        cmd.exe,
        cmd.args,
        environment: {def.envVar: target},
        runInShell: true,
      );
    } on ProcessException {
      return; // tool not on PATH: nothing to test against
    }
    if (r.exitCode != 0) {
      throw RelocationException('$cmd failed: ${(r.stderr as String).trim()}');
    }
    if (def.verifyOutputContainsTarget) {
      final out = (r.stdout as String).trim();
      if (!_same(out, target)) {
        throw RelocationException('$cmd reports "$out" instead of $target');
      }
    }
  }

  Future<RelocationRecord> moveFolder(
    String source,
    String targetRoot,
    List<DriveInfo> drives, {
    bool leaveLink = true,
    required StepCallback onStep,
  }) async {
    onStep('Checking…');
    if (FileSystemEntity.typeSync(source, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw RelocationException(
        '$source is not a folder (or is already a link).',
      );
    }
    if (!platform.isUserDeletable(source, drives)) {
      throw RelocationException(
        '$source is a protected location and cannot be moved.',
      );
    }
    final driveRoot = platform.driveOf(source, drives);
    if (driveRoot == null) {
      throw RelocationException('$source is not on a known drive.');
    }
    if (driveRoot == platform.driveOf(targetRoot, drives)) {
      throw RelocationException('That folder is already on the target drive.');
    }
    // D:\Pruno\moved\C\Users\me\Projects\old
    // Drive letter on Windows; the mount's own name (or "root") elsewhere.
    final driveTag =
        RegExp('^([A-Za-z]):').firstMatch(driveRoot)?.group(1) ??
        (p.basename(driveRoot).isEmpty || driveRoot == '/'
            ? 'root'
            : p.basename(driveRoot));
    final target = p.join(
      targetRoot,
      'moved',
      driveTag,
      p.relative(source, from: driveRoot),
    );
    if (Directory(target).existsSync() &&
        Directory(target).listSync().isNotEmpty) {
      throw RelocationException('$target already exists and is not empty.');
    }
    final size = (await _measure(source)).bytes;
    await _checkSpace(targetRoot, size, drives);

    final bytes = await _copyVerified(source, target, onStep);
    final record = await _saveRecord(
      RelocationRecord(
        id: _newId(),
        kind: RelocationKind.folder,
        source: source,
        target: target,
        movedAt: DateTime.now(),
        linkLeft: leaveLink,
        bytes: bytes,
      ),
    );

    onStep('Removing the original…');
    final warning = await _removeOriginal(source, drives);
    if (warning != null && Directory(source).existsSync()) {
      // Still in use: keep the original, drop the copy, nothing changed.
      await _removeQuietly(target);
      record.state = RelocationState.restored;
      record.warning = warning;
      await _saveRecord(record);
      throw RelocationException(
        '$warning\nClose programs using it and try again.',
      );
    }
    if (leaveLink) {
      onStep('Leaving a link at the old location…');
      final err = await platform.createDirectoryLink(source, target);
      if (err != null) record.warning = 'Link not created: $err';
    }
    record.state = RelocationState.moved;
    record.warning ??= warning;
    await _saveRecord(record);
    log?.call(
      'Moved folder $source → $target${leaveLink ? ' (link left behind)' : ''}',
    );
    return record;
  }

  /// Moves a WSL distribution's disk with `wsl --manage --move`, which keeps
  /// the distro registered and its default user intact.
  Future<RelocationRecord> moveWsl(
    WslDistro distro,
    String targetRoot,
    List<DriveInfo> drives, {
    required StepCallback onStep,
  }) async {
    onStep('Checking…');
    if (platform.driveOf(distro.basePath, drives) ==
        platform.driveOf(targetRoot, drives)) {
      throw RelocationException('${distro.name} is already on that drive.');
    }
    final target = p.join(targetRoot, 'wsl', distro.name);
    if (File(p.join(target, 'ext4.vhdx')).existsSync()) {
      throw RelocationException('$target already holds a WSL disk.');
    }
    await _checkSpace(targetRoot, distro.diskBytes, drives);
    final record = await _saveRecord(
      RelocationRecord(
        id: _newId(),
        kind: RelocationKind.wsl,
        cacheId: distro.name,
        source: distro.basePath,
        target: target,
        movedAt: DateTime.now(),
        bytes: distro.diskBytes,
      ),
    );
    onStep(
      'Shutting down WSL and moving ${distro.name}… (this can take a while)',
    );
    final err = await platform.moveWslDistro(distro.name, target);
    if (err != null) {
      record.state = RelocationState.restored;
      record.warning = err;
      await _saveRecord(record);
      throw RelocationException('${distro.name} was not moved: $err');
    }
    record.state = RelocationState.moved;
    await _saveRecord(record);
    log?.call('Moved WSL distro ${distro.name} → $target');
    return record;
  }

  /// Moves data back to where it was and restores the environment.
  Future<void> undo(
    RelocationRecord record,
    List<DriveInfo> drives, {
    List<String> programs = const [],
    bool force = false,
    required StepCallback onStep,
  }) async {
    onStep('Checking…');
    if (record.kind == RelocationKind.wsl) {
      onStep('Shutting down WSL and moving ${record.cacheId} back…');
      final err = await platform.moveWslDistro(record.cacheId!, record.source);
      if (err != null) throw RelocationException(err);
      record.state = RelocationState.restored;
      await _saveRecord(record);
      log?.call('Moved WSL distro ${record.cacheId} back to ${record.source}');
      return;
    }
    await _checkPrograms(programs, force);
    if (!Directory(record.target).existsSync()) {
      throw RelocationException('${record.target} no longer exists.');
    }
    // A link left at the source is removed first so the data can return.
    final type = FileSystemEntity.typeSync(record.source, followLinks: false);
    if (type == FileSystemEntityType.link) Link(record.source).deleteSync();

    final size = (await _measure(record.target)).bytes;
    await _checkSpace(record.source, size, drives);
    // Tools may have recreated the default folder meanwhile: merge into it.
    await _copyVerified(
      record.target,
      record.source,
      onStep,
      skipExisting: true,
    );

    if (record.kind == RelocationKind.cache) {
      onStep('Restoring environment variables…');
      await platform.setUserEnvironment(record.envBefore);
      await _rewritePath(record.target, record.source, record.pathEntriesMoved);
    }

    onStep('Removing the moved copy…');
    final warning = await _removeOriginal(record.target, drives);
    record.state = RelocationState.restored;
    record.warning = warning;
    await _saveRecord(record);
    log?.call(
      'Moved back ${record.target} → ${record.source}${warning == null ? '' : '. $warning'}',
    );
  }
}

extension<T> on List<T> {
  T? lastWhereOrNull(bool Function(T) test) {
    for (var i = length - 1; i >= 0; i--) {
      if (test(this[i])) return this[i];
    }
    return null;
  }
}
