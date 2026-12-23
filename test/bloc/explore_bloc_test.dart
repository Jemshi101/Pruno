import 'package:flutter_test/flutter_test.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/explore/explore_bloc.dart';
import 'package:pruno/src/application/bloc/explore/explore_event.dart';
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';

import 'fakes.dart';

void main() {
  setUpBlocTests();
  late FakePlatform platform;
  late FakeSpaceRepository space;
  late ExploreBloc bloc;

  final projects = folder('/sys/Projects', 5 << 20, [
    folder('/sys/Projects/app', 4 << 20),
  ]);
  final report = SpaceReport(
    folder('/sys', 8 << 20, [projects, folder('/sys/Temp', 3 << 20)]),
    const [],
    0,
  );
  final group = DuplicateGroup(1 << 20, [
    FileEntryLite('/sys/a/photo.jpg', DateTime(2020)),
    FileEntryLite('/sys/b/photo.jpg', DateTime(2024)),
    FileEntryLite('/sys/c/photo.jpg', DateTime(2025)),
  ]);

  setUp(() {
    platform = FakePlatform();
    space = FakeSpaceRepository(platform)..report = report;
    bloc = ExploreBloc(
      spaceRepository: space,
      driveRepository: fakeDriveRepository(platform),
    );
  });

  tearDown(() => bloc.close());

  test('InitExplore starts on the system drive', () async {
    bloc.add(InitExplore());
    await settle();
    expect(bloc.state.root, '/sys');
  });

  test('AnalyzeSpace stores the report; folders can be opened and left '
      'through the breadcrumbs', () async {
    bloc
      ..add(SetExploreRoot('/sys'))
      ..add(AnalyzeSpace());
    await settle();

    expect(bloc.state.analyzing, isFalse);
    expect(bloc.state.current!.path, '/sys');

    bloc.add(OpenFolder(projects));
    await settle();
    expect(bloc.state.current!.path, '/sys/Projects');

    bloc.add(OpenFolder(projects.children.single));
    await settle();
    expect(bloc.state.path, hasLength(2));

    bloc.add(GoToCrumb(0));
    await settle();
    expect(bloc.state.current!.path, '/sys/Projects');
  });

  test('a failed analysis shows an error', () async {
    space.analyzeError = Exception('no access');
    bloc
      ..add(SetExploreRoot('/sys'))
      ..add(AnalyzeSpace());
    await settle();

    expect(bloc.state.analyzing, isFalse);
    expect(bloc.state.error, contains('no access'));
  });

  test('SelectAllButOldest keeps the first (oldest) copy of each '
      'group', () async {
    space.duplicates = [group];
    bloc
      ..add(SetExploreRoot('/sys'))
      ..add(FindDuplicates());
    await settle();
    expect(bloc.state.duplicates, [group]);

    bloc.add(SelectAllButOldest());
    await settle();
    expect(bloc.state.selected, {'/sys/b/photo.jpg', '/sys/c/photo.jpg'});
    expect(bloc.state.groupsWithNoCopyLeft, isEmpty);

    bloc.add(ToggleFile('/sys/a/photo.jpg', true));
    await settle();
    expect(bloc.state.groupsWithNoCopyLeft, [group]);

    bloc.add(ClearFileSelection());
    await settle();
    expect(bloc.state.selected, isEmpty);
  });

  test('TrashPaths records what moved, keeps failures selected and '
      'reports both', () async {
    final messages = messagesOf(bloc);
    space.trashFails = {'/sys/c/photo.jpg'};
    bloc
      ..add(ToggleFile('/sys/b/photo.jpg', true))
      ..add(ToggleFile('/sys/c/photo.jpg', true))
      ..add(TrashPaths(['/sys/b/photo.jpg', '/sys/c/photo.jpg']));
    await settle();

    expect(space.trashed, ['/sys/b/photo.jpg']);
    expect(bloc.state.removed, {'/sys/b/photo.jpg'});
    expect(bloc.state.selected, {'/sys/c/photo.jpg'});
    expect(messages, [S.current.messageTrashedPartly(1, 1)]);
  });

  test('isDeletable asks the space repository', () {
    space.protected = {'/sys/Windows'};
    expect(bloc.isDeletable('/sys/Windows'), isFalse);
    expect(bloc.isDeletable('/sys/Temp'), isTrue);
  });

  test('ToggleFiles ticks and unticks several files at once', () async {
    bloc.add(ToggleFiles(['/sys/a', '/sys/b'], true));
    await settle();
    expect(bloc.state.selected, {'/sys/a', '/sys/b'});

    bloc.add(ToggleFiles(['/sys/a'], false));
    await settle();
    expect(bloc.state.selected, {'/sys/b'});
  });

  test('ToggleLargestFolder opens and closes a folder', () async {
    bloc.add(ToggleLargestFolder('/sys/Projects'));
    await settle();
    expect(bloc.state.openFolders, {'/sys/Projects'});

    bloc.add(ToggleLargestFolder('/sys/Projects'));
    await settle();
    expect(bloc.state.openFolders, isEmpty);
  });

  test('sort and grouping choices survive a new analysis and a new '
      'root', () async {
    bloc
      ..add(SetExploreRoot('/sys'))
      ..add(SetLargestSort(EntrySort.changed))
      ..add(SetLargestByFolder(false))
      ..add(ToggleLargestFolder('/sys/Projects'))
      ..add(AnalyzeSpace());
    await settle();
    expect(bloc.state.largestSort, EntrySort.changed);
    expect(bloc.state.largestByFolder, isFalse);
    expect(bloc.state.openFolders, isEmpty); // folders reset with the data

    bloc.add(SetExploreRoot('/data'));
    await settle();
    expect(bloc.state.largestSort, EntrySort.changed);
    expect(bloc.state.largestByFolder, isFalse);
  });

  test('duplicate groups open and close, and a new search opens them '
      'all again', () async {
    space.duplicates = [group];
    bloc
      ..add(SetExploreRoot('/sys'))
      ..add(ToggleDuplicateGroup(group.key));
    await settle();
    expect(bloc.state.closedGroups, {'/sys/a/photo.jpg'});

    bloc.add(FindDuplicates());
    await settle();
    expect(bloc.state.closedGroups, isEmpty);
  });

  test('the duplicates sort is kept across a new root', () async {
    bloc
      ..add(SetDuplicatesSort(EntrySort.changed))
      ..add(SetExploreRoot('/data'));
    await settle();
    expect(bloc.state.duplicatesSort, EntrySort.changed);
  });
}
