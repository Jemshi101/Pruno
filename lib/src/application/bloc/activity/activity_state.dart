import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';

class ActivityState extends BaseBlocState {
  ActivityState({this.entries = const []});

  final List<LogEntry> entries;

  @override
  ActivityState copyWith({List<LogEntry>? entries}) {
    return ActivityState(entries: entries ?? this.entries);
  }
}
