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

/// Checks again whether Pruno has Full Disk Access (macOS).
class CheckDiskAccess extends DrivesEvent {}

/// Opens System Settings at Full Disk Access (macOS).
class OpenDiskAccessSettings extends DrivesEvent {}
