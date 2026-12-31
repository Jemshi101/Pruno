import 'package:bloc/bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_event.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_state.dart';
import 'package:pruno/src/application/bloc/clean_up/keep_selection.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/cleanup/cleanup_repository.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/utils/extensions.dart';

class CleanUpBloc extends BaseBloc<CleanUpEvent, CleanUpState, CleanUpUIEvent> {
  final CleanupRepository cleanupRepository;
  final DriveRepository driveRepository;

  CleanUpBloc({required this.cleanupRepository, required this.driveRepository})
    : super(CleanUpState()) {
    on<ScanDrives>((event, emit) => _scan(event.roots, emit));
    on<ScanAgain>((event, emit) => _scan(state.roots, emit));
    on<SetDryRun>((event, emit) => emit(state.copyWith(dryRun: event.value)));
    on<ToggleResult>((event, emit) {
      event.result.selected = event.value;
      emit(state.copyWith());
    });
    on<ToggleItem>((event, emit) {
      final item = event.item;
      KeepSelection(
        item,
        state.entries,
      ).set(item.path, item.sizeBytes, value: event.value);
      emit(state.copyWith());
    });
    on<CleanSelected>(_clean);
    on<ToggleExpanded>(_toggleExpanded);
    on<ToggleEntry>((event, emit) {
      KeepSelection(
        event.item,
        state.entries,
      ).set(event.path, event.bytes, value: event.value);
      emit(state.copyWith());
    });
    on<ShowAllEntries>(
      (event, emit) =>
          emit(state.copyWith(showAll: {...state.showAll, event.path})),
    );
    on<SetEntrySort>((event, emit) => emit(state.copyWith(sort: event.sort)));
    on<DeleteEntry>(_deleteEntry);
    on<ToggleGroup>(
      (event, emit) => emit(
        state.copyWith(
          openGroups: state.openGroups.contains(event.key)
              ? ({...state.openGroups}..remove(event.key))
              : {...state.openGroups, event.key},
        ),
      ),
    );
    on<ToggleItems>((event, emit) {
      for (final item in event.items) {
        KeepSelection(item, state.entries).set(
          item.path,
          item.sizeBytes,
          value: event.value,
        );
      }
      emit(state.copyWith());
    });
    on<DeleteItems>(_deleteItems);
  }

  Future<void> _deleteItems(
    DeleteItems event,
    Emitter<CleanUpState> emit,
  ) async {
    final paths = {for (final i in event.items) i.path};
    if (state.busy || state.deleting.any(paths.contains)) return;
    emit(state.copyWith(deleting: {...state.deleting, ...paths}));
    var freed = 0;
    var failed = 0;
    try {
      final drives = await driveRepository.currentDrives();
      for (final item in event.items) {
        final r = await cleanupRepository.deleteOne(
          result: event.result,
          item: item,
          path: item.path,
          drives: drives,
        );
        KeepSelection(item, state.entries).deleted(item.path, r.freedBytes);
        freed += r.freedBytes;
        failed += r.failed;
        emit(
          state.copyWith(
            entries: _entriesAfterDelete(
              item,
              item.path,
              r.freedBytes,
              fullyDeleted: r.failed == 0,
            ),
          ),
        );
      }
    } catch (e) {
      showMessageDialog(S.current.errDeleteFailed(e));
    } finally {
      emit(
        state.copyWith(
          results: _resultsAfterDelete(),
          deleting: {...state.deleting}..removeAll(paths),
        ),
      );
      driveRepository.refresh().ignore();
    }
    showMessage(
      failed == 0
          ? S.current.messageDeletedEntry(event.label, formatBytes(freed))
          : S.current.messageDeletedEntryPartly(
              event.label,
              formatBytes(freed),
              failed,
            ),
    );
  }

  Future<void> _toggleExpanded(
    ToggleExpanded event,
    Emitter<CleanUpState> emit,
  ) async {
    final path = event.path;
    if (state.expanded.contains(path)) {
      emit(state.copyWith(expanded: {...state.expanded}..remove(path)));
      return;
    }
    emit(state.copyWith(expanded: {...state.expanded, path}));
    if (state.entries.containsKey(path) || state.loading.contains(path)) {
      return;
    }
    emit(state.copyWith(loading: {...state.loading, path}));
    try {
      final list = await cleanupRepository.entriesOf(path, event.result.rule);
      emit(state.copyWith(entries: {...state.entries, path: list}));
    } catch (e) {
      showMessage(S.current.errListFolder(e));
    } finally {
      emit(state.copyWith(loading: {...state.loading}..remove(path)));
    }
  }

