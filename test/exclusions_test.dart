import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/data/cleanup/scanner.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';

class FakePlatform extends PosixPlatformService {
  FakePlatform(this.root);
  final String root;
  @override
  List<String> protectedPaths(List<DriveInfo> drives) => [root];
  @override
  List<String> systemRoots() => const [];
}

void main() {
  late Directory tmp;
  setUp(
    () => tmp = Directory(
      Directory.systemTemp
          .createTempSync('pruno_excl')
          .resolveSymbolicLinksSync(),
    ),
  );
  tearDown(() => tmp.deleteSync(recursive: true));

  File write(String rel) => File(p.join(tmp.path, rel))
    ..createSync(recursive: true)
    ..writeAsStringSync('data');

  test('deletes skip an excluded folder and keep its parents', () {
    final keep = write('cache/keep/important.txt');
    final gone = write('cache/junk/a.txt');
    final r = deleteContents(
      p.join(tmp.path, 'cache'),
      protectedPaths: const [],
      caseInsensitive: false,
      excludedPaths: [p.join(tmp.path, 'cache', 'keep')],
    );
    expect(keep.existsSync(), isTrue);
    expect(gone.existsSync(), isFalse);
    expect(r.failed, 0); // skipping an exclusion is not a failure
  });

  test(
    'excluded paths are never offered for trash or move, nor their parents',
    () {
      final platform = FakePlatform(tmp.path)
        ..userExclusions.add(p.join(tmp.path, 'Projects', 'client'));
      const drives = <DriveInfo>[];
      expect(
        platform.isUserDeletable(
          p.join(tmp.path, 'Projects', 'client', 'x.bin'),
          drives,
        ),
        isFalse,
      );
      expect(
        platform.isUserDeletable(p.join(tmp.path, 'Projects'), drives),
        isFalse,
      ); // contains it
      expect(
        platform.isUserDeletable(p.join(tmp.path, 'Projects', 'other'), drives),
        isTrue,
      );
    },
  );

  test(
    'the scanner leaves out excluded cache folders and build folders',
    () async {
      write('caches/npm/a.bin');
      write('caches/yarn/b.bin');
      write('work/app/package.json');
      write('work/app/node_modules/x.js');
      final platform = FakePlatform(tmp.path)
        ..userExclusions.addAll([
          p.join(tmp.path, 'caches', 'yarn'),
          p.join(tmp.path, 'work', 'app'),
        ]);
      final drive = DriveInfo(
        root: tmp.path,
        label: 'T',
        totalBytes: 1 << 30,
        freeBytes: 1 << 29,
        isSystem: false,
      );

      final results = await Scanner(platform).scan(
        rules: [
          CleanupRule(
            id: 'caches',
            name: 'caches',
            category: 'c',
            description: '',
            scope: RuleScope.system,
            type: RuleType.folderContents,
            paths: [
              p.join(tmp.path, 'caches', 'npm'),
              p.join(tmp.path, 'caches', 'yarn'),
            ],
          ),
          CleanupRule(
            id: 'artifacts',
            name: 'artifacts',
            category: 'c',
            description: '',
            scope: RuleScope.drive,
            type: RuleType.projectArtifacts,
            artifacts: const {
              'node_modules': ['package.json'],
            },
          ),
        ],
        allDrives: [drive],
        selectedRoots: {drive.root},
        elevated: false,
      );
      final paths = results
          .expand((r) => r.items)
          .map((i) => p.relative(i.path, from: tmp.path))
          .toList();
      expect(paths, [p.join('caches', 'npm')]);
    },
  );
}
