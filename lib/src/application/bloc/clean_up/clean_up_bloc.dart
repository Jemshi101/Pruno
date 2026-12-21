import 'package:bloc/bloc.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_event.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/cleanup/cleanup_repository.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/model/models.dart';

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
      event.item.selected = event.value;
      emit(state.copyWith());
    });
    on<CleanSelected>(_clean);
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
