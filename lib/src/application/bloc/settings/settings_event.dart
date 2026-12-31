import 'package:pruno/src/application/core/base_bloc_event.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

class SettingsEvent extends BaseBlocEvent {}

class LoadSettings extends SettingsEvent {}

/// Changes the unsaved copy of the automation settings.
class EditAutomation extends SettingsEvent {
  EditAutomation(this.value);

  final AutomationSettings value;
}

class DiscardAutomation extends SettingsEvent {}

class SaveAutomation extends SettingsEvent {}

/// Runs exactly what the scheduled task runs, inside the app.
class RunScheduledCleanupNow extends SettingsEvent {}

class AddExclusion extends SettingsEvent {
  AddExclusion(this.path);

  final String path;
}

class RemoveExclusion extends SettingsEvent {
  RemoveExclusion(this.path);

  final String path;
}

class AddProjectFolder extends SettingsEvent {
  AddProjectFolder(this.path);

  final String path;
}

class RemoveProjectFolder extends SettingsEvent {
  RemoveProjectFolder(this.path);

  final String path;
}
