import 'package:pruno/src/application/bloc/relocate/cold_view.dart';
import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/data/fs/cold_folders.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/fs/package_versions.dart';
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
    this.coldSort = EntrySort.size,
    this.coldOpen = const {},
    this.coldEntries = const {},
    this.coldLoading = const {},
    this.coldSelected = const {},
    this.coldUsage,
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

  /// Order of the rarely used folders and what is inside them.
  final EntrySort coldSort;

  /// Folders and groups the user opened.
  final Set<String> coldOpen;

  /// What is inside each opened folder.
  final Map<String, List<FolderEntry>> coldEntries;

  /// Opened folders still being read.
  final Set<String> coldLoading;

  /// Folders ticked for moving.
  final Set<String> coldSelected;

  /// Which package versions the project folders use, when there are any.
  final ProjectUsage? coldUsage;

  /// The ticked folders, without any inside another ticked one.
  List<String> get coldToMove => outermostPaths(coldSelected);

  /// Bytes of the ticked folders, counted once.
  int get coldSelectedBytes {
    final sizes = <String, int>{
      for (final f in coldFolders ?? const <ColdFolder>[]) f.path: f.bytes,
      for (final list in coldEntries.values)
        for (final e in list) e.path: e.bytes,
    };
    return coldToMove.fold(0, (s, path) => s + (sizes[path] ?? 0));
  }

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
    EntrySort? coldSort,
    Set<String>? coldOpen,
    Map<String, List<FolderEntry>>? coldEntries,
    Set<String>? coldLoading,
    Set<String>? coldSelected,
    ProjectUsage? coldUsage,
    bool clearColdUsage = false,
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
      coldSort: coldSort ?? this.coldSort,
      coldOpen: coldOpen ?? this.coldOpen,
      coldEntries: coldEntries ?? this.coldEntries,
      coldLoading: coldLoading ?? this.coldLoading,
      coldSelected: coldSelected ?? this.coldSelected,
      coldUsage: clearColdUsage ? null : (coldUsage ?? this.coldUsage),
      jobTitle: clearJob ? null : (jobTitle ?? this.jobTitle),
      jobStep: jobStep ?? this.jobStep,
    );
  }
}
