import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/data/cleanup/cleaner.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/linux_platform_service.dart';
import 'package:pruno/src/data/platform/mac_platform_service.dart';
import 'package:pruno/src/data/platform/posix/system_info.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/data/relocation/relocation_repository.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

const _diskutilSsd = '''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
	<key>FilesystemName</key>
	<string>APFS</string>
	<key>FilesystemType</key>
	<string>apfs</string>
	<key>Internal</key>
	<true/>
	<key>RemovableMedia</key>
	<false/>
	<key>SMARTStatus</key>
	<string>Verified</string>
	<key>SolidState</key>
	<true/>
	<key>Stats</key>
	<dict>
		<key>SolidState</key>
		<false/>
	</dict>
	<key>VolumeName</key>
	<string>Macintosh HD</string>
	<key>TotalSize</key>
	<integer>494384795648</integer>
</dict>
</plist>
''';

const _lsblk = '''
{"blockdevices": [
  {"name": "nvme0n1", "mountpoints": [null], "fstype": null, "rota": false, "rm": false, "tran": "nvme", "label": null,
   "children": [
     {"name": "nvme0n1p2", "mountpoints": ["/"], "fstype": "ext4", "rota": false, "rm": false, "tran": null, "label": null}
   ]},
  {"name": "sda", "mountpoints": [null], "fstype": null, "rota": true, "rm": false, "tran": "sata", "label": null,
   "children": [
     {"name": "sda1", "mountpoints": ["/mnt/data"], "fstype": "ntfs3", "label": "Data"}
   ]},
  {"name": "sdb", "mountpoints": [null], "fstype": null, "rota": "1", "rm": "1", "tran": "usb", "label": null,
   "children": [
     {"name": "sdb1", "mountpoints": ["/media/me/STICK"], "fstype": "vfat", "label": "STICK"}
   ]}
]}
''';

/// Answers tool calls from a table instead of running them.
mixin _FakeTools on PosixPlatformService {
  final calls = <List<String>>[];
  final answers = <String, ProcessResult>{};

  @override
  Future<ProcessResult> run(String exe, List<String> args) async {
    calls.add([exe, ...args]);
    for (final e in answers.entries) {
      if ([exe, ...args].join(' ').startsWith(e.key)) return e.value;
    }
    return ProcessResult(0, 0, '', '');
  }
}

class _Mac extends MacPlatformService with _FakeTools {}

class _Linux extends LinuxPlatformService with _FakeTools {}

ProcessResult _ok(String out) => ProcessResult(0, 0, out, '');

