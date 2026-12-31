import 'package:pruno/src/application/core/base_bloc_event.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';

class ActivityEvent extends BaseBlocEvent {}

/// Loads earlier sessions and follows the activity log.
class LoadActivity extends ActivityEvent {}

class OpenLogFile extends ActivityEvent {}

/// Shows only entries of [kind]; all when null.
class SetActivityKind extends ActivityEvent {
  SetActivityKind(this.kind);

  final ActivityKind? kind;
}

class SetActivityQuery extends ActivityEvent {
  SetActivityQuery(this.query);

  final String query;
}

class SetActivityOrder extends ActivityEvent {
  SetActivityOrder({required this.newestFirst});

  final bool newestFirst;
}

/// Opens or closes a day.
class ToggleActivityDay extends ActivityEvent {
  ToggleActivityDay(this.day);

  final DateTime day;
}

/// Shows every entry of a long day.
class ShowWholeDay extends ActivityEvent {
  ShowWholeDay(this.day);

  final DateTime day;
}

/// Shows [path] in the file manager, or says it is gone.
class RevealActivityPath extends ActivityEvent {
  RevealActivityPath(this.path);

  final String path;
}
