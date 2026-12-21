import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'headless.dart';

Future<void> main(List<String> args) async {
  // Started by the OS scheduler: do the job without a window, then quit.
  if (args.contains('--auto-clean') || args.contains('--check-space')) {
    WidgetsFlutterBinding.ensureInitialized();
    await runHeadless(args);
    exit(0);
  }
  runApp(const ProviderScope(child: PrunoApp()));
}
