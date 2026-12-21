import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/data/fs/background.dart';
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
import 'package:pruno/src/utils/extensions.dart';

class ExploreState {
  const ExploreState({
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

  bool get busy => analyzing || findingDuplicates;
  FolderNode? get current => path.isEmpty ? report?.root : path.last;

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
  }) => ExploreState(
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
  );
}

class ExploreController extends Notifier<ExploreState> {
  @override
  ExploreState build() => const ExploreState();

  void setRoot(String root) {
    if (state.busy) return;
    state = ExploreState(root: root);
  }

  Future<void> analyze() async {
    final root = state.root;
    if (root == null || state.busy) return;
    state = ExploreState(root: root, analyzing: true, duplicates: state.duplicates);
    final log = ref.read(activityLogProvider.notifier)..add('Analyzing space in $root');
    try {
      final report = await analyzeSpaceInBackground(root, (p) => state = state.copyWith(progress: p));
      state = state.copyWith(analyzing: false, report: report, path: const []);
      log.add('Analyzed $root: ${formatBytes(report.root.size)}'
          '${report.unreadableFolders > 0 ? ', ${report.unreadableFolders} folders not readable' : ''}');
    } catch (e) {
      state = state.copyWith(analyzing: false, error: 'Analysis failed: $e');
    }
  }

  Future<void> findDuplicates() async {
    final root = state.root;
    if (root == null || state.busy) return;
    final platform = ref.read(platformServiceProvider);
    state = state.copyWith(findingDuplicates: true, clearDuplicates: true, clearError: true, selected: const {});
    final log = ref.read(activityLogProvider.notifier)..add('Looking for duplicate files in $root');
    try {
      final groups = await findDuplicatesInBackground(
        roots: [root],
        excludes: platform.walkExcludes,
        caseInsensitive: platform.caseInsensitivePaths,
        onProgress: (p) => state = state.copyWith(progress: p),
      );
      final wasted = groups.fold(0, (s, g) => s + g.wastedBytes);
      state = state.copyWith(findingDuplicates: false, duplicates: groups);
      log.add('Found ${groups.length} duplicate groups (${formatBytes(wasted)} reclaimable)');
    } catch (e) {
      state = state.copyWith(findingDuplicates: false, error: 'Duplicate search failed: $e');
    }
  }

  void open(FolderNode node) {
    if (!node.isDir || node.isOther) return;
    state = state.copyWith(path: [...state.path, node]);
  }

  /// Goes back to breadcrumb [index]; -1 is the analyzed root.
  void goTo(int index) => state = state.copyWith(path: state.path.sublist(0, index + 1));

  void toggle(String path, bool value) {
    final next = {...state.selected};
    value ? next.add(path) : next.remove(path);
    state = state.copyWith(selected: next);
  }

  void setSelection(Set<String> paths) => state = state.copyWith(selected: paths);

  /// Ticks every copy except the oldest in each duplicate group.
  void selectAllButOldest() {
    final groups = state.duplicates ?? const [];
    state = state.copyWith(selected: {
      for (final g in groups)
        for (final f in g.files.skip(1))
          if (!state.removed.contains(f.path)) f.path,
    });
  }

  /// Duplicate groups where every remaining copy is ticked.
  List<DuplicateGroup> groupsWithNoCopyLeft(Set<String> paths) => [
    for (final g in state.duplicates ?? const <DuplicateGroup>[])
      if (g.files.where((f) => !state.removed.contains(f.path)).every((f) => paths.contains(f.path)))
        g,
  ];

  /// Moves [paths] to the Recycle Bin. Returns (moved, failed).
  Future<(int, int)> trash(List<String> paths) async {
    final platform = ref.read(platformServiceProvider);
    final drives = await ref.read(drivesProvider.future);
    final log = ref.read(activityLogProvider.notifier);
    final allowed = paths.where((x) => platform.isUserDeletable(x, drives)).toList();
    for (final blocked in paths.where((x) => !allowed.contains(x))) {
      log.add('Not moved (protected system location): $blocked');
    }
    final failures = await platform.moveToTrash(allowed);
    final moved = allowed.where((x) => !failures.containsKey(x)).toSet();
    for (final x in moved) {
      log.add('Moved to Recycle Bin: $x');
    }
    for (final MapEntry(key: x, value: why) in failures.entries) {
      log.add('Could not move $x: $why');
    }
    state = state.copyWith(
      removed: {...state.removed, ...moved},
      selected: state.selected.difference(moved),
    );
    ref.invalidate(drivesProvider);
    return (moved.length, paths.length - moved.length);
  }
}

final exploreControllerProvider = NotifierProvider<ExploreController, ExploreState>(ExploreController.new);
