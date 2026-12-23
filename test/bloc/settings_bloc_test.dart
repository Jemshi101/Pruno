import 'package:flutter_test/flutter_test.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/settings/settings_bloc.dart';
import 'package:pruno/src/application/bloc/settings/settings_event.dart';
import 'package:pruno/src/data/settings/settings_repository.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

import 'fakes.dart';

void main() {
  setUpBlocTests();
  late FakePlatform platform;
  late SettingsStore store;
  late SettingsBloc bloc;

  setUp(() {
    platform = FakePlatform()..elevated = false;
    store = tempSettingsStore();
    bloc = SettingsBloc(
      settingsRepository: SettingsRepository(
        platformService: platform,
        settingsStore: store,
        activityLog: tempActivityLog(),
      ),
      cleanupRepository: FakeCleanupRepository(platform),
      driveRepository: fakeDriveRepository(platform),
    );
  });

  tearDown(() => bloc.close());

  test('LoadSettings reads saved settings, exclusions and admin '
      'status', () async {
    await store.setAutomation(const AutomationSettings(thresholdGb: 30));
    await store.setExclusions(['/sys/Keep']);
    bloc.add(LoadSettings());
    await waitFor(() => bloc.state.saved != null);

    expect(bloc.state.current!.thresholdGb, 30);
    expect(bloc.state.exclusions, ['/sys/Keep']);
    expect(bloc.state.isElevated, isFalse);
    expect(bloc.state.isDirty, isFalse);
  });

  test('edits stay a draft until saved or discarded', () async {
    bloc.add(LoadSettings());
    await waitFor(() => bloc.state.saved != null);

    bloc.add(EditAutomation(bloc.state.current!.copyWith(autoClean: true)));
    await settle();
    expect(bloc.state.isDirty, isTrue);
    expect(bloc.state.current!.autoClean, isTrue);

    bloc.add(DiscardAutomation());
    await settle();
    expect(bloc.state.isDirty, isFalse);
    expect(bloc.state.current!.autoClean, isFalse);
    expect(platform.schedules, isEmpty);
  });

  test('SaveAutomation applies the schedule, stores the settings and '
      'confirms', () async {
    final messages = messagesOf(bloc);
    bloc.add(LoadSettings());
    await waitFor(() => bloc.state.saved != null);
    final edited = bloc.state.current!.copyWith(autoClean: true, hour: 3);

    bloc
      ..add(EditAutomation(edited))
      ..add(SaveAutomation());
    await waitFor(() => messages.isNotEmpty);

    expect(platform.schedules.single.hour, 3);
    expect((await store.automation()).autoClean, isTrue);
    expect(bloc.state.isDirty, isFalse);
    expect(bloc.state.saved!.hour, 3);
    expect(messages, [S.current.messageSaved]);
  });

  test('a schedule error is reported, but the settings are still '
      'saved', () async {
    platform.scheduleError = 'schtasks failed';
    final messages = messagesOf(bloc);
    bloc.add(LoadSettings());
    await waitFor(() => bloc.state.saved != null);

    bloc
      ..add(EditAutomation(bloc.state.current!.copyWith(autoClean: true)))
      ..add(SaveAutomation());
    await waitFor(() => messages.isNotEmpty);

    expect((await store.automation()).autoClean, isTrue);
    expect(messages, [S.current.messageSavedScheduleFailed('schtasks failed')]);
  });

  test('RunScheduledCleanupNow reports what it freed', () async {
    final messages = messagesOf(bloc);
    bloc.add(RunScheduledCleanupNow());
    await waitFor(() => messages.isNotEmpty);

    expect(bloc.state.runningNow, isFalse);
    expect(messages, [S.current.messageScheduledFreed(bytesText(2048))]);
  });

  test('exclusions can be added once and removed', () async {
    bloc
      ..add(AddExclusion('/sys/Keep'))
      ..add(AddExclusion('/sys/Keep'))
      ..add(AddExclusion('/sys/Also'));
    await waitFor(() => bloc.state.exclusions.length == 2);
    expect(bloc.state.exclusions, ['/sys/Keep', '/sys/Also']);
    expect(platform.userExclusions, hasLength(2));

    bloc.add(RemoveExclusion('/sys/Keep'));
    await waitFor(() => bloc.state.exclusions.length == 1);
    expect(bloc.state.exclusions, ['/sys/Also']);
    expect(await store.exclusions(), ['/sys/Also']);
  });
}
