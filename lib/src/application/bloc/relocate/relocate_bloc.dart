import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/relocate/cold_view.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_event.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/fs/cold_folders.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/fs/package_versions.dart';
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
    on<MoveFolders>((event, emit) {
      final sources = outermostPaths(event.sources);
      return _runJob(
        emit,
        event,
        S.current.labelMovingFolders(sources.length),
        S.current.messageMovedFolderCount(sources.length),
        (target, drives, onStep) async {
          for (final (i, source) in sources.indexed) {
            await relocationRepository.moveFolder(
              source,
              target!,
              drives,
              leaveLink: event.leaveLink,
              onStep: (step) => onStep(
                '${i + 1}/${sources.length} ${p.basename(source)}: $step',
              ),
            );
            _forgetColdFolder(emit, source);
          }
        },
      );
    });
    on<ToggleColdOpen>((event, emit) async {
      final key = event.key;
      if (state.coldOpen.contains(key)) {
        emit(state.copyWith(coldOpen: {...state.coldOpen}..remove(key)));
        return;
      }
      emit(state.copyWith(coldOpen: {...state.coldOpen, key}));
      if (!event.isFolder || state.coldEntries.containsKey(key)) return;
      emit(state.copyWith(coldLoading: {...state.coldLoading, key}));
      final entries = await Guard.withDefaultAsync(
        () => spaceRepository.folderEntries(key),
        defaultValue: const <FolderEntry>[],
      );
      emit(
        state.copyWith(
          coldEntries: {...state.coldEntries, key: entries},
          coldLoading: {...state.coldLoading}..remove(key),
        ),
      );
    });
    on<SetColdSort>(
      (event, emit) => emit(state.copyWith(coldSort: event.sort)),
    );
    on<ToggleColdSelected>((event, emit) {
      final selected = {...state.coldSelected};
      for (final path in event.paths) {
        // A folder replaces anything ticked inside it.
        selected.removeWhere((s) => p.isWithin(path, s));
        event.value ? selected.add(path) : selected.remove(path);
      }
      emit(state.copyWith(coldSelected: selected));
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
        final projects = await settingsRepository.projectFolders();
        final usage = projects.isEmpty
            ? null
            : await Guard.withDefaultAsync<ProjectUsage?>(
                () => spaceRepository.projectUsage(projects),
                defaultValue: null,
              );
        emit(
          state.copyWith(
            coldSearching: false,
            coldFolders: folders,
            coldUsage: usage,
            clearColdUsage: usage == null,
            coldOpen: const {},
            coldEntries: const {},
            coldSelected: const {},
          ),
        );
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

  /// After [path] moved: drops it from the list, from the opened folders
  /// and from the ticks, and shrinks the folders that held it.
  void _forgetColdFolder(Emitter<RelocateState> emit, String path) {
    final moved =
        !Directory(path).existsSync() || FileSystemEntity.isLinkSync(path);
    if (!moved) return;
    final sizes = <String, int>{
      for (final f in state.coldFolders ?? const <ColdFolder>[])
        f.path: f.bytes,
      for (final list in state.coldEntries.values)
        for (final e in list) e.path: e.bytes,
    };
    final bytes = sizes[path] ?? 0;
    bool holds(String parent) => p.isWithin(parent, path);
    emit(
      state.copyWith(
        coldFolders: [
          for (final f in state.coldFolders ?? const <ColdFolder>[])
            if (f.path != path && !p.isWithin(path, f.path))
              ColdFolder(
                f.path,
                holds(f.path) ? (f.bytes - bytes).clamp(0, f.bytes) : f.bytes,
                f.lastUsed,
              ),
        ],
        coldEntries: {
          for (final MapEntry(key: dir, value: list)
              in state.coldEntries.entries)
            if (dir != path && !p.isWithin(path, dir))
              dir: [
                for (final e in list)
                  if (e.path != path) e.shrunkBy(holds(e.path) ? bytes : 0),
              ],
        },
        coldSelected: {
          for (final s in state.coldSelected)
            if (s != path && !p.isWithin(path, s)) s,
        },
      ),
    );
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
