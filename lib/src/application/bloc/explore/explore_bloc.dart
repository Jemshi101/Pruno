import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/explore/explore_event.dart';
import 'package:pruno/src/application/bloc/explore/explore_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
import 'package:pruno/src/data/space/space_repository.dart';
import 'package:pruno/src/utils/platform_words.dart';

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
    on<ToggleMapOpen>((event, emit) {
      final open = {...state.mapOpen};
      open.contains(event.path)
          ? open.remove(event.path)
          : open.add(event.path);
      emit(state.copyWith(mapOpen: open));
    });
    on<SetMapSort>((event, emit) => emit(state.copyWith(mapSort: event.sort)));
    on<ToggleMapSelected>((event, emit) {
      final selected = {...state.mapSelected};
      for (final path in event.paths) {
        // A folder replaces anything ticked inside it.
        selected.removeWhere((s) => p.isWithin(path, s));
        event.value ? selected.add(path) : selected.remove(path);
      }
      emit(state.copyWith(mapSelected: selected));
    });
    on<ClearMapSelection>(
      (event, emit) => emit(state.copyWith(mapSelected: const {})),
    );
    on<PathsGone>((event, emit) {
      emit(_withoutPaths(event.paths));
      driveRepository.refresh().ignore();
    });
    on<TrashPaths>((event, emit) async {
      final result = await spaceRepository.trash(
        event.paths,
        await driveRepository.currentDrives(),
      );
      final moved = result.item1;
      emit(_withoutPaths(moved));
      driveRepository.refresh().ignore();
      showMessage(
        result.item2 == 0
            ? S.current.messageTrashed(moved.length, PlatformWords.bin)
            : S.current.messageTrashedPartly(moved.length, result.item2),
      );
    });
  }

  /// The state with [gone] taken out of the space map, the largest files
  /// and the duplicates. The open folder stays open, or its nearest
  /// remaining parent if it went too.
  ExploreState _withoutPaths(Set<String> gone) {
    if (gone.isEmpty) return state;
    final ci = spaceRepository.caseInsensitivePaths;
    String norm(String s) {
      final n = p.normalize(s);
      return ci ? n.toLowerCase() : n;
    }

    final targets = gone.map(norm).toSet();
    bool isGone(String path) {
      final n = norm(path);
      return targets.any((t) => n == t || p.isWithin(t, n));
    }

    final goneFiles = {
      ...gone,
      for (final g in state.duplicates ?? const <DuplicateGroup>[])
        for (final f in g.files)
          if (isGone(f.path)) f.path,
      for (final f in state.selected)
        if (isGone(f)) f,
    };
    final report = state.report?.without(gone, caseInsensitive: ci);
    var path = state.path;
    if (report != null) {
      final open = <FolderNode>[];
      var node = report.root;
      for (final step in state.path) {
        final next = node.children
            .where((c) => c.path == step.path)
            .firstOrNull;
        if (next == null) break;
        open.add(next);
        node = next;
      }
      path = open;
    }
    return state.copyWith(
      report: report,
      path: path,
      removed: {...state.removed, ...goneFiles},
      selected: state.selected.difference(goneFiles),
      mapSelected: {
        for (final s in state.mapSelected)
          if (!isGone(s)) s,
      },
    );
  }

  /// Whether [path] may be moved to the Recycle Bin.
  bool isDeletable(String path) =>
      spaceRepository.isUserDeletable(path, driveRepository.lastDrives);
}

class ExploreUIEvent extends BaseUIEvent {}
