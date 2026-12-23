/// Finds files with identical content: group by size, then by a quick hash of
/// the start and end, then by a full SHA-1. Runs inside an isolate.
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'package:pruno/src/data/fs/space_analyzer.dart' show ScanProgress;

class DuplicateGroup {
  const DuplicateGroup(this.size, this.files);
  final int size;

  /// Oldest first, so "keep the first" keeps the original.
  final List<FileEntryLite> files;

  /// Space freed by keeping one copy.
  int get wastedBytes => size * (files.length - 1);

  /// Identifies the group in lists: its oldest copy's path.
  String get key => files.first.path;
}

class FileEntryLite {
  const FileEntryLite(this.path, this.modified);
  final String path;
  final DateTime modified;
}

class _DigestSink implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

const _chunk = 1024 * 1024;
const _quickBytes = 64 * 1024;

String? _hash(String path, {required bool quick}) {
  RandomAccessFile? raf;
  try {
    raf = File(path).openSync();
    final length = raf.lengthSync();
    final sink = _DigestSink();
    final input = sha1.startChunkedConversion(sink);
    if (quick && length > _quickBytes * 2) {
      input.add(raf.readSync(_quickBytes));
      raf.setPositionSync(length - _quickBytes);
      input.add(raf.readSync(_quickBytes));
    } else {
      final buffer = Uint8List(_chunk);
      while (true) {
        final n = raf.readIntoSync(buffer);
        if (n == 0) break;
        input.add(Uint8List.sublistView(buffer, 0, n));
      }
    }
    input.close();
    return sink.value.toString();
  } on FileSystemException {
    return null;
  } finally {
    raf?.closeSync();
  }
}

List<DuplicateGroup> findDuplicates({
  required List<String> roots,
  required Set<String> excludeNames,
  required bool caseInsensitive,
  int minSize = 1024 * 1024,
  SendPort? progress,
}) {
  String key(String s) => caseInsensitive ? s.toLowerCase() : s;
  final excludes = excludeNames.map(key).toSet();
  final bySize = <int, List<FileEntryLite>>{};
  var seen = 0;

  // 1. Collect candidate files by size.
  final stack = [for (final r in roots) Directory(r)];
  while (stack.isNotEmpty) {
    final dir = stack.removeLast();
    List<FileSystemEntity> entries;
    try {
      entries = dir.listSync(followLinks: false);
    } on FileSystemException {
      continue;
    }
    for (final e in entries) {
      if (e is Link) continue;
      if (e is Directory) {
        final name = p.basename(e.path);
        if (excludes.contains(key(name)) || name.startsWith(r'$')) continue;
        stack.add(e);
      } else if (e is File) {
        try {
          final stat = e.statSync();
          seen++;
          if (seen % 2000 == 0) progress?.send(ScanProgress(seen, 0, dir.path));
          if (stat.size < minSize) continue;
          bySize
              .putIfAbsent(stat.size, () => [])
              .add(FileEntryLite(e.path, stat.modified));
        } on FileSystemException {
          // ignore
        }
      }
    }
  }

  // 2 + 3. Narrow down by quick hash, then confirm with a full hash.
  final groups = <DuplicateGroup>[];
  var hashed = 0;
  for (final MapEntry(key: size, value: files) in bySize.entries) {
    if (files.length < 2) continue;
    final byQuick = <String, List<FileEntryLite>>{};
    for (final f in files) {
      final h = _hash(f.path, quick: true);
      if (h != null) byQuick.putIfAbsent(h, () => []).add(f);
    }
    for (final candidates in byQuick.values.where((g) => g.length > 1)) {
      final needsFull = size > _quickBytes * 2;
      final byFull = <String, List<FileEntryLite>>{};
      for (final f in candidates) {
        final h = needsFull ? _hash(f.path, quick: false) : 'same';
        hashed++;
        if (hashed % 20 == 0) {
          progress?.send(ScanProgress(seen, hashed, f.path));
        }
        if (h != null) byFull.putIfAbsent(h, () => []).add(f);
      }
      for (final g in byFull.values.where((g) => g.length > 1)) {
        g.sort((a, b) => a.modified.compareTo(b.modified));
        groups.add(DuplicateGroup(size, g));
      }
    }
  }
  groups.sort((a, b) => b.wastedBytes.compareTo(a.wastedBytes));
  return groups;
}
