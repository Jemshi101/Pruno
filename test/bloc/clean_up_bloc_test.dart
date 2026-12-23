import 'package:flutter_test/flutter_test.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_bloc.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_event.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_state.dart';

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
}
