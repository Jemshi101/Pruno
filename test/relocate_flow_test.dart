import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/application/legacy/relocate_providers.dart';
import 'package:pruno/src/core/app.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

class FakePlatform extends PosixPlatformService {
  FakePlatform(this.a, this.b);
  final String a;
  final String b;
  final env = <String, String?>{};

  @override
  Future<List<DriveInfo>> listDrives() async => [
    DriveInfo(root: a, label: 'System A', totalBytes: 100 << 30, freeBytes: 2 << 30, isSystem: true),
    DriveInfo(root: b, label: 'Data B', totalBytes: 100 << 30, freeBytes: 60 << 30, isSystem: false,
        mediaType: MediaType.hdd),
  ];
  @override
  List<String> protectedPaths(List<DriveInfo> drives) => [a, b];
  @override
  List<String> systemRoots() => const [];
  @override
  Future<bool> isElevated() async => true;
  @override
  Future<Map<String, String?>> getUserEnvironment(List<String> names) async => {for (final n in names) n: env[n]};
  @override
  Future<void> setUserEnvironment(Map<String, String?> values) async {
    values.forEach((k, v) => v == null ? env.remove(k) : env[k] = v);
    envOverrides.addAll(values);
  }

  @override
  Future<Set<String>> runningProcessNames() async => {};
}

/// Pumps while real async work runs, until [done] holds (or ~5 s pass).
Future<void> settleUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    if (i > 3 && done()) break;
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pick a target drive, move a cache, move it back', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    final tmp = Directory.systemTemp.createTempSync('pruno_rflow').resolveSymbolicLinksSync();
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));
    final a = p.join(tmp, 'A');
    final b = p.join(tmp, 'B');
    final cache = p.join(a, 'home', '.gradle');
    File(p.join(cache, 'caches', 'dep.jar'))
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(4096, 1));
    Directory(b).createSync();

    final platform = FakePlatform(a, b);
    final def = CacheLocationDef(
      id: 'gradle',
      name: 'Gradle home',
      envVar: 'PRUNO_TEST_GRADLE_HOME', // a name no CI machine sets
      defaultPath: cache,
      folderName: 'gradle',
      slowOnHdd: true,
    );

    await tester.pumpWidget(ProviderScope(
      overrides: [
        platformServiceProvider.overrideWithValue(platform),
        rulesProvider.overrideWith((ref) async => const []),
        settingsStoreProvider.overrideWithValue(SettingsStore(directory: Directory(p.join(tmp, 'settings')))),
        cacheDefsProvider.overrideWith((ref) async => [def]),
      ],
      child: const PrunoApp(),
    ));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    bool busy() => container.read(relocationJobProvider).running;

    await tester.tap(find.text('Relocate'));
    await settleUntil(tester, () => container.read(cacheStatusesProvider).hasValue);
    expect(find.text('Default location'), findsOneWidget);
    expect(find.text('System drive'), findsOneWidget); // A can't be the target

    await tester.tap(find.text('Data B'));
    await settleUntil(tester, () => container.read(targetRootProvider).value != null);
    expect(find.text(p.join(b, 'Pruno')), findsOneWidget);
    expect(find.text('Slower on HDD'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Move'));
    await tester.pumpAndSettle();
    expect(find.textContaining('The target is a hard disk'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Start'));
    await settleUntil(tester, () => platform.env.containsKey('PRUNO_TEST_GRADLE_HOME') && !busy() &&
        container.read(cacheStatusesProvider).value?.single.record != null);

    expect(find.text('Moved by Pruno'), findsOneWidget);
    final moved = p.join(b, 'Pruno', 'caches', 'gradle');
    expect(platform.env['PRUNO_TEST_GRADLE_HOME'], moved);
    expect(File(p.join(moved, 'caches', 'dep.jar')).existsSync(), isTrue);
    expect(Directory(cache).existsSync(), isFalse);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Move back'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start'));
    await settleUntil(tester, () => !busy() && container.read(cacheStatusesProvider).value?.single.record == null);

    expect(find.text('Default location'), findsOneWidget);
    expect(platform.env.containsKey('PRUNO_TEST_GRADLE_HOME'), isFalse);
    expect(File(p.join(cache, 'caches', 'dep.jar')).existsSync(), isTrue);
  });
}
