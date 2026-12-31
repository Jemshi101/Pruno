import 'package:path/path.dart' as p;

/// [selected] without paths that sit inside another selected path, so each
/// folder is handled once.
List<String> outermostPaths(Iterable<String> selected) {
  final all = selected.toList()..sort((a, b) => a.length.compareTo(b.length));
  final out = <String>[];
  for (final path in all) {
    if (!out.any((o) => o == path || p.isWithin(o, path))) out.add(path);
  }
  return out;
}
