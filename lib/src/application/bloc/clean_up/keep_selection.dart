import 'package:path/path.dart' as p;
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';

/// Ticking and unticking files and folders inside a [ScanItem].
///
/// The item stores only what the user keeps ([ScanItem.kept]): the topmost
/// unticked entries. [entries] holds each listed folder's children, by
/// folder path.
class KeepSelection {
  KeepSelection(this.item, this.entries);

  final ScanItem item;
  final Map<String, List<FolderEntry>> entries;

  static bool _isAtOrInside(String path, String folder) =>
      p.equals(path, folder) || p.isWithin(folder, path);

  /// true: will be deleted; false: kept; null: some parts inside are kept.
  bool? stateOf(String path) {
    if (!item.selected) return false;
    for (final k in item.kept.keys) {
      if (_isAtOrInside(path, k)) return false;
    }
    if (item.kept.keys.any((k) => p.isWithin(path, k))) return null;
    return true;
  }

  /// How much of [path], [bytes] in size, will be deleted.
  int selectedBytesOf(String path, int bytes) {
    final state = stateOf(path);
    if (state == false) return 0;
    if (state == true) return bytes;
    final kept = item.kept.entries
        .where((k) => p.isWithin(path, k.key))
        .fold(0, (s, k) => s + k.value);
    return (bytes - kept).clamp(0, bytes);
  }

  /// Ticks ([value] true) or unticks [path], [bytes] in size.
  void set(String path, int bytes, {required bool value}) {
    item.kept.removeWhere((k, _) => _isAtOrInside(k, path));
    if (!value) {
      if (p.equals(path, item.path)) {
        item.selected = false;
      } else {
        item.kept[path] = bytes;
      }
      return;
    }
    if (!item.selected) {
      // Everything was kept: start from "keep the whole item".
      item.selected = true;
      item.kept.clear();
      if (p.equals(path, item.path)) return;
      item.kept[item.path] = item.sizeBytes;
    }
    final keptAncestor = item.kept.keys
        .where((k) => p.isWithin(k, path))
        .firstOrNull;
    if (keptAncestor != null) _unkeepDownTo(keptAncestor, path);
  }

  /// [path] sits inside the kept folder [ancestor]: keep everything on the
  /// way down except the branch that leads to [path].
  void _unkeepDownTo(String ancestor, String path) {
    final kept = Map.of(item.kept)..remove(ancestor);
    var dir = ancestor;
    while (!p.equals(dir, path)) {
      final children = entries[dir];
      final next = children
          ?.where((c) => _isAtOrInside(path, c.path))
          .firstOrNull;
      if (children == null || next == null) return; // not listed: no change
      for (final c in children) {
        if (c != next) kept[c.path] = c.bytes;
      }
      dir = next.path;
    }
    item.kept
      ..clear()
      ..addAll(kept);
  }

  /// [path] (the item or something inside it) was deleted, freeing [freed]:
  /// shrink the sizes above it and forget what was kept inside it.
  void deleted(String path, int freed) {
    item.kept.removeWhere((k, _) => _isAtOrInside(k, path));
    item.sizeBytes = (item.sizeBytes - freed).clamp(0, item.sizeBytes);
  }
}
