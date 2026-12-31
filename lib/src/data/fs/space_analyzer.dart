/// Builds a size tree of a folder for the space map, plus a list of the
/// largest files. Runs inside an isolate; progress goes out over a SendPort.
library;

import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

class FolderNode {
  FolderNode({
    required this.path,
    required this.name,
    required this.size,
    required this.isDir,
    this.children = const [],
    this.otherCount = 0,
    this.modified,
  });

  final String path;
  final String name;
  final int size;
  final bool isDir;

  /// Largest children first. Small ones are folded into one "other" node.
  final List<FolderNode> children;

  /// Non-zero for the synthetic node that groups many small items.
  final int otherCount;

  /// When the file, or the newest file inside the folder, last changed.
  final DateTime? modified;

  bool get isOther => otherCount > 0;
}

class FileEntry {
  const FileEntry(this.path, this.size, this.modified);
  final String path;
  final int size;
  final DateTime modified;
}

class ScanProgress {
  const ScanProgress(this.files, this.bytes, this.currentPath);
  final int files;
  final int bytes;
  final String currentPath;
}

class SpaceReport {
  const SpaceReport(this.root, this.largestFiles, this.unreadableFolders);
  final FolderNode root;
  final List<FileEntry> largestFiles;
  final int unreadableFolders;

  /// The report with [gone] (and everything inside them) taken out, and
  /// the sizes of every folder above them reduced to match. Folders with
  /// nothing gone inside are kept as they are.
  SpaceReport without(Set<String> gone, {bool caseInsensitive = false}) {
    String norm(String s) {
      final n = p.normalize(s);
      return caseInsensitive ? n.toLowerCase() : n;
    }

    final targets = gone.map(norm).toSet();
    bool isGone(String path) {
      final n = norm(path);
      return targets.any((t) => n == t || p.isWithin(t, n));
    }

    bool hasGoneInside(String path) {
      final n = norm(path);
      return targets.any((t) => p.isWithin(n, t));
    }

    FolderNode prune(FolderNode node) {
      if (!node.isDir || !hasGoneInside(node.path)) return node;
      final children = [
        for (final c in node.children)
          if (c.isOther || !isGone(c.path)) prune(c),
      ]..sort((a, b) => b.size.compareTo(a.size));
      final removed =
          node.children.fold<int>(0, (sum, c) => sum + c.size) -
          children.fold<int>(0, (sum, c) => sum + c.size);
      return FolderNode(
        path: node.path,
        name: node.name,
        size: node.size - removed,
        isDir: true,
        children: children,
        otherCount: node.otherCount,
        modified: node.modified,
      );
    }

    return SpaceReport(
      isGone(root.path) ? root : prune(root),
      [
        for (final f in largestFiles)
          if (!isGone(f.path)) f,
      ],
      unreadableFolders,
    );
  }
}

/// Children smaller than this are grouped into "N smaller items".
const _keepThreshold = 1024 * 1024;
const _maxChildren = 150;
const _largestKeep = 300;

SpaceReport analyzeSpace(String root, {SendPort? progress}) {
  var files = 0;
  var bytes = 0;
  var unreadable = 0;
  var largest = <FileEntry>[];
  var largestMin = 0;

  void addLargest(FileEntry f) {
    if (largest.length >= _largestKeep && f.size <= largestMin) return;
    largest.add(f);
    if (largest.length > _largestKeep * 3) {
      largest.sort((a, b) => b.size.compareTo(a.size));
      largest = largest.sublist(0, _largestKeep);
      largestMin = largest.last.size;
    }
  }

  FolderNode scan(Directory dir) {
    List<FileSystemEntity> entries;
    try {
      entries = dir.listSync(followLinks: false);
    } on FileSystemException {
      unreadable++;
      entries = const [];
    }

    final children = <FolderNode>[];
    var total = 0;
    DateTime? newest;
    void seen(DateTime? t) {
      if (t != null && (newest == null || t.isAfter(newest!))) newest = t;
    }

    for (final e in entries) {
      if (e is Link) continue;
      if (e is Directory) {
        final child = scan(e);
        total += child.size;
        seen(child.modified);
        children.add(child);
      } else if (e is File) {
        try {
          final stat = e.statSync();
          total += stat.size;
          seen(stat.modified);
          files++;
          bytes += stat.size;
          if (stat.size >= 10 * 1024 * 1024) {
            addLargest(FileEntry(e.path, stat.size, stat.modified));
          }
          if (stat.size >= _keepThreshold) {
            children.add(
              FolderNode(
                path: e.path,
                name: p.basename(e.path),
                size: stat.size,
                isDir: false,
                modified: stat.modified,
              ),
            );
          }
          if (files % 2000 == 0) {
            progress?.send(ScanProgress(files, bytes, dir.path));
          }
        } on FileSystemException {
          // locked or vanished
        }
      }
    }

    // Keep the biggest children; fold the rest (including small files that
    // were never added) into one node so the tree stays small.
    children.sort((a, b) => b.size.compareTo(a.size));
    final kept = children
        .where((c) => c.size >= _keepThreshold)
        .take(_maxChildren)
        .toList();
    final keptSize = kept.fold(0, (s, c) => s + c.size);
    final rest = total - keptSize;
    if (rest > 0) {
      final restCount = entries.length - kept.length;
      kept.add(
        FolderNode(
          path: dir.path,
          name: '$restCount smaller items',
          size: rest,
          isDir: false,
          otherCount: restCount < 1 ? 1 : restCount,
        ),
      );
    }
    return FolderNode(
      path: dir.path,
      name: p.basename(dir.path),
      size: total,
      isDir: true,
      children: kept,
      modified: newest,
    );
  }

  final tree = scan(Directory(root));
  largest.sort((a, b) => b.size.compareTo(a.size));
  if (largest.length > _largestKeep) largest = largest.sublist(0, _largestKeep);
  progress?.send(ScanProgress(files, bytes, root));
  return SpaceReport(
    FolderNode(
      path: root,
      name: root,
      size: tree.size,
      isDir: true,
      children: tree.children,
      modified: tree.modified,
    ),
    largest,
    unreadable,
  );
}
