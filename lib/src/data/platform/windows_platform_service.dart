import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/data/links/link_models.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';
import 'package:win32/win32.dart';

class WindowsPlatformService extends PlatformService {
  Map<String, String> get _env => Platform.environment;

  @override
  String get rulesAsset => 'assets/rules/windows.json';

  @override
  bool get caseInsensitivePaths => true;

  String get systemDriveRoot => '${_env['SystemDrive'] ?? 'C:'}\\';

  @override
  Future<List<DriveInfo>> listDrives() {
    final drives = using((arena) {
      final result = <DriveInfo>[];
      final mask = GetLogicalDrives().value;
      final freeToCaller = arena<Uint64>();
      final total = arena<Uint64>();
      final totalFree = arena<Uint64>();
      for (var i = 0; i < 26; i++) {
        if (mask & (1 << i) == 0) continue;
        final root = '${String.fromCharCode(65 + i)}:\\';
        final rootW = arena.pcwstr(root);
        final type = GetDriveType(rootW);
        if (type != DRIVE_FIXED && type != DRIVE_REMOVABLE) continue;
        if (!GetDiskFreeSpaceEx(rootW, freeToCaller, total, totalFree).value) {
          continue; // e.g. an empty card reader
        }
        result.add(
          DriveInfo(
            root: root,
            label: root.substring(0, 2),
            totalBytes: total.value,
            freeBytes: freeToCaller.value,
            isSystem: root.toUpperCase() == systemDriveRoot.toUpperCase(),
            mediaType: type == DRIVE_REMOVABLE
                ? MediaType.removable
                : MediaType.unknown,
          ),
        );
      }
      return result;
    });
    return _enrich(drives);
  }

  /// Adds volume labels, SSD/HDD and health from Storage cmdlets. Best effort:
  /// any failure leaves the basic info in place.
  Future<List<DriveInfo>> _enrich(List<DriveInfo> drives) async {
    const script = r'''
$ErrorActionPreference = 'SilentlyContinue'
$pd = Get-PhysicalDisk
Get-Volume | Where-Object DriveLetter | ForEach-Object {
  $disk = Get-Partition -DriveLetter $_.DriveLetter | Get-Disk
  $phys = $pd | Where-Object DeviceId -eq ([string]$disk.Number)
  [pscustomobject]@{
    Letter = [string]$_.DriveLetter
    Label  = $_.FileSystemLabel
    FS     = $_.FileSystem
    Health = [string]$_.HealthStatus
    Media  = [string]$phys.MediaType
  }
} | ConvertTo-Json -Compress
''';
    try {
      final r = await Process.run(
        'powershell',
        ['-NoProfile', '-NonInteractive', '-Command', script],
      ).timeout(const Duration(seconds: 15));
      final out = (r.stdout as String).trim();
      if (r.exitCode != 0 || out.isEmpty) return drives;
      final decoded = jsonDecode(out);
      final list = decoded is List ? decoded : [decoded];
      final byLetter = {
        for (final v in list.cast<Map<String, dynamic>>())
          (v['Letter'] as String).toUpperCase(): v,
      };
      return [
        for (final d in drives)
          if (byLetter[d.root[0].toUpperCase()] case final v?)
            d.copyWith(
              label: (v['Label'] as String?)?.isNotEmpty == true
                  ? '${d.root.substring(0, 2)} ${v['Label']}'
                  : null,
              fileSystem: v['FS'] as String?,
              mediaType: d.mediaType == MediaType.removable
                  ? null
                  : switch (v['Media']) {
                      'SSD' => MediaType.ssd,
                      'HDD' => MediaType.hdd,
                      _ => null,
                    },
              health: switch (v['Health']) {
                'Healthy' => DriveHealth.healthy,
                'Warning' => DriveHealth.warning,
                'Unhealthy' => DriveHealth.unhealthy,
                _ => null,
              },
            )
          else
            d,
      ];
    } catch (_) {
      return drives;
    }
  }

  @override
  List<String> protectedPaths(List<DriveInfo> drives) {
    final env = _env;
    final profile = env['USERPROFILE'];
    return [
      for (final d in drives) d.root,
      systemDriveRoot,
      ?env['SystemRoot'],
      if (env['SystemRoot'] case final sr?) p.join(sr, 'System32'),
      ?env['ProgramFiles'],
      ?env['ProgramFiles(x86)'],
      ?env['ProgramData'],
      ?env['APPDATA'],
      ?env['LOCALAPPDATA'],
      ?profile,
      if (profile != null)
        for (final f in [
          'Desktop',
          'Documents',
          'Downloads',
          'Pictures',
          'Music',
          'Videos',
        ])
          p.join(profile, f),
    ];
  }

