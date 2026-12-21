import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/legacy/explore_providers.dart';
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/core/app.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';

class FakePlatform extends PosixPlatformService {
  FakePlatform(this.root);
  final String root;
  final trashed = <String>[];

  @override
  Future<List<DriveInfo>> listDrives() async => [
    DriveInfo(root: root, label: 'Test drive', totalBytes: 100 << 30, freeBytes: 3 << 30, isSystem: true),
  ];

  @override
  List<String> protectedPaths(List<DriveInfo> drives) => [root];

  @override
  List<String> systemRoots() => [p.join(root, 'system')];

  @override
  Future<bool> isElevated() async => true;

  @override
  Future<Map<String, String>> moveToTrash(List<String> paths) async {
    for (final x in paths) {
      File(x).deleteSync();
      trashed.add(x);
    }
    return {};
  }
}

Future<void> settleExplore(WidgetTester tester) async {
  final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    if (i > 2 && !container.read(exploreControllerProvider).busy) break;
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('analyze space, drill in, remove duplicate copies', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    final tmp = Directory.systemTemp.createTempSync('pruno_flow').resolveSymbolicLinksSync();
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));
    File write(String rel, int bytes, int fill) =>
        File(p.join(tmp, rel))
          ..createSync(recursive: true)
          ..writeAsBytesSync(List.filled(bytes, fill));
    final original = write('Projects/photo.jpg', 3 << 20, 5);
    final copy = write('Downloads/photo (1).jpg', 3 << 20, 5);
    write('Projects/notes.bin', 2 << 20, 6);
    // Make the original clearly the oldest.
    original.setLastModifiedSync(DateTime(2020));

    final platform = FakePlatform(tmp);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        platformServiceProvider.overrideWithValue(platform),
        rulesProvider.overrideWith((ref) async => const []),
      ],
      child: const PrunoApp(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Analyze'));
    await settleExplore(tester);

    // Projects (5 MB) is the biggest tile/list entry; open it.
    expect(find.text('Projects'), findsWidgets);
    await tester.tap(find.widgetWithText(ListTile, 'Projects'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'photo.jpg'), findsOneWidget);

    // Duplicates: select all but the oldest, then move to the trash.
    await tester.tap(find.text('Duplicates'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Find duplicates'));
    await settleExplore(tester);
    expect(find.textContaining('1 groups'), findsOneWidget);

    await tester.tap(find.text('Select all but the oldest copy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 selected'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Move to Recycle Bin'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Move to Recycle Bin').last);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settleExplore(tester);

    expect(platform.trashed, [p.normalize(copy.path)]);
    expect(original.existsSync(), isTrue);
    expect(copy.existsSync(), isFalse);
  });
}
