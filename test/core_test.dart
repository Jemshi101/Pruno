import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/data/cleanup/rule_loader.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/fs/safety.dart';
import 'package:pruno/src/data/model/models.dart';

void main() {
  late Directory tmp;

  setUp(() => tmp = Directory.systemTemp.createTempSync('pruno_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  File write(String rel, [int bytes = 10]) {
    final f = File(p.join(tmp.path, rel))..createSync(recursive: true);
    f.writeAsBytesSync(List.filled(bytes, 1));
    return f;
  }

  group('safety guard', () {
    test('allows paths strictly inside the allowed root', () {
      expect(
        isSafeToDelete(
          p.join(tmp.path, 'cache', 'a'),
          allowedRoot: p.join(tmp.path, 'cache'),
          protectedPaths: const [],
          caseInsensitive: false,
        ),
        isTrue,
      );
    });

    test('blocks the root itself and anything outside it', () {
      final root = p.join(tmp.path, 'cache');
      expect(
        isSafeToDelete(
          root,
          allowedRoot: root,
          protectedPaths: const [],
          caseInsensitive: false,
        ),
        isFalse,
      );
      expect(
        isSafeToDelete(
          p.join(tmp.path, 'other'),
          allowedRoot: root,
          protectedPaths: const [],
          caseInsensitive: false,
        ),
        isFalse,
      );
      expect(
        isSafeToDelete(
          p.join(root, '..', 'escape'),
          allowedRoot: root,
          protectedPaths: const [],
          caseInsensitive: false,
        ),
        isFalse,
      );
    });

    test('blocks protected paths and their parents', () {
      final protected = p.join(tmp.path, 'home', 'Documents');
      expect(
        isSafeToDelete(
          protected,
          allowedRoot: tmp.path,
          protectedPaths: [protected],
          caseInsensitive: false,
        ),
        isFalse,
      );
      expect(
        isSafeToDelete(
          p.join(tmp.path, 'home'),
          allowedRoot: tmp.path,
          protectedPaths: [protected],
          caseInsensitive: false,
        ),
        isFalse,
      );
    });
  });

  group('delete', () {
    test('deleteContents empties the folder but keeps it', () {
      write('cache/a.bin', 100);
      write('cache/sub/b.bin', 50);
      final r = deleteContents(
        p.join(tmp.path, 'cache'),
        protectedPaths: const [],
        caseInsensitive: false,
      );
      expect(r.freedBytes, 150);
      expect(Directory(p.join(tmp.path, 'cache')).existsSync(), isTrue);
      expect(Directory(p.join(tmp.path, 'cache')).listSync(), isEmpty);
    });

    test('never follows links out of the folder', () {
      final precious = write('precious/keep.txt', 20);
      write('cache/a.bin');
      Link(p.join(tmp.path, 'cache', 'link'))
          .createSync(p.join(tmp.path, 'precious'));
      deleteContents(
        p.join(tmp.path, 'cache'),
        protectedPaths: const [],
        caseInsensitive: false,
      );
      expect(precious.existsSync(), isTrue);
      expect(Link(p.join(tmp.path, 'cache', 'link')).existsSync(), isFalse);
    });

    test('dry run deletes nothing but reports the size', () {
      final f = write('cache/a.bin', 70);
      final r = deleteContents(
        p.join(tmp.path, 'cache'),
        protectedPaths: const [],
        caseInsensitive: false,
        dryRun: true,
      );
      expect(r.freedBytes, 70);
      expect(f.existsSync(), isTrue);
    });

    test('age cutoff keeps recent files', () {
      final recent = write('cache/new.bin');
      final old = write('cache/old.bin', 30)
        ..setLastModifiedSync(DateTime.now().subtract(const Duration(days: 5)));
      final r = deleteContents(
        p.join(tmp.path, 'cache'),
        cutoff: cutoffFor(1),
        protectedPaths: const [],
        caseInsensitive: false,
      );
      expect(r.freedBytes, 30);
      expect(recent.existsSync(), isTrue);
      expect(old.existsSync(), isFalse);
      expect(measure(p.join(tmp.path, 'cache')).bytes, 10);
    });

    test('deleteTree refuses targets outside the allowed root', () {
      final f = write('outside/x.bin');
      final r = deleteTree(
        p.join(tmp.path, 'outside'),
        allowedRoot: p.join(tmp.path, 'project'),
        protectedPaths: const [],
        caseInsensitive: false,
      );
      expect(r.failed, greaterThan(0));
      expect(f.existsSync(), isTrue);
    });
  });

  group('rules', () {
    test('wildcards expand and unset variables are dropped', () {
      write('profiles/a/Cache/x');
      write('profiles/b/Cache/y');
      final paths = resolvePaths(
        [r'$UNSET/x', p.join(tmp.path, 'profiles', '*', 'Cache')],
        expand: (s) => s.contains(r'$UNSET') ? null : s,
        caseInsensitive: false,
      );
      expect(paths.map(p.basename).toSet(), {'Cache'});
      expect(paths, hasLength(2));
    });

    test('all rule files parse', () {
      for (final name in ['windows', 'macos', 'linux']) {
        final rules = parseRules(
          File('assets/rules/$name.json').readAsStringSync(),
        );
        expect(rules, isNotEmpty, reason: name);
        expect(
          rules.map((r) => r.id).toSet(),
          hasLength(rules.length),
          reason: '$name ids unique',
        );
        for (final r in rules.where((r) => r.type == RuleType.command)) {
          expect(r.command, isNotNull, reason: r.id);
        }
      }
    });
  });

  group('project artifacts', () {
    test('finds build folders only next to marker files', () {
      write('work/app/package.json');
      write('work/app/node_modules/lib/index.js', 500);
      write('work/flutter_app/pubspec.yaml');
      write('work/flutter_app/build/out.bin', 300);
      write('work/flutter_app/.dart_tool/x', 100);
      write(
        'work/not_a_project/build/keep.bin',
        999,
      ); // no marker: must be ignored

      final hits = findProjectArtifacts(
        roots: [p.join(tmp.path, 'work')],
        artifacts: const {
          'node_modules': ['package.json'],
          'build': ['pubspec.yaml'],
          '.dart_tool': ['pubspec.yaml'],
        },
        excludeNames: const {},
        caseInsensitive: false,
      );
      final found = {
        for (final h in hits) p.relative(h.path, from: tmp.path): h.bytes,
      };
      expect(found, {
        p.join('work', 'app', 'node_modules'): 500,
        p.join('work', 'flutter_app', 'build'): 300,
        p.join('work', 'flutter_app', '.dart_tool'): 100,
      });
    });
  });
}
