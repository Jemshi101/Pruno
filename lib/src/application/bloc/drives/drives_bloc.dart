import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/drives/drives_event.dart';
import 'package:pruno/src/application/bloc/drives/drives_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/utils/guard.dart';

class DrivesBloc extends BaseBloc<DrivesEvent, DrivesState, DrivesUIEvent> {
  final DriveRepository driveRepository;

  DrivesBloc({required this.driveRepository}) : super(DrivesState()) {
    on<LoadDrives>((event, emit) async {
      final elevated = await Guard.withDefaultAsync(
        driveRepository.canRunAdminCleanups,
        defaultValue: true,
      );
      emit(
        state.copyWith(
          isElevated: elevated,
          fullDiskAccess: await Guard.withDefaultAsync(
            driveRepository.hasFullDiskAccess,
            defaultValue: null,
          ),
        ),
      );
      driveRepository.refresh().ignore();
      await emit.forEach(
        driveRepository.drives,
        onData: (drives) =>
            state.copyWith(drives: drives, clearLoadError: true),
        onError: (e, _) => state.copyWith(
          drives: const [],
          loadError: S.current.errReadDrives(e),
        ),
      );
    });
    on<RefreshDrives>((event, emit) => driveRepository.refresh().ignore());
    on<CheckDiskAccess>(
      (event, emit) async => emit(
        state.copyWith(
          fullDiskAccess: await Guard.withDefaultAsync(
            driveRepository.hasFullDiskAccess,
            defaultValue: null,
          ),
        ),
      ),
    );
    on<OpenDiskAccessSettings>(
      (event, emit) => Guard.runAsync(
        driveRepository.openFullDiskAccessSettings,
      ),
    );
    on<ToggleDrive>((event, emit) {
      final next = {...state.selection};
      if (!next.remove(event.root)) next.add(event.root);
      emit(state.copyWith(chosen: next));
    });
    on<RestartAsAdmin>((event, emit) async {
      final ok = await Guard.withDefaultAsync(
        driveRepository.relaunchElevated,
        defaultValue: false,
      );
      if (!ok) showMessage(S.current.errRestartAsAdmin);
    });
  }
}

class DrivesUIEvent extends BaseUIEvent {}
