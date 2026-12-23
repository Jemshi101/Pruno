import 'package:pruno/src/application/bloc/activity/activity_bloc.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_bloc.dart';
import 'package:pruno/src/application/bloc/drives/drives_bloc.dart';
import 'package:pruno/src/application/bloc/explore/explore_bloc.dart';
import 'package:pruno/src/application/bloc/home/home_bloc.dart';
import 'package:pruno/src/application/bloc/links/links_bloc.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_bloc.dart';
import 'package:pruno/src/application/bloc/settings/settings_bloc.dart';
import 'package:pruno/src/data/core/repository_provider.dart';

HomeBloc provideHomeBloc() {
  return HomeBloc(driveRepository: provideDriveRepository());
}

DrivesBloc provideDrivesBloc() {
  return DrivesBloc(driveRepository: provideDriveRepository());
}

CleanUpBloc provideCleanUpBloc() {
  return CleanUpBloc(
    cleanupRepository: provideCleanupRepository(),
    driveRepository: provideDriveRepository(),
  );
}

ExploreBloc provideExploreBloc() {
  return ExploreBloc(
    spaceRepository: provideSpaceRepository(),
    driveRepository: provideDriveRepository(),
  );
}

RelocateBloc provideRelocateBloc() {
  return RelocateBloc(
    relocationRepository: provideRelocationRepository(),
    spaceRepository: provideSpaceRepository(),
    settingsRepository: provideSettingsRepository(),
    driveRepository: provideDriveRepository(),
  );
}

LinksBloc provideLinksBloc() {
  return LinksBloc(
    linkRepository: provideLinkRepository(),
    driveRepository: provideDriveRepository(),
  );
}

ActivityBloc provideActivityBloc() {
  return ActivityBloc(
    activityLogRepository: provideActivityLogRepository(),
    driveRepository: provideDriveRepository(),
  );
}

SettingsBloc provideSettingsBloc() {
  return SettingsBloc(
    settingsRepository: provideSettingsRepository(),
    cleanupRepository: provideCleanupRepository(),
    driveRepository: provideDriveRepository(),
  );
}