void main() {
  group('drive details', () {
    test('diskutil: SSD, healthy, APFS, case-insensitive, nested keys '
        'ignored', () {
      final info = parsePlist(_diskutilSsd);
      expect(info['SolidState'], isTrue);
      expect(info['TotalSize'], 494384795648);
      final facts = factsFromDiskutil(info);
      expect(facts.mediaType, MediaType.ssd);
      expect(facts.health, DriveHealth.healthy);
      expect(facts.fileSystem, 'apfs');
      expect(facts.caseSensitive, isFalse);
      expect(facts.label, 'Macintosh HD');
    });

    test('diskutil: external hard disk and a case-sensitive volume', () {
      final hdd = factsFromDiskutil({
        'SolidState': false,
        'Internal': false,
        'Ejectable': false,
        'FilesystemName': 'APFS (Case-sensitive)',
        'SMARTStatus': 'Failing',
      });
      expect(hdd.mediaType, MediaType.hdd);
      expect(hdd.caseSensitive, isTrue);
      expect(hdd.health, DriveHealth.unhealthy);
      final stick = factsFromDiskutil({'RemovableMedia': true});
      expect(stick.mediaType, MediaType.removable);
    });

    test('lsblk: partitions inherit SSD/HDD and removable from the disk', () {
      final facts = parseLsblk(_lsblk);
      expect(facts['/']!.mediaType, MediaType.ssd);
      expect(facts['/']!.caseSensitive, isTrue);
      expect(facts['/mnt/data']!.mediaType, MediaType.hdd);
      expect(facts['/mnt/data']!.fileSystem, 'ntfs3');
      expect(facts['/mnt/data']!.caseSensitive, isFalse);
      expect(facts['/media/me/STICK']!.mediaType, MediaType.removable);
      expect(facts['/media/me/STICK']!.label, 'STICK');
    });

    test('smartctl and limited filesystems', () {
      expect(
        healthFromSmartctl('SMART overall-health self-assessment: PASSED'),
        DriveHealth.healthy,
      );
      expect(healthFromSmartctl('result: FAILED!'), DriveHealth.unhealthy);
      expect(healthFromSmartctl(''), DriveHealth.unknown);
      expect(isLimitedFileSystem('exfat'), isTrue);
      expect(isLimitedFileSystem('ntfs3'), isTrue);
      expect(isLimitedFileSystem('apfs'), isFalse);
      expect(isLimitedFileSystem(null), isFalse);
    });

    test(
      'macOS drive list gets SSD, health and file system per volume',
      () async {
        final mac = _Mac()
          ..answers['df'] = _ok(
            'Filesystem 1024-blocks Used Available Capacity Mounted on\n'
            '/dev/disk3s5 482797652 300000000 182797652 63% /\n'
            'devfs 200 200 0 100% /dev\n'
            '/dev/disk4s1 976762584 100 976762484 1% /Volumes/Backup Disk\n',
          )
          ..answers['diskutil info -plist /Volumes'] = _ok(
            '<plist><dict><key>SolidState</key><false/>'
            '<key>FilesystemType</key><string>exfat</string>'
            '<key>VolumeName</key><string>Backup Disk</string></dict></plist>',
          )
          ..answers['diskutil info -plist /'] = _ok(_diskutilSsd);
        final drives = await mac.listDrives();
        expect([for (final d in drives) d.root], ['/', '/Volumes/Backup Disk']);
        expect(drives[0].mediaType, MediaType.ssd);
        expect(drives[0].health, DriveHealth.healthy);
        expect(drives[1].mediaType, MediaType.hdd);
        expect(drives[1].fileSystem, 'exfat');
        expect(drives[1].label, 'Backup Disk');
        expect(mac.caseInsensitivePaths, isTrue);
      },
    );
  });

  group('Trash', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('pruno_trash'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('measures and empties the Trash folders of a drive', () async {
      final trash = Directory(p.join(tmp.path, 'Trash'))..createSync();
      File(p.join(trash.path, 'old.bin'))
          .writeAsBytesSync(List.filled(5000, 1));
      Directory(p.join(trash.path, 'folder')).createSync();
      File(p.join(trash.path, 'folder', 'x')).writeAsBytesSync([1, 2, 3]);
      final platform = _TrashAt([trash.path, p.join(tmp.path, 'missing')]);
      const drive = DriveInfo(
        root: '/',
        label: 'System',
        totalBytes: 1,
        freeBytes: 1,
        isSystem: true,
      );
      expect(await platform.recycleBinSize(drive), 5003);
      await platform.emptyRecycleBin(drive);
      expect(trash.existsSync(), isTrue, reason: 'the folder itself stays');
      expect(trash.listSync(), isEmpty);
      expect(await platform.recycleBinSize(drive), 0);
    });

    test('Trash folders follow each platform', () {
      const system = DriveInfo(
        root: '/',
        label: 'System',
        totalBytes: 1,
        freeBytes: 1,
        isSystem: true,
      );
      const usb = DriveInfo(
        root: '/Volumes/USB',
        label: 'USB',
        totalBytes: 1,
        freeBytes: 1,
        isSystem: false,
      );
      final mac = _Mac();
      expect(mac.trashDirs(system), [p.join(mac.home, '.Trash')]);
      expect(mac.trashDirs(usb), ['/Volumes/USB/.Trashes/${mac.uid}']);
      final linux = _Linux();
      expect(linux.trashDirs(usb), [
        '/Volumes/USB/.Trash-${linux.uid}',
        '/Volumes/USB/.Trash/${linux.uid}',
      ]);
      expect(linux.trashDirs(system).first, endsWith('Trash/files'));
    }, skip: Platform.isWindows ? 'POSIX paths' : null);
  });

  group('admin work', () {
    test('one prompt for all scripts, exit codes read back per script', () {
      final script = elevatedBatch(['rm -rf -- /a', 'apt-get clean']);
      expect(script, contains('( rm -rf -- /a )'));
      expect(script, contains('echo "__pruno_exit_1=\$?"'));
      expect(
        parseElevatedBatch('__pruno_exit_0=0\n__pruno_exit_1=100\n', 3),
        [0, 100, 1],
      );
    });

    test('macOS asks through the system password dialog', () async {
      final mac = _Mac()
        ..answers['osascript'] = _ok('__pruno_exit_0=0\n__pruno_exit_1=2\n');
      final codes = await mac.runElevated(["rm -rf -- '/x y'", 'true']);
      expect(codes, [0, 2]);
      final call = mac.calls.single;
      expect(call.take(2), ['osascript', '-e']);
      expect(call[2], startsWith('do shell script "'));
      expect(call[2], endsWith('with administrator privileges'));
      expect(call[2], contains("rm -rf -- '/x y'"));
    });

    test('a cancelled prompt runs nothing', () async {
      final mac = _Mac()
        ..answers['osascript'] = ProcessResult(0, 1, '', 'User canceled.');
      expect(await mac.runElevated(['true']), isNull);
    });

    test('shell quoting survives quotes in paths', () {
      expect(shellQuote("it's"), r"'it'\''s'");
    });

    test('admin deletes keep excluded, kept, protected and recent entries', () {
      final tmp = Directory.systemTemp.createTempSync('pruno_admin');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final dir = Directory(p.join(tmp.path, 'Caches'))..createSync();
      final old = DateTime.now().subtract(const Duration(days: 40));
      for (final name in ['a', 'keep', 'holder', 'fresh']) {
        Directory(p.join(dir.path, name)).createSync();
      }
      Directory(p.join(dir.path, 'holder', 'mine')).createSync();
      File(p.join(dir.path, 'old.log'))
        ..writeAsStringSync('x')
        ..setLastModifiedSync(old);
      for (final name in ['a', 'keep', 'holder']) {
        Process.runSync('touch', [
          '-t',
          '202001010000',
          p.join(dir.path, name),
        ]);
      }
      final targets = adminDeleteTargets(
        dir.path,
        protectedPaths: const [],
        caseInsensitive: false,
        cutoff: DateTime.now().subtract(const Duration(days: 30)),
        excludedPaths: [
          p.join(dir.path, 'keep'),
          p.join(dir.path, 'holder', 'mine'),
        ],
      );
      expect(targets.map(p.basename).toSet(), {'a', 'old.log'});
    }, skip: Platform.isWindows ? 'POSIX only' : null);

    test('the cleaner sends admin rules through one prompt and measures what '
        'was freed', () async {
      final tmp = Directory.systemTemp.createTempSync('pruno_admin_clean');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final logs = Directory(p.join(tmp.path, 'log'))..createSync();
      File(p.join(logs.path, 'a.log')).writeAsBytesSync(List.filled(4000, 1));
      final platform = _PromptPlatform();
      final rule = CleanupRule(
        id: 'system-logs',
        name: 'System logs',
        category: 'System junk',
        description: '',
        scope: RuleScope.system,
        type: RuleType.folderContents,
        requiresAdmin: true,
      );
      final command = CleanupRule(
        id: 'apt-cache',
        name: 'apt',
        category: 'System packages',
        description: '',
        scope: RuleScope.system,
        type: RuleType.command,
        command: const RuleCommand('apt-get', ['clean']),
        requiresAdmin: true,
      );
      final report = await Cleaner(platform).clean(
        results: [
          RuleResult(
            rule: rule,
            driveRoot: '/',
            items: [ScanItem(path: logs.path, sizeBytes: 4000)],
          ),
          RuleResult(
            rule: command,
            driveRoot: '/',
            items: [ScanItem(path: '/var/cache/apt', sizeBytes: 900)],
          ),
        ],
        drives: const [],
        dryRun: false,
      );
      expect(platform.prompts, 1);
      expect(platform.scripts.first, startsWith('rm -rf -- '));
      expect(platform.scripts.last, "'apt-get' 'clean'");
      expect(logs.listSync(), isEmpty);
      expect(report.outcomes.map((o) => o.freedBytes), [4000, 900]);
    }, skip: Platform.isWindows ? 'POSIX only' : null);
  });

  group('login environment and schedule', () {
    test('LaunchAgent property lists', () {
      final plist = launchAgentPlist(
        label: 'in.bleuphoenix.pruno.autoclean',
        arguments: [
          '/Applications/Pruno.app/Contents/MacOS/Pruno',
          '--auto-clean',
        ],
        calendar: {'Hour': 3, 'Minute': 0, 'Weekday': 0},
      );
      expect(
        plist,
        contains('<string>in.bleuphoenix.pruno.autoclean</string>'),
      );
      expect(plist, contains('<key>Hour</key><integer>3</integer>'));
      expect(plist, contains('<key>Weekday</key><integer>0</integer>'));
      expect(
        launchAgentPlist(label: 'x', arguments: ['a&b'], interval: 3600),
        allOf(contains('a&amp;b'), contains('<integer>3600</integer>')),
      );
    });

    test('systemd units and environment.d', () {
      expect(
        systemdService('/opt/pruno/pruno', '--auto-clean'),
        contains('ExecStart="/opt/pruno/pruno" --auto-clean'),
      );
      final timer = systemdTimer('Sun *-*-* 03:00:00');
      expect(timer, contains('OnCalendar=Sun *-*-* 03:00:00'));
      expect(timer, contains('Persistent=true'));
      expect(
        environmentDConf({'PUB_CACHE': '/mnt/data/pub'}),
        contains('PUB_CACHE=/mnt/data/pub'),
      );
    });

    test('Linux uses systemd timers when systemd runs the session', () async {
      final tmp = Directory.systemTemp.createTempSync('pruno_systemd');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final linux = _LinuxAt(tmp.path)
        ..answers['systemctl --user is-system-running'] = _ok('running\n');
      final error = await linux.applySchedule(
        const AutomationSettings(
          autoClean: true,
          frequency: CleanFrequency.daily,
          hour: 4,
        ),
        elevated: false,
      );
      expect(error, isNull);
      final units = Directory(p.join(tmp.path, 'systemd', 'user'));
      expect(
        File(p.join(units.path, 'pruno-autoclean.timer')).readAsStringSync(),
        contains('OnCalendar=*-*-* 04:00:00'),
      );
      expect(
        linux.calls,
        anyElement(
          equals([
            'systemctl',
            '--user',
            'enable',
            '--now',
            'pruno-autoclean.timer',
          ]),
        ),
      );
      expect(
        File(p.join(units.path, 'pruno-checkspace.timer')).existsSync(),
        isFalse,
      );
    }, skip: Platform.isWindows ? 'POSIX only' : null);
  });

  test('macOS and Linux refuse exFAT, FAT and NTFS move targets', () {
    DriveInfo drive(String fs) => DriveInfo(
      root: '/mnt/x',
      label: 'X',
      totalBytes: 100,
      freeBytes: 90,
      isSystem: false,
      fileSystem: fs,
    );
    expect(
      targetDriveProblem(drive('exfat'), posix: true),
      TargetDriveProblem.limitedFileSystem,
    );
    expect(targetDriveProblem(drive('ext4'), posix: true), isNull);
    expect(targetDriveProblem(drive('ntfs'), posix: false), isNull);
  });

  test('moved caches: variables and new PATH folders go into the shell '
      'profile block, and come back out', () async {
    final tmp = Directory.systemTemp.createTempSync('pruno_home');
    addTearDown(() => tmp.deleteSync(recursive: true));
    File(p.join(tmp.path, '.zshrc')).writeAsStringSync('alias ll="ls -l"\n');
    final platform = _HomeAt(tmp.path);
    final session = (await platform.getUserEnvironment(['PATH']))['PATH']!;
    await platform.setUserEnvironment({
      'PUB_CACHE': '/Volumes/Data/pub',
      'PATH': '/Volumes/Data/pub/bin:$session',
    });
    final zshrc = File(p.join(tmp.path, '.zshrc')).readAsStringSync();
    expect(zshrc, startsWith('alias ll="ls -l"'));
    expect(zshrc, contains('export PUB_CACHE="/Volumes/Data/pub"'));
    expect(zshrc, contains(r'export PATH="/Volumes/Data/pub/bin:$PATH"'));
    final read = await platform.getUserEnvironment(['PUB_CACHE', 'PATH']);
    expect(read['PUB_CACHE'], '/Volumes/Data/pub');
    expect(read['PATH']!.split(':').first, '/Volumes/Data/pub/bin');

    // Moving back: the folder leaves PATH and the variable is removed.
    await platform.setUserEnvironment({'PUB_CACHE': null, 'PATH': session});
    final after = File(p.join(tmp.path, '.profile')).readAsStringSync();
    expect(after, isNot(contains('PUB_CACHE')));
    expect(after, isNot(contains('export PATH')));
  }, skip: Platform.isWindows ? 'POSIX paths' : null);

  group('old Linux kernels', () {
    const dpkg =
        'linux-image-6.8.0-40-generic\tinstall ok installed\n'
        'linux-modules-6.8.0-40-generic\tinstall ok installed\n'
        'linux-modules-extra-6.8.0-40-generic\tinstall ok installed\n'
        'linux-headers-6.8.0-40\tinstall ok installed\n'
        'linux-headers-6.8.0-40-generic\tinstall ok installed\n'
        'linux-hwe-6.8-headers-6.8.0-40\tinstall ok installed\n'
        'linux-image-6.8.0-45-generic\tinstall ok installed\n'
        'linux-modules-6.8.0-45-generic\tinstall ok installed\n'
        'linux-headers-6.8.0-45\tinstall ok installed\n'
        'linux-image-6.8.0-51-generic\tinstall ok installed\n'
        'linux-modules-6.8.0-51-generic\tinstall ok installed\n'
        'linux-image-6.5.0-9-generic\tdeinstall ok config-files\n'
        'linux-image-generic\tinstall ok installed\n'
        'linux-firmware\tinstall ok installed\n';

    test('keeps the running and the newest kernel, lists the rest with '
        'their own packages only', () {
      final old = parseOldKernels(dpkg, '6.8.0-45-generic\n');
      expect(old.map((k) => k.version), ['6.8.0-40-generic']);
      expect(old.single.packages, [
        'linux-image-6.8.0-40-generic',
        'linux-modules-6.8.0-40-generic',
        'linux-modules-extra-6.8.0-40-generic',
        'linux-headers-6.8.0-40',
        'linux-headers-6.8.0-40-generic',
        'linux-hwe-6.8-headers-6.8.0-40',
      ]);
      expect(old.single.paths, contains('/boot/vmlinuz-6.8.0-40-generic'));
    });

    test('running the newest kernel lists every older one, oldest first', () {
      final old = parseOldKernels(dpkg, '6.8.0-51-generic');
      expect(old.map((k) => k.version), [
        '6.8.0-40-generic',
        '6.8.0-45-generic',
      ]);
      expect(parseOldKernels('', '6.8.0-51-generic'), isEmpty);
    });

    test('the cleaner removes ticked kernels with apt-get after one '
        'password prompt', () async {
      final platform = _PromptPlatform();
      final rule = CleanupRule(
        id: 'old-kernels',
        name: 'Old Linux kernels',
        category: 'System packages',
        description: '',
        scope: RuleScope.system,
        type: RuleType.oldKernels,
        requiresAdmin: true,
      );
      final report = await Cleaner(platform).clean(
        results: [
          RuleResult(
            rule: rule,
            driveRoot: '/',
            items: [
              ScanItem(
                path: '/lib/modules/6.8.0-40-generic',
                sizeBytes: 300,
                packages: const ['linux-image-6.8.0-40-generic'],
              ),
              ScanItem(
                path: '/lib/modules/6.8.0-45-generic',
                sizeBytes: 500,
                selected: false,
                packages: const ['linux-image-6.8.0-45-generic'],
              ),
            ],
          ),
        ],
        drives: const [],
        dryRun: false,
      );
      expect(platform.prompts, 1);
      expect(
        platform.scripts.single,
        "DEBIAN_FRONTEND=noninteractive apt-get purge -y -- "
        "'linux-image-6.8.0-40-generic'",
      );
      expect(report.outcomes.single.freedBytes, 300);
    });
  });
}

class _TrashAt extends PosixPlatformService {
  _TrashAt(this.dirs);
  final List<String> dirs;
  @override
  List<String> trashDirs(DriveInfo drive) => dirs;
}

class _PromptPlatform extends PosixPlatformService {
  int prompts = 0;
  List<String> scripts = [];

  @override
  bool get elevatesPerAction => true;

  @override
  Future<bool> isElevated() async => false;

  @override
  Future<List<int>?> runElevated(List<String> scripts) async {
    prompts++;
    this.scripts = scripts;
    for (final s in scripts) {
      if (s.startsWith('rm ')) await Process.run('sh', ['-c', s]);
    }
    return List.filled(scripts.length, 0);
  }
}

class _LinuxAt extends _Linux {
  _LinuxAt(this.config);
  final String config;
  @override
  String get configHome => config;
}

class _HomeAt extends PosixPlatformService {
  _HomeAt(this.dir);
  final String dir;
  @override
  String get home => dir;
}
