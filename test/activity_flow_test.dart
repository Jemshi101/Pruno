import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/data/core/repository_provider.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

import 'explore_flow_test.dart' show FakePlatform;
import 'helpers/pump_app.dart';

void main() {
  testWidgets('activity: kinds, filter, search, and show a path', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    final tmp = Directory.systemTemp
        .createTempSync('pruno_activity')
        .resolveSymbolicLinksSync();
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));
    final folder = Directory(p.join(tmp, 'Old'))..createSync();
    final platform = FakePlatform(tmp);
    await pumpPruno(
      tester,
      platform: platform,
      settingsStore: SettingsStore(
        directory: Directory(p.join(tmp, 'settings')),
      ),
    );
    provideActivityLogRepository()
      ..add('Moved folder /home/me/Old → ${folder.path} (link left behind)')
      ..add('Cleaning failed: disk busy')
      ..add('npm cache [/]: Freed 12.0 MB');
    await tester.tap(find.text('Activity'));
    await settleUntil(tester, () => find.text('Today').evaluate().isNotEmpty);

    expect(find.text('Today'), findsOneWidget);
    expect(find.textContaining('Problems · 1'), findsWidgets);
    expect(find.textContaining('Moves · 1'), findsOneWidget);

    // Only problems.
    await tester.tap(find.widgetWithText(FilterChip, 'Problems · 1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('disk busy'), findsOneWidget);
    expect(find.textContaining('npm cache'), findsNothing);

    // All again, then search.
    await tester.tap(find.widgetWithText(FilterChip, 'All · 3'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'npm');
    await tester.pumpAndSettle();
    expect(find.textContaining('npm cache'), findsOneWidget);
    expect(find.textContaining('disk busy'), findsNothing);
    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();

    // The move's destination exists: show it in the file manager.
    await tester.tap(find.byTooltip('Show in file manager'));
    await settleUntil(tester, () => platform.revealed.isNotEmpty);
    expect(platform.revealed, [folder.path]);

    // Close and reopen today.
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.textContaining('disk busy'), findsNothing);
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.textContaining('disk busy'), findsOneWidget);
  });
}
