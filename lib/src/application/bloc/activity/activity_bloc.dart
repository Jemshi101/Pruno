import 'dart:io';

import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/activity/activity_event.dart';
import 'package:pruno/src/application/bloc/activity/activity_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/utils/guard.dart';

class ActivityBloc
    extends BaseBloc<ActivityEvent, ActivityState, ActivityUIEvent> {
  final ActivityLogRepository activityLogRepository;
  final DriveRepository driveRepository;

  ActivityBloc({
    required this.activityLogRepository,
    required this.driveRepository,
  }) : super(ActivityState()) {
    on<LoadActivity>((event, emit) async {
      emit(state.copyWith(earlier: await activityLogRepository.earlier()));
      await emit.forEach(
        activityLogRepository.entries,
        onData: (entries) => state.copyWith(entries: entries),
      );
    });
    on<SetActivityKind>(
      (event, emit) => emit(
        state.copyWith(kind: event.kind, clearKind: event.kind == null),
      ),
    );
    on<SetActivityQuery>(
      (event, emit) => emit(state.copyWith(query: event.query)),
    );
    on<SetActivityOrder>(
      (event, emit) => emit(state.copyWith(newestFirst: event.newestFirst)),
    );
    on<ToggleActivityDay>((event, emit) {
      final days = {...state.toggledDays};
      days.contains(event.day) ? days.remove(event.day) : days.add(event.day);
      emit(state.copyWith(toggledDays: days));
    });
    on<ShowWholeDay>(
      (event, emit) =>
          emit(state.copyWith(fullDays: {...state.fullDays, event.day})),
    );
    on<RevealActivityPath>((event, emit) async {
      final exists =
          await FileSystemEntity.type(event.path, followLinks: false) !=
          FileSystemEntityType.notFound;
      if (exists) {
        await driveRepository.reveal(event.path);
      } else {
        showMessage(S.current.messagePathGone(event.path));
      }
    });
    on<OpenLogFile>(
      (event, emit) => Guard.runAsync(() async {
        final f = await activityLogRepository.logFile();
        if (!await f.exists()) await f.create(recursive: true);
        await driveRepository.reveal(f.path);
      }),
    );
  }
}

class ActivityUIEvent extends BaseUIEvent {}
