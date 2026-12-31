import 'package:path/path.dart' as p;
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/data/fs/cold_folders.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/fs/package_versions.dart';

/// A rarely used folder, or a file or folder inside one, as the list shows
/// it.
class ColdItem {
  const ColdItem({
    required this.path,
    required this.bytes,
    required this.isDir,
    this.changed,
    this.tag,
  });

  ColdItem.folder(ColdFolder f, ProjectUsage? usage)
    : this(
        path: f.path,
        bytes: f.bytes,
        isDir: true,
        changed: f.lastUsed,
        tag: packageTagFor(f.path, usage),
      );

  ColdItem.entry(FolderEntry e, ProjectUsage? usage)
    : this(
        path: e.path,
        bytes: e.bytes,
        isDir: e.isDir,
        changed: e.newest,
        tag: e.isDir ? packageTagFor(e.path, usage) : null,
      );

  final String path;
  final int bytes;
  final bool isDir;

  /// When the newest file inside last changed.
  final DateTime? changed;

  /// Set when this is one version of a package in a cache.
  final PackageTag? tag;
}

/// Items shown together: the versions of one package, or folders that sit
/// side by side (like several NDK or SDK versions).
class ColdGroup {
  ColdGroup(this.key, this.label, this.items);

  final String key;

  /// The package name, or the folder they all sit in.
  final String label;
  final List<ColdItem> items;

  bool get isGroup => items.length > 1;
  bool get isPackage => items.first.tag != null;

  int get bytes => items.fold(0, (s, i) => s + i.bytes);

  DateTime? get newest => items
      .map((i) => i.changed)
      .whereType<DateTime>()
      .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

  int get usedCount => items.where((i) => i.tag?.used == true).length;
  int get unusedCount => items.where((i) => i.tag?.used == false).length;
}

/// Groups [items]: versions of the same package together, and, when
/// [bySiblings], folders that share a parent folder. Groups and the items
/// in them follow [sort].
List<ColdGroup> groupColdItems(
  List<ColdItem> items,
  EntrySort sort, {
  bool bySiblings = false,
}) {
  final groups = <String, ColdGroup>{};
  for (final item in items) {
    final tag = item.tag;
    final key = tag != null
        ? 'package:${tag.ecosystem.name}:${tag.package}'
        : bySiblings
        ? 'dir:${p.dirname(item.path)}'
        : 'item:${item.path}';
    final label = tag?.package ?? p.dirname(item.path);
    (groups[key] ??= ColdGroup(key, label, [])).items.add(item);
  }
  int byItem(ColdItem a, ColdItem b) => sort == EntrySort.size
      ? b.bytes.compareTo(a.bytes)
      : compareOldestFirst(a.changed, b.changed);
  int byGroup(ColdGroup a, ColdGroup b) => sort == EntrySort.size
      ? b.bytes.compareTo(a.bytes)
      : compareOldestFirst(a.newest, b.newest);
  for (final g in groups.values) {
    g.items.sort(byItem);
  }
  return groups.values.toList()..sort(byGroup);
}

/// [selected] without paths that sit inside another selected path, so each
/// folder is moved once.
List<String> outermostPaths(Iterable<String> selected) {
  final all = selected.toList()..sort((a, b) => a.length.compareTo(b.length));
  final out = <String>[];
  for (final path in all) {
    if (!out.any((o) => o == path || p.isWithin(o, path))) out.add(path);
  }
  return out;
}
