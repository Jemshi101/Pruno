import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix/system_info.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

/// Linux: drive details from lsblk (and smartctl when installed), the
/// freedesktop Trash folders, admin work through pkexec, environment.d for
/// desktop sessions, and systemd user timers for the schedule.
class LinuxPlatformService extends PosixPlatformService {
  String get configHome =>
      Platform.environment['XDG_CONFIG_HOME'] ?? p.join(home, '.config');

  String get _dataHome =>
      Platform.environment['XDG_DATA_HOME'] ?? p.join(home, '.local', 'share');

  @override
  bool isInterestingMount(String mount) =>
      mount == '/' ||
      mount == '/home' ||
      ['/mnt/', '/media/', '/run/media/'].any(mount.startsWith);

  @override
  Future<Map<String, VolumeFacts>> volumeFacts(List<String> mounts) async {
    final r = await run('lsblk', [
      '-J',
      '-b',
      '-o',
      'NAME,MOUNTPOINTS,FSTYPE,ROTA,RM,TRAN,LABEL',
    ]);
    if (r.exitCode != 0) return const {};
    final Map<String, VolumeFacts> facts;
    try {
      facts = parseLsblk(r.stdout as String);
    } on FormatException {
      return const {};
    }
    return {
      for (final m in mounts)
        if (facts[m] != null) m: facts[m]!,
    };
  }

  /// The home Trash for the system drive; `<drive>/.Trash-<uid>` (and the
  /// shared `.Trash/<uid>`) elsewhere, as the freedesktop spec says.
  @override
  List<String> trashDirs(DriveInfo drive) {
    if (drive.isSystem) {
      final trash = p.join(_dataHome, 'Trash');
      return [p.join(trash, 'files'), p.join(trash, 'info')];
    }
    return [
      p.join(drive.root, '.Trash-$uid'),
      p.join(drive.root, '.Trash', uid),
    ];
  }

  @override
  Future<List<OldKernel>> oldKernels() async {
    final uname = await run('uname', ['-r']);
    final dpkg = await run('dpkg-query', [
      '-W',
      '-f',
      r'${Package}\t${Status}\n',
      'linux-*',
    ]);
    if (uname.exitCode != 0 || dpkg.exitCode != 0) return const [];
    return parseOldKernels(dpkg.stdout as String, uname.stdout as String);
  }

  bool get _hasPkexec =>
      File('/usr/bin/pkexec').existsSync() || File('/bin/pkexec').existsSync();

  @override
  bool get elevatesPerAction => _hasPkexec;

  /// One pkexec prompt for all [scripts].
  @override
  Future<List<int>?> runElevated(List<String> scripts) async {
    if (scripts.isEmpty) return const [];
    if (!_hasPkexec) return null;
    final r = await run('pkexec', ['/bin/sh', '-c', elevatedBatch(scripts)]);
    // 126: the prompt was dismissed; 127: not authorized.
    if (r.exitCode == 126 || r.exitCode == 127) return null;
    return parseElevatedBatch(r.stdout as String, scripts.length);
  }

  /// Desktop sessions read ~/.config/environment.d at login, so apps
  /// started from the launcher see the variables too.
  @override
  Future<void> applyLoginEnvironment(
    Map<String, String> values, {
    List<String> removed = const [],
  }) async {
    final file = File(p.join(configHome, 'environment.d', '60-pruno.conf'));
    if (values.isEmpty) {
      if (file.existsSync()) file.deleteSync();
      return;
    }
    file
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(environmentDConf(values));
  }

  /// systemd user timers where systemd runs the session; crontab otherwise.
  @override
  Future<String?> applySchedule(
    AutomationSettings s, {
    required bool elevated,
  }) async {
    final probe = await run('systemctl', ['--user', 'is-system-running']);
    final out = '${probe.stdout}'.trim();
    final hasSystemd =
        out.isNotEmpty && !out.contains('offline') && probe.exitCode != 127;
    if (!hasSystemd) return await super.applySchedule(s, elevated: elevated);
    await removeCronEntries();

    final dir = Directory(p.join(configHome, 'systemd', 'user'));
    final exe = Platform.resolvedExecutable;
    final units = {
      'pruno-autoclean': s.autoClean
          ? systemdTimer(
              s.frequency == CleanFrequency.weekly
                  ? 'Sun *-*-* ${_two(s.hour)}:00:00'
                  : '*-*-* ${_two(s.hour)}:00:00',
            )
          : null,
      'pruno-checkspace': s.lowSpaceAlert ? systemdTimer('hourly') : null,
    };
    final args = {
      'pruno-autoclean': '--auto-clean',
      'pruno-checkspace': '--check-space',
    };
    for (final MapEntry(key: name, value: timer) in units.entries) {
      final service = File(p.join(dir.path, '$name.service'));
      final timerFile = File(p.join(dir.path, '$name.timer'));
      if (timer == null) {
        await run('systemctl', ['--user', 'disable', '--now', '$name.timer']);
        for (final f in [service, timerFile]) {
          if (f.existsSync()) f.deleteSync();
        }
        continue;
      }
      dir.createSync(recursive: true);
      service.writeAsStringSync(systemdService(exe, args[name]!));
      timerFile.writeAsStringSync(timer);
    }
    await run('systemctl', ['--user', 'daemon-reload']);
    for (final MapEntry(key: name, value: timer) in units.entries) {
      if (timer == null) continue;
      final r = await run('systemctl', [
        '--user',
        'enable',
        '--now',
        '$name.timer',
      ]);
      if (r.exitCode != 0) return 'systemctl failed: ${'${r.stderr}'.trim()}';
    }
    return null;
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}

/// `KEY=value` lines for environment.d (values are not shell-quoted there).
String environmentDConf(Map<String, String> values) => [
  '# Written by Pruno. Changes are overwritten.',
  for (final e in values.entries) '${e.key}=${e.value}',
  '',
].join('\n');

/// A oneshot systemd user service that runs Pruno with [arg].
String systemdService(String exe, String arg) => [
  '[Unit]',
  'Description=Pruno ${arg == '--auto-clean' ? 'scheduled cleanup' : 'low disk space check'}',
  '',
  '[Service]',
  'Type=oneshot',
  'ExecStart="$exe" $arg',
  '',
].join('\n');

/// A systemd user timer firing [onCalendar]; missed runs catch up.
String systemdTimer(String onCalendar) => [
  '[Unit]',
  'Description=Pruno timer',
  '',
  '[Timer]',
  'OnCalendar=$onCalendar',
  'Persistent=true',
  '',
  '[Install]',
  'WantedBy=timers.target',
  '',
].join('\n');
