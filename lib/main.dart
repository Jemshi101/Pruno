import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/application/legacy/relocate_providers.dart';
import 'package:pruno/src/core/app.dart';
import 'package:pruno/src/core/headless.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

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
