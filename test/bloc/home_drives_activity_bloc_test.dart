import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/activity/activity_bloc.dart';
import 'package:pruno/src/application/bloc/activity/activity_event.dart';
import 'package:pruno/src/application/bloc/drives/drives_bloc.dart';
import 'package:pruno/src/application/bloc/drives/drives_event.dart';
import 'package:pruno/src/application/bloc/home/home_bloc.dart';
import 'package:pruno/src/application/bloc/home/home_event.dart';
import 'package:pruno/src/application/bloc/home/home_state.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/model/models.dart';

import 'fakes.dart';

void main() {
  setUpBlocTests();
  late FakePlatform platform;
  late DriveRepository drives;

  setUp(() {
    platform = FakePlatform();
    drives = fakeDriveRepository(platform);
  });

  group('HomeBloc', () {
    blocTest<HomeBloc, HomeState>(
      'NavigateTo switches the tab',
      build: () => HomeBloc(driveRepository: drives),
      act: (bloc) => bloc
        ..add(NavigateTo(HomeTab.explore))
        ..add(NavigateTo(HomeTab.settings)),
      expect: () => [
        isA<HomeState>().having((s) => s.tab, 'tab', HomeTab.explore),
        isA<HomeState>().having((s) => s.tab, 'tab', HomeTab.settings),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'RevealInFileManager asks the platform to show the path',
      build: () => HomeBloc(driveRepository: drives),
      act: (bloc) => bloc.add(RevealInFileManager('/sys/cache')),
      verify: (_) => expect(platform.revealed, ['/sys/cache']),
    );
  });

  group('DrivesBloc', () {
    test('LoadDrives reads drives and admin status; the system drive is '
        'selected by default', () async {
      platform.elevated = false;
      final bloc = DrivesBloc(driveRepository: drives)..add(LoadDrives());
      await settle();

      expect(bloc.state.isElevated, isFalse);
      expect(bloc.state.driveList.map((d) => d.root), ['/sys', '/data']);
      expect(bloc.state.selection, {'/sys'});
      expect(bloc.state.loadError, isNull);
      await bloc.close();
    });

    test('RefreshDrives pushes new drive data into the state', () async {
      final bloc = DrivesBloc(driveRepository: drives)..add(LoadDrives());
      await settle();
      platform.drives = [
        const DriveInfo(
          root: '/sys',
          label: 'System',
          totalBytes: 100 << 30,
          freeBytes: 50 << 30,
          isSystem: true,
        ),
      ];
      bloc.add(RefreshDrives());
      await settle();

      expect(bloc.state.driveList.single.freeBytes, 50 << 30);
      await bloc.close();
    });

    test('a drive read error becomes loadError, and a later success '
        'clears it', () async {
      platform.drivesError = Exception('no access');
      final bloc = DrivesBloc(driveRepository: drives)..add(LoadDrives());
      await settle();

      expect(bloc.state.loadError, contains('no access'));
      expect(bloc.state.driveList, isEmpty);

      platform.drivesError = null;
      bloc.add(RefreshDrives());
      await settle();
      expect(bloc.state.loadError, isNull);
      expect(bloc.state.driveList, hasLength(2));
      await bloc.close();
    });

    test('ToggleDrive adds and removes drives from the selection', () async {
      final bloc = DrivesBloc(driveRepository: drives)..add(LoadDrives());
      await settle();

      bloc.add(ToggleDrive('/data'));
      await settle();
      expect(bloc.state.selection, {'/sys', '/data'});

      bloc.add(ToggleDrive('/sys'));
      await settle();
      expect(bloc.state.selection, {'/data'});
      await bloc.close();
    });

    test('RestartAsAdmin shows a message only when the relaunch '
        'fails', () async {
      final bloc = DrivesBloc(driveRepository: drives);
      final messages = messagesOf(bloc);

      bloc.add(RestartAsAdmin());
      await settle();
      expect(messages, isEmpty);

      platform.relaunchResult = false;
      bloc.add(RestartAsAdmin());
      await settle();
      expect(messages, [S.current.errRestartAsAdmin]);
      await bloc.close();
    });
  });

  group('ActivityBloc', () {
    test('LoadActivity follows the activity log', () async {
      final log = tempActivityLog();
      final bloc = ActivityBloc(
        activityLogRepository: log,
        driveRepository: drives,
      )..add(LoadActivity());
      await settle();
      expect(bloc.state.entries, isEmpty);

      log.add('Cleaned 2 KB');
      await settle();
      expect(
        bloc.state.entries.map((e) => e.message),
        contains('Cleaned 2 KB'),
      );
      await log.flush();
      await bloc.close();
    });

    test('OpenLogFile creates the log file if needed and reveals it', () async {
      final log = tempActivityLog();
      final bloc = ActivityBloc(
        activityLogRepository: log,
        driveRepository: drives,
      )..add(OpenLogFile());
      await waitFor(() => platform.revealed.isNotEmpty);

      expect(log.file.existsSync(), isTrue);
      expect(platform.revealed, [log.file.path]);
      await bloc.close();
    });
  });
}
