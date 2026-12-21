import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

/// Automation settings and exclusions.
class SettingsRepository {
  SettingsRepository({
    required this.platformService,
    required this.settingsStore,
    required this.activityLog,
  });

  final PlatformService platformService;
  final SettingsStore settingsStore;
  final ActivityLogRepository activityLog;

  Future<AutomationSettings> automation() => settingsStore.automation();

  /// Saves [value] and registers the OS scheduled tasks. Returns the
  /// scheduling error, or null.
  Future<String?> saveAutomation(
    AutomationSettings value, {
    required bool elevated,
  }) async {
    final error = await platformService.applySchedule(
      value,
      elevated: elevated,
    );
    await settingsStore.setAutomation(value);
    activityLog.add(
      error == null
          ? 'Automation saved: cleanup ${value.autoClean ? '${value.frequency.name} at ${value.hour}:00' : 'off'}, '
                'low-space alert ${value.lowSpaceAlert ? 'below ${value.thresholdGb} GB' : 'off'}'
          : 'Automation saved, but scheduling failed: $error',
    );
    return error;
  }

  /// Loads the exclusions and applies them to every cleanup and move.
  Future<List<String>> exclusions() async {
    final list = await settingsStore.exclusions();
    _apply(list);
    return list;
  }

  Future<List<String>> addExclusion(String path) async {
    final list = await settingsStore.exclusions();
    if (list.contains(path)) return list;
    final next = [...list, path];
    await _save(next);
    activityLog.add('Excluded from cleaning and moving: $path');
    return next;
  }

  Future<List<String>> removeExclusion(String path) async {
    final next = [...await settingsStore.exclusions()]..remove(path);
    await _save(next);
    activityLog.add('No longer excluded: $path');
    return next;
  }

  Future<void> _save(List<String> list) async {
    await settingsStore.setExclusions(list);
    _apply(list);
  }

  void _apply(List<String> list) => platformService.userExclusions
    ..clear()
    ..addAll(list);
}
