import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/bloc/explore/explore_bloc.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

import 'helpers/pump_app.dart';

class FakePlatform extends PosixPlatformService {
  FakePlatform(this.root);
  final String root;
  final trashed = <String>[];
  final revealed = <String>[];

  @override
  Future<void> reveal(String path) async => revealed.add(path);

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
  List<String> systemRoots() => [p.join(root, 'system')];

  @override
  Future<bool> isElevated() async => true;

  @override
  Future<Map<String, String>> moveToTrash(List<String> paths) async {
    for (final x in paths) {
      FileSystemEntity.isDirectorySync(x)
          ? Directory(x).deleteSync(recursive: true)
          : File(x).deleteSync();
      trashed.add(x);
    }
    return {};
  }
}

Future<void> settleExplore(WidgetTester tester) =>
    settleUntil(tester, () => !blocOf<ExploreBloc>(tester).state.busy);

/// The platform's word for the bin, as the app shows it.
final _bin = Platform.isWindows ? 'Recycle Bin' : 'Trash';
final _moveToBin = 'Move to $_bin';

void main() {
  testWidgets('analyze space, drill in, remove duplicate copies', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    final tmp = Directory.systemTemp
        .createTempSync('pruno_flow')
        .resolveSymbolicLinksSync();
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));
    File write(String rel, int bytes, int fill) => File(p.join(tmp, rel))
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(bytes, fill));
    final original = write('Projects/photo.jpg', 3 << 20, 5);
    final copy = write('Downloads/photo (1).jpg', 3 << 20, 5);
    write('Projects/notes.bin', 2 << 20, 6);
    // Make the original clearly the oldest.
    original.setLastModifiedSync(DateTime(2020));

    final platform = FakePlatform(tmp);
    await pumpPruno(
      tester,
      platform: platform,
      settingsStore: SettingsStore(
        directory: Directory(p.join(tmp, 'settings')),
      ),
    );

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Analyze'));
    await settleExplore(tester);

    // Projects (5 MB) is the biggest tile/list entry; open it.
    expect(find.text('Projects'), findsWidgets);
    await tester.tap(_mapRow('Projects'));
    await tester.pumpAndSettle();
    expect(_mapRow('photo.jpg'), findsOneWidget);

    // Duplicates: select all but the oldest, then move to the trash.
    await tester.tap(find.text('Duplicates'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Find duplicates'));
    await settleExplore(tester);
    expect(find.textContaining('1 groups'), findsOneWidget);

    await tester.tap(find.text('Select all but the oldest copy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 selected'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, _moveToBin));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(
        find.widgetWithText(FilledButton, _moveToBin).last,
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settleExplore(tester);

    expect(platform.trashed, [p.normalize(copy.path)]);
    expect(original.existsSync(), isTrue);
    expect(copy.existsSync(), isFalse);
  });

  testWidgets('space map list: dates, open in place, sort, tick and move '
      'several to the bin', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    final tmp = Directory.systemTemp
        .createTempSync('pruno_map')
        .resolveSymbolicLinksSync();
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));
    File write(String rel, int bytes, DateTime changed) =>
        File(p.join(tmp, rel))
          ..createSync(recursive: true)
          ..writeAsBytesSync(List.filled(bytes, 1))
          ..setLastModifiedSync(changed);
    write('Old/a/one.bin', 3 << 20, DateTime(2021));
    write('Old/b/two.bin', 2 << 20, DateTime(2022));
    write('New/three.bin', 4 << 20, DateTime.now());

    final platform = FakePlatform(tmp);
    await pumpPruno(
      tester,
      platform: platform,
      settingsStore: SettingsStore(
        directory: Directory(p.join(tmp, 'settings')),
      ),
    );
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Analyze'));
    await settleExplore(tester);
    final bloc = blocOf<ExploreBloc>(tester);

    // Folders carry the date of the newest file inside.
    final old = bloc.state.current!.children.firstWhere((c) => c.name == 'Old');
    expect(old.modified, DateTime(2022));

    // By size Old (5 MB) is first; by oldest change too.
    double top(String name) => tester.getTopLeft(_mapRow(name)).dy;
    expect(top('Old'), lessThan(top('New')));
    await tester.tap(find.text('Oldest change first'));
    await tester.pumpAndSettle();
    expect(top('Old'), lessThan(top('New')));
    await tester.tap(find.text('Size'));
    await tester.pumpAndSettle();

    // Open Old in place: its folders show indented, without leaving the root.
    await tester.tap(
      find.descendant(
        of: _mapRow('Old'),
        matching: find.byTooltip('Show what is inside'),
      ),
    );
    await tester.pumpAndSettle();
    expect(_mapRow('a'), findsOneWidget);
    expect(bloc.state.path, isEmpty);

    // Tick a, then New; ticking Old replaces a.
    Future<void> tick(String name) async {
      await tester.tap(
        find.descendant(of: _mapRow(name), matching: find.byType(Checkbox)),
      );
      await tester.pumpAndSettle();
    }

    await tick('a');
    await tick('New');
    expect(find.textContaining('2 selected · 7.0 MB'), findsOneWidget);
    await tick('Old');
    expect(bloc.state.mapToTrash.toSet(), {
      p.join(tmp, 'Old'),
      p.join(tmp, 'New'),
    });
    expect(find.textContaining('2 selected · 9.0 MB'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, _moveToBin));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, _moveToBin).last);
    await settleUntil(tester, () => platform.trashed.length == 2);
    await tester.pumpAndSettle();

    expect(platform.trashed.toSet(), {p.join(tmp, 'Old'), p.join(tmp, 'New')});
    expect(_mapRow('Old'), findsNothing);
    expect(_mapRow('New'), findsNothing);
    expect(bloc.state.mapSelected, isEmpty);
    expect(bloc.state.current!.size, 0);
  });

  testWidgets('largest files: grouped by folder, tick a folder, sort, and '
      "move single files or a folder's files to the Recycle Bin", (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    final tmp = Directory.systemTemp
        .createTempSync('pruno_largest')
        .resolveSymbolicLinksSync();
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));
    File write(String rel, int mb, DateTime modified) => File(p.join(tmp, rel))
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(mb << 20, 1))
      ..setLastModifiedSync(modified);
    final oldClip = write('Projects/old-clip.mp4', 12, DateTime(2023, 4, 2));
    final build = write('Projects/build.zip', 11, DateTime(2026, 12, 2));
    final iso = write('Downloads/setup.iso', 15, DateTime(2025, 6, 3));
    final sys = write('system/pagefile.sys', 20, DateTime(2026, 12, 4));

    final platform = FakePlatform(tmp);
    await pumpPruno(
      tester,
      platform: platform,
      settingsStore: SettingsStore(
        directory: Directory(p.join(tmp, 'settings')),
      ),
    );
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Analyze'));
    await settleExplore(tester);
    await tester.tap(find.text('Largest files'));
    await tester.pumpAndSettle();

    // Grouped by folder, biggest folder first; the files are hidden.
    final projects = p.join(tmp, 'Projects');
    expect(find.text(projects), findsOneWidget);
    expect(find.textContaining('2 files'), findsOneWidget);
    expect(find.text('old-clip.mp4'), findsNothing);

    Finder rowOf(String text) =>
        find.ancestor(of: find.text(text), matching: find.byType(Row)).first;

    // Ticking the folder ticks both of its files.
    await tester.tap(
      find.descendant(of: rowOf(projects), matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 selected · 23.0 MB'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();

    // Open it; sort by oldest change puts the 2023 clip first.
    await tester.tap(
      find.descendant(
        of: rowOf(projects),
        matching: find.byTooltip('Show what is inside'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('build.zip'), findsOneWidget);
    await tester.tap(find.text('Oldest change first'));
    await tester.pumpAndSettle();
    final clipY = tester.getCenter(find.text('old-clip.mp4')).dy;
    final buildY = tester.getCenter(find.text('build.zip')).dy;
    expect(clipY, lessThan(buildY));
    expect(find.textContaining('years ago'), findsWidgets);

    // The protected folder can't be ticked or moved.
    final system = p.join(tmp, 'system');
    final sysTrash = tester.widget<IconButton>(
      find.descendant(
        of: rowOf(system),
        matching: find.widgetWithIcon(IconButton, Icons.delete_outline),
      ),
    );
    expect(sysTrash.onPressed, isNull);

    // One file from its own row, after confirming.
    await tester.tap(
      find.descendant(
        of: rowOf('old-clip.mp4'),
        matching: find.byTooltip(_moveToBin),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Move old-clip.mp4 to the $_bin?'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(
        find.widgetWithText(FilledButton, _moveToBin).last,
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settleUntil(tester, () => !oldClip.existsSync());
    expect(platform.trashed, [p.normalize(oldClip.path)]);
    expect(build.existsSync(), isTrue);

    // A whole folder's files from the folder row.
    final downloads = p.join(tmp, 'Downloads');
    await tester.tap(
      find.descendant(
        of: rowOf(downloads),
        matching: find.byTooltip(_moveToBin),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Only the large files listed'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(
        find.widgetWithText(FilledButton, _moveToBin).last,
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settleUntil(tester, () => !iso.existsSync());
    expect(iso.existsSync(), isFalse);
    expect(Directory(downloads).existsSync(), isTrue);
    expect(sys.existsSync(), isTrue);

    // The flat list shows every remaining file with its folder.
    await tester.tap(find.text('All files'));
    await tester.pumpAndSettle();
    expect(find.text('pagefile.sys'), findsOneWidget);
    expect(find.text('build.zip'), findsOneWidget);
    expect(find.text('setup.iso'), findsNothing);
  });

  testWidgets('duplicates: tick a group, move one copy, keep the oldest of '
      'a group, and never move files ticked in another tab', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    final tmp = Directory.systemTemp
        .createTempSync('pruno_dupes')
        .resolveSymbolicLinksSync();
    addTearDown(() => Directory(tmp).deleteSync(recursive: true));
    File write(String rel, int bytes, int fill, DateTime modified) =>
        File(p.normalize(p.join(tmp, rel)))
          ..createSync(recursive: true)
          ..writeAsBytesSync(List.filled(bytes, fill))
          ..setLastModifiedSync(modified);
    // Three copies of a photo, oldest in Photos. (Not 'Pictures': on macOS
    // the duplicate search skips the Photos library folders.)
    final photo = write('Photos/photo.jpg', 2 << 20, 1, DateTime(2022, 5, 2));
    final copyA = write(
      'Downloads/photo.jpg',
      2 << 20,
      1,
      DateTime(2025, 1, 2),
    );
    final copyB = write('Desktop/photo.jpg', 2 << 20, 1, DateTime(2026, 2, 2));
    // Two copies of a driver; the oldest sits in a protected folder.
    final sysDriver = write(
      'system/driver.cab',
      3 << 20,
      2,
      DateTime(2021, 3, 3),
    );
    final driverCopy = write(
      'Downloads/driver.cab',
      3 << 20,
      2,
      DateTime(2026, 3, 3),
    );
    // A big unique file to tick in Largest files.
    final big = write('Videos/big.mkv', 11 << 20, 3, DateTime(2024, 4, 4));

    final platform = FakePlatform(tmp);
    await pumpPruno(
      tester,
      platform: platform,
      settingsStore: SettingsStore(
        directory: Directory(p.join(tmp, 'settings')),
      ),
    );
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Analyze'));
    await settleExplore(tester);

    Finder rowOf(String text) =>
        find.ancestor(of: find.text(text), matching: find.byType(Row)).first;
    Future<void> confirmTrash() async {
      await tester.runAsync(() async {
        await tester.tap(
          find.widgetWithText(FilledButton, _moveToBin).last,
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
    }

    // Tick a big file in Largest files (flat list).
    await tester.tap(find.text('Largest files'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All files'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: rowOf('big.mkv'), matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Duplicates'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Find duplicates'));
    await settleExplore(tester);
    expect(find.text('photo.jpg'), findsOneWidget); // the group row
    expect(find.text(photo.path), findsOneWidget);
    expect(find.textContaining('oldest copy ·'), findsNWidgets(2));
    expect(find.text('Tick files to remove them'), findsOneWidget);

    // Ticking the group selects every copy but the oldest.
    await tester.tap(
      find.descendant(of: rowOf('photo.jpg'), matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 selected · 4.0 MB'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();

    // One copy from its own row.
    await tester.tap(
      find.descendant(
        of: rowOf(copyB.path),
        matching: find.byTooltip(_moveToBin),
      ),
    );
    await tester.pumpAndSettle();
    await confirmTrash();
    await settleUntil(tester, () => !copyB.existsSync());
    expect(platform.trashed, [copyB.path]);

    // The driver group keeps the protected copy, though it is the oldest.
    await tester.tap(
      find.descendant(
        of: rowOf('driver.cab'),
        matching: find.byTooltip(
          'Keep the oldest copy, move the others to the $_bin',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('This copy stays: ${sysDriver.path}'),
      findsOneWidget,
    );
    await confirmTrash();
    await settleUntil(tester, () => !driverCopy.existsSync());
    expect(sysDriver.existsSync(), isTrue);
    expect(find.text('driver.cab'), findsNothing); // no duplicates left

    // The bar moves only ticked copies, not the file ticked in Largest.
    await tester.tap(
      find.descendant(of: rowOf(copyA.path), matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 selected · 2.0 MB'), findsOneWidget);
    // Let the queued "Moved" messages close; they cover the bar.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.widgetWithText(FilledButton, _moveToBin));
    await tester.pumpAndSettle();
    expect(find.text('Move photo.jpg to the $_bin?'), findsOneWidget);
    await confirmTrash();
    await settleUntil(tester, () => !copyA.existsSync());
    expect(big.existsSync(), isTrue);
    expect(photo.existsSync(), isTrue);
    expect(platform.trashed, [copyB.path, driverCopy.path, copyA.path]);
  });
}

/// The row named [name] in the list beside the space map.
Finder _mapRow(String name) => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('mapRow:') &&
      p.basename((w.key! as ValueKey<String>).value.substring(7)) == name,
);
