import 'package:pruno/src/application/core/base_bloc_event.dart';

class ActivityEvent extends BaseBlocEvent {}

/// Follows the activity log.
class LoadActivity extends ActivityEvent {}

class OpenLogFile extends ActivityEvent {}
