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
    on<LoadActivity>(
      (event, emit) => emit.forEach(
        activityLogRepository.entries,
        onData: (entries) => state.copyWith(entries: entries),
      ),
    );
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
