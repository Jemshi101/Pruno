import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/settings/settings_event.dart';
import 'package:pruno/src/application/bloc/settings/settings_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/cleanup/cleanup_repository.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/settings/settings_repository.dart';
import 'package:pruno/src/utils/extensions.dart';
import 'package:pruno/src/utils/guard.dart';

class SettingsBloc
    extends BaseBloc<SettingsEvent, SettingsState, SettingsUIEvent> {
  final SettingsRepository settingsRepository;
  final CleanupRepository cleanupRepository;
  final DriveRepository driveRepository;

  SettingsBloc({
    required this.settingsRepository,
    required this.cleanupRepository,
    required this.driveRepository,
  }) : super(SettingsState()) {
    on<LoadSettings>(
      (event, emit) => Guard.runAsync(() async {
        emit(
          state.copyWith(
            saved: await settingsRepository.automation(),
            exclusions: await settingsRepository.exclusions(),
            projectFolders: await settingsRepository.projectFolders(),
            isElevated: await Guard.withDefaultAsync(
              driveRepository.canRunAdminCleanups,
              defaultValue: false,
            ),
          ),
        );
      }),
    );
    on<EditAutomation>(
      (event, emit) => emit(state.copyWith(draft: event.value)),
    );
    on<DiscardAutomation>(
      (event, emit) => emit(state.copyWith(clearDraft: true)),
    );
    on<SaveAutomation>((event, emit) async {
      final value = state.draft;
      if (value == null || state.saving) return;
      emit(state.copyWith(saving: true));
      final error = await settingsRepository.saveAutomation(
        value,
        elevated: state.isElevated,
      );
      emit(state.copyWith(saved: value, clearDraft: true, saving: false));
      showMessage(
        error == null
            ? S.current.messageSaved
            : S.current.messageSavedScheduleFailed(error),
      );
    });
    on<RunScheduledCleanupNow>((event, emit) async {
      if (state.runningNow) return;
      emit(state.copyWith(runningNow: true));
      try {
        final report = await cleanupRepository.runAutoClean();
        driveRepository.refresh().ignore();
        showMessage(
          S.current.messageScheduledFreed(formatBytes(report.freedBytes)),
        );
      } catch (e) {
        showMessageDialog('$e');
      } finally {
        emit(state.copyWith(runningNow: false));
      }
    });
    on<AddExclusion>((event, emit) async {
      emit(
        state.copyWith(
          exclusions: await settingsRepository.addExclusion(event.path),
        ),
      );
    });
    on<AddProjectFolder>((event, emit) async {
      emit(
        state.copyWith(
          projectFolders: await settingsRepository.addProjectFolder(
            event.path,
          ),
        ),
      );
    });
    on<RemoveProjectFolder>((event, emit) async {
      emit(
        state.copyWith(
          projectFolders: await settingsRepository.removeProjectFolder(
            event.path,
          ),
        ),
      );
    });
    on<RemoveExclusion>((event, emit) async {
      emit(
        state.copyWith(
          exclusions: await settingsRepository.removeExclusion(event.path),
        ),
      );
    });
  }
}

class SettingsUIEvent extends BaseUIEvent {}
