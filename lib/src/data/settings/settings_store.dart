import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:pruno/src/data/links/link_models.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';

/// Settings and the relocation manifest, stored as JSON in the app's
/// support folder. Writes go to a temp file first, then replace the
/// original, so a crash never leaves half a manifest.
class SettingsStore {
  SettingsStore({Directory? directory}) : _dir = directory;
  Directory? _dir;

  /// Changes run one at a time, so two changes made together can't
  /// overwrite each other or race on the temp file.
  Future<void> _lock = Future.value();

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _lock.then((_) => action());
    _lock = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Reads [name], lets [change] edit it, and writes it back, all in one
  /// step that no other change can interleave with.
  Future<T> _update<T>(String name, T Function(Map<String, dynamic>) change) =>
      _serialized(() async {
        final data = await _read(name);
        final result = change(data);
        await _write(name, data);
        return result;
      });

  Future<Directory> _directory() async =>
      _dir ??= await getApplicationSupportDirectory();

  Future<File> _file(String name) async =>
      File(p.join((await _directory()).path, name));

  Future<Map<String, dynamic>> _read(String name) async {
    final f = await _file(name);
    if (!await f.exists()) return {};
    try {
      return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    } on FormatException {
      return {};
    }
  }

  Future<void> _write(String name, Map<String, dynamic> data) async {
    final f = await _file(name);
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
      flush: true,
    );
    await tmp.rename(f.path);
  }

  Future<String?> targetRoot() async =>
      (await _read('settings.json'))['targetRoot'] as String?;

  Future<void> setTargetRoot(String? root) =>
      _update('settings.json', (data) => data['targetRoot'] = root);

  Future<AutomationSettings> automation() async => AutomationSettings.fromJson(
    (await _read('settings.json'))['automation'] as Map<String, dynamic>? ??
        const {},
  );

  Future<void> setAutomation(AutomationSettings value) =>
      _update('settings.json', (data) => data['automation'] = value.toJson());

  /// Folders the user never wants cleaned or moved.
  Future<List<String>> exclusions() async =>
      ((await _read('settings.json'))['exclusions'] as List? ?? const [])
          .cast<String>();

  Future<void> setExclusions(List<String> paths) =>
      updateExclusions((_) => paths);

  /// Replaces the exclusions with what [change] makes of the stored list,
  /// in one step, and returns the new list.
  Future<List<String>> updateExclusions(
    List<String> Function(List<String> current) change,
  ) => _update('settings.json', (data) {
    final next = change(
      (data['exclusions'] as List? ?? const []).cast<String>().toList(),
    );
    data['exclusions'] = next;
    return next;
  });

  /// Folders holding the user's projects (workspaces), on any drive.
  Future<List<String>> projectFolders() async =>
      ((await _read('settings.json'))['projectFolders'] as List? ?? const [])
          .cast<String>();

  /// Replaces the project folders with what [change] makes of the stored
  /// list, in one step, and returns the new list.
  Future<List<String>> updateProjectFolders(
    List<String> Function(List<String> current) change,
  ) => _update('settings.json', (data) {
    final next = change(
      (data['projectFolders'] as List? ?? const []).cast<String>().toList(),
    );
    data['projectFolders'] = next;
    return next;
  });

  Future<DateTime?> lastLowSpaceAlert() async {
    final v = (await _read('settings.json'))['lastLowSpaceAlert'] as String?;
    return v == null ? null : DateTime.tryParse(v);
  }

  Future<void> setLastLowSpaceAlert(DateTime time) => _update(
    'settings.json',
    (data) => data['lastLowSpaceAlert'] = time.toIso8601String(),
  );

  Future<List<RelocationRecord>> relocations() async {
    final data = await _read('relocations.json');
    return [
      for (final r in (data['records'] as List? ?? const []))
        RelocationRecord.fromJson(r as Map<String, dynamic>),
    ];
  }

  /// Links Pruno created, oldest first.
  Future<List<LinkRecord>> links() async {
    final data = await _read('links.json');
    return [
      for (final r in (data['links'] as List? ?? const []))
        LinkRecord.fromJson(r as Map<String, dynamic>),
    ];
  }

  Future<void> saveLinks(List<LinkRecord> links) => _serialized(
    () => _write('links.json', {
      'links': [for (final l in links) l.toJson()],
    }),
  );

  Future<void> saveRelocations(List<RelocationRecord> records) => _serialized(
    () => _write('relocations.json', {
      'records': [for (final r in records) r.toJson()],
    }),
  );
}

enum CleanFrequency { daily, weekly }

/// Scheduled cleaning and the low-space alert.
class AutomationSettings {
  const AutomationSettings({
    this.autoClean = false,
    this.frequency = CleanFrequency.weekly,
    this.hour = 12,
    this.includeDevCaches = false,
    this.lowSpaceAlert = false,
    this.thresholdGb = 15,
    this.coldDays = 90,
  });

  final bool autoClean;
  final CleanFrequency frequency;

  /// Hour of day (0–23) the cleanup runs.
  final int hour;

  /// Also clean developer caches (they re-download on the next build).
  final bool includeDevCaches;
  final bool lowSpaceAlert;

  /// Alert when the system drive has less free space than this.
  final int thresholdGb;

  /// Folders unused for this many days count as rarely used.
  final int coldDays;

  AutomationSettings copyWith({
    bool? autoClean,
    CleanFrequency? frequency,
    int? hour,
    bool? includeDevCaches,
    bool? lowSpaceAlert,
    int? thresholdGb,
    int? coldDays,
  }) => AutomationSettings(
    autoClean: autoClean ?? this.autoClean,
    frequency: frequency ?? this.frequency,
    hour: hour ?? this.hour,
    includeDevCaches: includeDevCaches ?? this.includeDevCaches,
    lowSpaceAlert: lowSpaceAlert ?? this.lowSpaceAlert,
    thresholdGb: thresholdGb ?? this.thresholdGb,
    coldDays: coldDays ?? this.coldDays,
  );

  Map<String, dynamic> toJson() => {
    'autoClean': autoClean,
    'frequency': frequency.name,
    'hour': hour,
    'includeDevCaches': includeDevCaches,
    'lowSpaceAlert': lowSpaceAlert,
    'thresholdGb': thresholdGb,
    'coldDays': coldDays,
  };

  factory AutomationSettings.fromJson(Map<String, dynamic> j) =>
      AutomationSettings(
        autoClean: j['autoClean'] as bool? ?? false,
        frequency:
            CleanFrequency.values.asNameMap()[j['frequency']] ??
            CleanFrequency.weekly,
        hour: j['hour'] as int? ?? 12,
        includeDevCaches: j['includeDevCaches'] as bool? ?? false,
        lowSpaceAlert: j['lowSpaceAlert'] as bool? ?? false,
        thresholdGb: j['thresholdGb'] as int? ?? 15,
        coldDays: j['coldDays'] as int? ?? 90,
      );
}
