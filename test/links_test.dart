import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/bloc/explore/explore_bloc.dart';
import 'package:pruno/src/application/bloc/links/links_bloc.dart';
import 'package:pruno/src/application/bloc/links/links_event.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/links/link_models.dart';
import 'package:pruno/src/data/links/link_repository.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

import 'bloc/fakes.dart' show waitFor;
import 'explore_flow_test.dart' show FakePlatform;
import 'helpers/pump_app.dart';

/// Moves folders as well as files to the "Recycle Bin".
class LinkPlatform extends FakePlatform {
  LinkPlatform(super.root);

  @override
  Future<Map<String, String>> moveToTrash(List<String> paths) async {
    for (final x in paths) {
      final dir = Directory(x);
      if (dir.existsSync()) {
        dir.deleteSync(recursive: true);
      } else {
        File(x).deleteSync();
      }
      trashed.add(x);
    }
    return {};
  }
}

/// Refuses file symbolic links, like Windows without Developer Mode.
class NoSymlinkPlatform extends LinkPlatform {
  NoSymlinkPlatform(super.root);

  @override
  Future<String?> createFileLink(
    String link,
    String target, {
    required bool hard,
  }) {
    if (!hard) throw FileLinkNotAllowedException();
    return super.createFileLink(link, target, hard: true);
  }
}

