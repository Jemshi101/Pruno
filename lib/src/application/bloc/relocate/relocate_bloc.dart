import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_event.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocation_repository.dart';
import 'package:pruno/src/data/relocation/relocator.dart';
import 'package:pruno/src/data/settings/settings_repository.dart';
import 'package:pruno/src/data/space/space_repository.dart';
import 'package:pruno/src/utils/guard.dart';

class RelocateBloc
    extends BaseBloc<RelocateEvent, RelocateState, RelocateUIEvent> {
  final RelocationRepository relocationRepository;
  final SpaceRepository spaceRepository;
  final SettingsRepository settingsRepository;
  final DriveRepository driveRepository;

  RelocateBloc({
    required this.relocationRepository,
    required this.spaceRepository,
    required this.settingsRepository,
    required this.driveRepository,
  }) : super(RelocateState()) {
    on<LoadRelocation>(_load);
    on<SetTargetRoot>((event, emit) async {
      await relocationRepository.setTargetRoot(event.root);
      emit(state.copyWith(targetRoot: event.root));
    });
    on<ChooseTargetFolder>((event, emit) async {
      final drives = await driveRepository.currentDrives();
      final root = relocationRepository.driveOf(event.folder, drives);
      final drive = drives.where((d) => d.root == root).firstOrNull;
      if (drive == null) {
        showMessage(S.current.errCantUseFolder(S.current.labelUnknownDrive));
        return;
      }
      final problem = targetDriveProblem(drive);
      if (problem != null) {
        showMessage(S.current.errCantUseFolder(problem.label));
        return;
      }
      await relocationRepository.setTargetRoot(event.folder);
      emit(state.copyWith(targetRoot: event.folder));
    });
    on<MoveCache>((event, emit) {
      final def = event.status.def;
      return _runJob(
        emit,
        event,
        S.current.labelMovingName(def.name),
        S.current.messageCacheMoved(def.name),
        (target, drives, onStep) => relocationRepository.moveCache(
          event.status,
          target!,
          drives,
          force: event.force,
          onStep: onStep,
        ),
      );
    });
    on<MoveFolder>((event, emit) {
      final name = p.basename(event.source);
      return _runJob(
        emit,
        event,
        S.current.labelMovingName(event.source),
        S.current.messageMovedName(name),
        (target, drives, onStep) async {
          await relocationRepository.moveFolder(
            event.source,
            target!,
            drives,
            leaveLink: event.leaveLink,
            onStep: onStep,
          );
          _forgetColdFolder(emit, event.source);
        },
      );
    });
    on<MoveWsl>((event, emit) {
      final name = event.distro.name;
      return _runJob(
        emit,
        event,
        S.current.labelMovingWsl(name),
        S.current.messageWslMoved(name),
        (target, drives, onStep) => relocationRepository.moveWsl(
          event.distro,
          target!,
          drives,
          onStep: onStep,
        ),
      );
    });
    on<UndoRelocation>((event, emit) {
      final record = event.record;
      return _runJob(
        emit,
        event,
        S.current.labelMovingBack(record.source),
        _undoneMessage(record),
        (_, drives, onStep) => relocationRepository.undo(
          record,
          drives,
          programs: event.programs,
          force: event.force,
          onStep: onStep,
        ),
        needsTarget: false,
      );
    });
    on<FindColdFolders>((event, emit) async {
      if (state.coldSearching) return;
      emit(state.copyWith(coldSearching: true, clearColdError: true));
      try {
        final drives = await driveRepository.currentDrives();
        final system = drives.where((d) => d.isSystem).firstOrNull;
        if (system == null) {
          throw RelocationException(S.current.errSystemDriveNotFound);
        }
        final days = (await settingsRepository.automation()).coldDays;
        final folders = await spaceRepository.findColdFolders(
          system,
          drives,
          days,
        );
        emit(state.copyWith(coldSearching: false, coldFolders: folders));
      } catch (e) {
        emit(state.copyWith(coldSearching: false, coldError: '$e'));
      }
    });
  }

  /// The root of the drive [path] is on.
  String? driveOf(String path, List<DriveInfo> drives) =>
      relocationRepository.driveOf(path, drives);

  Future<void> _load(LoadRelocation event, Emitter<RelocateState> emit) async {
    final target = await Guard.asNullableAsync(
      relocationRepository.targetRoot,
    );
    final records = await Guard.withDefaultAsync(
      relocationRepository.records,
      defaultValue: state.records,
    );
    final distros = await Guard.withDefaultAsync(
      relocationRepository.wslDistros,
      defaultValue: state.wslDistros,
    );
    emit(
      state.copyWith(
        targetRoot: target,
        records: records,
        wslDistros: distros,
      ),
    );
    try {
      final statuses = await relocationRepository.cacheStatuses();
      emit(state.copyWith(statuses: statuses));
      for (final s in statuses.where((s) => s.exists)) {
        final size = await Guard.asNullableAsync(
          () => relocationRepository.folderSize(s.currentPath),
        );
        if (size != null) {
          emit(state.copyWith(sizes: {...state.sizes, s.currentPath: size}));
        }
      }
    } catch (e) {
      emit(state.copyWith(statuses: const [], statusError: '$e'));
    }
  }

  /// Runs one move at a time, exposing its current step, then reloads.
  Future<void> _runJob(
    Emitter<RelocateState> emit,
    RelocateEvent event,
    String title,
    String doneMessage,
    Future<void> Function(
      String? target,
      List<DriveInfo> drives,
      StepCallback onStep,
    )
    body, {
    bool needsTarget = true,
  }) async {
    if (state.jobRunning) {
      showMessageDialog(S.current.errNotMoved(S.current.errAnotherMove));
      return;
    }
    final target = state.targetRoot;
    if (needsTarget && target == null) {
      showMessage(S.current.errPickTargetFirst);
      return;
    }
    emit(state.copyWith(jobTitle: title, jobStep: S.current.labelStarting));
    try {
      await body(
        target,
        await driveRepository.currentDrives(),
        (step) => emit(state.copyWith(jobStep: step)),
      );
      showMessage(doneMessage);
    } on ProgramsRunningException catch (e) {
      if (event is ForceableRelocateEvent) {
        publish(ProgramsRunning(e.programs, event));
      } else {
        showMessageDialog(S.current.errNotMoved(e));
      }
    } catch (e) {
      showMessageDialog(S.current.errNotMoved(e));
    } finally {
      emit(state.copyWith(clearJob: true));
      driveRepository.refresh().ignore();
      add(LoadRelocation());
    }
  }

  void _forgetColdFolder(Emitter<RelocateState> emit, String path) {
    final folders = state.coldFolders;
    final moved =
        !Directory(path).existsSync() || FileSystemEntity.isLinkSync(path);
    if (folders != null && moved) {
      emit(
        state.copyWith(
          coldFolders: folders.where((f) => f.path != path).toList(),
        ),
      );
    }
  }

  String _undoneMessage(RelocationRecord record) => switch (record.kind) {
    RelocationKind.cache => S.current.messageMovedBack(
      state.statuses
              ?.where((s) => s.def.id == record.cacheId)
              .firstOrNull
              ?.def
              .name ??
          record.cacheId ??
          '',
    ),
    RelocationKind.folder => S.current.messageFolderMovedBack,
    RelocationKind.wsl => S.current.messageWslMovedBack(record.cacheId ?? ''),
  };
}

extension TargetDriveProblemLabel on TargetDriveProblem {
  String get label => switch (this) {
    TargetDriveProblem.systemDrive => S.current.labelSystemDrive,
    TargetDriveProblem.unhealthy => S.current.labelUnhealthyDisk,
    TargetDriveProblem.lowSpace => S.current.labelLowFreeSpace,
    TargetDriveProblem.limitedFileSystem => S.current.labelLimitedFileSystem,
  };
}

class RelocateUIEvent extends BaseUIEvent {}

/// Programs that may be using the files are running. [retry] runs the same
/// move again; `retry.withForce()` runs it even though they are.
class ProgramsRunning extends RelocateUIEvent {
  ProgramsRunning(this.programs, this.retry);

  final List<String> programs;
  final ForceableRelocateEvent retry;
}
