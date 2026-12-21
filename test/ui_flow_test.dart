import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/core/app.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';

/// A fake platform with one drive rooted in a temp folder.
class FakePlatform extends PosixPlatformService {
  FakePlatform(this.root);
  final String root;

  @override
  Future<List<DriveInfo>> listDrives() async => [
    DriveInfo(root: root, label: 'Test drive', totalBytes: 100 << 30, freeBytes: 3 << 30, isSystem: true),
  ];

  @override
  List<String> protectedPaths(List<DriveInfo> drives) => [root];

  @override
  Future<bool> isElevated() async => true;
}

/// Lets real async work (isolates, file IO) finish while pumping frames.
Future<void> settleWork(WidgetTester tester) async {
  final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    if (i > 2 && !container.read(scanControllerProvider).busy) break;
  }
}

void main() {
  testWidgets('scan, review, dry run, then clean', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    final tmp = Directory.systemTemp.createTempSync('dr_ui').resolveSymbolicLinksSync();
    final cache = Directory(p.join(tmp, 'cache'))..createSync();
    final junk = File(p.join(cache.path, 'junk.bin'))..writeAsBytesSync(List.filled(2048, 0));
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

    await tester.pumpWidget(ProviderScope(
      overrides: [
        platformServiceProvider.overrideWithValue(FakePlatform(tmp)),
        rulesProvider.overrideWith((ref) async => [rule]),
      ],
      child: const PrunoApp(),
    ));
    await tester.pumpAndSettle();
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
}
