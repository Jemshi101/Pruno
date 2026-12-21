import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/data/model/models.dart';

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
  });

  final ScanStatus status;
  final String progress;

  /// Drives of the last scan.
  final Set<String> roots;
  final List<RuleResult> results;
  final CleanReport? report;
  final bool dryRun;
  final String? error;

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
  }) {
    return CleanUpState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      roots: roots ?? this.roots,
      results: results ?? this.results,
      report: clearReport ? null : (report ?? this.report),
      dryRun: dryRun ?? this.dryRun,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
