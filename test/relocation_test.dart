import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/data/relocation/copy_ops.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocator.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

/// Two fake "drives" (folders A and B) and an in-memory user environment.
class FakePlatform extends PosixPlatformService {
  FakePlatform(this.roots);
  final List<String> roots;
  final env = <String, String?>{};
  final running = <String>{};

  @override
  List<String> protectedPaths(List<DriveInfo> drives) => roots;

  @override
  List<String> systemRoots() => const [];

  @override
  Future<Map<String, String?>> getUserEnvironment(List<String> names) async => {
    for (final n in names) n: env[n],
  };

  @override
  Future<void> setUserEnvironment(Map<String, String?> values) async {
    values.forEach((k, v) => v == null ? env.remove(k) : env[k] = v);
    envOverrides.addAll(values);
  }

  @override
  Future<Set<String>> runningProcessNames() async => running;

  // Windows paths contain ':', so the fake uses the real separator there.
  @override
  String get pathListSeparator => Platform.isWindows ? ';' : ':';
}

void main() {
  late Directory tmp;
  late String driveA;
  late String driveB;
  late FakePlatform platform;
  late SettingsStore store;
  late Relocator relocator;
  late List<DriveInfo> drives;

  setUp(() {
    tmp = Directory(
      Directory.systemTemp
          .createTempSync('pruno_reloc')
          .resolveSymbolicLinksSync(),
    );
    driveA = p.join(tmp.path, 'A');
    driveB = p.join(tmp.path, 'B');
    Directory(driveA).createSync();
    Directory(driveB).createSync();
    drives = [
      DriveInfo(
        root: driveA,
        label: 'A',
        totalBytes: 100 << 30,
        freeBytes: 50 << 30,
        isSystem: true,
      ),
      DriveInfo(
        root: driveB,
        label: 'B',
        totalBytes: 100 << 30,
        freeBytes: 50 << 30,
        isSystem: false,
      ),
    ];
    platform = FakePlatform([driveA, driveB]);
    store = SettingsStore(directory: Directory(p.join(tmp.path, 'settings')));
    relocator = Relocator(platform, store);
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  File write(String path, String content) => File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  CacheLocationDef pubDef({RuleCommand? verify}) => CacheLocationDef(
    id: 'pub',
    name: 'pub cache',
    envVar: 'PRUNO_TEST_PUB_CACHE', // a name no CI machine sets
    defaultPath: p.join(driveA, 'home', '.pub-cache'),
    folderName: 'pub-cache',
    pathEntries: const ['bin'],
    processes: const ['dart'],
    verify: verify,
  );

  test('moves a cache, points the env var at it, and moves it back', () async {
    final cache = p.join(driveA, 'home', '.pub-cache');
    write(p.join(cache, 'hosted', 'pkg-1.0', 'lib.dart'), 'library pkg;');
    write(p.join(cache, 'bin', 'tool'), '#!/bin/sh');
    final sep = platform.pathListSeparator;
    platform.env['PATH'] = [
      '/usr/bin',
      p.join(cache, 'bin'),
      '/opt/x',
    ].join(sep);

    final target = p.join(driveB, 'Pruno');
    final status = (await relocator.cacheStatuses([pubDef()])).single;
    expect(status.isDefault, isTrue);

    final record = await relocator.moveCache(
      status,
      target,
      drives,
      onStep: (_) {},
    );
    final moved = p.join(target, 'caches', 'pub-cache');
    expect(
      File(p.join(moved, 'hosted', 'pkg-1.0', 'lib.dart')).readAsStringSync(),
      'library pkg;',
    );
    expect(Directory(cache).existsSync(), isFalse);
    expect(platform.env['PRUNO_TEST_PUB_CACHE'], moved);
    expect(
      platform.env['PATH'],
      ['/usr/bin', p.join(moved, 'bin'), '/opt/x'].join(sep),
    );
    expect(record.state, RelocationState.moved);
    expect((await store.relocations()).single.envBefore, {
      'PRUNO_TEST_PUB_CACHE': null,
    });

    // The status now shows Pruno's record.
    final after = (await relocator.cacheStatuses([pubDef()])).single;
    expect(after.currentPath, moved);
    expect(after.record?.id, record.id);

    await relocator.undo(record, drives, onStep: (_) {});
    expect(
      File(p.join(cache, 'hosted', 'pkg-1.0', 'lib.dart')).existsSync(),
      isTrue,
    );
    expect(Directory(moved).existsSync(), isFalse);
    expect(platform.env.containsKey('PRUNO_TEST_PUB_CACHE'), isFalse);
    expect(
      platform.env['PATH'],
      ['/usr/bin', p.join(cache, 'bin'), '/opt/x'].join(sep),
    );
    expect((await store.relocations()).single.state, RelocationState.restored);
  });

  test('refuses while the tool is running unless forced', () async {
    write(p.join(driveA, 'home', '.pub-cache', 'a.txt'), 'x');
    platform.running.add('dart');
    final status = (await relocator.cacheStatuses([pubDef()])).single;
    await expectLater(
      relocator.moveCache(
        status,
        p.join(driveB, 'Pruno'),
        drives,
        onStep: (_) {},
      ),
      throwsA(isA<ProgramsRunningException>()),
    );
    expect(platform.env, isEmpty);
    await relocator.moveCache(
      status,
      p.join(driveB, 'Pruno'),
      drives,
      force: true,
      onStep: (_) {},
    );
    expect(platform.env['PRUNO_TEST_PUB_CACHE'], isNotNull);
  });

  test(
    'a failing check rolls everything back and keeps the original',
    () async {
      final cache = p.join(driveA, 'home', '.pub-cache');
      write(p.join(cache, 'a.txt'), 'keep me');
      // A command that always fails, on any OS.
      final def = pubDef(
        verify: Platform.isWindows
            ? const RuleCommand('cmd', ['/c', 'exit', '1'])
            : const RuleCommand('false', []),
      );
      final status = (await relocator.cacheStatuses([def])).single;

      await expectLater(
        relocator.moveCache(
          status,
          p.join(driveB, 'Pruno'),
          drives,
          onStep: (_) {},
        ),
        throwsA(isA<RelocationException>()),
      );
      expect(File(p.join(cache, 'a.txt')).readAsStringSync(), 'keep me');
      expect(platform.env.containsKey('PRUNO_TEST_PUB_CACHE'), isFalse);
      expect(
        Directory(p.join(driveB, 'Pruno', 'caches', 'pub-cache')).existsSync(),
        isFalse,
      );
    },
  );

  test('moves a folder, leaves a working link, and moves it back', () async {
    final project = p.join(driveA, 'home', 'Projects', 'old-app');
    write(p.join(project, 'src', 'main.dart'), 'void main() {}');

    final record = await relocator.moveFolder(
      project,
      p.join(driveB, 'Pruno'),
      drives,
      onStep: (_) {},
    );
    // Named after the drive letter on Windows, after the mount folder elsewhere.
    final driveTag = Platform.isWindows
        ? driveA.substring(0, 1)
        : p.basename(driveA);
    expect(
      record.target,
      p.join(driveB, 'Pruno', 'moved', driveTag, 'home', 'Projects', 'old-app'),
    );
    expect(
      FileSystemEntity.typeSync(project, followLinks: false),
      FileSystemEntityType.link,
    );
    // The old path still works through the link.
    expect(
      File(p.join(project, 'src', 'main.dart')).readAsStringSync(),
      'void main() {}',
    );

    await relocator.undo(record, drives, onStep: (_) {});
    expect(
      FileSystemEntity.typeSync(project, followLinks: false),
      FileSystemEntityType.directory,
    );
    expect(File(p.join(project, 'src', 'main.dart')).existsSync(), isTrue);
    expect(Directory(record.target).existsSync(), isFalse);
  });

  test('refuses protected folders and moves onto the same drive', () async {
    await expectLater(
      relocator.moveFolder(
        driveA,
        p.join(driveB, 'Pruno'),
        drives,
        onStep: (_) {},
      ),
      throwsA(isA<RelocationException>()),
    );
    final folder = p.join(driveB, 'stuff');
    write(p.join(folder, 'x'), 'x');
    await expectLater(
      relocator.moveFolder(
        folder,
        p.join(driveB, 'Pruno'),
        drives,
        onStep: (_) {},
      ),
      throwsA(isA<RelocationException>()),
    );
  });

  test('verifyCopy catches a damaged copy', () {
    write(p.join(tmp.path, 'src', 'a.txt'), 'hello');
    write(p.join(tmp.path, 'src', 'b.txt'), 'world');
    copyTree(p.join(tmp.path, 'src'), p.join(tmp.path, 'dst'));
    expect(
      verifyCopy(p.join(tmp.path, 'src'), p.join(tmp.path, 'dst')).ok,
      isTrue,
    );
    File(p.join(tmp.path, 'dst', 'b.txt')).writeAsStringSync('w');
    File(p.join(tmp.path, 'dst', 'a.txt')).deleteSync();
    expect(
      verifyCopy(p.join(tmp.path, 'src'), p.join(tmp.path, 'dst')).problems,
      hasLength(2),
    );
  });
}
