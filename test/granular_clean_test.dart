import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/bloc/clean_up/keep_selection.dart';
import 'package:pruno/src/data/cleanup/cleaner.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';

class _Platform extends PosixPlatformService {
  _Platform(this.root);
  final String root;
  @override
  List<String> protectedPaths(List<DriveInfo> drives) => [root];
}

FolderEntry _dir(String path, int bytes) =>
    FolderEntry(path: path, isDir: true, bytes: bytes, files: 1);

void main() {
  group('KeepSelection', () {
    late ScanItem item;
    late Map<String, List<FolderEntry>> entries;

    setUp(() {
      item = ScanItem(path: '/c', sizeBytes: 100);
      entries = {
        '/c': [_dir('/c/a', 60), _dir('/c/b', 30), _dir('/c/x', 10)],
        '/c/a': [_dir('/c/a/1', 40), _dir('/c/a/2', 20)],
      };
    });

    test('unticking a folder keeps it and everything in it', () {
      final keep = KeepSelection(item, entries)..set('/c/a', 60, value: false);
      expect(item.kept, {'/c/a': 60});
      expect(keep.stateOf('/c/a'), isFalse);
      expect(keep.stateOf('/c/a/1'), isFalse);
      expect(keep.stateOf('/c'), isNull); // partly kept
      expect(keep.stateOf('/c/b'), isTrue);
      expect(item.selectedBytes, 40);
      expect(keep.selectedBytesOf('/c', 100), 40);
    });

    test('ticking one entry inside a kept folder keeps its siblings', () {
      final keep = KeepSelection(item, entries)
        ..set('/c/a', 60, value: false)
        ..set('/c/a/2', 20, value: true);
      expect(item.kept, {'/c/a/1': 40});
      expect(keep.stateOf('/c/a'), isNull);
      expect(keep.stateOf('/c/a/2'), isTrue);
      expect(keep.selectedBytesOf('/c/a', 60), 20);
    });

    test('ticking a partly kept folder selects all of it again', () {
      final keep = KeepSelection(item, entries)
        ..set('/c/a/1', 40, value: false)
        ..set('/c/a', 60, value: true);
      expect(item.kept, isEmpty);
      expect(keep.stateOf('/c'), isTrue);
    });

    test('ticking an entry of an unticked item keeps the rest', () {
      final keep = KeepSelection(item, entries)
        ..set('/c', 100, value: false)
        ..set('/c/b', 30, value: true);
      expect(item.selected, isTrue);
      expect(item.kept, {'/c/a': 60, '/c/x': 10});
      expect(item.selectedBytes, 30);
      expect(keep.stateOf('/c/x'), isFalse);
    });

    test('deleting forgets what was kept inside and shrinks the item', () {
      KeepSelection(item, entries)
        ..set('/c/a/1', 40, value: false)
        ..deleted('/c/a', 20);
      expect(item.kept, isEmpty);
      expect(item.sizeBytes, 80);
    });
  });

  group('on disk', () {
    late String tmp;
    late String cache;

    File write(String rel, int bytes, DateTime modified) =>
        File(p.join(cache, rel))
          ..createSync(recursive: true)
          ..writeAsBytesSync(List.filled(bytes, 1))
          ..setLastModifiedSync(modified);

    setUp(() {
      tmp = Directory.systemTemp
          .createTempSync('pruno_granular')
          .resolveSymbolicLinksSync();
      cache = p.join(tmp, 'cache');
      write('old/lib.jar', 3000, DateTime(2024, 1, 5));
      write('new/a.bin', 1000, DateTime(2026, 6));
      write('new/b.bin', 500, DateTime(2026, 7));
      write('loose.txt', 10, DateTime(2025));
    });

    tearDown(() => Directory(tmp).deleteSync(recursive: true));

    test('listEntries gives sizes, file counts and the newest change, '
        'biggest first', () {
      final list = listEntries(cache);
      expect(list.map((e) => p.basename(e.path)), ['old', 'new', 'loose.txt']);
      final newer = list[1];
      expect(newer.isDir, isTrue);
      expect(newer.bytes, 1500);
      expect(newer.files, 2);
      expect(newer.newest, DateTime(2026, 7));
      expect(measure(cache).newest, DateTime(2026, 7));
    });

    final drives = <DriveInfo>[];

    RuleResult result(ScanItem item) => RuleResult(
      rule: CleanupRule(
        id: 'c',
        name: 'Cache',
        category: 'Developer caches',
        description: '',
        scope: RuleScope.system,
        type: RuleType.folderContents,
        paths: [cache],
      ),
      driveRoot: tmp,
      items: [item],
    );

    test('cleaning leaves kept parts alone', () async {
      final item = ScanItem(path: cache, sizeBytes: 4510, allowedRoot: cache);
      item.kept[p.join(cache, 'new', 'a.bin')] = 1000;
      final report = await Cleaner(_Platform(tmp)).clean(
        results: [result(item)],
        drives: drives,
        dryRun: false,
      );
      expect(report.freedBytes, 3510);
      expect(File(p.join(cache, 'new', 'a.bin')).existsSync(), isTrue);
      expect(File(p.join(cache, 'new', 'b.bin')).existsSync(), isFalse);
      expect(Directory(p.join(cache, 'old')).existsSync(), isFalse);
      expect(Directory(cache).existsSync(), isTrue);
    });

    test('deleteOne removes just that entry, keeping kept parts', () async {
      final item = ScanItem(path: cache, sizeBytes: 4510, allowedRoot: cache);
      item.kept[p.join(cache, 'new', 'a.bin')] = 1000;
      final cleaner = Cleaner(_Platform(tmp));

      final one = await cleaner.deleteOne(
        result: result(item),
        item: item,
        path: p.join(cache, 'new'),
        drives: drives,
      );
      expect(one.freedBytes, 500);
      expect(File(p.join(cache, 'new', 'a.bin')).existsSync(), isTrue);
      expect(Directory(p.join(cache, 'old')).existsSync(), isTrue);

      // The item row deletes the item's contents, not the folder itself.
      final all = await cleaner.deleteOne(
        result: result(item),
        item: item,
        path: cache,
        drives: drives,
      );
      expect(all.freedBytes, 3010);
      expect(Directory(cache).existsSync(), isTrue);
      expect(File(p.join(cache, 'new', 'a.bin')).existsSync(), isTrue);
    });

    test('deleteOne refuses paths outside the item', () async {
      final outside = File(p.join(tmp, 'other.txt'))..writeAsStringSync('x');
      final item = ScanItem(path: cache, sizeBytes: 4510, allowedRoot: cache);
      final r = await Cleaner(_Platform(tmp)).deleteOne(
        result: result(item),
        item: item,
        path: outside.path,
        drives: drives,
      );
      expect(r.freedBytes, 0);
      expect(outside.existsSync(), isTrue);
    });
  });
}