  @override
  List<String> walkRoots(DriveInfo drive) => [drive.root];

  @override
  Set<String> get walkExcludes => {
    'Windows',
    'Program Files',
    'Program Files (x86)',
    'ProgramData',
    'System Volume Information',
    'Recovery',
    'PerfLogs',
    'MSOCache',
    'AppData',
    'OneDriveTemp',
  };

  @override
  String? expandVariables(String input) {
    var missing = false;
    final overrides = {
      for (final e in envOverrides.entries) e.key.toUpperCase(): e.value,
    };
    final out = input.replaceAllMapped(RegExp('%([^%]+)%'), (m) {
      final name = m[1]!;
      // Platform.environment is case-insensitive on Windows.
      final v = overrides.containsKey(name.toUpperCase())
          ? overrides[name.toUpperCase()]
          : _env[name];
      if (v == null || v.isEmpty) missing = true;
      return v ?? '';
    });
    return missing ? null : out;
  }

  @override
  Future<bool> isElevated() async {
    try {
      // S-1-16-12288 = High Mandatory Level, present only in elevated tokens.
      final r = await Process.run('whoami', ['/groups']);
      return (r.stdout as String).contains('S-1-16-12288');
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> relaunchElevated() async {
    final exe = Platform.resolvedExecutable.replaceAll("'", "''");
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      "Start-Process -FilePath '$exe' -Verb RunAs",
    ]);
    // Non-zero when the user cancels the UAC prompt.
    if (r.exitCode != 0) return false;
    exit(0);
  }

