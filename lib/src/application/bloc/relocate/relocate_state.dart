import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/data/fs/cold_folders.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocator.dart';

class RelocateState extends BaseBlocState {
  RelocateState({
    this.targetRoot,
    this.statuses,
    this.statusError,
    this.sizes = const {},
    this.records = const [],
    this.wslDistros = const [],
    this.coldSearching = false,
    this.coldFolders,
    this.coldError,
    this.jobTitle,
    this.jobStep = '',
  });

  /// The folder moved data goes to, e.g. `D:\Pruno`.
  final String? targetRoot;

  /// Null while loading.
  final List<CacheStatus>? statuses;
  final String? statusError;

  /// Measured folder sizes by path.
  final Map<String, int> sizes;
  final List<RelocationRecord> records;
  final List<WslDistro> wslDistros;
  final bool coldSearching;
  final List<ColdFolder>? coldFolders;
  final String? coldError;

  /// Title of the running move, or null when none runs.
  final String? jobTitle;
  final String jobStep;

  bool get jobRunning => jobTitle != null;

  List<RelocationRecord> get movedFolders => [
    for (final r in records)
      if (r.kind == RelocationKind.folder && r.state == RelocationState.moved)
        r,
  ];

  RelocationRecord? wslRecord(String distro) => records
      .where(
        (r) =>
            r.kind == RelocationKind.wsl &&
            r.cacheId == distro &&
            r.state == RelocationState.moved,
      )
      .lastOrNull;

  @override
  RelocateState copyWith({
    String? targetRoot,
    List<CacheStatus>? statuses,
    String? statusError,
    Map<String, int>? sizes,
    List<RelocationRecord>? records,
    List<WslDistro>? wslDistros,
    bool? coldSearching,
    List<ColdFolder>? coldFolders,
    String? coldError,
    bool clearColdError = false,
    String? jobTitle,
    bool clearJob = false,
    String? jobStep,
  }) {
    return RelocateState(
      targetRoot: targetRoot ?? this.targetRoot,
      statuses: statuses ?? this.statuses,
      statusError: statusError ?? this.statusError,
      sizes: sizes ?? this.sizes,
      records: records ?? this.records,
      wslDistros: wslDistros ?? this.wslDistros,
      coldSearching: coldSearching ?? this.coldSearching,
      coldFolders: coldFolders ?? this.coldFolders,
      coldError: clearColdError ? null : (coldError ?? this.coldError),
      jobTitle: clearJob ? null : (jobTitle ?? this.jobTitle),
      jobStep: jobStep ?? this.jobStep,
    );
  }
}
