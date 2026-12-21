import 'package:pruno/src/data/model/models.dart';

/// A developer cache that can be moved by pointing an environment variable
/// at a new folder. Defined in `assets/relocate/<os>.json`.
class CacheLocationDef {
  const CacheLocationDef({
    required this.id,
    required this.name,
    required this.envVar,
    required this.defaultPath,
    required this.folderName,
    this.pathEntries = const [],
    this.processes = const [],
    this.slowOnHdd = false,
    this.verify,
    this.verifyOutputContainsTarget = false,
    this.note,
  });

  final String id;
  final String name;
  final String envVar;

  /// Where the tool keeps the cache when [envVar] is unset.
  final String defaultPath;

  /// Folder name used under `<target>/caches/`.
  final String folderName;

  /// Sub-folders that may be on the user's PATH (e.g. pub's `bin`); their
  /// PATH entries are rewritten to the new location.
  final List<String> pathEntries;

  /// Programs that must be closed while the cache moves.
  final List<String> processes;

  /// Builds get noticeably slower when this cache sits on a hard disk.
  final bool slowOnHdd;

  /// Command run with the new environment to prove the tool sees the move.
  final RuleCommand? verify;
  final bool verifyOutputContainsTarget;
  final String? note;

  factory CacheLocationDef.fromJson(Map<String, dynamic> j) => CacheLocationDef(
    id: j['id'] as String,
    name: j['name'] as String,
    envVar: j['envVar'] as String,
    defaultPath: j['defaultPath'] as String,
    folderName: j['folderName'] as String,
    pathEntries: (j['pathEntries'] as List? ?? const []).cast<String>(),
    processes: (j['processes'] as List? ?? const []).cast<String>(),
    slowOnHdd: j['slowOnHdd'] as bool? ?? false,
    verify: j['verify'] == null
        ? null
        : RuleCommand.fromJson(j['verify'] as Map<String, dynamic>),
    verifyOutputContainsTarget:
        j['verifyOutputContainsTarget'] as bool? ?? false,
    note: j['note'] as String?,
  );
}

enum RelocationKind { cache, folder, wsl }

enum RelocationState { inProgress, moved, restored }

/// One move, recorded before anything changes so it can always be undone.
class RelocationRecord {
  RelocationRecord({
    required this.id,
    required this.kind,
    required this.source,
    required this.target,
    required this.movedAt,
    this.cacheId,
    this.envBefore = const {},
    this.pathEntriesMoved = const [],
    this.linkLeft = false,
    this.bytes = 0,
    this.state = RelocationState.inProgress,
    this.warning,
  });

  final String id;
  final RelocationKind kind;
  final String source;
  final String target;
  final DateTime movedAt;
  final String? cacheId;

  /// Raw user environment values before the move (null = was not set).
  final Map<String, String?> envBefore;

  /// PATH sub-folders that were rewritten from source to target.
  final List<String> pathEntriesMoved;

  /// A junction/symlink was left at [source] pointing to [target].
  final bool linkLeft;
  final int bytes;
  RelocationState state;
  String? warning;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'source': source,
    'target': target,
    'movedAt': movedAt.toIso8601String(),
    'cacheId': cacheId,
    'envBefore': envBefore,
    'pathEntriesMoved': pathEntriesMoved,
    'linkLeft': linkLeft,
    'bytes': bytes,
    'state': state.name,
    'warning': warning,
  };

  factory RelocationRecord.fromJson(Map<String, dynamic> j) => RelocationRecord(
    id: j['id'] as String,
    kind: RelocationKind.values.byName(j['kind'] as String),
    source: j['source'] as String,
    target: j['target'] as String,
    movedAt: DateTime.parse(j['movedAt'] as String),
    cacheId: j['cacheId'] as String?,
    envBefore: (j['envBefore'] as Map<String, dynamic>? ?? const {})
        .cast<String, String?>(),
    pathEntriesMoved: (j['pathEntriesMoved'] as List? ?? const [])
        .cast<String>(),
    linkLeft: j['linkLeft'] as bool? ?? false,
    bytes: j['bytes'] as int? ?? 0,
    state: RelocationState.values.byName(j['state'] as String),
    warning: j['warning'] as String?,
  );
}

class RelocationException implements Exception {
  RelocationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Thrown when programs that use the data are still running.
class ProgramsRunningException extends RelocationException {
  ProgramsRunningException(this.programs)
    : super('Close these programs first: ${programs.join(', ')}');
  final List<String> programs;
}
