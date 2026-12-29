import 'package:bloc/bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/links/links_event.dart';
import 'package:pruno/src/application/bloc/links/links_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/links/link_models.dart';
import 'package:pruno/src/data/links/link_repository.dart';
import 'package:pruno/src/utils/guard.dart';

class LinksBloc extends BaseBloc<LinksEvent, LinksState, LinksUIEvent> {
  final LinkRepository linkRepository;
  final DriveRepository driveRepository;

  LinksBloc({required this.linkRepository, required this.driveRepository})
    : super(LinksState()) {
    on<LoadLinks>((event, emit) async => emit(await _withRecords()));
    on<SetLinkTarget>((event, emit) {
      final typedName =
          state.name.isNotEmpty &&
          state.target != null &&
          state.name != p.basename(state.target!);
      return _edit(
        emit,
        state.copyWith(
          target: event.path,
          name: typedName ? null : p.basename(event.path),
        ),
      );
    });
    on<SetLinkFolder>(
      (event, emit) => _edit(
        emit,
        state.copyWith(
          folder: event.folder,
          name: state.name.isEmpty && state.target != null
              ? p.basename(state.target!)
              : null,
        ),
      ),
    );
    on<SetLinkName>(
      (event, emit) => _edit(emit, state.copyWith(name: event.name)),
    );
    on<SetLinkReplacing>(
      (event, emit) => _edit(
        emit,
        state.copyWith(
          folder: p.dirname(event.path),
          name: p.basename(event.path),
        ),
      ),
    );
    on<SetHardLink>((event, emit) => emit(state.copyWith(hard: event.hard)));
    on<CreateLink>(_onCreate);
    on<RemoveLink>(_onRemove);
    on<RevealPath>(
      (event, emit) => Guard.runAsync(() => driveRepository.reveal(event.path)),
    );
  }

  /// Applies a form change at once, then checks the paths. Edits run side
  /// by side, so the check always uses the newest form, not [next].
  Future<void> _edit(Emitter<LinksState> emit, LinksState next) async {
    emit(next.copyWith(clearCheck: true));
    await _recheck(emit);
  }

  Future<void> _recheck(Emitter<LinksState> emit) async {
    final drives = await driveRepository.currentDrives();
    final link = state.linkPath;
    if (state.target == null || link == null) {
      emit(state.copyWith(clearCheck: true));
      return;
    }
    final check = linkRepository.check(link, state.target!, drives);
    emit(
      state.copyWith(
        check: check,
        hard: check.targetIsFolder || !check.sameDrive ? false : null,
      ),
    );
  }

  Future<LinksState> _withRecords([LinksState? from]) async {
    final records = await linkRepository.records();
    return (from ?? state).copyWith(
      records: records,
      health: {for (final r in records) r.id: linkRepository.health(r)},
    );
  }

  Future<void> _onCreate(CreateLink event, Emitter<LinksState> emit) async {
    final link = state.linkPath;
    final target = state.target;
    if (!state.canCreate || link == null || target == null) return;
    final hard = event.hard ?? state.hard;
    emit(state.copyWith(busy: true));
    try {
      final drives = await driveRepository.currentDrives();
      final record = await linkRepository.create(
        link,
        target,
        drives,
        hard: hard,
      );
      showMessage(S.current.messageLinkCreated(link));
      publish(LinkCreated(record));
      emit(await _withRecords(state.copyWith(busy: false)));
      await _recheck(emit);
    } on FileLinkNotAllowedException {
      emit(state.copyWith(busy: false));
      publish(FileLinkNotAllowed(hardLinkPossible: state.hardLinkPossible));
    } on Exception catch (e) {
      emit(state.copyWith(busy: false));
      await _recheck(emit);
      showMessage(S.current.errLinkFailed('$e'));
    }
  }

  Future<void> _onRemove(RemoveLink event, Emitter<LinksState> emit) async {
    try {
      await linkRepository.remove(event.record);
      showMessage(S.current.messageLinkRemoved(event.record.link));
    } on Exception catch (e) {
      showMessage(S.current.errLinkFailed('$e'));
    }
    emit(await _withRecords());
    await _recheck(emit);
  }
}

class LinksUIEvent extends BaseUIEvent {}

/// A link was made. If it [LinkRecord.replaced] something, that is gone
/// from the space map.
class LinkCreated extends LinksUIEvent {
  LinkCreated(this.record);

  final LinkRecord record;
}

/// Windows refused a file symbolic link; the page offers a hard link when
/// [hardLinkPossible].
class FileLinkNotAllowed extends LinksUIEvent {
  FileLinkNotAllowed({required this.hardLinkPossible});

  final bool hardLinkPossible;
}
