import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/bloc/relocate/cold_view.dart';
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/data/fs/package_versions.dart';

void main() {
  final home = p.join(p.separator, 'home', 'me');
  String at(List<String> parts) => p.joinAll([home, ...parts]);

  group('package tags', () {
    final usage = ProjectUsage(
      pub: {'http-1.2.0'},
      nuget: {'newtonsoft.json/13.0.3'},
      gradle: {'gradle-8.7-all'},
      pubProjects: 2,
      nugetProjects: 1,
      gradleProjects: 1,
    );

    test('pub versions, including pre-releases', () {
      final used = packageTagFor(
        at(['.pub-cache', 'hosted', 'pub.dev', 'http-1.2.0']),
        usage,
      )!;
      expect(used.ecosystem, PackageEcosystem.pub);
      expect((used.package, used.version, used.used), ('http', '1.2.0', true));
      final pre = packageTagFor(
        at(['.pub-cache', 'hosted', 'pub.dev', 'http_parser-4.1.0-dev.1']),
        usage,
      )!;
      expect(
        (pre.package, pre.version, pre.used),
        (
          'http_parser',
          '4.1.0-dev.1',
          false,
        ),
      );
    });

    test('NuGet versions match case-insensitively', () {
      final tag = packageTagFor(
        at(['.nuget', 'packages', 'Newtonsoft.Json', '13.0.3']),
        usage,
      )!;
      expect(
        (tag.package, tag.version, tag.used),
        (
          'Newtonsoft.Json',
          '13.0.3',
          true,
        ),
      );
    });

    test('Gradle wrapper downloads', () {
      final tag = packageTagFor(
        at(['.gradle', 'wrapper', 'dists', 'gradle-7.5-bin']),
        usage,
      )!;
      expect(
        (tag.package, tag.version, tag.used),
        ('Gradle', '7.5-bin', false),
      );
    });

    test('unknown without projects of that kind, null for other folders', () {
      final noNuget = ProjectUsage(pub: {'http-1.2.0'}, pubProjects: 1);
      expect(
        packageTagFor(at(['.nuget', 'packages', 'x', '1.0.0']), noNuget)!.used,
        isNull,
      );
      expect(packageTagFor(at(['Videos', 'old']), usage), isNull);
      expect(
        packageTagFor(at(['.pub-cache', 'hosted', 'pub.dev']), usage),
        isNull,
      );
    });
  });

  group('grouping', () {
    ColdItem item(List<String> parts, int bytes, int year) => ColdItem(
      path: at(parts),
      bytes: bytes,
      isDir: true,
      changed: DateTime(year),
      tag: packageTagFor(at(parts), null),
    );

    test('versions of a package group together; siblings group when asked; '
        'groups follow the sort', () {
      final items = [
        item(['.pub-cache', 'hosted', 'pub.dev', 'foo-1.0.0'], 10, 2023),
        item(['.pub-cache', 'hosted', 'pub.dev', 'foo-2.0.0'], 30, 2024),
        item(['Android', 'ndk', '25.1'], 50, 2022),
        item(['Android', 'ndk', '26.0'], 60, 2024),
        item(['Videos'], 100, 2025),
      ];
      final bySize = groupColdItems(items, EntrySort.size, bySiblings: true);
      expect(bySize.map((g) => (g.label, g.items.length)), [
        (at(['Android', 'ndk']), 2),
        (home, 1),
        ('foo', 2),
      ]);
      expect(bySize.last.items.map((i) => i.tag!.version), ['2.0.0', '1.0.0']);

      final byAge = groupColdItems(items, EntrySort.changed, bySiblings: true);
      expect(byAge.first.label, 'foo');
      expect(byAge.first.items.first.tag!.version, '1.0.0');

      final flat = groupColdItems(items, EntrySort.size);
      expect(flat.where((g) => g.isGroup).single.label, 'foo');
    });

    test('a ticked folder covers what is ticked inside it', () {
      expect(
        outermostPaths([
          at(['Old', 'a']),
          at(['Old']),
          at(['Older']),
        ]).toSet(),
        {
          at(['Old']),
          at(['Older']),
        },
      );
    });
  });
}
