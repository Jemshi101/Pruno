import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/data/fs/cold_folders.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocator.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

final settingsStoreProvider = Provider<SettingsStore>((ref) => SettingsStore());

final relocatorProvider = Provider<Relocator>((ref) => Relocator(
      ref.watch(platformServiceProvider),
      ref.watch(settingsStoreProvider),
      log: ref.read(activityLogProvider.notifier).add,
    ));

/// The folder moved data goes to, e.g. `D:\Pruno`. Persisted.
class TargetRoot extends AsyncNotifier<String?> {
  @override
  Future<String?> build() => ref.watch(settingsStoreProvider).targetRoot();

  Future<void> set(String? root) async {
    await ref.read(settingsStoreProvider).setTargetRoot(root);
    state = AsyncData(root);
  }
}

final targetRootProvider = AsyncNotifierProvider<TargetRoot, String?>(TargetRoot.new);

final cacheDefsProvider = FutureProvider<List<CacheLocationDef>>((ref) async {
  final asset = ref.watch(platformServiceProvider).relocationAsset;
  final data = jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>;
  return [
    for (final c in data['caches'] as List) CacheLocationDef.fromJson(c as Map<String, dynamic>),
  ];
});

final cacheStatusesProvider = FutureProvider<List<CacheStatus>>((ref) async {
  final defs = await ref.watch(cacheDefsProvider.future);
  return ref.watch(relocatorProvider).cacheStatuses(defs);
});

/// Size of a folder, measured in the background.
final folderSizeProvider = FutureProvider.family<int, String>((ref, path) async {
  final size = await Isolate.run(() => measure(path));
  return size.bytes;
});

final relocationRecordsProvider = FutureProvider<List<RelocationRecord>>(
  (ref) => ref.watch(settingsStoreProvider).relocations(),
);

class JobState {
  const JobState({this.running = false, this.title = '', this.step = ''});
  final bool running;
  final String title;
  final String step;
}

/// Runs one move at a time and exposes its current step to the UI.
class RelocationJob extends Notifier<JobState> {
  @override
  JobState build() => const JobState();

  Future<void> _run(String title, Future<void> Function(StepCallback onStep) body) async {
    if (state.running) throw RelocationException('Another move is still running.');
    state = JobState(running: true, title: title, step: 'Starting…');
    try {
      await body((s) => state = JobState(running: true, title: title, step: s));
    } finally {
      state = const JobState();
      ref.invalidate(cacheStatusesProvider);
      ref.invalidate(relocationRecordsProvider);
      ref.invalidate(drivesProvider);
      ref.invalidate(wslDistrosProvider);
    }
  }

  Future<void> moveCache(CacheStatus status, {bool force = false}) async {
    final target = await ref.read(targetRootProvider.future);
    if (target == null) throw RelocationException('Pick a target drive first.');
    final drives = await ref.read(drivesProvider.future);
    await _run('Moving ${status.def.name}', (onStep) async {
      await ref.read(relocatorProvider).moveCache(status, target, drives, force: force, onStep: onStep);
    });
  }

  Future<void> moveFolder(String source, {bool leaveLink = true}) async {
    final target = await ref.read(targetRootProvider.future);
    if (target == null) throw RelocationException('Pick a target drive first.');
    final drives = await ref.read(drivesProvider.future);
    await _run('Moving $source', (onStep) async {
      await ref.read(relocatorProvider).moveFolder(source, target, drives, leaveLink: leaveLink, onStep: onStep);
    });
  }

  Future<void> moveWsl(WslDistro distro) async {
    final target = await ref.read(targetRootProvider.future);
    if (target == null) throw RelocationException('Pick a target drive first.');
    final drives = await ref.read(drivesProvider.future);
    await _run('Moving WSL ${distro.name}', (onStep) async {
      await ref.read(relocatorProvider).moveWsl(distro, target, drives, onStep: onStep);
    });
    ref.invalidate(wslDistrosProvider);
  }

  Future<void> undo(RelocationRecord record, {List<String> programs = const [], bool force = false}) async {
    final drives = await ref.read(drivesProvider.future);
    await _run('Moving back ${record.source}', (onStep) async {
      await ref.read(relocatorProvider).undo(record, drives, programs: programs, force: force, onStep: onStep);
    });
  }
}

final relocationJobProvider = NotifierProvider<RelocationJob, JobState>(RelocationJob.new);

/// Why a drive can't be used as the target, or null if it can.
String? targetDriveProblem(DriveInfo d) {
  if (d.isSystem) return 'System drive';
  if (d.health == DriveHealth.unhealthy) return 'Unhealthy disk';
  if (d.freeBytes < d.totalBytes * 0.1) return 'Less than 10% free';
  return null;
}

