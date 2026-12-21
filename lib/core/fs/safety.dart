import 'package:path/path.dart' as p;

/// The last line of defence before anything is deleted.
///
/// A target may be deleted only when it lies strictly inside [allowedRoot]
/// and is neither equal to nor an ancestor of a protected path (drive roots,
/// Windows, Program Files, the user profile, …).
bool isSafeToDelete(
  String target, {
  required String allowedRoot,
  required List<String> protectedPaths,
  required bool caseInsensitive,
}) {
  String norm(String s) {
    final n = p.normalize(p.absolute(s));
    return caseInsensitive ? n.toLowerCase() : n;
  }

  final t = norm(target);
  final root = norm(allowedRoot);
  if (!p.isWithin(root, t)) return false;
  for (final protected in protectedPaths) {
    final pp = norm(protected);
    if (t == pp || p.isWithin(t, pp)) return false;
  }
  return true;
}
