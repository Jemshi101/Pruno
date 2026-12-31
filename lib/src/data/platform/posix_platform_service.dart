import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/platform/posix/system_info.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

/// What macOS and Linux share. [MacPlatformService] and
/// [LinuxPlatformService] add what differs (drive details, Trash folders,
/// admin prompts, login environment and scheduling).
class PosixPlatformService extends PlatformService {
  /// The user's home folder. Tests point it at a temporary folder.
  String get home => Platform.environment['HOME'] ?? '/';

  String get _home => home;

  /// Runs a tool. Tests replace this to fake tool output.
  Future<ProcessResult> run(String exe, List<String> args) =>
      Process.run(exe, args);

  /// Set from the system volume's facts once drives are listed.
  bool? caseInsensitiveOverride;

  /// The user's numeric id.
  late final String uid = () {
    try {
      return (Process.runSync('id', ['-u']).stdout as String).trim();
    } on Object {
      return '';
    }
  }();

  /// Details per mount point (SSD/HDD, health, filesystem). Empty here.
  Future<Map<String, VolumeFacts>> volumeFacts(List<String> mounts) async =>
      const {};

  /// Trash folders that belong to [drive]. Empty here.
  List<String> trashDirs(DriveInfo drive) => const [];

  @override
  String get rulesAsset =>
      Platform.isMacOS ? 'assets/rules/macos.json' : 'assets/rules/linux.json';

  @override
  bool get caseInsensitivePaths => caseInsensitiveOverride ?? Platform.isMacOS;

  /// Whether a mount point is a drive the user cares about.
  bool isInterestingMount(String mount) {
    if (mount == '/') return true;
    if (Platform.isMacOS) return mount.startsWith('/Volumes/');
    return mount == '/home' ||
        ['/mnt/', '/media/', '/run/media/'].any(mount.startsWith);
  }

  @override
  Future<List<DriveInfo>> listDrives() async {
    final r = await run('df', ['-kP']);
    if (r.exitCode != 0) return [];
    final rows = <(String, int, int)>[];
    for (final line in (r.stdout as String).split('\n').skip(1)) {
      final cols = line.trim().split(RegExp(r'\s+'));
      if (cols.length < 6 || !cols[0].startsWith('/dev/')) continue;
      final mount = cols.sublist(5).join(' ');
      if (!isInterestingMount(mount)) continue;
      rows.add((
        mount,
        (int.tryParse(cols[1]) ?? 0) * 1024,
        (int.tryParse(cols[3]) ?? 0) * 1024,
      ));
    }
    final facts = await volumeFacts([for (final r in rows) r.$1]);
    final system = facts['/'];
    if (system?.caseSensitive != null) {
      caseInsensitiveOverride = !system!.caseSensitive!;
    }
    return [
      for (final (mount, total, free) in rows)
        DriveInfo(
          root: mount,
          label: mount == '/'
              ? 'System (/)'
              : facts[mount]?.label ?? p.basename(mount),
          totalBytes: total,
          freeBytes: free,
          isSystem: mount == '/',
          mediaType: facts[mount]?.mediaType ?? MediaType.unknown,
          health: facts[mount]?.health ?? DriveHealth.unknown,
          fileSystem: facts[mount]?.fileSystem,
        ),
    ];
  }

  @override
  List<String> protectedPaths(List<DriveInfo> drives) => [
    for (final d in drives) d.root,
    '/',
    '/System',
    '/usr',
    '/bin',
    '/sbin',
    '/etc',
    '/Applications',
    '/Library',
    _home,
    for (final f in [
      'Desktop',
      'Documents',
      'Downloads',
      'Pictures',
      'Music',
      'Movies',
    ])
      p.join(_home, f),
  ];

  @override
  List<String> walkRoots(DriveInfo drive) => [
    if (drive.isSystem) _home else drive.root,
  ];

  @override
  Set<String> get walkExcludes => {
    'Library',
    'Applications',
    'Pictures',
    'Music',
    'Movies',
  };

  @override
  String? expandVariables(String input) {
    var s = input;
    if (s == '~' || s.startsWith('~/')) s = _home + s.substring(1);
    var missing = false;
    s = s.replaceAllMapped(RegExp(r'\$\{(\w+)\}|\$(\w+)'), (m) {
      final name = m[1] ?? m[2]!;
      final v = envOverrides.containsKey(name)
          ? envOverrides[name]
          : Platform.environment[name];
      if (v == null || v.isEmpty) missing = true;
      return v ?? '';
    });
    return missing ? null : s;
  }

