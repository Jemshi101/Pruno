/// Finds big folders nobody has touched for a long time: candidates for
/// moving to a slower drive. Runs inside an isolate.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

class ColdFolder {
  const ColdFolder(this.path, this.bytes, this.lastUsed);
  final String path;
  final int bytes;

  /// Newest file modification inside.
  final DateTime lastUsed;
}

class _Stats {
  _Stats(this.bytes, this.newest, this.cold);
  final int bytes;
  final DateTime newest;
  final List<ColdFolder> cold;
}

/// Returns the largest folders under [roots] whose newest file is older than
/// [cutoff] and that hold at least [minBytes]. A qualifying folder is
/// reported instead of its sub-folders, so nothing is listed twice.
List<ColdFolder> findColdFolders({
  required List<String> roots,
  required Set<String> excludeNames,
  required bool caseInsensitive,
  required DateTime cutoff,
  int minBytes = 500 * 1024 * 1024,
  List<String> protectedPaths = const [],
  List<String> systemRoots = const [],
}) {
  String key(String s) => caseInsensitive ? s.toLowerCase() : s;
  String norm(String s) => key(p.normalize(s));
  final protected = protectedPaths.map(norm).toList();
  final system = systemRoots.map(norm).toList();

  /// Same rule as the trash/move guard: not a protected folder or one of its
  /// parents, and not inside a system folder.
  bool movable(String path) {
    final t = norm(path);
    if (protected.any((x) => x == t || p.isWithin(t, x))) return false;
    if (system.any((x) => x == t || p.isWithin(x, t))) return false;
    return true;
  }

  final excludes = excludeNames.map(key).toSet();
  final epoch = DateTime.fromMillisecondsSinceEpoch(0);

  _Stats scan(Directory dir, int depth) {
    List<FileSystemEntity> entries;
    try {
      entries = dir.listSync(followLinks: false);
    } on FileSystemException {
      // Unreadable: treat as recently used so it is never suggested.
      return _Stats(0, DateTime.now(), const []);
    }
    var bytes = 0;
    var newest = epoch;
    final childCold = <ColdFolder>[];
    for (final e in entries) {
      if (e is Link) continue;
      if (e is Directory) {
        final name = p.basename(e.path);
        if (excludes.contains(key(name)) || name.startsWith(r'$')) continue;
        final s = scan(e, depth + 1);
        bytes += s.bytes;
        if (s.newest.isAfter(newest)) newest = s.newest;
        childCold.addAll(s.cold);
      } else if (e is File) {
        try {
          final st = e.statSync();
          bytes += st.size;
          // Modification time only: the search indexer and antivirus read
          // files all the time, so access times make nothing look unused.
          if (st.modified.isAfter(newest)) newest = st.modified;
        } on FileSystemException {
          // ignore
        }
      }
    }
    // Empty folders get their own date so they are not "used in 1970".
    if (newest == epoch) {
      try {
        newest = dir.statSync().modified;
      } on FileSystemException {
        newest = DateTime.now();
      }
    }
    final selfCold =
        depth > 0 &&
        newest.isBefore(cutoff) &&
        bytes >= minBytes &&
        movable(dir.path);
    return _Stats(
      bytes,
      newest,
      selfCold ? [ColdFolder(dir.path, bytes, newest)] : childCold,
    );
  }

  final found = <ColdFolder>[];
  for (final r in roots) {
    if (Directory(r).existsSync()) found.addAll(scan(Directory(r), 0).cold);
  }
  found.sort((a, b) => b.bytes.compareTo(a.bytes));
  return found;
}
