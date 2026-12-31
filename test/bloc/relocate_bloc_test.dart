import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/relocate/cold_view.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_bloc.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_event.dart';
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/data/fs/cold_folders.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/fs/package_versions.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/settings/settings_repository.dart';
import 'package:pruno/src/data/settings/settings_store.dart';
import 'package:pruno/src/data/space/space_repository.dart';

import 'fakes.dart';

void main() {
  setUpBlocTests();
  late FakePlatform platform;
  late FakeRelocationRepository relocation;
  late FakeSpaceRepository space;
  late SettingsStore store;
  late RelocateBloc bloc;

  RelocateBloc build({SpaceRepository? spaceRepository}) => RelocateBloc(
    relocationRepository: relocation,
    spaceRepository: spaceRepository ?? space,
    settingsRepository: SettingsRepository(
      platformService: platform,
      settingsStore: store,
      activityLog: tempActivityLog(),
    ),
    driveRepository: fakeDriveRepository(platform),
  );

  setUp(() {
    platform = FakePlatform();
    relocation = FakeRelocationRepository(platform);
    space = FakeSpaceRepository(platform);
    store = tempSettingsStore();
    bloc = build();
  });

  tearDown(() => bloc.close());

  test('LoadRelocation loads the target, caches and their sizes', () async {
    relocation.target = '/data/Pruno';
    bloc.add(LoadRelocation());
    await settle();

    expect(bloc.state.targetRoot, '/data/Pruno');
    expect(bloc.state.statuses!.single.def.id, 'gradle');
    expect(bloc.state.sizes, {'/sys/home/.gradle': 4096});
  });

  test('ChooseTargetFolder refuses the system drive and accepts a data '
      'drive', () async {
    final messages = messagesOf(bloc);
    bloc.add(ChooseTargetFolder('/sys/Moved'));
    await settle();
    expect(bloc.state.targetRoot, isNull);
    expect(
      messages.single,
      S.current.errCantUseFolder(S.current.labelSystemDrive),
    );

    bloc.add(ChooseTargetFolder('/data/Moved'));
    await settle();
    expect(bloc.state.targetRoot, '/data/Moved');
    expect(relocation.target, '/data/Moved');
  });

  test('a move without a target asks for one first', () async {
    final messages = messagesOf(bloc);
    bloc.add(MoveCache(testCacheStatus()));
    await settle();

    expect(relocation.moves, isEmpty);
    expect(messages, [S.current.errPickTargetFirst]);
  });

  test('MoveCache shows its steps while running, then reports and '
      'reloads', () async {
    final gate = Completer<void>();
    relocation
      ..target = '/data/Pruno'
      ..onMove = (_) => gate.future;
    final messages = messagesOf(bloc);
    bloc.add(LoadRelocation());
    await settle();
    bloc.add(MoveCache(testCacheStatus()));
    await settle();

    expect(bloc.state.jobRunning, isTrue);
    expect(bloc.state.jobStep, 'Copying…');

    gate.complete();
    await settle();
    expect(bloc.state.jobRunning, isFalse);
    expect(relocation.moves, ['gradle']);
    expect(messages, [S.current.messageCacheMoved('Gradle home')]);
  });

  test('a second move while one runs is refused', () async {
    final gate = Completer<void>();
    relocation
      ..target = '/data/Pruno'
      ..onMove = (_) => gate.future;
    final dialogs = dialogsOf(bloc);
    bloc.add(LoadRelocation());
    await settle();
    bloc.add(MoveCache(testCacheStatus()));
    await settle();
    bloc.add(MoveFolder('/sys/Old'));
    await settle();

    expect(relocation.moves, ['gradle']);
    expect(dialogs, [S.current.errNotMoved(S.current.errAnotherMove)]);
    gate.complete();
    await settle();
  });

  test('running programs become a ProgramsRunning event whose retry can '
      'force the move', () async {
    relocation
      ..target = '/data/Pruno'
      ..onMove = (_) async => throw ProgramsRunningException(['java']);
    final events = uiEventsOf(bloc);
    bloc.add(LoadRelocation());
    await settle();
    bloc.add(MoveCache(testCacheStatus()));
    await settle();

    final running = events.single as ProgramsRunning;
    expect(running.programs, ['java']);
    expect(bloc.state.jobRunning, isFalse);

    relocation.onMove = null;
    bloc.add(running.retry.withForce());
    await settle();
    expect(relocation.forced, [false, true]);
  });

  test('other move errors show a dialog', () async {
    relocation
      ..target = '/data/Pruno'
      ..onMove = (_) async => throw RelocationException('copy check failed');
    final dialogs = dialogsOf(bloc);
    bloc.add(LoadRelocation());
    await settle();
    bloc.add(MoveFolder('/sys/Old'));
    await settle();

    expect(dialogs.single, contains('copy check failed'));
    expect(bloc.state.jobRunning, isFalse);
  });

  test('UndoRelocation runs without a target', () async {
    final record = RelocationRecord(
      id: 'r1',
      kind: RelocationKind.folder,
      source: '/sys/Old',
      target: '/data/Pruno/Old',
      movedAt: DateTime(2026),
      state: RelocationState.moved,
    );
    final messages = messagesOf(bloc);
    bloc.add(UndoRelocation(record));
    await settle();

    expect(relocation.moves, ['undo r1']);
    expect(messages, [S.current.messageFolderMovedBack]);
  });

  test('FindColdFolders uses the days from the settings', () async {
    await store.setAutomation(const AutomationSettings(coldDays: 180));
    space.coldFolders = [ColdFolder('/sys/Old', 1 << 30, DateTime(2024))];
    bloc.add(FindColdFolders());
    await waitFor(() => bloc.state.coldFolders != null);

    expect(space.coldDays, 180);
    expect(bloc.state.coldSearching, isFalse);
    expect(bloc.state.coldFolders!.single.path, '/sys/Old');
  });

  group('rarely used folders', () {
    const pubHost = '/sys/home/.pub-cache/hosted/pub.dev';

    test('open a folder, tag package versions as used or not, tick and move '
        'several', () async {
      final old = DateTime(2024);
      space.coldFolders = [
        ColdFolder('$pubHost/foo-1.0.0', 600 << 20, old),
        ColdFolder('$pubHost/foo-2.0.0', 700 << 20, old),
        ColdFolder('/sys/home/Old', 2 << 30, old),
      ];
      space.entries['/sys/home/Old'] = [
        FolderEntry(
          path: '/sys/home/Old/a',
          isDir: true,
          bytes: 1 << 30,
          files: 3,
          newest: old,
        ),
        FolderEntry(
          path: '/sys/home/Old/b.zip',
          isDir: false,
          bytes: 1 << 30,
          files: 1,
          newest: old,
        ),
      ];
      space.usage = ProjectUsage(pub: {'foo-2.0.0'}, pubProjects: 1);
      await store.updateProjectFolders((_) => ['/sys/work']);
      relocation.target = '/data/Pruno';
      bloc.add(LoadRelocation());
      await settle();

      bloc.add(FindColdFolders());
      await waitFor(() => bloc.state.coldFolders != null);
      expect(space.usageFolders, ['/sys/work']);

      final groups = groupColdItems(
        [
          for (final f in bloc.state.coldFolders!)
            ColdItem.folder(f, bloc.state.coldUsage),
        ],
        EntrySort.size,
        bySiblings: true,
      );
      final foo = groups.firstWhere((g) => g.label == 'foo');
      expect(foo.items.map((i) => i.tag!.version), ['2.0.0', '1.0.0']);
      expect(foo.items.map((i) => i.tag!.used), [true, false]);

      bloc.add(ToggleColdOpen('/sys/home/Old'));
      await waitFor(() => bloc.state.coldEntries.containsKey('/sys/home/Old'));
      expect(bloc.state.coldEntries['/sys/home/Old']!.length, 2);

      bloc.add(ToggleColdSelected(['/sys/home/Old/a'], value: true));
      bloc.add(ToggleColdSelected(['$pubHost/foo-1.0.0'], value: true));
      await settle();
      expect(bloc.state.coldSelectedBytes, (1 << 30) + (600 << 20));

      // Ticking the parent replaces the ticked folder inside it.
      bloc.add(ToggleColdSelected(['/sys/home/Old'], value: true));
      await settle();
      expect(bloc.state.coldToMove.toSet(), {
        '/sys/home/Old',
        '$pubHost/foo-1.0.0',
      });

      bloc.add(MoveFolders(bloc.state.coldToMove));
      await waitFor(
        () => !bloc.state.jobRunning && relocation.moves.length == 2,
      );
      expect(relocation.moves.toSet(), {'/sys/home/Old', '$pubHost/foo-1.0.0'});
    });

    test('without project folders, nothing is marked used or unused', () async {
      space.coldFolders = [
        ColdFolder('$pubHost/foo-1.0.0', 600 << 20, DateTime(2024)),
      ];
      bloc.add(FindColdFolders());
      await waitFor(() => bloc.state.coldFolders != null);
      expect(bloc.state.coldUsage, isNull);
      expect(space.usageFolders, isNull);
      final item = ColdItem.folder(bloc.state.coldFolders!.single, null);
      expect(item.tag!.package, 'foo');
      expect(item.tag!.used, isNull);
    });
  });
}
