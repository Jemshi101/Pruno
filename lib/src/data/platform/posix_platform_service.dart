import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

/// macOS and Linux. Kept small for now; the Windows build is the priority.
class PosixPlatformService extends PlatformService {
  String get _home => Platform.environment['HOME'] ?? '/';

  @override
  String get rulesAsset =>
      Platform.isMacOS ? 'assets/rules/macos.json' : 'assets/rules/linux.json';

  @override
  bool get caseInsensitivePaths => Platform.isMacOS;

  bool _isInterestingMount(String mount) {
    if (mount == '/') return true;
    if (Platform.isMacOS) return mount.startsWith('/Volumes/');
    return mount == '/home' ||
        ['/mnt/', '/media/', '/run/media/'].any(mount.startsWith);
  }

  @override
  Future<List<DriveInfo>> listDrives() async {
    final r = await Process.run('df', ['-kP']);
    if (r.exitCode != 0) return [];
    final drives = <DriveInfo>[];
    for (final line in (r.stdout as String).split('\n').skip(1)) {
      final cols = line.trim().split(RegExp(r'\s+'));
      if (cols.length < 6 || !cols[0].startsWith('/dev/')) continue;
      final mount = cols.sublist(5).join(' ');
      if (!_isInterestingMount(mount)) continue;
      final total = int.tryParse(cols[1]) ?? 0;
      final avail = int.tryParse(cols[3]) ?? 0;
      drives.add(
        DriveInfo(
          root: mount,
          label: mount == '/' ? 'System (/)' : p.basename(mount),
          totalBytes: total * 1024,
          freeBytes: avail * 1024,
          isSystem: mount == '/',
        ),
      );
    }
    return drives;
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
    final r = await Process.run('id', ['-u']);
    return (r.stdout as String).trim() == '0';
  }

  @override
  Future<bool> relaunchElevated() async => false;

  @override
  Future<bool> toolExists(String tool) async =>
      (await Process.run('which', [tool])).exitCode == 0;

  // Trash is handled by folderContents rules on these platforms.
  @override
  Future<int?> recycleBinSize(DriveInfo drive) async => null;

  @override
  Future<void> emptyRecycleBin(DriveInfo drive) async {}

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
            ? await Process.run('/usr/bin/trash', [path])
            : await Process.run('osascript', [
                '-e',
                'tell application "Finder" to delete POSIX file "${path.replaceAll('"', r'\"')}"',
              ]);
      } else {
        r = await Process.run('gio', ['trash', path]);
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

  @override
  Future<Map<String, String?>> getUserEnvironment(List<String> names) async {
    final block = _readBlock();
    return {for (final n in names) n: block[n]};
  }

  @override
  Future<void> setUserEnvironment(Map<String, String?> values) async {
    // PATH is not rewritten on these platforms; tool bin folders are
    // re-added by the tools' own installers.
    final block = {..._readBlock()};
    values.forEach((k, v) {
      if (k == 'PATH') return;
      v == null ? block.remove(k) : block[k] = v;
    });
    final body = [
      _begin,
      for (final e in block.entries)
        'export ${e.key}="${e.value.replaceAll('"', r'\"')}"',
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
    envOverrides.addAll(values);
  }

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
      final r = await Process.run('ln', [target, link]);
      return r.exitCode == 0 ? null : '${r.stderr}'.trim();
    }
    return await createDirectoryLink(link, target); // a symlink either way
  }

  @override
  Future<Set<String>> runningProcessNames() async {
    final r = await Process.run('ps', ['-axco', 'comm']);
    return {
      for (final l in (r.stdout as String).split('\n').skip(1))
        if (l.trim().isNotEmpty) l.trim().toLowerCase(),
    };
  }

  @override
  Future<String?> applySchedule(
    AutomationSettings s, {
    required bool elevated,
  }) async {
    const marker = '# pruno';
    final current = await Process.run('crontab', ['-l']);
    final kept = [
      for (final line
          in (current.exitCode == 0 ? current.stdout as String : '').split(
            '\n',
          ))
        if (line.trim().isNotEmpty && !line.contains(marker)) line,
    ];
    final exe = Platform.resolvedExecutable.replaceAll(' ', r'\ ');
    final day = s.frequency == CleanFrequency.weekly ? '0' : '*';
    final lines = [
      ...kept,
      if (s.autoClean) '0 ${s.hour} * * $day $exe --auto-clean $marker',
      if (s.lowSpaceAlert) '0 * * * * $exe --check-space $marker',
    ];
    final p = await Process.start('crontab', ['-']);
    p.stdin.write('${lines.join('\n')}\n');
    await p.stdin.close();
    final code = await p.exitCode;
    return code == 0 ? null : 'crontab failed (exit $code)';
  }

  @override
  Future<void> reveal(String path) async {
    await Process.run(Platform.isMacOS ? 'open' : 'xdg-open', [
      if (FileSystemEntity.isDirectorySync(path)) path else p.dirname(path),
    ]);
  }
}
