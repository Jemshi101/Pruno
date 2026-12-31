/// Finds package versions in developer caches that no project uses, by
/// reading the lock files of the user's project folders. Plain functions,
/// so they can run in an isolate.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/fs/fs_ops.dart';

/// Caches whose packages are kept one folder per version.
enum PackageEcosystem { pub, nuget, gradleWrapper }

/// What the lock files in the project folders say is in use.
class ProjectUsage {
  ProjectUsage({
    this.pub = const {},
    this.nuget = const {},
    this.gradle = const {},
    this.pubProjects = 0,
    this.nugetProjects = 0,
    this.gradleProjects = 0,
    this.pubWithoutLock = const [],
  });

  /// `name-version`, as pub names its cache folders.
  final Set<String> pub;

  /// `id/version`, lower case, as NuGet names its cache folders.
  final Set<String> nuget;

  /// Wrapper distribution names, e.g. `gradle-8.7-all`.
  final Set<String> gradle;

  final int pubProjects;
  final int nugetProjects;
  final int gradleProjects;

  /// Dart/Flutter projects with a pubspec.yaml but no pubspec.lock: what
  /// they need is unknown until `pub get` runs in them.
  final List<String> pubWithoutLock;

  int projectsFor(PackageEcosystem e) => switch (e) {
    PackageEcosystem.pub => pubProjects,
    PackageEcosystem.nuget => nugetProjects,
    PackageEcosystem.gradleWrapper => gradleProjects,
  };
}

/// Folders never worth searching for lock files.
const _skipDirs = {
  '.git',
  '.hg',
  '.svn',
  'node_modules',
  '.dart_tool',
  'build',
  'Pods',
  '.gradle',
  '.idea',
  '.vs',
  '.venv',
  'venv',
  '__pycache__',
  'DerivedData',
  'ephemeral',
  '.symlinks',
  '.plugin_symlinks',
};

/// Searches [roots] (and everything below them) for lock files. [extraPubLocks]
/// are pubspec.lock files used too, such as globally activated tools.
ProjectUsage findProjectUsage(
  List<String> roots, {
  List<String> extraPubLocks = const [],
}) {
  final pub = <String>{};
  final nuget = <String>{};
  final gradle = <String>{};
  var pubProjects = 0;
  var nugetProjects = 0;
  var gradleProjects = 0;
  final withoutLock = <String>[];
  final seen = <String>{};

  void readPubLock(String file) {
    try {
      pub.addAll(parsePubLock(File(file).readAsStringSync()));
    } on FileSystemException {
      // unreadable: skip
    } on FormatException {
      // damaged: skip
    }
  }

  void walk(Directory dir, {bool insideSdk = false}) {
    List<FileSystemEntity> entries;
    try {
      entries = dir.listSync(followLinks: false);
    } on FileSystemException {
      return;
    }
    final names = {for (final e in entries) p.basename(e.path)};
    final inSdk = insideSdk || isFlutterSdk(dir.path);
    if (names.contains('pubspec.yaml')) {
      if (names.contains('pubspec.lock')) {
        pubProjects++;
        readPubLock(p.join(dir.path, 'pubspec.lock'));
      } else if (!inSdk && !_isTemplate(dir.path)) {
        withoutLock.add(dir.path);
      }
    }
    if (names.contains('packages.lock.json')) {
      try {
        nuget.addAll(
          parseNugetLock(
            File(p.join(dir.path, 'packages.lock.json')).readAsStringSync(),
          ),
        );
        nugetProjects++;
      } on Object {
        // not readable or not JSON: skip
      }
    }
    for (final e in entries) {
      if (e is! Directory) continue;
      final name = p.basename(e.path);
      if (name == 'obj') {
        final assets = File(p.join(e.path, 'project.assets.json'));
        if (assets.existsSync()) {
          try {
            nuget.addAll(parseNugetAssets(assets.readAsStringSync()));
            nugetProjects++;
          } on Object {
            // skip
          }
        }
        continue;
      }
      if (name == 'gradle') {
        final props = File(
          p.join(e.path, 'wrapper', 'gradle-wrapper.properties'),
        );
        if (props.existsSync()) {
          final dist = parseGradleWrapper(props.readAsStringSync());
          if (dist != null) {
            gradle.add(dist);
            gradleProjects++;
          }
        }
      }
      if (_skipDirs.contains(name)) continue;
      walk(e, insideSdk: inSdk);
    }
  }

  for (final root in roots) {
    final key = p.normalize(root);
    if (!seen.add(key)) continue;
    if (Directory(root).existsSync()) walk(Directory(root));
  }
  extraPubLocks.forEach(readPubLock);
  return ProjectUsage(
    pub: pub,
    nuget: nuget,
    gradle: gradle,
    pubProjects: pubProjects,
    nugetProjects: nugetProjects,
    gradleProjects: gradleProjects,
    pubWithoutLock: withoutLock,
  );
}