  @override
  Future<bool> toolExists(String tool) async {
    try {
      return (await Process.run('where', [tool])).exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<int?> recycleBinSize(DriveInfo drive) async {
    try {
      final int size = using((arena) {
        final info = arena<SHQUERYRBINFO>();
        info.ref.cbSize = sizeOf<SHQUERYRBINFO>();
        SHQueryRecycleBin(arena.pcwstr(drive.root), info);
        return info.ref.i64Size;
      });
      return size;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> emptyRecycleBin(DriveInfo drive) async {
    try {
      using(
        (arena) => SHEmptyRecycleBin(
          null,
          arena.pcwstr(drive.root),
          SHERB_NOCONFIRMATION | SHERB_NOPROGRESSUI | SHERB_NOSOUND,
        ),
      );
    } on WindowsException {
      // Already empty: Windows reports this as an error.
    }
  }

  @override
  List<String> systemRoots() => [
    ?_env['SystemRoot'],
    ?_env['ProgramFiles'],
    ?_env['ProgramFiles(x86)'],
    ?_env['ProgramData'],
    for (final name in [
      r'$Recycle.Bin',
      'System Volume Information',
      'Recovery',
    ])
      p.join(systemDriveRoot, name),
    p.join(systemDriveRoot, 'pagefile.sys'),
    p.join(systemDriveRoot, 'hiberfil.sys'),
    p.join(systemDriveRoot, 'swapfile.sys'),
  ];

  @override
  Future<Map<String, String>> moveToTrash(List<String> paths) async {
    if (paths.isEmpty) return {};
    // Paths go through a temp file, so no length limit or quoting issues.
    final dir = await Directory.systemTemp.createTemp('pruno_trash');
    try {
      final list = File(p.join(dir.path, 'paths.txt'));
      await list.writeAsString(paths.join('\n'));
      final listPath = list.path.replaceAll("'", "''");
      final script =
          '''
Add-Type -AssemblyName Microsoft.VisualBasic
\$fs = [Microsoft.VisualBasic.FileIO.FileSystem]
foreach (\$path in [IO.File]::ReadAllLines('$listPath', [Text.Encoding]::UTF8)) {
  if (-not \$path) { continue }
  try {
    if ([IO.Directory]::Exists(\$path)) {
      \$fs::DeleteDirectory(\$path, 'OnlyErrorDialogs', 'SendToRecycleBin')
    } else {
      \$fs::DeleteFile(\$path, 'OnlyErrorDialogs', 'SendToRecycleBin')
    }
  } catch {
    Write-Output ("ERR|" + \$path + "|" + \$_.Exception.Message)
  }
}
''';
      final r = await Process.run('powershell', [
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        script,
      ]);
      final failures = <String, String>{};
      for (final line in (r.stdout as String).split('\n')) {
        final parts = line.trim().split('|');
        if (parts.length >= 3 && parts[0] == 'ERR') {
          failures[parts[1]] = parts.sublist(2).join('|');
        }
      }
      if (r.exitCode != 0 && failures.isEmpty) {
        for (final path in paths) {
          if (FileSystemEntity.typeSync(path) !=
              FileSystemEntityType.notFound) {
            failures[path] = (r.stderr as String).trim();
          }
        }
      }
      return failures;
    } finally {
      await dir.delete(recursive: true);
    }
  }

  static final _validName = RegExp(r'^[A-Za-z_][A-Za-z0-9_()]*$');

  Future<String> _powershell(String script) async {
    final r = await Process.run(
      'powershell',
      [
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        '[Console]::OutputEncoding = [Text.Encoding]::UTF8\n$script',
      ],
      stdoutEncoding: utf8,
    );
    if (r.exitCode != 0) {
      throw ProcessException(
        'powershell',
        const [],
        (r.stderr as String).trim(),
        r.exitCode,
      );
    }
    return (r.stdout as String).trim();
  }

  @override
  String get pathListSeparator => ';';

  @override
  String get pathVariable => 'Path';

  @override
  Future<Map<String, String?>> getUserEnvironment(List<String> names) async {
    for (final n in names) {
      if (!_validName.hasMatch(n)) throw ArgumentError('Bad variable name: $n');
    }
    final list = names.map((n) => "'$n'").join(',');
    final out = await _powershell('''
\$k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment')
\$o = @{}
foreach (\$n in @($list)) { \$o[\$n] = \$k.GetValue(\$n, \$null, 'DoNotExpandEnvironmentNames') }
\$o | ConvertTo-Json -Compress
''');
    final data = out.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(out) as Map<String, dynamic>;
    return {for (final n in names) n: data[n] as String?};
  }

  @override
  Future<void> setUserEnvironment(Map<String, String?> values) async {
    for (final n in values.keys) {
      if (!_validName.hasMatch(n)) throw ArgumentError('Bad variable name: $n');
    }
    // Values travel in a temp JSON file: no quoting or length problems.
    final dir = await Directory.systemTemp.createTemp('pruno_env');
    try {
      final f = File(p.join(dir.path, 'env.json'));
      await f.writeAsString(jsonEncode(values));
      final path = f.path.replaceAll("'", "''");
      await _powershell('''
\$m = Get-Content -Raw -Encoding UTF8 -LiteralPath '$path' | ConvertFrom-Json
\$k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', \$true)
foreach (\$p in \$m.PSObject.Properties) {
  if (\$null -eq \$p.Value) { \$k.DeleteValue(\$p.Name, \$false) }
  else {
    \$kind = if (\$p.Name -eq 'Path' -or ([string]\$p.Value).Contains('%')) { 'ExpandString' } else { 'String' }
    \$k.SetValue(\$p.Name, [string]\$p.Value, \$kind)
  }
}
''');
    } finally {
      await dir.delete(recursive: true);
    }
    envOverrides.addAll(values);
    _broadcastEnvironmentChange();
  }

  /// Tells Explorer and other running programs to reload the environment,
  /// so new terminals and IDEs started from them see the change.
  void _broadcastEnvironmentChange() {
    using((arena) {
      SendMessageTimeout(
        HWND_BROADCAST,
        WM_SETTINGCHANGE,
        const WPARAM(0),
        LPARAM(arena.pcwstr('Environment').address),
        SMTO_ABORTIFHUNG,
        5000,
        null,
      );
    });
  }

  @override
  Future<String?> createDirectoryLink(String link, String target) async {
    final r = await Process.run('cmd.exe', [
      '/c',
      'mklink',
      '/J',
      link,
      target,
    ]);
    return r.exitCode == 0 ? null : '${r.stdout}${r.stderr}'.trim();
  }

  @override
  Future<String?> createFileLink(
    String link,
    String target, {
    required bool hard,
  }) async {
    if (hard) {
      final r = await Process.run('cmd.exe', [
        '/c',
        'mklink',
        '/H',
        link,
        target,
      ]);
      return r.exitCode == 0 ? null : '${r.stdout}${r.stderr}'.trim();
    }
    final result = using(
      (arena) => CreateSymbolicLink(
        arena.pcwstr(link),
        arena.pcwstr(target),
        SYMBOLIC_LINK_FLAG_ALLOW_UNPRIVILEGED_CREATE,
      ),
    );
    if (result.value) return null;
    if (result.error == ERROR_PRIVILEGE_NOT_HELD) {
      throw FileLinkNotAllowedException();
    }
    return 'Windows error ${result.error}';
  }

  @override
  Future<Set<String>> runningProcessNames() async {
    final r = await Process.run('tasklist.exe', ['/fo', 'csv', '/nh']);
    return {
      for (final line in (r.stdout as String).split('\n'))
        if (line.startsWith('"'))
          line.substring(1, line.indexOf('"', 1)).toLowerCase(),
    };
  }

  static const _taskFolder = r'\Pruno';

  Future<String?> _schtasks(List<String> args) async {
    final r = await Process.run('schtasks.exe', args);
    return r.exitCode == 0 ? null : '${r.stdout}${r.stderr}'.trim();
  }

  @override
  Future<String?> applySchedule(
    AutomationSettings s, {
    required bool elevated,
  }) async {
    final exe = Platform.resolvedExecutable;
    const clean = '$_taskFolder\\Auto clean';
    const check = '$_taskFolder\\Low space check';
    final errors = <String>[];

    // Removing a task that does not exist fails harmlessly.
    await _schtasks(['/Delete', '/TN', clean, '/F']);
    await _schtasks(['/Delete', '/TN', check, '/F']);

    if (s.autoClean) {
      final err = await _schtasks([
        '/Create', '/TN', clean,
        '/TR', '"$exe" --auto-clean',
        if (s.frequency == CleanFrequency.weekly) ...[
          '/SC',
          'WEEKLY',
          '/D',
          'SUN',
        ] else ...[
          '/SC',
          'DAILY',
        ],
        '/ST', '${s.hour.toString().padLeft(2, '0')}:00',
        // With admin rights the task can also clean Windows temp files and
        // update downloads.
        if (elevated) ...['/RL', 'HIGHEST'],
        '/F',
      ]);
      if (err != null) errors.add('Scheduled cleanup: $err');
    }
    if (s.lowSpaceAlert) {
      final err = await _schtasks([
        '/Create',
        '/TN',
        check,
        '/TR',
        '"$exe" --check-space',
        '/SC',
        'HOURLY',
        '/F',
      ]);
      if (err != null) errors.add('Low space check: $err');
    }
    return errors.isEmpty ? null : errors.join('\n');
  }

  @override
  Future<List<WslDistro>> listWslDistros() async {
    try {
      final out = await _powershell(r'''
$items = Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss' -ErrorAction SilentlyContinue |
  ForEach-Object { [pscustomobject]@{ Name = $_.GetValue('DistributionName'); BasePath = $_.GetValue('BasePath') } } |
  Where-Object Name
@($items) | ConvertTo-Json -Compress
''');
      if (out.isEmpty) return const [];
      final decoded = jsonDecode(out);
      final list = decoded is List ? decoded : [decoded];
      return [
        for (final d in list.cast<Map<String, dynamic>>())
          () {
            final base = (d['BasePath'] as String? ?? '').replaceFirst(
              r'\\?\',
              '',
            );
            final disk = File(p.join(base, 'ext4.vhdx'));
            return WslDistro(
              name: d['Name'] as String,
              basePath: base,
              diskBytes: disk.existsSync() ? disk.lengthSync() : 0,
            );
          }(),
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<String?> moveWslDistro(String name, String targetDir) async {
    await Directory(targetDir).create(recursive: true);
    await Process.run('wsl.exe', ['--shutdown']);
    // Needs WSL 2.3 or newer ("wsl --update" to get it).
    final r = await Process.run('wsl.exe', [
      '--manage',
      name,
      '--move',
      targetDir,
    ]);
    if (r.exitCode == 0) return null;
    // wsl.exe prints UTF-16; drop the NULs so the message is readable.
    final msg = '${r.stdout}${r.stderr}'.replaceAll('\u0000', '').trim();
    return msg.isEmpty
        ? 'wsl --manage --move failed (exit ${r.exitCode}). Run "wsl --update" and try again.'
        : msg;
  }

  @override
  Future<String?> prepareVirtualDiskCompaction() async {
    final r = await Process.run('wsl.exe', ['--shutdown']);
    if (r.exitCode != 0) {
      return 'wsl --shutdown failed: ${(r.stderr as String).trim()}';
    }
    // Give the Hyper-V host a moment to release the disk files.
    await Future<void>.delayed(const Duration(seconds: 8));
    return null;
  }

  @override
  Future<String?> compactVirtualDisk(String path) async {
    final dir = await Directory.systemTemp.createTemp('pruno_vhd');
    try {
      final script = File(p.join(dir.path, 'compact.txt'));
      await script.writeAsString(
        [
          'select vdisk file="$path"',
          'attach vdisk readonly',
          'compact vdisk',
          'detach vdisk',
        ].join('\r\n'),
      );
      final r = await Process.run('diskpart.exe', ['/s', script.path]);
      if (r.exitCode != 0) {
        return 'diskpart failed: ${(r.stdout as String).trim()}';
      }
      return null;
    } finally {
      await dir.delete(recursive: true);
    }
  }

  @override
  Future<void> reveal(String path) async {
    final isDir = FileSystemEntity.isDirectorySync(path);
    await Process.run('explorer.exe', isDir ? [path] : ['/select,', path]);
  }
}
