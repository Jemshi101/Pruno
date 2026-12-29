import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/presentation/widgets/treemap_layout.dart';

void main() {
  late Directory tmp;
  setUp(
    () => tmp = Directory(
      Directory.systemTemp
          .createTempSync('pruno_explore')
          .resolveSymbolicLinksSync(),
    ),
  );
  tearDown(() => tmp.deleteSync(recursive: true));

  File write(String rel, int bytes, {int fill = 1}) =>
      File(p.join(tmp.path, rel))
        ..createSync(recursive: true)
        ..writeAsBytesSync(List.filled(bytes, fill));

  group('squarify', () {
    test('tiles fill the bounds proportionally without overlapping', () {
      const bounds = Rect.fromLTWH(0, 0, 400, 300);
      final values = <double>[50, 25, 12, 8, 3, 1, 1];
      final rects = squarify(values, bounds);
      final total = values.fold(0.0, (s, v) => s + v);

      var area = 0.0;
      for (var i = 0; i < rects.length; i++) {
        final r = rects[i];
        expect(r.left, greaterThanOrEqualTo(-0.001));
        expect(r.top, greaterThanOrEqualTo(-0.001));
        expect(r.right, lessThanOrEqualTo(400.001));
        expect(r.bottom, lessThanOrEqualTo(300.001));
        expect(r.width * r.height, closeTo(values[i] / total * 120000, 0.5));
        area += r.width * r.height;
        for (var j = i + 1; j < rects.length; j++) {
          final overlap = r.intersect(rects[j]);
          expect(
            overlap.width <= 0.001 || overlap.height <= 0.001,
            isTrue,
            reason: '$i overlaps $j',
          );
        }
      }
      expect(area, closeTo(120000, 1));
    });

    test('handles zero and empty input', () {
      expect(squarify([], const Rect.fromLTWH(0, 0, 10, 10)), isEmpty);
      expect(
        squarify([0, 0], const Rect.fromLTWH(0, 0, 10, 10)),
        everyElement(Rect.zero),
      );
    });
  });

  test('analyzeSpace sizes folders, folds small items and lists big files', () {
    write('big/video.mp4', 12 * 1024 * 1024);
    write('big/small.txt', 100);
    write('other/a.bin', 2 * 1024 * 1024);
    for (var i = 0; i < 5; i++) {
      write('other/tiny$i.txt', 10);
    }

    final report = analyzeSpace(tmp.path);
    final root = report.root;
    expect(root.size, 12 * 1024 * 1024 + 100 + 2 * 1024 * 1024 + 50);
    expect(root.children.first.name, 'big');
    final other = root.children.firstWhere((c) => c.name == 'other');
    expect(other.children.first.name, 'a.bin');
    expect(other.children.last.isOther, isTrue);
    expect(other.children.last.size, 50);
    expect(report.largestFiles.map((f) => p.basename(f.path)), ['video.mp4']);
  });

  test('findDuplicates groups identical files only', () {
    const size = 2 * 1024 * 1024;
    write('a/photo.jpg', size, fill: 7);
    write('b/photo copy.jpg', size, fill: 7);
    write('c/same-size-different.jpg', size, fill: 8);
    write('d/small.txt', 10, fill: 7);

    final groups = findDuplicates(
      roots: [tmp.path],
      excludeNames: const {},
      caseInsensitive: false,
    );
    expect(groups, hasLength(1));
    expect(groups.single.files.map((f) => p.basename(f.path)).toSet(), {
      'photo.jpg',
      'photo copy.jpg',
    });
    expect(groups.single.wastedBytes, size);
  });

  test('findDuplicates tells apart files that differ only in the middle', () {
    const size = 1024 * 1024;
    write('x/one.bin', size);
    final bytes = List.filled(size, 1)..[size ~/ 2] = 9;
    File(p.join(tmp.path, 'x', 'two.bin')).writeAsBytesSync(bytes);
    expect(
      findDuplicates(
        roots: [tmp.path],
        excludeNames: const {},
        caseInsensitive: false,
        minSize: 1,
      ),
      isEmpty,
    );
  });

  test(
    'user deletes never touch system folders or protected paths',
    skip: Platform.isWindows ? 'POSIX paths' : null,
    () {
      final platform = PosixPlatformService();
      const drives = [
        DriveInfo(
          root: '/',
          label: '/',
          totalBytes: 1,
          freeBytes: 1,
          isSystem: true,
        ),
      ];
      final home = Platform.environment['HOME']!;
      expect(platform.isUserDeletable('/usr/bin/ls', drives), isFalse);
      expect(platform.isUserDeletable('/', drives), isFalse);
      expect(platform.isUserDeletable(home, drives), isFalse);
      expect(
        platform.isUserDeletable(p.join(home, 'Downloads'), drives),
        isFalse,
      );
      expect(
        platform.isUserDeletable(p.join(home, 'Downloads', 'big.iso'), drives),
        isTrue,
      );
    },
  );

  test('a report without some paths shrinks every folder above them and '
      'keeps the rest as it was', () {
    FolderNode file(String path, int size) => FolderNode(
      path: path,
      name: p.basename(path),
      size: size,
      isDir: false,
    );
    final sdk = FolderNode(
      path: '/r/app/sdk',
      name: 'sdk',
      size: 300,
      isDir: true,
      children: [file('/r/app/sdk/a.bin', 300)],
    );
    final app = FolderNode(
      path: '/r/app',
      name: 'app',
      size: 350,
      isDir: true,
      children: [sdk, file('/r/app/main.dart', 50)],
    );
    final other = FolderNode(
      path: '/r/docs',
      name: 'docs',
      size: 200,
      isDir: true,
      children: [file('/r/docs/x.pdf', 200)],
    );
    final report = SpaceReport(
      FolderNode(
        path: '/r',
        name: 'r',
        size: 550,
        isDir: true,
        children: [app, other],
      ),
      [
        FileEntry('/r/app/sdk/a.bin', 300, DateTime(2020)),
        FileEntry('/r/docs/x.pdf', 200, DateTime(2020)),
      ],
      0,
    );

    final after = report.without({'/r/app/sdk'});
    expect(after.root.size, 250);
    // Re-sorted: docs (200) is now bigger than app (50).
    expect(after.root.children.map((c) => c.name), ['docs', 'app']);
    final newApp = after.root.children.last;
    expect(newApp.size, 50);
    expect(newApp.children.map((c) => c.name), ['main.dart']);
    expect(identical(after.root.children.first, other), isTrue);
    expect(after.largestFiles.map((f) => f.path), ['/r/docs/x.pdf']);

    // Case is ignored when asked (Windows).
    expect(
      report.without({'/R/APP/SDK'}, caseInsensitive: true).root.size,
      250,
    );
    expect(report.without({'/R/APP/SDK'}).root.size, 550);
  });
}
