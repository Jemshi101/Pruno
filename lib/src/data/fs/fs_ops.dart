/// Filesystem work that runs inside isolates. Everything here takes and
/// returns plain, sendable data and never follows symlinks or junctions, so a
/// link inside a cache can never lead a delete into another folder.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:pruno/src/data/fs/file_attributes.dart';
import 'package:pruno/src/data/fs/safety.dart';

class SizeResult {
  const SizeResult(this.bytes, this.files, [this.newest]);
  final int bytes;
  final int files;

  /// When the most recently changed file was changed.
  final DateTime? newest;
}

bool _isOldEnough(FileStat stat, DateTime? cutoff) =>
    cutoff == null || stat.modified.isBefore(cutoff);

DateTime? cutoffFor(int? olderThanDays) => olderThanDays == null
    ? null
    : DateTime.now().subtract(Duration(days: olderThanDays));

List<FileSystemEntity> _listQuiet(Directory dir) {
  try {
    return dir.listSync(followLinks: false);
  } on FileSystemException {
    return const [];
  }
}

/// Size of everything under [path] (or of the file itself), counting only
/// files older than [cutoff] when given. Unreadable folders are skipped.
SizeResult measure(String path, {DateTime? cutoff}) {
  final type = FileSystemEntity.typeSync(path, followLinks: false);
  if (type == FileSystemEntityType.file) {
    final stat = FileStat.statSync(path);
    return _isOldEnough(stat, cutoff)
        ? SizeResult(stat.size, 1, stat.modified)
        : const SizeResult(0, 0);
  }
  if (type != FileSystemEntityType.directory) return const SizeResult(0, 0);

  var bytes = 0;
  var files = 0;
  DateTime? newest;
  final stack = [Directory(path)];
  while (stack.isNotEmpty) {
    for (final e in _listQuiet(stack.removeLast())) {
      if (e is Link) continue;
      if (e is Directory) {
        stack.add(e);
      } else if (e is File) {
        try {
          final stat = e.statSync();
          if (_isOldEnough(stat, cutoff)) {
            bytes += stat.size;
            files++;
            if (newest == null || stat.modified.isAfter(newest)) {
              newest = stat.modified;
            }
          }
        } on FileSystemException {
          // Vanished or locked: ignore.
        }
      }
    }
  }
  return SizeResult(bytes, files, newest);
}

/// One file or folder directly inside a folder, with what [measure] found.
class FolderEntry {
  const FolderEntry({
    required this.path,
    required this.isDir,
    required this.bytes,
    required this.files,
    this.newest,
  });
  final String path;
  final bool isDir;
  final int bytes;
  final int files;

  /// When the most recently changed file inside was changed.
  final DateTime? newest;

  /// The same entry after [freed] bytes inside it were deleted.
  FolderEntry shrunkBy(int freed) => FolderEntry(
    path: path,
    isDir: isDir,
    bytes: (bytes - freed).clamp(0, bytes),
    files: files,
    newest: newest,
  );
}

/// The files and folders directly inside [dir] that hold something to
/// clean (older than [cutoff] when given), biggest first. Links are left
/// out, as the cleaner never follows them.
List<FolderEntry> listEntries(String dir, {DateTime? cutoff}) {
  final entries = <FolderEntry>[];
  for (final e in _listQuiet(Directory(dir))) {
    if (e is Link) continue;
    final size = measure(e.path, cutoff: cutoff);
    if (size.bytes == 0 && size.files == 0) continue;
    entries.add(
      FolderEntry(
        path: e.path,
        isDir: e is Directory,
        bytes: size.bytes,
        files: size.files,
        newest: size.newest,
      ),
    );
  }
  return entries..sort((a, b) => b.bytes.compareTo(a.bytes));
}

class DeleteResult {
  DeleteResult();
  int freedBytes = 0;
  int deleted = 0;
  int failed = 0;
  final List<String> errors = [];

  void _fail(String path, Object e) {
    failed++;
    if (errors.length < 20) errors.add('$path: $e');
  }
}

