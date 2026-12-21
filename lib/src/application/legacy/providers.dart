import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pruno/src/data/cleanup/cleaner.dart';
import 'package:pruno/src/data/cleanup/rule_loader.dart';
import 'package:pruno/src/data/cleanup/scanner.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';

final platformServiceProvider = Provider<PlatformService>((ref) => createPlatformService());

final drivesProvider = FutureProvider<List<DriveInfo>>(
  (ref) => ref.watch(platformServiceProvider).listDrives(),
);

final elevatedProvider = FutureProvider<bool>(
  (ref) => ref.watch(platformServiceProvider).isElevated(),
);

final rulesProvider = FutureProvider<List<CleanupRule>>((ref) async {
  final asset = ref.watch(platformServiceProvider).rulesAsset;
  return parseRules(await rootBundle.loadString(asset));
});

/// Drives chosen for scanning. Null until the user changes it, meaning
/// "the system drive".
class SelectedDrives extends Notifier<Set<String>?> {
  @override
  Set<String>? build() => null;

  void toggle(String root, Set<String> current) {
    final next = {...current};
    if (!next.remove(root)) next.add(root);
    state = next;
  }
}

final selectedDrivesProvider = NotifierProvider<SelectedDrives, Set<String>?>(SelectedDrives.new);

/// The effective selection: the user's choice, or the system drive.
final effectiveSelectionProvider = Provider<Set<String>>((ref) {
  final chosen = ref.watch(selectedDrivesProvider);
  if (chosen != null) return chosen;
  final drives = ref.watch(drivesProvider).value ?? const [];
  return {for (final d in drives) if (d.isSystem) d.root};
});

class NavIndex extends Notifier<int> {
  @override
  int build() => 0;
  void go(int i) => state = i;
}

final navIndexProvider = NotifierProvider<NavIndex, int>(NavIndex.new);

class LogEntry {
  LogEntry(this.time, this.message);
  final DateTime time;
  final String message;
}

/// In-app activity log, mirrored to a file so every action can be audited.
class ActivityLog extends Notifier<List<LogEntry>> {
  File? _file;

  @override
  List<LogEntry> build() => [];

  Future<File> logFile() async {
    if (_file != null) return _file!;
    final dir = await getApplicationSupportDirectory();
    final f = File(p.join(dir.path, 'logs', 'activity.log'));
    await f.parent.create(recursive: true);
    return _file = f;
  }

  void add(String message) {
    final entry = LogEntry(DateTime.now(), message);
    state = [...state, entry];
    logFile()
        .then((f) => f.writeAsString('${entry.time.toIso8601String()}  $message\n',
            mode: FileMode.append))
        .ignore();
  }
}

final activityLogProvider = NotifierProvider<ActivityLog, List<LogEntry>>(ActivityLog.new);

enum ScanStatus { idle, scanning, scanned, cleaning, cleaned }

class ScanState {
  const ScanState({
    this.status = ScanStatus.idle,
    this.progress = '',
    this.results = const [],
    this.report,
    this.dryRun = true,
    this.error,
    this.version = 0,
  });

  final ScanStatus status;
  final String progress;
  final List<RuleResult> results;
  final CleanReport? report;
  final bool dryRun;
  final String? error;

  /// Bumped whenever a selection inside [results] changes, so widgets rebuild.
  final int version;

  bool get busy => status == ScanStatus.scanning || status == ScanStatus.cleaning;
  int get selectedBytes => results.fold(0, (s, r) => s + (r.canClean ? r.selectedBytes : 0));
  int get totalBytes => results.fold(0, (s, r) => s + r.totalBytes);

  ScanState copyWith({
    ScanStatus? status,
    String? progress,
    List<RuleResult>? results,
    CleanReport? report,
    bool clearReport = false,
    bool? dryRun,
    String? error,
    bool clearError = false,
  }) => ScanState(
    status: status ?? this.status,
    progress: progress ?? this.progress,
    results: results ?? this.results,
    report: clearReport ? null : (report ?? this.report),
    dryRun: dryRun ?? this.dryRun,
    error: clearError ? null : (error ?? this.error),
    version: version + 1,
  );
}

class ScanController extends Notifier<ScanState> {
  @override
  ScanState build() => const ScanState();

  PlatformService get _platform => ref.read(platformServiceProvider);
  ActivityLog get _log => ref.read(activityLogProvider.notifier);

  Future<void> scan() async {
    if (state.busy) return;
    state = state.copyWith(
        status: ScanStatus.scanning, progress: 'Starting…', clearReport: true, clearError: true);
    try {
      final drives = await ref.read(drivesProvider.future);
      final rules = await ref.read(rulesProvider.future);
      final elevated = await ref.read(elevatedProvider.future);
      final selection = ref.read(effectiveSelectionProvider);
      _log.add('Scan started on ${selection.join(', ')}');
      final results = await Scanner(_platform).scan(
        rules: rules,
        allDrives: drives,
        selectedRoots: selection,
        elevated: elevated,
        onProgress: (m) => state = state.copyWith(progress: m),
      );
      results.sort((a, b) => b.totalBytes.compareTo(a.totalBytes));
      state = state.copyWith(status: ScanStatus.scanned, results: results, progress: '');
      _log.add('Scan finished: ${results.length} items found');
      ref.read(navIndexProvider.notifier).go(1);
    } catch (e) {
      state = state.copyWith(status: ScanStatus.idle, error: 'Scan failed: $e');
      _log.add('Scan failed: $e');
    }
  }

  Future<CleanReport?> clean() async {
    if (state.busy) return null;
    final dryRun = state.dryRun;
    state = state.copyWith(status: ScanStatus.cleaning, progress: 'Starting…');
    try {
      final drives = await ref.read(drivesProvider.future);
      _log.add(dryRun ? 'Dry run started (nothing will be deleted)' : 'Cleaning started');
      final report = await Cleaner(_platform).clean(
        results: state.results,
        drives: drives,
        dryRun: dryRun,
        onProgress: (m) => state = state.copyWith(progress: m),
        log: _log.add,
      );
      state = state.copyWith(status: ScanStatus.cleaned, report: report, progress: '');
      if (!dryRun) ref.invalidate(drivesProvider);
      return report;
    } catch (e) {
      state = state.copyWith(status: ScanStatus.scanned, error: 'Cleaning failed: $e');
      _log.add('Cleaning failed: $e');
      return null;
    }
  }

  void setDryRun(bool value) => state = state.copyWith(dryRun: value);

  void toggleResult(RuleResult r, bool value) {
    r.selected = value;
    state = state.copyWith();
  }

  void toggleItem(ScanItem item, bool value) {
    item.selected = value;
    state = state.copyWith();
  }
}

final scanControllerProvider = NotifierProvider<ScanController, ScanState>(ScanController.new);