void main() {
  late String tmp;
  late LinkPlatform platform;
  late SettingsStore store;
  late LinkRepository repo;
  late List<DriveInfo> drives;

  setUp(() async {
    tmp = Directory.systemTemp
        .createTempSync('pruno_links')
        .resolveSymbolicLinksSync();
    platform = LinkPlatform(tmp);
    store = SettingsStore(directory: Directory(p.join(tmp, 'settings')));
    repo = LinkRepository(
      platformService: platform,
      settingsStore: store,
      activityLog: ActivityLogRepository(),
    );
    drives = await platform.listDrives();
  });
  tearDown(() => Directory(tmp).deleteSync(recursive: true));

  String path(String rel) => p.normalize(p.join(tmp, rel));
  Directory dir(String rel) =>
      Directory(path(rel))..createSync(recursive: true);
  File file(String rel, String text) => File(path(rel))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  test('a folder link opens the shared folder, and removing it keeps '
      'the folder', () async {
    file('shared/models/weights.bin', 'w1');
    dir('repoA/assets');
    final link = path('repoA/assets/models');

    final check = repo.check(link, path('shared/models'), drives);
    expect(check.canCreate, isTrue);
    expect(check.targetIsFolder, isTrue);
    expect(check.linkExists, isFalse);

    final record = await repo.create(link, path('shared/models'), drives);
    expect(record.kind, LinkKind.folder);
    expect(File(p.join(link, 'weights.bin')).readAsStringSync(), 'w1');
    expect(repo.health(record), LinkHealth.ok);

    // A change through the link shows in the shared folder.
    File(p.join(link, 'new.txt')).writeAsStringSync('n');
    expect(File(path('shared/models/new.txt')).existsSync(), isTrue);

    expect(await repo.records(), hasLength(1));
    await repo.remove(record);
    expect(
      FileSystemEntity.typeSync(link, followLinks: false),
      FileSystemEntityType.notFound,
    );
    expect(File(path('shared/models/weights.bin')).readAsStringSync(), 'w1');
    expect(await repo.records(), isEmpty);
  });

  test('an existing folder at the link location goes to the Recycle Bin '
      'first', () async {
    file('shared/sdk/tool.txt', 'shared');
    file('repoB/sdk/old.txt', 'old');
    final link = path('repoB/sdk');

    final check = repo.check(link, path('shared/sdk'), drives);
    expect(check.linkExists, isTrue);
    expect(check.linkIsLink, isFalse);

    final record = await repo.create(link, path('shared/sdk'), drives);
    expect(record.replaced, isTrue);
    expect(platform.trashed, [link]);
    expect(File(p.join(link, 'tool.txt')).readAsStringSync(), 'shared');
  });

  test(
    'an existing link is re-pointed without touching its old target',
    () async {
      file('v1/a.txt', '1');
      file('v2/a.txt', '2');
      final link = path('repo/current');
      await repo.create(link, path('v1'), drives);

      final check = repo.check(link, path('v2'), drives);
      expect(check.linkIsLink, isTrue);
      expect(check.canCreate, isTrue);
      expect(
        repo.check(link, path('v1'), drives).problem,
        LinkProblem.alreadyLinked,
      );

      await repo.create(link, path('v2'), drives);
      expect(File(p.join(link, 'a.txt')).readAsStringSync(), '2');
      expect(File(path('v1/a.txt')).existsSync(), isTrue);
      expect(platform.trashed, isEmpty);
      expect(await repo.records(), hasLength(1)); // replaced, not added
    },
  );

  test('file links: symbolic and hard', () async {
    file('shared/.env', 'KEY=1');
    final sym = await repo.create(
      path('repoA/.env'),
      path('shared/.env'),
      drives,
    );
    expect(sym.kind, LinkKind.file);
    expect(File(path('repoA/.env')).readAsStringSync(), 'KEY=1');

    final check = repo.check(path('repoB/.env'), path('shared/.env'), drives);
    expect(check.sameDrive, isTrue);
    final hard = await repo.create(
      path('repoB/.env'),
      path('shared/.env'),
      drives,
      hard: true,
    );
    expect(hard.kind, LinkKind.hard);
    expect(
      FileSystemEntity.typeSync(path('repoB/.env'), followLinks: false),
      FileSystemEntityType.file,
    );
    File(path('shared/.env')).writeAsStringSync('KEY=2');
    expect(File(path('repoB/.env')).readAsStringSync(), 'KEY=2');
    expect(repo.health(hard), LinkHealth.ok);

    // A hard link to a folder is refused.
    dir('shared/folder');
    await expectLater(
      repo.create(
        path('repoC/folder'),
        path('shared/folder'),
        drives,
        hard: true,
      ),
      throwsA(isA<LinkException>()),
    );
  });

  test(
    'a hard link whose original is gone is kept: it is the only copy',
    () async {
      file('shared/data.csv', 'rows');
      final hard = await repo.create(
        path('repo/data.csv'),
        path('shared/data.csv'),
        drives,
        hard: true,
      );
      File(path('shared/data.csv')).deleteSync();
      expect(repo.health(hard), LinkHealth.targetMissing);
      await expectLater(repo.remove(hard), throwsA(isA<LinkException>()));
      expect(File(path('repo/data.csv')).readAsStringSync(), 'rows');
    },
  );

  test('impossible links are refused', () async {
    dir('shared/models');
    dir('system/drivers');
    LinkProblem? problem(String link, String target) =>
        repo.check(path(link), path(target), drives).problem;

    expect(problem('repo/x', 'missing'), LinkProblem.targetMissing);
    expect(problem('shared/models', 'shared/models'), LinkProblem.samePath);
    expect(
      problem('shared/models/loop', 'shared/models'),
      LinkProblem.linkInsideTarget,
    );
    expect(problem('shared', 'shared/models'), LinkProblem.targetInsideLink);
    expect(
      problem('system/drivers/link', 'shared/models'),
      LinkProblem.protectedLocation,
    );
    expect(problem('system', 'shared/models'), LinkProblem.protectedLocation);
    await expectLater(
      repo.create(path('repo/x'), path('missing'), drives),
      throwsA(isA<LinkException>()),
    );
  });

  test('health shows a link deleted outside Pruno', () async {
    dir('shared/a');
    final record = await repo.create(path('r/a'), path('shared/a'), drives);
    Link(path('r/a')).deleteSync();
    expect(repo.health(record), LinkHealth.linkMissing);
    // Removing it just forgets it.
    await repo.remove(record);
    expect(await repo.records(), isEmpty);
  });

  test(
    'removing a link that was replaced by a real folder leaves it alone',
    () async {
      dir('shared/a');
      final record = await repo.create(path('r/a'), path('shared/a'), drives);
      Link(path('r/a')).deleteSync();
      file('r/a/mine.txt', 'mine');
      await expectLater(repo.remove(record), throwsA(isA<LinkException>()));
      expect(File(path('r/a/mine.txt')).existsSync(), isTrue);
    },
  );

  testWidgets('Links page: create a link that replaces a folder, then '
      'remove it', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    file('shared/models/w.bin', 'w');
    file('repo/models/old.bin', 'old');
    await pumpPruno(tester, platform: platform, settingsStore: store);
    await tester.tap(find.text('Links'));
    await tester.pumpAndSettle();
    expect(find.text('Links you make show here.'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    // The file dialogs can't run in tests, so pick through the bloc.
    blocOf<LinksBloc>(tester)
      ..add(SetLinkTarget(path('shared/models')))
      ..add(SetLinkReplacing(path('repo/models')));
    await settleUntil(
      tester,
      () => blocOf<LinksBloc>(tester).state.check != null,
    );
    expect(find.text(path('shared/models')), findsOneWidget);
    expect(
      find.textContaining('${path('repo/models')} is already there'),
      findsOneWidget,
    );
    expect(find.text('Hard link'), findsNothing); // folders only link one way

    await tester.tap(find.widgetWithText(FilledButton, 'Create link'));
    await tester.pumpAndSettle();
    expect(find.text('Replace models with a link?'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Replace'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settleUntil(
      tester,
      () => blocOf<LinksBloc>(tester).state.records.isNotEmpty,
    );
    expect(File(path('repo/models/w.bin')).readAsStringSync(), 'w');
    expect(platform.trashed, [path('repo/models')]);
    expect(find.text('Works'), findsOneWidget);
    expect(find.text('→ ${path('shared/models')}'), findsOneWidget);
    expect(
      find.text('This link already opens that folder or file.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Remove link'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Only the link'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Remove link'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settleUntil(
      tester,
      () => blocOf<LinksBloc>(tester).state.records.isEmpty,
    );
    expect(Directory(path('repo/models')).existsSync(), isFalse);
    expect(File(path('shared/models/w.bin')).readAsStringSync(), 'w');
    expect(find.text('Links you make show here.'), findsOneWidget);
  });

  test('when Windows refuses a file link, the bloc offers a hard link and '
      'makes one when asked', () async {
    file('shared/config.json', '{}');
    final strict = NoSymlinkPlatform(tmp);
    final bloc = LinksBloc(
      linkRepository: LinkRepository(
        platformService: strict,
        settingsStore: store,
        activityLog: ActivityLogRepository(),
      ),
      driveRepository: DriveRepository(platformService: strict),
    );
    addTearDown(bloc.close);
    final events = <LinksUIEvent>[];
    bloc.eventStream.listen(events.add);
    await bloc.driveRepository.refresh();

    bloc
      ..add(SetLinkTarget(path('shared/config.json')))
      ..add(SetLinkFolder(path('repo')));
    await waitFor(() => bloc.state.check != null);
    expect(bloc.state.name, 'config.json');
    expect(bloc.state.hardLinkPossible, isTrue);

    bloc.add(CreateLink());
    await waitFor(() => events.isNotEmpty);
    expect(
      events.single,
      isA<FileLinkNotAllowed>().having(
        (e) => e.hardLinkPossible,
        'hardLinkPossible',
        isTrue,
      ),
    );
    expect(File(path('repo/config.json')).existsSync(), isFalse);

    bloc.add(CreateLink(hard: true));
    await waitFor(() => bloc.state.records.isNotEmpty);
    expect(bloc.state.records.single.kind, LinkKind.hard);
    expect(File(path('repo/config.json')).readAsStringSync(), '{}');
  });

  test(
    'picking a new target renames the link unless the name was typed',
    () async {
      dir('a/first');
      dir('a/second');
      final bloc = LinksBloc(
        linkRepository: repo,
        driveRepository: DriveRepository(platformService: platform),
      );
      addTearDown(bloc.close);
      bloc
        ..add(SetLinkTarget(path('a/first')))
        ..add(SetLinkFolder(path('repo')));
      await waitFor(() => bloc.state.check != null);
      expect(bloc.state.linkPath, path('repo/first'));

      bloc.add(SetLinkTarget(path('a/second')));
      await waitFor(() => bloc.state.name == 'second');

      bloc
        ..add(SetLinkName('shared'))
        ..add(SetLinkTarget(path('a/first')));
      await waitFor(() => bloc.state.target == path('a/first'));
      expect(bloc.state.name, 'shared');
    },
  );

  testWidgets('Explore menu: make a link to a folder, and replace another '
      'folder with that link', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    // Big enough that the space map lists them on their own.
    file('shared/sdk/bin.dat', 'sdk' * 2000000);
    file('app/sdk/old.dat', 'old' * 1000000);
    await pumpPruno(tester, platform: platform, settingsStore: store);
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Analyze'));
    await settleUntil(tester, () => !blocOf<ExploreBloc>(tester).state.busy);

    Future<void> openMenu(String folder) async {
      await tester.tap(_mapRow(folder));
      await settleUntil(
        tester,
        () => blocOf<ExploreBloc>(tester).state.current?.name == folder,
      );
      await tester.longPress(_mapRow('sdk'));
      await tester.pumpAndSettle();
    }

    await openMenu('shared');
    await tester.tap(find.text('Make a link to this…'));
    await tester.pumpAndSettle();
    expect(find.text('New link'), findsOneWidget);
    expect(find.text(path('shared/sdk')), findsOneWidget);
    expect(find.text('Now choose where the link to sdk goes.'), findsOneWidget);

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextButton).first); // the root crumb
    await tester.pumpAndSettle();
    await openMenu('app');
    final before = blocOf<ExploreBloc>(tester).state;
    final rootBefore = before.report!.root.size;
    final sdkBefore = before.current!.children
        .firstWhere((c) => c.name == 'sdk')
        .size;
    await tester.tap(find.text('Replace with a link…'));
    await settleUntil(
      tester,
      () => blocOf<LinksBloc>(tester).state.check != null,
    );
    expect(blocOf<LinksBloc>(tester).state.linkPath, path('app/sdk'));
    expect(
      find.textContaining('${path('app/sdk')} is already there'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Create link'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Replace'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settleUntil(
      tester,
      () => blocOf<LinksBloc>(tester).state.records.isNotEmpty,
    );
    expect(File(path('app/sdk/bin.dat')).existsSync(), isTrue);
    expect(platform.trashed, [path('app/sdk')]);

    // The space map no longer counts the replaced folder, without
    // analyzing again; the open folder stays open.
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    final explore = blocOf<ExploreBloc>(tester).state;
    expect(explore.current?.name, 'app');
    expect(explore.current?.size, 0);
    expect(_mapRow('sdk'), findsNothing);
    expect(explore.report!.root.size, rootBefore - sdkBefore);
  });
}

/// The row named [name] in the list beside the space map.
Finder _mapRow(String name) => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('mapRow:') &&
      p.basename((w.key! as ValueKey<String>).value.substring(7)) == name,
);