/// Deletes the *contents* of [dir] (not [dir] itself), honouring [cutoff].
/// Locked files are counted as failures and skipped.
DeleteResult deleteContents(
  String dir, {
  DateTime? cutoff,
  required List<String> protectedPaths,
  required bool caseInsensitive,
  bool dryRun = false,
  List<String> excludedPaths = const [],
}) {
  final result = DeleteResult();
  final excluded = _Excluded(excludedPaths, caseInsensitive);
  for (final e in _listQuiet(Directory(dir))) {
    _deleteEntity(
      e,
      dir,
      cutoff,
      protectedPaths,
      caseInsensitive,
      dryRun,
      result,
      excluded,
    );
  }
  return result;
}

/// User exclusions: an excluded folder and everything in it is skipped, so
/// its parents are never emptied completely either.
class _Excluded {
  _Excluded(List<String> paths, this.ci)
    : _paths = [for (final x in paths) _n(x, ci)];
  final bool ci;
  final List<String> _paths;
  static String _n(String s, bool ci) {
    final n = p.normalize(p.absolute(s));
    return ci ? n.toLowerCase() : n;
  }

  bool covers(String path) {
    if (_paths.isEmpty) return false;
    final t = _n(path, ci);
    return _paths.any((x) => x == t || p.isWithin(x, t));
  }
}

/// Deletes [target] completely. It must lie inside [allowedRoot].
DeleteResult deleteTree(
  String target, {
  required String allowedRoot,
  required List<String> protectedPaths,
  required bool caseInsensitive,
  bool dryRun = false,
  List<String> excludedPaths = const [],
}) {
  final result = DeleteResult();
  final excluded = _Excluded(excludedPaths, caseInsensitive);
  final type = FileSystemEntity.typeSync(target, followLinks: false);
  final FileSystemEntity? entity = switch (type) {
    FileSystemEntityType.directory => Directory(target),
    FileSystemEntityType.file => File(target),
    FileSystemEntityType.link => Link(target),
    _ => null,
  };
  if (entity != null) {
    _deleteEntity(
      entity,
      allowedRoot,
      null,
      protectedPaths,
      caseInsensitive,
      dryRun,
      result,
      excluded,
    );
  }
  return result;
}

/// Returns true when [e] was removed entirely.
bool _deleteEntity(
  FileSystemEntity e,
  String allowedRoot,
  DateTime? cutoff,
  List<String> protectedPaths,
  bool caseInsensitive,
  bool dryRun,
  DeleteResult result, [
  _Excluded? excluded,
]) {
  if (excluded != null && excluded.covers(e.path)) return false;
  if (!isSafeToDelete(
    e.path,
    allowedRoot: allowedRoot,
    protectedPaths: protectedPaths,
    caseInsensitive: caseInsensitive,
  )) {
    result._fail(e.path, 'blocked by safety guard');
    return false;
  }

  try {
    if (e is Link) {
      // Remove the link only; never touch what it points to.
      if (!dryRun) e.deleteSync();
      result.deleted++;
      return true;
    }
    if (e is File) {
      final stat = e.statSync();
      if (!_isOldEnough(stat, cutoff)) return false;
      if (!dryRun) {
        try {
          e.deleteSync();
        } on FileSystemException {
          if (!clearReadOnly(e.path)) rethrow;
          e.deleteSync();
        }
      }
      result.freedBytes += stat.size;
      result.deleted++;
      return true;
    }
    if (e is Directory) {
      var allGone = true;
      for (final child in _listQuiet(e)) {
        if (!_deleteEntity(
          child,
          allowedRoot,
          cutoff,
          protectedPaths,
          caseInsensitive,
          dryRun,
          result,
          excluded,
        )) {
          allGone = false;
        }
      }
      if (allGone && !dryRun) e.deleteSync();
      return allGone;
    }
  } on FileSystemException catch (err) {
    result._fail(e.path, err.osError?.message ?? err.message);
  }
  return false;
}