  Future<void> _deleteEntry(
    DeleteEntry event,
    Emitter<CleanUpState> emit,
  ) async {
    final path = event.path;
    if (state.busy || state.deleting.contains(path)) return;
    emit(state.copyWith(deleting: {...state.deleting, path}));
    try {
      final result = await cleanupRepository.deleteOne(
        result: event.result,
        item: event.item,
        path: path,
        drives: await driveRepository.currentDrives(),
      );
      KeepSelection(event.item, state.entries).deleted(path, result.freedBytes);
      emit(
        state.copyWith(
          entries: _entriesAfterDelete(
            event.item,
            path,
            result.freedBytes,
            fullyDeleted: result.failed == 0,
          ),
          results: _resultsAfterDelete(),
        ),
      );
      driveRepository.refresh().ignore();
      final name = p.basename(path);
      final freed = formatBytes(result.freedBytes);
      showMessage(
        result.failed == 0
            ? S.current.messageDeletedEntry(name, freed)
            : S.current.messageDeletedEntryPartly(name, freed, result.failed),
      );
    } catch (e) {
      showMessageDialog(S.current.errDeleteFailed(e));
    } finally {
      emit(state.copyWith(deleting: {...state.deleting}..remove(path)));
    }
  }

  /// Folder listings after [path] lost [freed] bytes: it goes from its
  /// folder's list (or shrinks, if some files were locked), the folders
  /// above it shrink, and its own listing and what is under it are dropped.
  Map<String, List<FolderEntry>> _entriesAfterDelete(
    ScanItem item,
    String path,
    int freed, {
    required bool fullyDeleted,
  }) {
    final next = <String, List<FolderEntry>>{};
    for (final MapEntry(key: folder, value: list) in state.entries.entries) {
      if (p.equals(folder, path) || p.isWithin(path, folder)) continue;
      if (!p.isWithin(folder, path)) {
        next[folder] = list;
        continue;
      }
      next[folder] = [
        for (final e in list)
          if (p.equals(e.path, path))
            if (fullyDeleted) ...[] else e.shrunkBy(freed)
          else if (p.isWithin(e.path, path))
            e.shrunkBy(freed)
          else
            e,
      ];
    }
    return next;
  }

  /// Results without items (and rules) that have nothing left to clean.
  List<RuleResult> _resultsAfterDelete() {
    for (final r in state.results) {
      r.items.removeWhere((i) => i.sizeBytes == 0);
    }
    return state.results.where((r) => r.items.isNotEmpty).toList();
  }

  Future<void> _scan(Set<String> roots, Emitter<CleanUpState> emit) async {
    if (state.busy) return;
    emit(
      state.copyWith(
        status: ScanStatus.scanning,
        progress: S.current.labelStarting,
        roots: roots,
        clearReport: true,
        clearError: true,
        entries: const {},
        expanded: const {},
        showAll: const {},
      ),
    );
    try {
      final results = await cleanupRepository.scan(
        drives: await driveRepository.currentDrives(),
        selectedRoots: roots,
        elevated: await driveRepository.isElevated(),
        onProgress: (m) => emit(state.copyWith(progress: m)),
      );
      emit(
        state.copyWith(
          status: ScanStatus.scanned,
          results: results,
          progress: '',
        ),
      );
      publish(ScanCompleted());
    } catch (e) {
      emit(
        state.copyWith(
          status: ScanStatus.idle,
          error: S.current.errScanFailed(e),
        ),
      );
    }
  }

  Future<void> _clean(CleanSelected event, Emitter<CleanUpState> emit) async {
    if (state.busy) return;
    final dryRun = state.dryRun;
    emit(
      state.copyWith(
        status: ScanStatus.cleaning,
        progress: S.current.labelStarting,
      ),
    );
    try {
      final report = await cleanupRepository.clean(
        results: state.results,
        drives: await driveRepository.currentDrives(),
        dryRun: dryRun,
        onProgress: (m) => emit(state.copyWith(progress: m)),
      );
      emit(
        state.copyWith(
          status: ScanStatus.cleaned,
          report: report,
          progress: '',
        ),
      );
      if (!dryRun) driveRepository.refresh().ignore();
      publish(CleanCompleted(report));
    } catch (e) {
      emit(state.copyWith(status: ScanStatus.scanned));
      showMessageDialog(S.current.errCleaningFailed(e));
    }
  }
}

class CleanUpUIEvent extends BaseUIEvent {}

/// The scan finished: the results are ready to review.
class ScanCompleted extends CleanUpUIEvent {}

class CleanCompleted extends CleanUpUIEvent {
  CleanCompleted(this.report);

  final CleanReport report;
}