/// Templates have pubspecs without lock files on purpose.
bool _isTemplate(String path) => p.split(path).contains('templates');

/// A Flutter SDK checkout: its many packages are not the user's projects.
bool isFlutterSdk(String path) =>
    File(p.join(path, 'bin', 'internal', 'engine.version')).existsSync() ||
    Directory(p.join(path, 'packages', 'flutter_tools')).existsSync();

/// pubspec.lock files that always count as in use: globally activated
/// tools in the pub cache at [pubCache], and the Flutter SDK at
/// [flutterRoot] (its tool and packages).
List<String> alwaysUsedPubLocks({String? pubCache, String? flutterRoot}) {
  final out = <String>[];
  void collect(String dir, int depth) {
    if (depth < 0) return;
    List<FileSystemEntity> entries;
    try {
      entries = Directory(dir).listSync(followLinks: false);
    } on FileSystemException {
      return;
    }
    for (final e in entries) {
      final name = p.basename(e.path);
      if (e is File && name == 'pubspec.lock') out.add(e.path);
      if (e is Directory && !_skipDirs.contains(name)) {
        collect(e.path, depth - 1);
      }
    }
  }

  if (pubCache != null) collect(p.join(pubCache, 'global_packages'), 1);
  if (flutterRoot != null) {
    collect(p.join(flutterRoot, 'packages'), 2);
    collect(p.join(flutterRoot, 'dev'), 2);
  }
  return out;
}

/// `name-version` of every hosted package in a pubspec.lock.
Set<String> parsePubLock(String text) {
  final used = <String>{};
  String? name;
  String? source;
  String? version;
  void flush() {
    if (name != null && version != null && source == 'hosted') {
      used.add('$name-$version');
    }
  }

  for (final line in const LineSplitter().convert(text)) {
    final pkg = RegExp(r'^  ([A-Za-z0-9_]+):\s*$').firstMatch(line);
    if (pkg != null) {
      flush();
      name = pkg[1];
      source = null;
      version = null;
      continue;
    }
    if (!line.startsWith('    ') || line.startsWith('      ')) {
      if (!line.startsWith('  ')) {
        flush();
        name = null;
      }
      continue;
    }
    final kv = RegExp(r'^    (\w+): "?([^"]*)"?\s*$').firstMatch(line);
    if (kv == null) continue;
    if (kv[1] == 'source') source = kv[2];
    if (kv[1] == 'version') version = kv[2];
  }
  flush();
  return used;
}

/// `id/version` (lower case) of every package in a project.assets.json.
Set<String> parseNugetAssets(String text) {
  final json = jsonDecode(text) as Map<String, dynamic>;
  final libraries = json['libraries'] as Map<String, dynamic>? ?? const {};
  return {
    for (final MapEntry(:key, :value) in libraries.entries)
      if ((value as Map<String, dynamic>)['type'] == 'package')
        key.toLowerCase(),
  };
}

/// `id/version` (lower case) of every package in a packages.lock.json.
Set<String> parseNugetLock(String text) {
  final json = jsonDecode(text) as Map<String, dynamic>;
  final targets = json['dependencies'] as Map<String, dynamic>? ?? const {};
  return {
    for (final deps in targets.values)
      for (final MapEntry(:key, :value)
          in (deps as Map<String, dynamic>).entries)
        if ((value as Map<String, dynamic>)['resolved'] is String)
          '${key.toLowerCase()}/${(value['resolved'] as String).toLowerCase()}',
  };
}

/// The distribution folder name a gradle-wrapper.properties asks for, e.g.
/// `gradle-8.7-all`, or null.
String? parseGradleWrapper(String text) {
  final m = RegExp(
    r'^distributionUrl\s*=\s*(.+)$',
    multiLine: true,
  ).firstMatch(text);
  if (m == null) return null;
  final url = m[1]!.trim().replaceAll(r'\:', ':');
  final file = url.split('/').last;
  return file.endsWith('.zip') ? file.substring(0, file.length - 4) : null;
}

/// A version of a package in a cache.
class VersionFolder {
  VersionFolder({
    required this.path,
    required this.package,
    required this.version,
    required this.bytes,
    required this.files,
    this.newest,
    this.added,
    this.used = false,
  });

  final String path;
  final String package;
  final String version;
  final int bytes;
  final int files;
  final DateTime? newest;

