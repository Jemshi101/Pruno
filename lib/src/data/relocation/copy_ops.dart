/// Copy and verify folders for moving data between drives. Runs in isolates.
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'package:pruno/src/data/fs/space_analyzer.dart' show ScanProgress;

class CopyResult {
  CopyResult();
  int files = 0;
  int bytes = 0;
  final List<String> errors = [];
}

List<FileSystemEntity> _list(Directory d) {
  try {
    return d.listSync(followLinks: false);
  } on FileSystemException {
    return const [];
  }
}

/// Copies [src] into [dst], keeping modification times and recreating links
/// as links. With [skipExisting], files already present in [dst] with the
/// same size are left alone (used when moving data back).
CopyResult copyTree(
  String src,
  String dst, {
  bool skipExisting = false,
  SendPort? progress,
}) {
  final result = CopyResult();
  void fail(String path, Object e) {
    if (result.errors.length < 50) result.errors.add('$path: $e');
  }

  final stack = [(Directory(src), Directory(dst))];
  while (stack.isNotEmpty) {
    final (from, to) = stack.removeLast();
    try {
      to.createSync(recursive: true);
    } on FileSystemException catch (e) {
      fail(to.path, e.message);
      continue;
    }
    List<FileSystemEntity> entries;
    try {
      entries = from.listSync(followLinks: false);
    } on FileSystemException catch (e) {
      fail(from.path, e.message);
      continue;
    }
    for (final e in entries) {
      final target = p.join(to.path, p.basename(e.path));
      try {
        if (e is Link) {
          final link = Link(target);
          if (!link.existsSync()) link.createSync(e.targetSync());
        } else if (e is Directory) {
          stack.add((e, Directory(target)));
        } else if (e is File) {
          final stat = e.statSync();
          final out = File(target);
          if (skipExisting &&
              out.existsSync() &&
              out.lengthSync() == stat.size) {
            continue;
          }
          e.copySync(target);
          try {
            out.setLastModifiedSync(stat.modified);
          } on FileSystemException {
            // Not fatal: the content is what matters.
          }
          result.files++;
          result.bytes += stat.size;
          if (result.files % 500 == 0) {
            progress?.send(ScanProgress(result.files, result.bytes, e.path));
          }
        }
      } on FileSystemException catch (err) {
        fail(e.path, err.osError?.message ?? err.message);
      }
    }
  }
  progress?.send(ScanProgress(result.files, result.bytes, src));
  return result;
}

String? _quickHash(String path) {
  RandomAccessFile? raf;
  try {
    raf = File(path).openSync();
    final Uint8List head = raf.readSync(1024 * 1024);
    return sha1.convert(head).toString();
  } on FileSystemException {
    return null;
  } finally {
    raf?.closeSync();
  }
}

class VerifyResult {
  VerifyResult();
  int checked = 0;
  int hashed = 0;
  final List<String> problems = [];
  bool get ok => problems.isEmpty;
}

/// Checks that every file under [src] exists in [dst] with the same size,
/// and compares a hash of the first MB for every 25th file.
VerifyResult verifyCopy(String src, String dst) {
  final result = VerifyResult();
  void problem(String s) {
    if (result.problems.length < 20) result.problems.add(s);
  }

  final stack = [Directory(src)];
  while (stack.isNotEmpty) {
    final dir = stack.removeLast();
    for (final e in _list(dir)) {
      final rel = p.relative(e.path, from: src);
      final other = p.join(dst, rel);
      if (e is Link) {
        if (!Link(other).existsSync()) problem('missing link $rel');
      } else if (e is Directory) {
        if (!Directory(other).existsSync()) {
          problem('missing folder $rel');
        } else {
          stack.add(e);
        }
      } else if (e is File) {
        result.checked++;
        final copy = File(other);
        if (!copy.existsSync()) {
          problem('missing $rel');
          continue;
        }
        final size = e.lengthSync();
        if (copy.lengthSync() != size) {
          problem('size differs: $rel');
          continue;
        }
        if (result.checked % 25 == 1 && size > 0) {
          result.hashed++;
          if (_quickHash(e.path) != _quickHash(other)) {
            problem('content differs: $rel');
          }
        }
      }
    }
  }
  return result;
}
