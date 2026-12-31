import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/platform/posix/system_info.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocator.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

class RelocationRepository {
  RelocationRepository({
    required this.platformService,
    required this.settingsStore,
    required this.activityLog,
    this.cacheDefsOverride,
  }) : _relocator = Relocator(
         platformService,
         settingsStore,
         log: activityLog.add,
       );

  final PlatformService platformService;
  final SettingsStore settingsStore;
  final ActivityLogRepository activityLog;
  final Relocator _relocator;

  /// Cache definitions to use instead of the bundled ones (tests).
  final List<CacheLocationDef>? cacheDefsOverride;
  List<CacheLocationDef>? _defs;

  Future<String?> targetRoot() => settingsStore.targetRoot();

  Future<void> setTargetRoot(String? root) => settingsStore.setTargetRoot(root);

  String? driveOf(String path, List<DriveInfo> drives) =>
      platformService.driveOf(path, drives);

  Future<List<CacheLocationDef>> cacheDefs() async {
    if (_defs != null) return _defs!;
    final override = cacheDefsOverride;
    if (override != null) return _defs = override;
    final asset = await rootBundle.loadString(platformService.relocationAsset);
    final data = jsonDecode(asset) as Map<String, dynamic>;
    return _defs = [
      for (final c in data['caches'] as List)
        CacheLocationDef.fromJson(c as Map<String, dynamic>),
    ];
  }

  Future<List<CacheStatus>> cacheStatuses() async =>
      await _relocator.cacheStatuses(await cacheDefs());

  /// Size of a folder, measured in the background.
  Future<int> folderSize(String path) async {
    final size = await Isolate.run(() => measure(path));
    return size.bytes;
  }

  Future<List<RelocationRecord>> records() => settingsStore.relocations();

  Future<List<WslDistro>> wslDistros() => platformService.listWslDistros();

  Future<RelocationRecord> moveCache(
    CacheStatus status,
    String target,
    List<DriveInfo> drives, {
    bool force = false,
    required StepCallback onStep,
  }) => _relocator.moveCache(
    status,
    target,
    drives,
    force: force,
    onStep: onStep,
  );

  Future<RelocationRecord> moveFolder(
    String source,
    String target,
    List<DriveInfo> drives, {
    bool leaveLink = true,
    required StepCallback onStep,
  }) => _relocator.moveFolder(
    source,
    target,
    drives,
    leaveLink: leaveLink,
    onStep: onStep,
  );

  Future<RelocationRecord> moveWsl(
    WslDistro distro,
    String target,
    List<DriveInfo> drives, {
    required StepCallback onStep,
  }) => _relocator.moveWsl(distro, target, drives, onStep: onStep);

  Future<void> undo(
    RelocationRecord record,
    List<DriveInfo> drives, {
    List<String> programs = const [],
    bool force = false,
    required StepCallback onStep,
  }) => _relocator.undo(
    record,
    drives,
    programs: programs,
    force: force,
    onStep: onStep,
  );
}

enum TargetDriveProblem { systemDrive, unhealthy, lowSpace, limitedFileSystem }

/// Why a drive can't be used as the move target, or null if it can.
/// On macOS and Linux, exFAT, FAT and NTFS drives are refused: moved tools
/// would lose their executable permission.
TargetDriveProblem? targetDriveProblem(DriveInfo d, {bool? posix}) {
  if (d.isSystem) return TargetDriveProblem.systemDrive;
  if (d.health == DriveHealth.unhealthy) return TargetDriveProblem.unhealthy;
  if ((posix ?? !Platform.isWindows) && isLimitedFileSystem(d.fileSystem)) {
    return TargetDriveProblem.limitedFileSystem;
  }
  if (d.freeBytes < d.totalBytes * 0.1) return TargetDriveProblem.lowSpace;
  return null;
}
