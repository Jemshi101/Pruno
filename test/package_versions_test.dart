import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/bloc/clean_up/clean_up_bloc.dart';
import 'package:pruno/src/application/bloc/settings/settings_bloc.dart';
import 'package:pruno/src/application/bloc/settings/settings_event.dart';
import 'package:pruno/src/data/automation/auto_tasks.dart';
import 'package:pruno/src/data/cleanup/cleaner.dart';
import 'package:pruno/src/data/cleanup/scanner.dart';
import 'package:pruno/src/data/fs/package_versions.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

import 'explore_flow_test.dart' show FakePlatform;
import 'helpers/pump_app.dart';

const _lock = '''
packages:
  http:
    dependency: "direct main"
    description:
      name: http
      sha256: "abc"
      url: "https://pub.dev"
    source: hosted
    version: "1.1.0"
  my_local:
    dependency: "direct main"
    description:
      path: "../my_local"
      relative: true
    source: path
    version: "0.0.1"
  collection:
    dependency: transitive
    description:
      name: collection
      url: "https://pub.dev"
    source: hosted
    version: "1.18.0"
sdks:
  dart: ">=3.0.0 <4.0.0"
  flutter: ">=3.10.0"
''';

CleanupRule _rule(
  PackageEcosystem e,
  String cache, {
  int staleDays = 0,
}) => CleanupRule(
  id: 'unused-${e.name}',
  name: 'Unused ${e.name} versions',
  category: 'Developer caches',
  description: 'Versions no project uses',
  scope: RuleScope.system,
  type: RuleType.unusedVersions,
  ecosystem: e,
  paths: [cache],
  staleDays: staleDays,
  risk: Risk.moderate,
  autoClean: e == PackageEcosystem.gradleWrapper,
);

