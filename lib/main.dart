import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/platform/platform_service.dart';
import 'core/settings_store.dart';
import 'headless.dart';
import 'state/providers.dart';
import 'state/relocate_providers.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Started by the OS scheduler: do the job without a window, then quit.
  if (args.contains('--auto-clean') || args.contains('--check-space')) {
    await runHeadless(args);
    exit(0);
  }

  // Exclusions must be in place before anything can be cleaned or moved.
  final platform = createPlatformService();
  final store = SettingsStore();
  platform.userExclusions.addAll(await store.exclusions());

  runApp(ProviderScope(
    overrides: [
      platformServiceProvider.overrideWithValue(platform),
      settingsStoreProvider.overrideWithValue(store),
    ],
    child: const PrunoApp(),
  ));
}