  @override
  Future<bool> isElevated() async {
    final r = await run('id', ['-u']);
    return (r.stdout as String).trim() == '0';
  }

  @override
  Future<bool> relaunchElevated() async => false;

  @override
  Future<bool> toolExists(String tool) async =>
      (await run('which', [tool])).exitCode == 0;

  @override
  Future<int?> recycleBinSize(DriveInfo drive) async {
    final existing = [
      for (final d in trashDirs(drive))
        if (Directory(d).existsSync()) d,
    ];
    if (existing.isEmpty) return null;
    return await Isolate.run(
      () => existing.fold<int>(0, (sum, d) => sum + measure(d).bytes),
    );
  }

  @override
  Future<void> emptyRecycleBin(DriveInfo drive) async {
    final dirs = [
      for (final d in trashDirs(drive))
        if (Directory(d).existsSync()) d,
    ];
    await Isolate.run(() {
      for (final d in dirs) {
        deleteContents(d, protectedPaths: const [], caseInsensitive: false);
      }
    });
  }

  @override
  List<String> systemRoots() => [
    '/System',
    '/usr',
    '/bin',
    '/sbin',
    '/etc',
    '/var',
    '/private',
    '/Library',
    '/Applications',
    '/boot',
    '/lib',
    '/lib64',
    '/opt',
    '/proc',
    '/sys',
    '/dev',
  ];

  @override
  Future<Map<String, String>> moveToTrash(List<String> paths) async {
    final failures = <String, String>{};
    for (final path in paths) {
      final ProcessResult r;
      if (Platform.isMacOS) {
        // macOS 15+ ships /usr/bin/trash; older versions go through Finder.
        r = File('/usr/bin/trash').existsSync()
            ? await run('/usr/bin/trash', [path])
            : await run('osascript', [
                '-e',
                'tell application "Finder" to delete POSIX file "${path.replaceAll('"', r'\"')}"',
              ]);
      } else {
        r = await run('gio', ['trash', path]);
      }
      if (r.exitCode != 0) failures[path] = (r.stderr as String).trim();
    }
    return failures;
  }

  static const _begin = '# >>> pruno >>>';
  static const _end = '# <<< pruno <<<';

  /// Shell startup files that get Pruno's managed block of exports.
  List<File> get _profiles => [
    File(p.join(_home, '.profile')),
    for (final f in ['.zshrc', '.bashrc'])
      if (File(p.join(_home, f)).existsSync()) File(p.join(_home, f)),
  ];

  Map<String, String> _readBlock() {
    final f = File(p.join(_home, '.profile'));
    if (!f.existsSync()) return {};
    final text = f.readAsStringSync();
    final start = text.indexOf(_begin);
    final end = text.indexOf(_end);
    if (start < 0 || end < start) return {};
    final re = RegExp(r'^export (\w+)="(.*)"$');
    return {
      for (final line in text.substring(start, end).split('\n'))
        if (re.firstMatch(line.trim()) case final m?) m[1]!: m[2]!,
    };
  }

  @override
  String get pathListSeparator => ':';

  @override
  String get pathVariable => 'PATH';

  /// The folders Pruno puts in front of PATH in its profile block.
  List<String> _prependedPath(Map<String, String> block) {
    final value = block['PATH'];
    if (value == null) return const [];
    return [
      for (final e in value.split(':'))
        if (e.isNotEmpty && e != r'$PATH') e,
    ];
  }

  /// PATH of the session Pruno started in, without Pruno's own additions.
  List<String> get _sessionPath => [
    for (final e in (Platform.environment['PATH'] ?? '').split(':'))
      if (e.isNotEmpty) e,
  ];

  @override
  Future<Map<String, String?>> getUserEnvironment(List<String> names) async {
    final block = _readBlock();
    return {
      for (final n in names)
        n: n == 'PATH'
            ? [
                ..._prependedPath(block),
                for (final e in _sessionPath)
                  if (!_prependedPath(block).contains(e)) e,
              ].join(':')
            : block[n],
    };
  }

