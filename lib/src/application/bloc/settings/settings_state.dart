import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

class SettingsState extends BaseBlocState {
  SettingsState({
    this.saved,
    this.draft,
    this.saving = false,
    this.runningNow = false,
    this.exclusions = const [],
    this.projectFolders = const [],
    this.isElevated = false,
  });

  /// Null until loaded.
  final AutomationSettings? saved;

  /// Unsaved changes, or null when there are none.
  final AutomationSettings? draft;
  final bool saving;
  final bool runningNow;
  final List<String> exclusions;
  final List<String> projectFolders;
  final bool isElevated;

  AutomationSettings? get current => draft ?? saved;

  bool get isDirty => draft != null;

  @override
  SettingsState copyWith({
    AutomationSettings? saved,
    AutomationSettings? draft,
    bool clearDraft = false,
    bool? saving,
    bool? runningNow,
    List<String>? exclusions,
    List<String>? projectFolders,
    bool? isElevated,
  }) {
    return SettingsState(
      saved: saved ?? this.saved,
      draft: clearDraft ? null : (draft ?? this.draft),
      saving: saving ?? this.saving,
      runningNow: runningNow ?? this.runningNow,
      exclusions: exclusions ?? this.exclusions,
      projectFolders: projectFolders ?? this.projectFolders,
      isElevated: isElevated ?? this.isElevated,
    );
  }
}
