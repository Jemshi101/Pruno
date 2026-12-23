import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/bloc/clean_up/clean_up_bloc.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

import 'helpers/pump_app.dart';

/// A fake platform with one drive rooted in a temp folder.
class FakePlatform extends PosixPlatformService {
  FakePlatform(this.root);
  final String root;

  @override
  Future<List<DriveInfo>> listDrives() async => [
    DriveInfo(
      root: root,
      label: 'Test drive',
      totalBytes: 100 << 30,
      freeBytes: 3 << 30,
      isSystem: true,
    ),
  ];

  @override
  List<String> protectedPaths(List<DriveInfo> drives) => [root];

  @override
  Future<bool> isElevated() async => true;
}

/// Lets real async work (isolates, file IO) finish while pumping frames.
Future<void> settleWork(WidgetTester tester) =>
    settleUntil(tester, () => !blocOf<CleanUpBloc>(tester).state.busy);

void main() {
  testWidgets('scan, review, dry run, then clean', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    final tmp = Directory.systemTemp
        .createTempSync('dr_ui')
        .resolveSymbolicLinksSync();
    final cache = Directory(p.join(tmp, 'cache'))..createSync();
    final junk = File(p.join(cache.path, 'junk.bin'))
      ..writeAsBytesSync(List.filled(2048, 0));
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));

    final rule = CleanupRule(
      id: 'test-cache',
      name: 'Test cache',
      category: 'Developer caches',
      description: 'A cache for testing',
      scope: RuleScope.system,
      type: RuleType.folderContents,
      paths: [cache.path],
    );

    await pumpPruno(
      tester,
      platform: FakePlatform(tmp),
      settingsStore: SettingsStore(
        directory: Directory(p.join(tmp, 'settings')),
      ),
      rules: [rule],
    );
    expect(find.text('Test drive'), findsOneWidget);
    expect(find.text('Scan 1 drive'), findsOneWidget);

    await tester.tap(find.text('Scan 1 drive'));
    await settleWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Test cache'), findsOneWidget);
    expect(find.text('Up to 2.0 KB can be freed'), findsOneWidget);

    // Dry run (the default) deletes nothing.
    await tester.tap(find.text('Preview 2.0 KB'));
    await settleWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Dry run: 2.0 KB would be freed'), findsOneWidget);
    expect(junk.existsSync(), isTrue);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Real clean asks for confirmation, then deletes.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clean 2.0 KB'));
    await tester.pumpAndSettle();
    expect(find.text('Delete 2.0 KB?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await settleWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('2.0 KB freed'), findsOneWidget);
    expect(junk.existsSync(), isFalse);
    expect(cache.existsSync(), isTrue);
  });

  testWidgets('open a cache, keep one folder, delete another, then clean', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    final tmp = Directory.systemTemp
        .createTempSync('dr_ui_tree')
        .resolveSymbolicLinksSync();
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));
    final cache = p.join(tmp, 'cache');
    File write(String rel, int bytes) => File(p.join(cache, rel))
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(bytes, 1));
    final keepMe = write('keep-me/data.bin', 3072);
    final dropMe = write('drop-me/data.bin', 2048);
    final other = write('other/data.bin', 1024);

    await pumpPruno(
      tester,
      platform: FakePlatform(tmp),
      settingsStore: SettingsStore(
        directory: Directory(p.join(tmp, 'settings')),
      ),
      rules: [
        CleanupRule(
          id: 'test-cache',
          name: 'Test cache',
          category: 'Developer caches',
          description: 'A cache for testing',
          scope: RuleScope.system,
          type: RuleType.folderContents,
          paths: [cache],
        ),
      ],
    );
    await tester.tap(find.text('Scan 1 drive'));
    await settleWork(tester);

    // Open the rule card, then the cache folder itself.
    await tester.tap(find.text('Test cache'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show what is inside'));
    await settleUntil(
      tester,
      () => find.text('keep-me').evaluate().isNotEmpty,
    );
    expect(find.text('drop-me'), findsOneWidget);
    expect(find.textContaining('Changed today'), findsWidgets);

    // Keep one folder: the selection drops by its size.
    final keepRow = find
        .ancestor(
          of: find.text('keep-me'),
          matching: find.byType(Row),
        )
        .first;
    await tester.tap(
      find.descendant(of: keepRow, matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Preview 3.0 KB'), findsOneWidget);

    // Delete another one now, after confirming.
    final dropRow = find
        .ancestor(
          of: find.text('drop-me'),
          matching: find.byType(Row),
        )
        .first;
    await tester.tap(
      find.descendant(of: dropRow, matching: find.byTooltip('Delete')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete drop-me?'), findsOneWidget);
    await tester.tap(find.text('Delete now'));
    await settleUntil(tester, () => !dropMe.existsSync());
    expect(dropMe.existsSync(), isFalse);
    expect(find.text('drop-me'), findsNothing);
    expect(find.text('Preview 1.0 KB'), findsOneWidget);

    // A real clean removes the rest but leaves the kept folder. First let
    // the "Deleted" message close; it covers the action bar.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clean 1.0 KB'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await settleWork(tester);

    expect(other.existsSync(), isFalse);
    expect(keepMe.existsSync(), isTrue);
  });
}
