import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/explore/explore_event.dart';
import 'package:pruno/src/application/bloc/explore/explore_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/space/space_repository.dart';

class ExploreBloc extends BaseBloc<ExploreEvent, ExploreState, ExploreUIEvent> {
  final SpaceRepository spaceRepository;
  final DriveRepository driveRepository;

  ExploreBloc({required this.spaceRepository, required this.driveRepository})
    : super(ExploreState()) {
    on<InitExplore>((event, emit) async {
      if (state.root != null) return;
      final drives = await driveRepository.currentDrives();
      final system = drives.where((d) => d.isSystem).firstOrNull;
      if (system != null && state.root == null) {
        emit(state.restartedAt(system.root));
      }
    });
    on<SetExploreRoot>((event, emit) {
      if (!state.busy) emit(state.restartedAt(event.root));
    });
    on<AnalyzeSpace>((event, emit) async {
      final root = state.root;
      if (root == null || state.busy) return;
      emit(
        state.restartedAt(root, analyzing: true, duplicates: state.duplicates),
      );
      try {
        final report = await spaceRepository.analyze(
          root,
          (p) => emit(state.copyWith(progress: p)),
        );
        emit(state.copyWith(analyzing: false, report: report, path: const []));
      } catch (e) {
        emit(
          state.copyWith(
            analyzing: false,
            error: S.current.errAnalysisFailed(e),
          ),
        );
      }
    });
    on<FindDuplicates>((event, emit) async {
      final root = state.root;
      if (root == null || state.busy) return;
      emit(
        state.copyWith(
          findingDuplicates: true,
          clearDuplicates: true,
          clearError: true,
          selected: const {},
          closedGroups: const {},
        ),
      );
      try {
        final groups = await spaceRepository.findDuplicates(
          root,
          (p) => emit(state.copyWith(progress: p)),
        );
        emit(state.copyWith(findingDuplicates: false, duplicates: groups));
      } catch (e) {
        emit(
          state.copyWith(
            findingDuplicates: false,
            error: S.current.errDuplicateSearchFailed(e),
          ),
        );
      }
    });
    on<OpenFolder>((event, emit) {
      final node = event.node;
      if (node.isDir && !node.isOther) {
        emit(state.copyWith(path: [...state.path, node]));
      }
    });
    on<GoToCrumb>(
      (event, emit) =>
          emit(state.copyWith(path: state.path.sublist(0, event.index + 1))),
    );
    on<ToggleFile>((event, emit) {
      final next = {...state.selected};
      event.value ? next.add(event.path) : next.remove(event.path);
      emit(state.copyWith(selected: next));
    });
    on<ToggleFiles>((event, emit) {
      final next = {...state.selected};
      event.value ? next.addAll(event.paths) : next.removeAll(event.paths);
      emit(state.copyWith(selected: next));
    });
    on<SetLargestSort>(
      (event, emit) => emit(state.copyWith(largestSort: event.sort)),
    );
    on<SetLargestByFolder>(
      (event, emit) => emit(state.copyWith(largestByFolder: event.value)),
    );
    on<ToggleLargestFolder>((event, emit) {
      final open = {...state.openFolders};
      if (!open.remove(event.folder)) open.add(event.folder);
      emit(state.copyWith(openFolders: open));
    });
    on<SetDuplicatesSort>(
      (event, emit) => emit(state.copyWith(duplicatesSort: event.sort)),
    );
    on<ToggleDuplicateGroup>((event, emit) {
      final closed = {...state.closedGroups};
      if (!closed.remove(event.key)) closed.add(event.key);
      emit(state.copyWith(closedGroups: closed));
    });
    on<ClearFileSelection>(
      (event, emit) => emit(state.copyWith(selected: const {})),
    );
    on<SelectAllButOldest>((event, emit) {
      emit(
        state.copyWith(
          selected: {
            for (final g in state.duplicates ?? const <DuplicateGroup>[])
              for (final f in g.files.skip(1))
                if (!state.removed.contains(f.path)) f.path,
          },
        ),
      );
    });
    on<TrashPaths>((event, emit) async {
      final result = await spaceRepository.trash(
        event.paths,
        await driveRepository.currentDrives(),
      );
      final moved = result.item1;
      emit(
        state.copyWith(
          removed: {...state.removed, ...moved},
          selected: state.selected.difference(moved),
        ),
      );
      driveRepository.refresh().ignore();
      showMessage(
        result.item2 == 0
            ? S.current.messageTrashed(moved.length)
            : S.current.messageTrashedPartly(moved.length, result.item2),
      );
    });
  }

  /// Whether [path] may be moved to the Recycle Bin.
  bool isDeletable(String path) =>
      spaceRepository.isUserDeletable(path, driveRepository.lastDrives);
}

class ExploreUIEvent extends BaseUIEvent {}