void main() {
  group('lock files', () {
    test('pubspec.lock: hosted packages only, with their versions', () {
      expect(parsePubLock(_lock), {'http-1.1.0', 'collection-1.18.0'});
    });

    test('NuGet assets and lock files, case-insensitive', () {
      expect(
        parseNugetAssets('''
{"version": 3, "libraries": {
  "Newtonsoft.Json/13.0.1": {"type": "package"},
  "MyLib/1.0.0": {"type": "project"}
}}'''),
        {'newtonsoft.json/13.0.1'},
      );
      expect(
        parseNugetLock('''
{"version": 1, "dependencies": {"net8.0": {
  "Serilog": {"type": "Direct", "resolved": "3.1.1"},
  "MyLib": {"type": "Project"}
}}}'''),
        {'serilog/3.1.1'},
      );
    });

    test('gradle-wrapper.properties', () {
      expect(
        parseGradleWrapper(
          'distributionBase=GRADLE_USER_HOME\n'
          r'distributionUrl=https\://services.gradle.org/distributions/gradle-8.7-all.zip'
          '\n',
        ),
        'gradle-8.7-all',
      );
      expect(parseGradleWrapper('nothing here'), isNull);
    });
  });

  group('caches', () {
    late String tmp;
    late FakePlatform platform;
    late List<DriveInfo> drives;

    setUp(() async {
      tmp = Directory.systemTemp
          .createTempSync('pruno_versions')
          .resolveSymbolicLinksSync();
      platform = FakePlatform(tmp);
      drives = await platform.listDrives();
    });
    tearDown(() => Directory(tmp).deleteSync(recursive: true));

    String path(String rel) => p.normalize(p.join(tmp, rel));
    void file(String rel, [String text = 'x']) => File(path(rel))
      ..createSync(recursive: true)
      ..writeAsStringSync(text);

    void makeProjects() {
      file('projects/app/pubspec.yaml', 'name: app');
      file('projects/app/pubspec.lock', _lock);
      // A lock file inside node_modules or build output is not a project.
      file(
        'projects/app/build/x/pubspec.lock',
        _lock.replaceAll('1.18.0', '1.0.0'),
      );
      file('projects/nolock/pubspec.yaml', 'name: nolock');
      file(
        'projects/dotnet/Api/obj/project.assets.json',
        '{"libraries": {"Newtonsoft.Json/13.0.1": {"type": "package"}}}',
      );
      file(
        'projects/app/android/gradle/wrapper/gradle-wrapper.properties',
        r'distributionUrl=https\://services.gradle.org/distributions/gradle-8.7-all.zip',
      );
    }

    void makeCaches() {
      for (final v in ['http-0.13.5', 'http-1.0.0', 'http-1.1.0']) {
        file('pub/hosted/pub.dev/$v/lib/http.dart', 'library $v;');
      }
      file('pub/hosted/pub.dev/collection-1.18.0/lib/c.dart');
      file('pub/hosted/pub.dev/collection-1.0.0/lib/c.dart');
      file('nuget/newtonsoft.json/13.0.1/lib.dll');
      file('nuget/newtonsoft.json/12.0.3/lib.dll');
      file('gradle/gradle-8.7-all/abc/gradle.zip');
      file('gradle/gradle-7.5-bin/def/gradle.zip');
    }

    test('project usage: lock files found, build output skipped, projects '
        'without a lock listed', () {
      makeProjects();
      final usage = findProjectUsage([path('projects')]);
      expect(usage.pub, {'http-1.1.0', 'collection-1.18.0'});
      expect(usage.pubProjects, 1);
      expect(usage.pubWithoutLock, [path('projects/nolock')]);
      expect(usage.nuget, {'newtonsoft.json/13.0.1'});
      expect(usage.gradle, {'gradle-8.7-all'});
    });

    test('a Flutter SDK inside a project folder is not a project without a '
        'lock file', () {
      file('projects/flutter/bin/internal/engine.version', 'abc');
      file('projects/flutter/examples/hello/pubspec.yaml', 'name: hello');
      expect(findProjectUsage([path('projects')]).pubWithoutLock, isEmpty);
    });

    test('scan lists only unused versions, grouped by package, and the '
        'cleaner keeps what projects use', () async {
      makeProjects();
      makeCaches();
      final rules = [
        _rule(PackageEcosystem.pub, path('pub')),
        _rule(PackageEcosystem.nuget, path('nuget')),
        _rule(PackageEcosystem.gradleWrapper, path('gradle')),
      ];
      final results = await Scanner(platform).scan(
        rules: rules,
        allDrives: drives,
        selectedRoots: {tmp},
        elevated: true,
        projectFolders: [path('projects')],
      );
      final byRule = {for (final r in results) r.rule.ecosystem: r};
      final pub = byRule[PackageEcosystem.pub]!;
      expect(
        {for (final i in pub.items) '${i.group} ${i.title}'},
        {'http 0.13.5', 'http 1.0.0', 'collection 1.0.0'},
      );
      expect(pub.items.every((i) => i.selected), isTrue);
      expect(pub.info, contains('Checked 1 project in 1 project folder'));
      expect(pub.info, contains('1 Dart/Flutter project has no pubspec.lock'));
      expect(
        byRule[PackageEcosystem.nuget]!.items.map((i) => i.title),
        ['12.0.3'],
      );
      expect(
        byRule[PackageEcosystem.gradleWrapper]!.items.map((i) => i.title),
        ['7.5 (bin)'],
      );

      await Cleaner(
        platform,
      ).clean(results: results, drives: drives, dryRun: false);
      expect(
        Directory(path('pub/hosted/pub.dev/http-1.1.0')).existsSync(),
        isTrue,
      );
      expect(
        Directory(path('pub/hosted/pub.dev/collection-1.18.0')).existsSync(),
        isTrue,
      );
      expect(
        Directory(path('pub/hosted/pub.dev/http-0.13.5')).existsSync(),
        isFalse,
      );
      expect(
        Directory(path('pub/hosted/pub.dev/http-1.0.0')).existsSync(),
        isFalse,
      );
      expect(
        Directory(path('nuget/newtonsoft.json/13.0.1')).existsSync(),
        isTrue,
      );
      expect(
        Directory(path('nuget/newtonsoft.json/12.0.3')).existsSync(),
        isFalse,
      );
      expect(Directory(path('gradle/gradle-8.7-all')).existsSync(), isTrue);
      expect(Directory(path('gradle/gradle-7.5-bin')).existsSync(), isFalse);
    });

    test('versions downloaded recently are listed but left unticked', () async {
      makeProjects();
      makeCaches();
      final results = await Scanner(platform).scan(
        rules: [_rule(PackageEcosystem.pub, path('pub'), staleDays: 30)],
        allDrives: drives,
        selectedRoots: {tmp},
        elevated: true,
        projectFolders: [path('projects')],
      );
      final items = results.single.items;
      expect(items, hasLength(3));
      expect(items.any((i) => i.selected), isFalse);
      expect(items.first.note, 'Downloaded recently, so left unticked');
    });

    test(
      'without project folders nothing is offered: it asks for them',
      () async {
        makeCaches();
        final results = await Scanner(platform).scan(
          rules: [_rule(PackageEcosystem.pub, path('pub'))],
          allDrives: drives,
          selectedRoots: {tmp},
          elevated: true,
        );
        expect(results.single.items, isEmpty);
        expect(results.single.canClean, isFalse);
        expect(
          results.single.blockedReason,
          'Add your project folders in Settings first',
        );
      },
    );

    test('the scheduled cleanup removes unused Gradle versions only when '
        'project folders are set', () async {
      makeProjects();
      makeCaches();
      final store = SettingsStore(directory: Directory(path('settings')));
      await store.setAutomation(
        const AutomationSettings(includeDevCaches: true),
      );
      final tasks = AutoTasks(platform: platform, store: store, log: (_) {});
      final rule = _rule(PackageEcosystem.gradleWrapper, path('gradle'));

      await tasks.runAutoClean([rule]);
      expect(Directory(path('gradle/gradle-7.5-bin')).existsSync(), isTrue);

      await store.updateProjectFolders((_) => [path('projects')]);
      await tasks.runAutoClean([rule]);
      expect(Directory(path('gradle/gradle-7.5-bin')).existsSync(), isFalse);
      expect(Directory(path('gradle/gradle-8.7-all')).existsSync(), isTrue);
    });
  });

  testWidgets("Clean up: versions grouped by package; delete one package's "
      'unused versions after confirming', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    final tmp = Directory.systemTemp
        .createTempSync('pruno_versions_ui')
        .resolveSymbolicLinksSync();
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));
    String path(String rel) => p.normalize(p.join(tmp, rel));
    void file(String rel, [String text = 'x']) => File(path(rel))
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    file('projects/app/pubspec.yaml', 'name: app');
    file('projects/app/pubspec.lock', _lock);
    for (final v in ['http-0.13.5', 'http-1.0.0', 'http-1.1.0']) {
      file('pub/hosted/pub.dev/$v/lib/http.dart', 'library $v;' * 50);
    }
    file('pub/hosted/pub.dev/collection-1.0.0/lib/c.dart');
    final store = SettingsStore(directory: Directory(path('settings')));
    await tester.runAsync(
      () => store.updateProjectFolders((_) => [path('projects')]),
    );

    await pumpPruno(
      tester,
      platform: FakePlatform(tmp),
      settingsStore: store,
      rules: [_rule(PackageEcosystem.pub, path('pub'))],
    );
    // The project folder shows in Settings.
    await tester.tap(find.text('Settings'));
    await settleUntil(
      tester,
      () => blocOf<SettingsBloc>(tester).state.projectFolders.isNotEmpty,
    );
    expect(find.text('Project folders'), findsOneWidget);
    expect(find.text(path('projects')), findsOneWidget);
    blocOf<SettingsBloc>(tester).add(AddProjectFolder(path('more')));
    await settleUntil(
      tester,
      () => blocOf<SettingsBloc>(tester).state.projectFolders.length == 2,
    );
    expect(find.text(path('more')), findsOneWidget);

    await tester.tap(find.text('Drives'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan 1 drive'));
    await settleUntil(tester, () => !blocOf<CleanUpBloc>(tester).state.busy);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unused pub versions'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Checked 1 project in 2 project folders'),
      findsOneWidget,
    );
    expect(find.text('2 unused versions'), findsOneWidget);
    expect(find.text('1 unused version'), findsOneWidget);
    expect(find.text('0.13.5'), findsNothing); // groups start closed

    Finder rowOf(String text) =>
        find.ancestor(of: find.text(text), matching: find.byType(Row)).first;
    await tester.tap(
      find.descendant(
        of: rowOf('http'),
        matching: find.byTooltip('Show what is inside'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('0.13.5'), findsOneWidget);
    expect(find.text('1.0.0'), findsOneWidget);
    expect(find.text('1.1.0'), findsNothing); // used: never listed

    await tester.tap(
      find.descendant(
        of: rowOf('http'),
        matching: find.byTooltip('Delete these versions'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete 2 versions of http?'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Delete now'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settleUntil(
      tester,
      () => !Directory(path('pub/hosted/pub.dev/http-1.0.0')).existsSync(),
    );
    expect(
      Directory(path('pub/hosted/pub.dev/http-0.13.5')).existsSync(),
      isFalse,
    );
    expect(
      Directory(path('pub/hosted/pub.dev/http-1.1.0')).existsSync(),
      isTrue,
    );
    expect(
      Directory(path('pub/hosted/pub.dev/collection-1.0.0')).existsSync(),
      isTrue,
    );
    expect(find.text('2 unused versions'), findsNothing);
    expect(find.text('1 unused version'), findsOneWidget);
  });
}
