import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';

class ExploreState extends BaseBlocState {
  ExploreState({
    this.root,
    this.analyzing = false,
    this.progress,
    this.report,
    this.path = const [],
    this.findingDuplicates = false,
    this.duplicates,
    this.selected = const {},
    this.removed = const {},
    this.error,
    this.largestSort = EntrySort.size,
    this.largestByFolder = true,
    this.openFolders = const {},
    this.duplicatesSort = EntrySort.size,
    this.closedGroups = const {},
  });

  final String? root;
  final bool analyzing;
  final ScanProgress? progress;
  final SpaceReport? report;

  /// Drill-down path in the space map; last entry is the folder shown.
  final List<FolderNode> path;
  final bool findingDuplicates;
  final List<DuplicateGroup>? duplicates;

  /// Paths ticked in the largest-files and duplicates lists.
  final Set<String> selected;

  /// Paths moved to the trash since the last analysis (hidden from views).
  final Set<String> removed;
  final String? error;

  /// Order of the largest files (and their folders).
  final EntrySort largestSort;

  /// Largest files grouped by folder, or one flat list.
  final bool largestByFolder;

  /// Folders opened in the grouped largest-files list.
  final Set<String> openFolders;

  /// Order of the duplicate groups.
  final EntrySort duplicatesSort;

  /// Duplicate groups shown closed, by [DuplicateGroup.key].
  final Set<String> closedGroups;

  /// A fresh state for [root] that keeps how the user likes lists shown.
  ExploreState restartedAt(
    String? root, {
    bool analyzing = false,
    List<DuplicateGroup>? duplicates,
  }) => ExploreState(
    root: root,
    analyzing: analyzing,
    duplicates: duplicates,
    largestSort: largestSort,
    largestByFolder: largestByFolder,
    duplicatesSort: duplicatesSort,
  );

  bool get busy => analyzing || findingDuplicates;

  FolderNode? get current => path.isEmpty ? report?.root : path.last;

  /// Duplicate groups where every remaining copy is ticked.
  List<DuplicateGroup> get groupsWithNoCopyLeft => [
    for (final g in duplicates ?? const <DuplicateGroup>[])
      if (g.files
          .where((f) => !removed.contains(f.path))
          .every((f) => selected.contains(f.path)))
        g,
  ];

  @override
  ExploreState copyWith({
    String? root,
    bool? analyzing,
    ScanProgress? progress,
    SpaceReport? report,
    List<FolderNode>? path,
    bool? findingDuplicates,
    List<DuplicateGroup>? duplicates,
    bool clearDuplicates = false,
    Set<String>? selected,
    Set<String>? removed,
    String? error,
    bool clearError = false,
    EntrySort? largestSort,
    bool? largestByFolder,
    Set<String>? openFolders,
    EntrySort? duplicatesSort,
    Set<String>? closedGroups,
  }) {
    return ExploreState(
      root: root ?? this.root,
      analyzing: analyzing ?? this.analyzing,
      progress: progress ?? this.progress,
      report: report ?? this.report,
      path: path ?? this.path,
      findingDuplicates: findingDuplicates ?? this.findingDuplicates,
      duplicates: clearDuplicates ? null : (duplicates ?? this.duplicates),
      selected: selected ?? this.selected,
      removed: removed ?? this.removed,
      error: clearError ? null : (error ?? this.error),
      largestSort: largestSort ?? this.largestSort,
      largestByFolder: largestByFolder ?? this.largestByFolder,
      openFolders: openFolders ?? this.openFolders,
      duplicatesSort: duplicatesSort ?? this.duplicatesSort,
      closedGroups: closedGroups ?? this.closedGroups,
    );
  }
}
