import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/data/automation/auto_tasks.dart';
import 'package:pruno/src/data/cleanup/rule_loader.dart';
import 'package:pruno/src/data/fs/cold_folders.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

class FakePlatform extends PosixPlatformService {
  FakePlatform(this.freeBytes);
  int freeBytes;

  @override
  Future<List<DriveInfo>> listDrives() async => [
    DriveInfo(
      root: '/',
      label: 'System',
      totalBytes: 500 << 30,
      freeBytes: freeBytes,
      isSystem: true,
    ),
  ];
}

void main() {
  late Directory tmp;
  setUp(
    () => tmp = Directory(
      Directory.systemTemp
          .createTempSync('pruno_auto')
          .resolveSymbolicLinksSync(),
    ),
  );
  tearDown(() => tmp.deleteSync(recursive: true));

  group('scheduled cleanup rules', () {
    final rules = parseRules(
      File('assets/rules/windows.json').readAsStringSync(),
    );
    List<String> ids(AutomationSettings s, {bool elevated = false}) =>
        AutoTasks.eligibleRules(
          rules,
          s,
          elevated: elevated,
        ).map((r) => r.id).toList();

    test('only safe folder cleanups by default', () {
      final chosen = ids(const AutomationSettings());
      expect(chosen, contains('user-temp'));
      expect(chosen, contains('chrome-cache'));
      for (final r in rules.where((r) => chosen.contains(r.id))) {
        expect(r.risk, Risk.safe, reason: r.id);
        expect(r.type, RuleType.folderContents, reason: r.id);
      }
      // Admin-only rules need an elevated task.
      expect(chosen, isNot(contains('windows-temp')));
      expect(
        ids(const AutomationSettings(), elevated: true),
        contains('windows-temp'),
      );
    });

    test('package caches only when opted in, and never risky ones', () {
      expect(ids(const AutomationSettings()), isNot(contains('npm-cache')));
      final withDev = ids(const AutomationSettings(includeDevCaches: true));
      expect(
        withDev,
        containsAll(['npm-cache', 'yarn-cache', 'gradle-wrapper']),
      );
      // These need IDEs closed or a person's decision: never unattended.
      for (final id in [
        'gradle-caches',
        'pub-cache',
        'nuget',
        'jetbrains-cache',
        'hibernation',
        'component-store',
        'recycle-bin',
        'project-artifacts',
        'docker-prune',
        'wsl-compact',
      ]) {
        expect(withDev, isNot(contains(id)), reason: id);
        expect(
          ids(const AutomationSettings(includeDevCaches: true), elevated: true),
          isNot(contains(id)),
          reason: id,
        );
      }
    });
  });

  test(
    'low-space alert fires below the threshold, at most every 12 hours',
    () async {
      final store = SettingsStore(directory: tmp);
      await store.setAutomation(
        const AutomationSettings(lowSpaceAlert: true, thresholdGb: 20),
      );
      final platform = FakePlatform(50 << 30);
      final tasks = AutoTasks(platform: platform, store: store, log: (_) {});
      final t0 = DateTime(2026, 12, 1, 9);

      expect(await tasks.checkSpace(now: t0), isNull); // 50 GB free: fine
      platform.freeBytes = 8 << 30;
      expect(await tasks.checkSpace(now: t0), contains('8.0 GB'));
      expect(
        await tasks.checkSpace(now: t0.add(const Duration(hours: 3))),
        isNull,
      );
      expect(
        await tasks.checkSpace(now: t0.add(const Duration(hours: 13))),
        isNotNull,
      );
    },
  );

  test('settings round-trip', () async {
    final store = SettingsStore(directory: tmp);
    expect((await store.automation()).autoClean, isFalse);
    await store.setTargetRoot('/x/Pruno');
    await store.setAutomation(
      const AutomationSettings(
        autoClean: true,
        frequency: CleanFrequency.daily,
        hour: 3,
      ),
    );
    final s = await store.automation();
    expect([s.autoClean, s.frequency, s.hour], [true, CleanFrequency.daily, 3]);
    expect(await store.targetRoot(), '/x/Pruno'); // other settings kept
  });

  group('rarely used folders', () {
    final old = DateTime.now().subtract(const Duration(days: 200));
    void write(String rel, int bytes, {DateTime? at}) {
      final f = File(p.join(tmp.path, rel))
        ..createSync(recursive: true)
        ..writeAsBytesSync(List.filled(bytes, 1));
      if (at != null) f.setLastModifiedSync(at);
    }

    List<ColdFolder> find({List<String> protectedPaths = const []}) =>
        findColdFolders(
          roots: [tmp.path],
          excludeNames: const {},
          caseInsensitive: false,
          cutoff: DateTime.now().subtract(const Duration(days: 90)),
          minBytes: 1000,
          protectedPaths: protectedPaths,
        );

    test(
      'reports the biggest cold folder, not its sub-folders or warm ones',
      () {
        write('Projects/old-app/src/a.bin', 3000, at: old);
        write('Projects/old-app/build/b.bin', 3000, at: old);
        write('Projects/new-app/a.bin', 5000); // touched today
        write('Projects/tiny-old/a.bin', 10, at: old); // too small
        final cold = find();
        expect(cold.map((c) => p.relative(c.path, from: tmp.path)), [
          p.join('Projects', 'old-app'),
        ]);
        expect(cold.single.bytes, 6000);
      },
    );

    test('a protected parent is skipped but its children can be suggested', () {
      write('Downloads/old-isos/x.iso', 5000, at: old);
      write('Downloads/y.zip', 10, at: old);
      final cold = find(protectedPaths: [p.join(tmp.path, 'Downloads')]);
      expect(cold.map((c) => p.basename(c.path)), ['old-isos']);
    });
  });
}
