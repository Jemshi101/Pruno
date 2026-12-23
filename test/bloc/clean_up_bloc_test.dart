import 'package:flutter_test/flutter_test.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_bloc.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_event.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_state.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';

import 'fakes.dart';

void main() {
  setUpBlocTests();
  late FakePlatform platform;
  late FakeCleanupRepository cleanup;
  late CleanUpBloc bloc;

  setUp(() {
    platform = FakePlatform();
    cleanup = FakeCleanupRepository(platform);
    bloc = CleanUpBloc(
      cleanupRepository: cleanup,
      driveRepository: fakeDriveRepository(platform),
    );
  });

  tearDown(() => bloc.close());

  test('ScanDrives scans the chosen roots, stores the results and tells '
      'the UI', () async {
    cleanup.results = [testResult(), testResult(name: 'Other', bytes: 1024)];
    final events = uiEventsOf(bloc);
    final statuses = <ScanStatus>[];
    bloc.stream.listen((s) => statuses.add(s.status));

    bloc.add(ScanDrives({'/sys'}));
    await settle();

    expect(cleanup.scannedRoots, {'/sys'});
    expect(statuses.first, ScanStatus.scanning);
    expect(bloc.state.status, ScanStatus.scanned);
    expect(bloc.state.roots, {'/sys'});
    expect(bloc.state.totalBytes, 3072);
    expect(bloc.state.selectedBytes, 3072);
    expect(bloc.state.canClean, isTrue);
    expect(events.single, isA<ScanCompleted>());
  });

  test('a failed scan goes back to idle with an error', () async {
    cleanup.scanError = Exception('disk gone');
    final events = uiEventsOf(bloc);

    bloc.add(ScanDrives({'/sys'}));
    await settle();

    expect(bloc.state.status, ScanStatus.idle);
    expect(bloc.state.error, contains('disk gone'));
    expect(events, isEmpty);
  });

  test('ScanAgain repeats the last scan with the same roots', () async {
    bloc.add(ScanDrives({'/sys', '/data'}));
    await settle();
    cleanup.scannedRoots = null;

    bloc.add(ScanAgain());
    await settle();
    expect(cleanup.scannedRoots, {'/sys', '/data'});
  });

  test('ToggleResult and ToggleItem change what is selected', () async {
    final result = testResult();
    cleanup.results = [result];
    bloc.add(ScanDrives({'/sys'}));
    await settle();

    bloc.add(ToggleItem(result.items.single, false));
    await settle();
    expect(bloc.state.selectedBytes, 0);
    expect(bloc.state.canClean, isFalse);

    bloc.add(ToggleItem(result.items.single, true));
    bloc.add(ToggleResult(result, false));
    await settle();
    expect(bloc.state.selectedResults, isEmpty);
    expect(bloc.state.canClean, isFalse);
  });

  test('CleanSelected follows the dry-run switch and reports the '
      'result', () async {
    cleanup.results = [testResult()];
    final events = uiEventsOf(bloc);
    bloc.add(ScanDrives({'/sys'}));
    await settle();

    expect(bloc.state.dryRun, isTrue); // dry run is the default
    bloc.add(CleanSelected());
    await settle();
    expect(cleanup.cleanedDryRuns, [true]);
    expect(bloc.state.status, ScanStatus.cleaned);
    expect(bloc.state.report!.freedBytes, 2048);
    expect(events.last, isA<CleanCompleted>());

    bloc.add(SetDryRun(false));
    bloc.add(CleanSelected());
    await settle();
    expect(cleanup.cleanedDryRuns, [true, false]);
    expect((events.last as CleanCompleted).report.dryRun, isFalse);
  });

  test('a failed clean returns to the results and shows a dialog', () async {
    cleanup.results = [testResult()];
    cleanup.cleanError = Exception('access denied');
    final dialogs = dialogsOf(bloc);
    bloc.add(ScanDrives({'/sys'}));
    await settle();

    bloc.add(CleanSelected());
    await settle();
    expect(bloc.state.status, ScanStatus.scanned);
    expect(dialogs.single, S.current.errCleaningFailed(cleanup.cleanError!));
  });

  group('inside an item', () {
    FolderEntry dir(String path, int bytes) =>
        FolderEntry(path: path, isDir: true, bytes: bytes, files: 2);
    late RuleResult result;
    late ScanItem item;

    setUp(() async {
      result = testResult(bytes: 100, name: 'C');
      item = result.items.single;
      cleanup
        ..results = [result]
        ..folders = {
          item.path: [dir('${item.path}/a', 70), dir('${item.path}/b', 30)],
          '${item.path}/a': [dir('${item.path}/a/1', 70)],
        };
      bloc.add(ScanDrives({'/sys'}));
      await settle();
    });

    test('ToggleExpanded lists a folder once and can close it', () async {
      bloc.add(ToggleExpanded(result, item.path));
      await settle();
      expect(bloc.state.expanded, {item.path});
      expect(bloc.state.entries[item.path], hasLength(2));

      bloc
        ..add(ToggleExpanded(result, item.path))
        ..add(ToggleExpanded(result, item.path));
      await settle();
      expect(bloc.state.expanded, {item.path});
      expect(cleanup.listed, [item.path]); // listed only once
    });

    test('ToggleEntry keeps an entry and lowers the selected size', () async {
      bloc.add(ToggleExpanded(result, item.path));
      await settle();
      bloc.add(ToggleEntry(item, '${item.path}/b', 30, false));
      await settle();
      expect(item.kept, {'${item.path}/b': 30});
      expect(bloc.state.selectedBytes, 70);

      bloc.add(ToggleItem(item, true)); // ticking the item selects all again
      await settle();
      expect(item.kept, isEmpty);
      expect(bloc.state.selectedBytes, 100);
    });

    test('DeleteEntry deletes now, shrinks the sizes above and drops the '
        'entry', () async {
      final messages = messagesOf(bloc);
      bloc
        ..add(ToggleExpanded(result, item.path))
        ..add(ToggleExpanded(result, '${item.path}/a'));
      await settle();
      cleanup.deleteFreed = 70;

      bloc.add(DeleteEntry(result, item, '${item.path}/a'));
      await settle();

      expect(cleanup.deletedPaths, ['${item.path}/a']);
      expect(item.sizeBytes, 30);
      expect(
        bloc.state.entries[item.path]!.map((e) => e.path),
        ['${item.path}/b'],
      );
      expect(bloc.state.entries.containsKey('${item.path}/a'), isFalse);
      expect(bloc.state.deleting, isEmpty);
      expect(messages, [S.current.messageDeletedEntry('a', bytesText(70))]);
      expect(bloc.state.report, isNull); // nothing ran as a full clean
    });

    test('a partly failed delete keeps the entry with its new size', () async {
      bloc.add(ToggleExpanded(result, item.path));
      await settle();
      cleanup
        ..deleteFreed = 50
        ..deleteFailed = 3;

      bloc.add(DeleteEntry(result, item, '${item.path}/a'));
      await settle();
      final a = bloc.state.entries[item.path]!.first;
      expect(a.bytes, 20);
      expect(item.sizeBytes, 50);
    });

    test(
      'deleting everything in an item removes it from the results',
      () async {
        cleanup.deleteFreed = 100;
        bloc.add(DeleteEntry(result, item, item.path));
        await settle();
        expect(bloc.state.results, isEmpty);
      },
    );

    test('SetEntrySort switches the order', () async {
      bloc.add(SetEntrySort(EntrySort.changed));
      await settle();
      expect(bloc.state.sort, EntrySort.changed);
    });
  });
}