final wslDistrosProvider = FutureProvider<List<WslDistro>>(
  (ref) => ref.watch(platformServiceProvider).listWslDistros(),
);

class ColdFoldersState {
  const ColdFoldersState({this.searching = false, this.folders, this.error});
  final bool searching;
  final List<ColdFolder>? folders;
  final String? error;
}

/// Searches the system drive for big folders unused for a long time.
class ColdFolders extends Notifier<ColdFoldersState> {
  @override
  ColdFoldersState build() => const ColdFoldersState();

  Future<void> find() async {
    if (state.searching) return;
    state = const ColdFoldersState(searching: true);
    try {
      final platform = ref.read(platformServiceProvider);
      final drives = await ref.read(drivesProvider.future);
      final days = (await ref.read(settingsStoreProvider).automation()).coldDays;
      final system = drives.where((d) => d.isSystem).firstOrNull;
      if (system == null) throw RelocationException('System drive not found.');
      final folders = await _findCold(
        platform.walkRoots(system),
        platform.walkExcludes,
        platform.caseInsensitivePaths,
        DateTime.now().subtract(Duration(days: days)),
        [...platform.protectedPaths(drives), ...platform.userExclusions],
        platform.systemRoots(),
      );
      state = ColdFoldersState(folders: [for (final f in folders) if (!platform.touchesExclusion(f.path)) f]);
      ref.read(activityLogProvider.notifier).add('Found ${folders.length} folders unused for $days+ days');
    } catch (e) {
      state = ColdFoldersState(error: '$e');
    }
  }

  void forget(String path) {
    final f = state.folders;
    if (f != null) state = ColdFoldersState(folders: f.where((x) => x.path != path).toList());
  }
}

Future<List<ColdFolder>> _findCold(List<String> roots, Set<String> excludes, bool ci, DateTime cutoff,
        List<String> protectedPaths, List<String> systemRoots) =>
    Isolate.run(() => findColdFolders(
          roots: roots,
          excludeNames: excludes,
          caseInsensitive: ci,
          cutoff: cutoff,
          protectedPaths: protectedPaths,
          systemRoots: systemRoots,
        ));

final coldFoldersProvider = NotifierProvider<ColdFolders, ColdFoldersState>(ColdFolders.new);

/// Automation settings; saving also registers the OS scheduled tasks.
class Automation extends AsyncNotifier<AutomationSettings> {
  @override
  Future<AutomationSettings> build() => ref.watch(settingsStoreProvider).automation();

  /// Saves and applies [value]. Returns an error message, or null.
  Future<String?> save(AutomationSettings value) async {
    final platform = ref.read(platformServiceProvider);
    final elevated = await ref.read(elevatedProvider.future);
    final error = await platform.applySchedule(value, elevated: elevated);
    await ref.read(settingsStoreProvider).setAutomation(value);
    state = AsyncData(value);
    ref.read(activityLogProvider.notifier).add(error == null
        ? 'Automation saved: cleanup ${value.autoClean ? '${value.frequency.name} at ${value.hour}:00' : 'off'}, '
            'low-space alert ${value.lowSpaceAlert ? 'below ${value.thresholdGb} GB' : 'off'}'
        : 'Automation saved, but scheduling failed: $error');
    return error;
  }
}

final automationProvider = AsyncNotifierProvider<Automation, AutomationSettings>(Automation.new);

/// Folders never cleaned or moved. Changes apply immediately.
class Exclusions extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() async {
    final list = await ref.watch(settingsStoreProvider).exclusions();
    final platform = ref.read(platformServiceProvider);
    platform.userExclusions
      ..clear()
      ..addAll(list);
    return list;
  }

  Future<void> _set(List<String> list) async {
    await ref.read(settingsStoreProvider).setExclusions(list);
    ref.read(platformServiceProvider).userExclusions
      ..clear()
      ..addAll(list);
    state = AsyncData(list);
  }

  Future<void> add(String path) async {
    final list = state.value ?? const [];
    if (list.contains(path)) return;
    await _set([...list, path]);
    ref.read(activityLogProvider.notifier).add('Excluded from cleaning and moving: $path');
  }

  Future<void> remove(String path) async {
    await _set([...?state.value]..remove(path));
    ref.read(activityLogProvider.notifier).add('No longer excluded: $path');
  }
}

final exclusionsProvider = AsyncNotifierProvider<Exclusions, List<String>>(Exclusions.new);