  /// Writes the variables to the shell startup files. PATH becomes the
  /// folders not already on the session's PATH, put in front of it (a
  /// moved tool folder), so the user's own PATH lines stay as they are.
  @override
  Future<void> setUserEnvironment(Map<String, String?> values) async {
    final block = {..._readBlock()};
    values.forEach((k, v) {
      if (k == 'PATH') {
        final session = _sessionPath.toSet();
        final added = [
          for (final e in (v ?? '').split(':'))
            if (e.isNotEmpty && !session.contains(e)) e,
        ];
        added.isEmpty
            ? block.remove('PATH')
            : block['PATH'] = '${added.join(':')}:\$PATH';
        return;
      }
      v == null ? block.remove(k) : block[k] = v;
    });
    final body = [
      _begin,
      for (final e in block.entries)
        'export ${e.key}="${e.key == 'PATH' ? e.value : e.value.replaceAll('"', r'\"').replaceAll(r'$', r'\$')}"',
      _end,
    ].join('\n');
    for (final f in _profiles) {
      var text = f.existsSync() ? f.readAsStringSync() : '';
      final start = text.indexOf(_begin);
      final end = text.indexOf(_end);
      if (start >= 0 && end > start) {
        text = text.replaceRange(start, end + _end.length, body);
      } else {
        text = '${text.trimRight()}\n\n$body\n';
      }
      f.writeAsStringSync(text);
    }
    envOverrides.addAll({
      for (final e in values.entries)
        if (e.key != 'PATH') e.key: e.value,
    });
    await applyLoginEnvironment(
      {
        for (final e in block.entries)
          if (e.key != 'PATH') e.key: e.value,
      },
      removed: [
        for (final e in values.entries)
          if (e.value == null) e.key,
      ],
    );
  }

  /// Makes [values] visible to apps started from the desktop, not only to
  /// terminals. Nothing here; macOS and Linux each have their own way.
  Future<void> applyLoginEnvironment(
    Map<String, String> values, {
    List<String> removed = const [],
  }) async {}

  @override
  Future<String?> createDirectoryLink(String link, String target) async {
    try {
      Link(link).createSync(target);
      return null;
    } on FileSystemException catch (e) {
      return e.message;
    }
  }

  @override
  Future<String?> createFileLink(
    String link,
    String target, {
    required bool hard,
  }) async {
    if (hard) {
      final r = await run('ln', [target, link]);
      return r.exitCode == 0 ? null : '${r.stderr}'.trim();
    }
    return await createDirectoryLink(link, target); // a symlink either way
  }

  @override
  Future<Set<String>> runningProcessNames() async {
    final r = await run('ps', ['-axco', 'comm']);
    return {
      for (final l in (r.stdout as String).split('\n').skip(1))
        if (l.trim().isNotEmpty) l.trim().toLowerCase(),
    };
  }

  /// Schedules with crontab (Linux without systemd, and the base case).
  @override
  Future<String?> applySchedule(
    AutomationSettings s, {
    required bool elevated,
  }) {
    final exe = Platform.resolvedExecutable.replaceAll(' ', r'\ ');
    final day = s.frequency == CleanFrequency.weekly ? '0' : '*';
    return writeCronEntries([
      if (s.autoClean) '0 ${s.hour} * * $day $exe --auto-clean',
      if (s.lowSpaceAlert) '0 * * * * $exe --check-space',
    ]);
  }

  static const _cronMarker = '# pruno';

  /// Replaces Pruno's crontab lines with [entries] and keeps the rest.
  Future<String?> writeCronEntries(List<String> entries) async {
    final current = await run('crontab', ['-l']);
    final kept = [
      for (final line
          in (current.exitCode == 0 ? current.stdout as String : '').split(
            '\n',
          ))
        if (line.trim().isNotEmpty && !line.contains(_cronMarker)) line,
    ];
    final hadOurs =
        current.exitCode == 0 &&
        (current.stdout as String).contains(_cronMarker);
    if (entries.isEmpty && !hadOurs) return null; // nothing to change
    final lines = [...kept, for (final e in entries) '$e $_cronMarker'];
    final proc = await Process.start('crontab', ['-']);
    proc.stdin.write('${lines.join('\n')}\n');
    await proc.stdin.close();
    final code = await proc.exitCode;
    return code == 0 ? null : 'crontab failed (exit $code)';
  }

  /// Takes out crontab lines an earlier version of Pruno added.
  Future<void> removeCronEntries() async {
    await writeCronEntries(const []);
  }

  @override
  Future<void> reveal(String path) async {
    await run(Platform.isMacOS ? 'open' : 'xdg-open', [
      if (FileSystemEntity.isDirectorySync(path)) path else p.dirname(path),
    ]);
  }
}
