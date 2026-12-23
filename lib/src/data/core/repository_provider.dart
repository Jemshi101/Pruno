import 'package:flutter/foundation.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/data/cleanup/cleanup_repository.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/links/link_repository.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocation_repository.dart';
import 'package:pruno/src/data/settings/settings_repository.dart';
import 'package:pruno/src/data/settings/settings_store.dart';
import 'package:pruno/src/data/space/space_repository.dart';

PlatformService? _platformService;
SettingsStore? _settingsStore;
List<CleanupRule>? _rules;
List<CacheLocationDef>? _cacheDefs;
ActivityLogRepository? _activityLogRepository;
DriveRepository? _driveRepository;
CleanupRepository? _cleanupRepository;
SpaceRepository? _spaceRepository;
RelocationRepository? _relocationRepository;
SettingsRepository? _settingsRepository;
LinkRepository? _linkRepository;

PlatformService providePlatformService() {
  return _platformService ??= createPlatformService();
}

SettingsStore provideSettingsStore() {
  return _settingsStore ??= SettingsStore();
}

ActivityLogRepository provideActivityLogRepository() {
  return _activityLogRepository ??= ActivityLogRepository();
}

DriveRepository provideDriveRepository() {
  return _driveRepository ??= DriveRepository(
    platformService: providePlatformService(),
  );
}

CleanupRepository provideCleanupRepository() {
  return _cleanupRepository ??= CleanupRepository(
    platformService: providePlatformService(),
    settingsStore: provideSettingsStore(),
    activityLog: provideActivityLogRepository(),
    rulesOverride: _rules,
  );
}

SpaceRepository provideSpaceRepository() {
  return _spaceRepository ??= SpaceRepository(
    platformService: providePlatformService(),
    activityLog: provideActivityLogRepository(),
  );
}

RelocationRepository provideRelocationRepository() {
  return _relocationRepository ??= RelocationRepository(
    platformService: providePlatformService(),
    settingsStore: provideSettingsStore(),
    activityLog: provideActivityLogRepository(),
    cacheDefsOverride: _cacheDefs,
  );
}

SettingsRepository provideSettingsRepository() {
  return _settingsRepository ??= SettingsRepository(
    platformService: providePlatformService(),
    settingsStore: provideSettingsStore(),
    activityLog: provideActivityLogRepository(),
  );
}

LinkRepository provideLinkRepository() {
  return _linkRepository ??= LinkRepository(
    platformService: providePlatformService(),
    settingsStore: provideSettingsStore(),
    activityLog: provideActivityLogRepository(),
  );
}

///Should Only Be Used for writing Test Cases.
///Replaces the data sources and forgets every repository built from them.
@visibleForTesting
void overrideDataSources({
  PlatformService? platformService,
  SettingsStore? settingsStore,
  List<CleanupRule>? rules,
  List<CacheLocationDef>? cacheDefs,
}) {
  _platformService = platformService;
  _settingsStore = settingsStore;
  _rules = rules;
  _cacheDefs = cacheDefs;
  _activityLogRepository = null;
  _driveRepository = null;
  _cleanupRepository = null;
  _spaceRepository = null;
  _relocationRepository = null;
  _settingsRepository = null;
  _linkRepository = null;
}
