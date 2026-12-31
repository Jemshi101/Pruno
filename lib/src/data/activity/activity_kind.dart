/// What an activity log entry is about, for filtering and icons.
enum ActivityKind {
  cleaning,
  removed,
  moves,
  links,
  analysis,
  settings,
  errors,
  other,
}

/// An entry's kind and the path it is about, if any.
class ActivityFacts {
  const ActivityFacts(this.kind, [this.path]);

  final ActivityKind kind;
  final String? path;
}

final _errors = RegExp(
  '^(Error:|  skipped:)|failed|^Could not |^Not moved |exited with code|cancelled',
);

/// Known messages, first match wins. A path, when present, is group 1.
final _patterns = <(RegExp, ActivityKind)>[
  (RegExp(r'^Moved to (?:Recycle Bin|Trash): (.+)$'), ActivityKind.removed),
  (RegExp('^Could not move (.+?): '), ActivityKind.removed),
  (
    RegExp(r'^Not moved \(protected system location\): (.+)$'),
    ActivityKind.removed,
  ),
  (RegExp(r'^Deleted (.+?) \('), ActivityKind.removed),
  (RegExp('^Deleting (.+) failed: '), ActivityKind.removed),
  (RegExp('^Linked (.+?) -> '), ActivityKind.links),
  (RegExp(r'^Removed link (.+?) \(target kept\)'), ActivityKind.links),
  (
    RegExp(r'^Moved folder .+ → (.+?)(?: \(link left behind\))?$'),
    ActivityKind.moves,
  ),
  (RegExp(r'^Moved back .+ → (.+?)(?:\. .*)?$'), ActivityKind.moves),
  (RegExp('^Moved .+ to (.+?) and set '), ActivityKind.moves),
  (RegExp(r'^Copied and verified .*: .+ → (.+)$'), ActivityKind.moves),
  (RegExp('^Moved WSL distro'), ActivityKind.moves),
  (RegExp(r'^Analyzing space in (.+)$'), ActivityKind.analysis),
  (RegExp('^Analyzed (.+?): '), ActivityKind.analysis),
  (RegExp(r'^Looking for duplicate files in (.+)$'), ActivityKind.analysis),
  (RegExp(r'^Found \d+ (duplicate|folders)'), ActivityKind.analysis),
  (
    RegExp(r'^(Excluded from cleaning and moving|No longer excluded): (.+)$'),
    ActivityKind.settings,
  ),
  (RegExp(r'^Project folder (?:added|removed): (.+)$'), ActivityKind.settings),
  (
    RegExp('^(Automation saved|Scheduled|Low space alert)'),
    ActivityKind.settings,
  ),
  (
    RegExp(
      '^(Scan |Dry run |Cleaning |Would run|Running:|Asking for an admin|'
      'Shutting down WSL)',
    ),
    ActivityKind.cleaning,
  ),
  (RegExp(r'\]: (Would free|Freed) '), ActivityKind.cleaning),
];

/// Reads what [message] is about. Errors are their own kind, whatever they
/// concern, so they are easy to find.
ActivityFacts activityFacts(String message) {
  for (final (re, kind) in _patterns) {
    final m = re.firstMatch(message);
    if (m == null) continue;
    final path = m.groupCount == 0 ? null : m.group(m.groupCount == 2 ? 2 : 1);
    final looksLikePath =
        path != null &&
        (path.startsWith('/') || RegExp(r'^[A-Za-z]:\\').hasMatch(path));
    return ActivityFacts(
      _errors.hasMatch(message) ? ActivityKind.errors : kind,
      looksLikePath ? path : null,
    );
  }
  return ActivityFacts(
    _errors.hasMatch(message) ? ActivityKind.errors : ActivityKind.other,
  );
}
