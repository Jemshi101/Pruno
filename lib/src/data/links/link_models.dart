/// What kind of link Pruno made.
enum LinkKind {
  /// A folder link: a directory junction on Windows, a symlink elsewhere.
  folder,

  /// A symbolic link to a file.
  file,

  /// A hard link: a second name for the same file, on the same drive.
  hard,
}

/// A link Pruno created: opening [link] opens [target].
class LinkRecord {
  LinkRecord({
    required this.id,
    required this.link,
    required this.target,
    required this.kind,
    required this.createdAt,
    this.replaced = false,
  });

  factory LinkRecord.fromJson(Map<String, dynamic> j) => LinkRecord(
    id: j['id'] as String,
    link: j['link'] as String,
    target: j['target'] as String,
    kind: LinkKind.values.byName(j['kind'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String),
    replaced: j['replaced'] as bool? ?? false,
  );

  final String id;
  final String link;
  final String target;
  final LinkKind kind;
  final DateTime createdAt;

  /// Something stood at [link] before and was moved to the Recycle Bin.
  final bool replaced;

  Map<String, dynamic> toJson() => {
    'id': id,
    'link': link,
    'target': target,
    'kind': kind.name,
    'createdAt': createdAt.toIso8601String(),
    'replaced': replaced,
  };
}

/// Why a link can't be made from the chosen paths.
enum LinkProblem {
  /// The folder or file to link to does not exist.
  targetMissing,

  /// The link and the target are the same path.
  samePath,

  /// The link would sit inside the folder it points to.
  linkInsideTarget,

  /// The target is inside what the link would replace.
  targetInsideLink,

  /// The link location is (or contains) a protected system location.
  protectedLocation,

  /// The link location is already a link to this target.
  alreadyLinked,
}

/// What Pruno found out about a link location and target.
class LinkCheck {
  const LinkCheck({
    this.problem,
    this.targetIsFolder = false,
    this.linkExists = false,
    this.linkIsLink = false,
    this.sameDrive = false,
  });

  final LinkProblem? problem;
  final bool targetIsFolder;

  /// Something already stands at the link location.
  final bool linkExists;

  /// ... and it is itself a link (replacing it removes only that link).
  final bool linkIsLink;

  /// Link and target are on the same drive (needed for a hard link).
  final bool sameDrive;

  bool get canCreate => problem == null;
}

/// Whether a link Pruno made still works.
enum LinkHealth { ok, targetMissing, linkMissing }

/// Windows refused a file symbolic link: it needs Developer Mode or admin
/// rights.
class FileLinkNotAllowedException implements Exception {
  @override
  String toString() =>
      'Windows needs Developer Mode or admin rights for file links';
}
