import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/fs/fs_ops.dart';
import '../core/models.dart';
import '../core/relocation/relocation_models.dart';
import '../core/relocation/relocator.dart';
import '../core/settings_store.dart';
import 'providers.dart';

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