  /// When the folder itself was made: when the version was downloaded.
  final DateTime? added;

  /// Some project uses it.
  final bool used;
}

/// Every version folder in the cache at [root] for [ecosystem], marked
/// used or not by [usage]. Each is measured.
List<VersionFolder> versionFolders(
  PackageEcosystem ecosystem,
  String root,
  ProjectUsage usage,
) {
  final out = <VersionFolder>[];
  List<Directory> dirs(String path) {
    try {
      return Directory(
        path,
      ).listSync(followLinks: false).whereType<Directory>().toList();
    } on FileSystemException {
      return const [];
    }
  }

  void add(String path, String package, String version, bool used) {
    final size = measure(path);
    out.add(
      VersionFolder(
        path: path,
        package: package,
        version: version,
        bytes: size.bytes,
        files: size.files,
        newest: size.newest,
        added: FileStat.statSync(path).modified,
        used: used,
      ),
    );
  }

  switch (ecosystem) {
    case PackageEcosystem.pub:
      for (final host in dirs(p.join(root, 'hosted'))) {
        for (final d in dirs(host.path)) {
          final name = p.basename(d.path);
          final m = RegExp(r'^(.+?)-(\d.*)$').firstMatch(name);
          if (m == null) continue;
          add(d.path, m[1]!, m[2]!, usage.pub.contains(name));
        }
      }
    case PackageEcosystem.nuget:
      for (final pkg in dirs(root)) {
        final id = p.basename(pkg.path);
        for (final v in dirs(pkg.path)) {
          final version = p.basename(v.path);
          add(
            v.path,
            id,
            version,
            usage.nuget.contains(
              '${id.toLowerCase()}/${version.toLowerCase()}',
            ),
          );
        }
      }
    case PackageEcosystem.gradleWrapper:
      for (final dist in dirs(root)) {
        final name = p.basename(dist.path);
        final m = RegExp(r'^gradle-(.+)-(bin|all)$').firstMatch(name);
        if (m == null) continue;
        add(
          dist.path,
          'Gradle',
          '${m[1]} (${m[2]})',
          usage.gradle.contains(name),
        );
      }
  }
  return out;
}

/// What a folder is, when it is one version of a package in a cache.
class PackageTag {
  const PackageTag({
    required this.ecosystem,
    required this.package,
    required this.version,
    this.used,
  });

  final PackageEcosystem ecosystem;
  final String package;
  final String version;

  /// Whether a project in the project folders uses it; null when unknown
  /// (no project folders, or none of them use this kind of package).
  final bool? used;
}

/// Recognises a version folder in the pub cache
/// (`…/hosted/<host>/<name>-<version>`), the NuGet packages folder
/// (`…/.nuget/packages/<id>/<version>`) or Gradle's wrapper downloads
/// (`…/wrapper/dists/gradle-<version>-<type>`), and says whether [usage]
/// marks it as used. Null for any other folder.
PackageTag? packageTagFor(String path, ProjectUsage? usage) {
  final parts = p.split(p.normalize(path));
  if (parts.length < 3) return null;
  final name = parts.last;
  final parent = parts[parts.length - 2];
  final grand = parts[parts.length - 3];

  bool? known(int projects, bool Function(ProjectUsage u) isUsed) =>
      usage == null || projects == 0 ? null : isUsed(usage);

  if (grand == 'hosted') {
    final m = RegExp(r'^(.+)-(\d[^-]*(?:-.*)?)$').firstMatch(name);
    if (m != null) {
      return PackageTag(
        ecosystem: PackageEcosystem.pub,
        package: m[1]!,
        version: m[2]!,
        used: known(usage?.pubProjects ?? 0, (u) => u.pub.contains(name)),
      );
    }
  }
  if (parts.length >= 4 &&
      grand == 'packages' &&
      parts[parts.length - 4].toLowerCase() == '.nuget') {
    return PackageTag(
      ecosystem: PackageEcosystem.nuget,
      package: parent,
      version: name,
      used: known(
        usage?.nugetProjects ?? 0,
        (u) => u.nuget.contains(
          '${parent.toLowerCase()}/${name.toLowerCase()}',
        ),
      ),
    );
  }
  if (parent == 'dists' && grand == 'wrapper' && name.startsWith('gradle-')) {
    return PackageTag(
      ecosystem: PackageEcosystem.gradleWrapper,
      package: 'Gradle',
      version: name.substring('gradle-'.length),
      used: known(usage?.gradleProjects ?? 0, (u) => u.gradle.contains(name)),
    );
  }
  return null;
}