class ArtifactHit {
  const ArtifactHit({
    required this.path,
    required this.projectDir,
    required this.bytes,
    required this.lastActivity,
  });
  final String path;
  final String projectDir;
  final int bytes;
  final DateTime lastActivity;
}

/// Walks [roots] looking for build output folders (node_modules, build, …)
/// that sit next to a marker file proving they belong to a project.
List<ArtifactHit> findProjectArtifacts({
  required List<String> roots,
  required Map<String, List<String>> artifacts,
  required Set<String> excludeNames,
  required bool caseInsensitive,
  int maxDepth = 8,
}) {
  String key(String s) => caseInsensitive ? s.toLowerCase() : s;
  final excludes = excludeNames.map(key).toSet();
  final artifactKeys = {for (final a in artifacts.keys) key(a): a};
  final hits = <ArtifactHit>[];

  bool markerMatches(String pattern, Set<String> fileNames) {
    if (pattern.startsWith('*')) {
      final suffix = key(pattern.substring(1));
      return fileNames.any((f) => f.endsWith(suffix));
    }
    return fileNames.contains(key(pattern));
  }

  void walk(Directory dir, int depth) {
    final entries = _listQuiet(dir);
    final fileNames = <String>{};
    final dirs = <Directory>[];
    for (final e in entries) {
      if (e is File) fileNames.add(key(p.basename(e.path)));
      if (e is Directory) dirs.add(e);
    }

    final artifactDirs = <String>{};
    for (final d in dirs) {
      final name = key(p.basename(d.path));
      final original = artifactKeys[name];
      if (original == null) continue;
      if (artifacts[original]!.any((m) => markerMatches(m, fileNames))) {
        artifactDirs.add(d.path);
      }
    }

    if (artifactDirs.isNotEmpty) {
      var last = DateTime.fromMillisecondsSinceEpoch(0);
      for (final e in entries) {
        if (artifactDirs.contains(e.path) || e is Link) continue;
        try {
          final m = e.statSync().modified;
          if (m.isAfter(last)) last = m;
        } on FileSystemException {
          // ignore
        }
      }
      for (final a in artifactDirs) {
        hits.add(
          ArtifactHit(
            path: a,
            projectDir: dir.path,
            bytes: measure(a).bytes,
            lastActivity: last,
          ),
        );
      }
    }

    if (depth >= maxDepth) return;
    for (final d in dirs) {
      if (artifactDirs.contains(d.path)) continue;
      final name = p.basename(d.path);
      final k = key(name);
      if (excludes.contains(k) || k == 'node_modules') continue;
      if (name.startsWith('.') || name.startsWith(r'$')) continue;
      walk(d, depth + 1);
    }
  }

  for (final r in roots) {
    if (Directory(r).existsSync()) walk(Directory(r), 0);
  }
  return hits;
}

/// The entries directly inside [dir] that an admin helper may remove when
/// emptying it: never links' targets, protected paths, excluded paths, or
/// an entry that holds an excluded path (that entry is kept whole). With
/// [cutoff], only entries last changed before it.
List<String> adminDeleteTargets(
  String dir, {
  required List<String> protectedPaths,
  required bool caseInsensitive,
  DateTime? cutoff,
  List<String> excludedPaths = const [],
}) {
  String n(String s) {
    final x = p.normalize(p.absolute(s));
    return caseInsensitive ? x.toLowerCase() : x;
  }

  final excluded = [for (final x in excludedPaths) n(x)];
  return [
    for (final e in _listQuiet(Directory(dir)))
      if (!excluded.any((x) => x == n(e.path) || p.isWithin(n(e.path), x)) &&
          !excluded.any((x) => p.isWithin(x, n(e.path))) &&
          isSafeToDelete(
            e.path,
            allowedRoot: dir,
            protectedPaths: protectedPaths,
            caseInsensitive: caseInsensitive,
          ) &&
          (cutoff == null ||
              FileStat.statSync(e.path).modified.isBefore(cutoff)))
        e.path,
  ];
}
