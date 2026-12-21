import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:pruno/src/data/model/models.dart';

List<CleanupRule> parseRules(String json) {
  final data = jsonDecode(json) as Map<String, dynamic>;
  return (data['rules'] as List)
      .cast<Map<String, dynamic>>()
      .map(CleanupRule.fromJson)
      .toList();
}

/// Turns rule paths into existing absolute paths: expands variables (paths
/// with an unset variable are dropped), expands `*` segments, and removes
/// duplicates (e.g. PUB_CACHE pointing at the default location).
List<String> resolvePaths(
  List<String> patterns, {
  required String? Function(String) expand,
  required bool caseInsensitive,
}) {
  final seen = <String>{};
  final out = <String>[];
  for (final pattern in patterns) {
    final expanded = expand(pattern);
    if (expanded == null) continue;
    for (final path in expandWildcards(p.normalize(expanded))) {
      final key = caseInsensitive ? path.toLowerCase() : path;
      if (seen.add(key)) out.add(path);
    }
  }
  return out;
}

/// Expands whole-segment `*` wildcards (`C:\Users\*\AppData`) against the
/// filesystem and returns only paths that exist.
List<String> expandWildcards(String path) {
  final parts = p.split(path);
  var current = <String>[parts.first];
  for (final part in parts.skip(1)) {
    final next = <String>[];
    for (final base in current) {
      if (part.contains('*')) {
        final re = RegExp(
          '^${RegExp.escape(part).replaceAll(r'\*', '.*')}\$',
          caseSensitive: false,
        );
        try {
          for (final e in Directory(base).listSync(followLinks: false)) {
            if (e is! Link && re.hasMatch(p.basename(e.path))) next.add(e.path);
          }
        } on FileSystemException {
          // unreadable: no matches
        }
      } else {
        next.add(p.join(base, part));
      }
    }
    current = next;
  }
  return current
      .where(
        (x) =>
            FileSystemEntity.typeSync(x, followLinks: false) !=
            FileSystemEntityType.notFound,
      )
      .toList();
}
