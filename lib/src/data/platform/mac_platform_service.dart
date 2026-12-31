import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix/system_info.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

/// macOS: drive details from diskutil, the Trash folders, admin work after
/// a password prompt, LaunchAgents for the login environment and the
/// schedule, and the Full Disk Access check.
class MacPlatformService extends PosixPlatformService {
  static const _agentPrefix = 'in.bleuphoenix.pruno';

  String get _agents => p.join(home, 'Library', 'LaunchAgents');

  @override
  bool isInterestingMount(String mount) =>
      mount == '/' || mount.startsWith('/Volumes/');

  @override
  Future<Map<String, VolumeFacts>> volumeFacts(List<String> mounts) async {
    final out = <String, VolumeFacts>{};
    for (final m in mounts) {
      final r = await run('diskutil', ['info', '-plist', m]);
      if (r.exitCode != 0) continue;
      out[m] = factsFromDiskutil(parsePlist(r.stdout as String));
    }
    return out;
  }

  /// ~/.Trash for the system drive; `<volume>/.Trashes/<uid>` elsewhere.
  @override
  List<String> trashDirs(DriveInfo drive) => drive.isSystem
      ? [p.join(home, '.Trash')]
      : [p.join(drive.root, '.Trashes', uid)];

  @override
  bool get elevatesPerAction => true;

  /// One password prompt (the system's own dialog) for all [scripts].
  @override
  Future<List<int>?> runElevated(List<String> scripts) async {
    if (scripts.isEmpty) return const [];
    final combined = elevatedBatch(scripts);
    final apple =
        'do shell script "${combined.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}" '
        'with administrator privileges';
    final r = await run('osascript', ['-e', apple]);
    if (r.exitCode != 0) return null; // cancelled or refused
    return parseElevatedBatch(r.stdout as String, scripts.length);
  }

  @override
  Future<bool?> hasFullDiskAccess() async {
    // Only readable with Full Disk Access.
    final probes = [
      p.join(home, 'Library', 'Application Support', 'com.apple.TCC', 'TCC.db'),
      p.join(home, 'Library', 'Safari', 'Bookmarks.plist'),
    ];
    for (final probe in probes) {
      final f = File(probe);
      if (!f.existsSync()) continue;
      try {
        f.openSync().closeSync();
        return true;
      } on FileSystemException {
        return false;
      }
    }
    return null; // nothing to test against
  }

  @override
  Future<void> openFullDiskAccessSettings() async {
    await run('open', [
      'x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles',
    ]);
  }

  /// Apps opened from the Dock or Finder don't read shell profiles: a
  /// LaunchAgent sets the variables for the whole login session, now and
  /// at every login.
  @override
  Future<void> applyLoginEnvironment(
    Map<String, String> values, {
    List<String> removed = const [],
  }) async {
    for (final name in removed) {
      await run('launchctl', ['unsetenv', name]);
    }
    for (final e in values.entries) {
      await run('launchctl', ['setenv', e.key, e.value]);
    }
    final file = File(p.join(_agents, '$_agentPrefix.env.plist'));
    if (values.isEmpty) {
      if (file.existsSync()) file.deleteSync();
      return;
    }
    final script = [
      for (final e in values.entries)
        'launchctl setenv ${e.key} ${shellQuote(e.value)}',
    ].join('; ');
    file
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(
        launchAgentPlist(
          label: '$_agentPrefix.env',
          arguments: ['/bin/sh', '-c', script],
          runAtLoad: true,
        ),
      );
  }

  /// LaunchAgents instead of crontab: cron needs Full Disk Access of its
  /// own, and LaunchAgents catch up on runs missed while asleep.
  @override
  Future<String?> applySchedule(
    AutomationSettings s, {
    required bool elevated,
  }) async {
    await removeCronEntries();
    final exe = Platform.resolvedExecutable;
    final jobs = {
      'autoclean': s.autoClean
          ? launchAgentPlist(
              label: '$_agentPrefix.autoclean',
              arguments: [exe, '--auto-clean'],
              calendar: {
                'Hour': s.hour,
                'Minute': 0,
                if (s.frequency == CleanFrequency.weekly) 'Weekday': 0,
              },
            )
          : null,
      'checkspace': s.lowSpaceAlert
          ? launchAgentPlist(
              label: '$_agentPrefix.checkspace',
              arguments: [exe, '--check-space'],
              interval: 3600,
            )
          : null,
    };
    for (final MapEntry(key: name, value: plist) in jobs.entries) {
      final label = '$_agentPrefix.$name';
      final file = File(p.join(_agents, '$label.plist'));
      await run('launchctl', ['bootout', 'gui/$uid/$label']);
      if (plist == null) {
        if (file.existsSync()) file.deleteSync();
        continue;
      }
      file
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(plist);
      final r = await run('launchctl', ['bootstrap', 'gui/$uid', file.path]);
      if (r.exitCode != 0) {
        return 'launchctl failed: ${'${r.stderr}'.trim()}';
      }
    }
    return null;
  }
}

/// A LaunchAgent property list.
String launchAgentPlist({
  required String label,
  required List<String> arguments,
  bool runAtLoad = false,
  Map<String, int>? calendar,
  int? interval,
}) {
  String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">',
    '<plist version="1.0">',
    '<dict>',
    '  <key>Label</key><string>${esc(label)}</string>',
    '  <key>ProgramArguments</key>',
    '  <array>',
    for (final a in arguments) '    <string>${esc(a)}</string>',
    '  </array>',
    if (runAtLoad) '  <key>RunAtLoad</key><true/>',
    if (calendar != null) ...[
      '  <key>StartCalendarInterval</key>',
      '  <dict>',
      for (final e in calendar.entries)
        '    <key>${e.key}</key><integer>${e.value}</integer>',
      '  </dict>',
    ],
    if (interval != null)
      '  <key>StartInterval</key><integer>$interval</integer>',
    '</dict>',
    '</plist>',
    '',
  ].join('\n');
}
