import 'package:pruno/src/application/core/base_bloc_event.dart';

class DrivesEvent extends BaseBlocEvent {}

/// Reads the drives and keeps following every later refresh.
class LoadDrives extends DrivesEvent {}

class RefreshDrives extends DrivesEvent {}

class ToggleDrive extends DrivesEvent {
  ToggleDrive(this.root);

  final String root;
}

class RestartAsAdmin extends DrivesEvent {}
