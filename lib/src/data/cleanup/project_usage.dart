import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/cleanup/rule_loader.dart';
import 'package:pruno/src/data/fs/package_versions.dart';
import 'package:pruno/src/data/platform/platform_service.dart';

/// Reads the lock files in [projectFolders] (in an isolate), plus the ones
/// that always count as in use: globally activated pub tools and the
/// Flutter SDK's own packages.
Future<ProjectUsage> readProjectUsage(
  PlatformService platform,
  List<String> projectFolders,
) {
  final pubCaches = resolvePaths(
    const [
      '%PUB_CACHE%',
      r'$PUB_CACHE',
      r'%LOCALAPPDATA%\Pub\Cache',
      '~/.pub-cache',
    ],
    expand: platform.expandVariables,
    caseInsensitive: platform.caseInsensitivePaths,
  ).where(FileSystemEntity.isDirectorySync).toList();
  final flutterRoot = _flutterRoot(platform);
  return Isolate.run(
    () => findProjectUsage(
      projectFolders,
      extraPubLocks: [
        for (final c in pubCaches) ...alwaysUsedPubLocks(pubCache: c),
        if (flutterRoot != null)
          ...alwaysUsedPubLocks(flutterRoot: flutterRoot),
      ],
    ),
  );
}

/// The Flutter SDK in use: FLUTTER_ROOT, or the one `flutter` on PATH
/// comes from.
String? _flutterRoot(PlatformService platform) {
  final env = Platform.environment;
  final fromEnv = env['FLUTTER_ROOT'];
  if (fromEnv != null && isFlutterSdk(fromEnv)) return fromEnv;
  final path = env['PATH'] ?? env['Path'] ?? '';
  for (final dir in path.split(platform.pathListSeparator)) {
    for (final exe in const ['flutter', 'flutter.bat']) {
      final file = File(p.join(dir, exe));
      if (!file.existsSync()) continue;
      try {
        final sdk = p.dirname(p.dirname(file.resolveSymbolicLinksSync()));
        if (isFlutterSdk(sdk)) return sdk;
      } on FileSystemException {
        continue;
      }
    }
  }
  return null;
}
