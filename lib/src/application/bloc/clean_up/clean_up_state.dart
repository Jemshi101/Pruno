import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';

export 'package:pruno/src/application/core/entry_sort.dart';

enum ScanStatus { idle, scanning, scanned, cleaning, cleaned }

class CleanUpState extends BaseBlocState {
  CleanUpState({
    this.status = ScanStatus.idle,
    this.progress = '',
    this.roots = const {},
    this.results = const [],
    this.report,
    this.dryRun = true,
    this.error,
    this.entries = const {},
    this.expanded = const {},
    this.loading = const {},
    this.deleting = const {},
    this.showAll = const {},
    this.openGroups = const {},
    this.sort = EntrySort.size,
  });

  final ScanStatus status;
  final String progress;

  /// Drives of the last scan.
  final Set<String> roots;
  final List<RuleResult> results;
  final CleanReport? report;
  final bool dryRun;
  final String? error;

  /// The listed contents of each opened folder, by folder path.
  final Map<String, List<FolderEntry>> entries;

  /// Items and folders shown opened.
  final Set<String> expanded;

  /// Folders whose contents are being listed.
  final Set<String> loading;

  /// Paths being deleted one by one.
  final Set<String> deleting;

  /// Folders showing all their entries, not just the first ones.
  final Set<String> showAll;

  /// Groups of items (e.g. one package's versions) shown open, by
  /// [groupKey].
  final Set<String> openGroups;
  final EntrySort sort;

  bool get busy =>
      status == ScanStatus.scanning || status == ScanStatus.cleaning;

  int get selectedBytes =>
      results.fold(0, (s, r) => s + (r.canClean ? r.selectedBytes : 0));

  int get totalBytes => results.fold(0, (s, r) => s + r.totalBytes);

  List<RuleResult> get selectedResults =>
      results.where((r) => r.selected && r.canClean).toList();

  /// A selected cleanup whose size is unknown (a command) still counts.
  bool get canClean =>
      !busy && (selectedBytes > 0 || selectedResults.any((r) => r.sizeUnknown));

  @override
  CleanUpState copyWith({
    ScanStatus? status,
    String? progress,
    Set<String>? roots,
    List<RuleResult>? results,
    CleanReport? report,
    bool clearReport = false,
    bool? dryRun,
    String? error,
    bool clearError = false,
    Map<String, List<FolderEntry>>? entries,
    Set<String>? expanded,
    Set<String>? loading,
    Set<String>? deleting,
    Set<String>? showAll,
    Set<String>? openGroups,
    EntrySort? sort,
  }) {
    return CleanUpState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      roots: roots ?? this.roots,
      results: results ?? this.results,
      report: clearReport ? null : (report ?? this.report),
      dryRun: dryRun ?? this.dryRun,
      error: clearError ? null : (error ?? this.error),
      entries: entries ?? this.entries,
      expanded: expanded ?? this.expanded,
      loading: loading ?? this.loading,
      deleting: deleting ?? this.deleting,
      showAll: showAll ?? this.showAll,
      openGroups: openGroups ?? this.openGroups,
      sort: sort ?? this.sort,
    );
  }
}

/// Identifies a group of [result]'s items across rebuilds.
String groupKey(RuleResult result, String group) =>
    '${result.rule.id}|${result.driveRoot}|$group';
