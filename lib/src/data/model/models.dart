/// Plain data types shared by the rule engine, scanner, cleaner and UI.
library;

import 'package:pruno/src/data/fs/package_versions.dart';

enum MediaType { ssd, hdd, removable, unknown }

enum DriveHealth { healthy, warning, unhealthy, unknown }

class DriveInfo {
  const DriveInfo({
    required this.root,
    required this.label,
    required this.totalBytes,
    required this.freeBytes,
    required this.isSystem,
    this.mediaType = MediaType.unknown,
    this.health = DriveHealth.unknown,
    this.fileSystem,
  });

  /// `C:\` on Windows, a mount point such as `/` or `/Volumes/Data` elsewhere.
  final String root;
  final String label;
  final int totalBytes;
  final int freeBytes;
  final bool isSystem;
  final MediaType mediaType;
  final DriveHealth health;
  final String? fileSystem;

  int get usedBytes => totalBytes - freeBytes;
  double get usedFraction => totalBytes == 0 ? 0 : usedBytes / totalBytes;

  DriveInfo copyWith({
    String? label,
    MediaType? mediaType,
    DriveHealth? health,
    String? fileSystem,
  }) => DriveInfo(
    root: root,
    label: label ?? this.label,
    totalBytes: totalBytes,
    freeBytes: freeBytes,
    isSystem: isSystem,
    mediaType: mediaType ?? this.mediaType,
    health: health ?? this.health,
    fileSystem: fileSystem ?? this.fileSystem,
  );
}

/// System rules apply to the OS drive and user profile; drive rules run on
/// every selected drive.
enum RuleScope { system, drive }

enum RuleType {
  folderContents,
  command,
  recycleBin,
  projectArtifacts,
  compactVhd,

  /// Package versions in a cache that no project in the user's project
  /// folders uses.
  unusedVersions,

  /// Installed Linux kernels other than the running and the newest one,
  /// removed with the package manager.
  oldKernels,
}

enum Risk { safe, moderate, advanced }

class RuleCommand {
  const RuleCommand(this.exe, this.args);
  final String exe;
  final List<String> args;

  factory RuleCommand.fromJson(Map<String, dynamic> json) => RuleCommand(
    json['exe'] as String,
    (json['args'] as List? ?? const []).cast<String>(),
  );

  @override
  String toString() => [exe, ...args].join(' ');
}

class CleanupRule {
  CleanupRule({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.scope,
    required this.type,
    this.paths = const [],
    this.olderThanDays,
    this.requiresAdmin = false,
    this.risk = Risk.safe,
    this.command,
    this.sizeFrom = const [],
    this.requiresTool,
    this.staleDays,
    this.artifacts = const {},
    this.warning,
    bool? autoClean,
    this.ecosystem,
    this.selectedByDefault = true,
  }) : autoClean = autoClean ?? risk == Risk.safe;

  final String id;
  final String name;
  final String category;
  final String description;
  final RuleScope scope;
  final RuleType type;

  /// Paths with environment variables (`%TEMP%`, `~`, `$HOME`) and `*`
  /// wildcards in whole path segments.
  final List<String> paths;

  /// Only files last modified longer ago than this are counted and deleted.
  final int? olderThanDays;
  final bool requiresAdmin;
  final Risk risk;
  final RuleCommand? command;

  /// Files whose size estimates what a command frees (e.g. hiberfil.sys).
  final List<String> sizeFrom;

  /// The rule is skipped unless this executable is on PATH.
  final String? requiresTool;

  /// Project artifacts: projects edited more recently are listed unselected.
  final int? staleDays;

  /// Project artifacts: folder name -> marker files that must sit beside it
  /// (`*.csproj` style suffix patterns allowed).
  final Map<String, List<String>> artifacts;

  /// Shown to the user before cleaning (e.g. "will re-download on next build").
  final String? warning;

  /// Safe to run unattended from the scheduled cleanup. Defaults to true
  /// for safe rules only.
  final bool autoClean;

  /// Unused versions: which cache layout [paths] point at.
  final PackageEcosystem? ecosystem;

  /// Ticked after a scan. False for heavy-handed rules that a gentler one
  /// covers, such as emptying a whole cache.
  final bool selectedByDefault;

  factory CleanupRule.fromJson(Map<String, dynamic> json) => CleanupRule(
    id: json['id'] as String,
    name: json['name'] as String,
    category: json['category'] as String,
    description: json['description'] as String? ?? '',
    scope: RuleScope.values.byName(json['scope'] as String? ?? 'system'),
    type: RuleType.values.byName(json['type'] as String),
    paths: (json['paths'] as List? ?? const []).cast<String>(),
    olderThanDays: json['olderThanDays'] as int?,
    requiresAdmin: json['requiresAdmin'] as bool? ?? false,
    risk: Risk.values.byName(json['risk'] as String? ?? 'safe'),
    command: json['command'] == null
        ? null
        : RuleCommand.fromJson(json['command'] as Map<String, dynamic>),
    sizeFrom: (json['sizeFrom'] as List? ?? const []).cast<String>(),
    requiresTool: json['requiresTool'] as String?,
    staleDays: json['staleDays'] as int?,
    artifacts: (json['artifacts'] as Map<String, dynamic>? ?? const {}).map(
      (k, v) => MapEntry(k, (v as List).cast<String>()),
    ),
    warning: json['warning'] as String?,
    autoClean: json['autoClean'] as bool?,
    ecosystem: json['ecosystem'] == null
        ? null
        : PackageEcosystem.values.byName(json['ecosystem'] as String),
    selectedByDefault: json['selectedByDefault'] as bool? ?? true,
  );
}

class ScanItem {
  ScanItem({
    required this.path,
    required this.sizeBytes,
    this.note,
    this.selected = true,
    this.allowedRoot,
    this.lastModified,
    this.group,
    this.title,
    this.packages = const [],
  });

  final String path;

  /// System packages that make up this item (an old kernel's packages),
  /// removed with the package manager instead of deleting files.
  final List<String> packages;

  /// Items with the same group are shown together (e.g. one package's
  /// versions).
  final String? group;

  /// Shown instead of [path] (e.g. the version), with the path on hover.
  final String? title;

  /// Shrinks when parts are deleted one by one.
  int sizeBytes;
  final String? note;
  bool selected;

  /// When the most recently changed file inside was changed.
  final DateTime? lastModified;

  /// Files and folders inside [path] the user chose to keep, with their
  /// sizes. The cleaner leaves them, and everything in them, alone.
  final Map<String, int> kept = {};

  int get selectedBytes {
    if (!selected) return 0;
    final keptBytes = kept.values.fold(0, (s, b) => s + b);
    return keptBytes >= sizeBytes ? 0 : sizeBytes - keptBytes;
  }

  /// Selected, but with some parts kept.
  bool get isPartlySelected => selected && kept.isNotEmpty;

  /// Deletion of [path] is only allowed inside this root (safety guard).
  final String? allowedRoot;
}

class RuleResult {
  RuleResult({
    required this.rule,
    required this.driveRoot,
    required this.items,
    this.sizeUnknown = false,
    this.blockedReason,
    this.info,
    bool? selected,
  }) : selected =
           selected ??
           (blockedReason == null &&
               rule.risk != Risk.advanced &&
               rule.selectedByDefault);

  final CleanupRule rule;
  final String driveRoot;
  final List<ScanItem> items;

  /// True for commands whose effect can't be measured up front (e.g. DISM).
  final bool sizeUnknown;

  /// Why this result can't be cleaned right now (e.g. needs admin).
  final String? blockedReason;

  /// What the scan found out, shown above the items (e.g. which projects
  /// were checked).
  final String? info;
  bool selected;

  int get totalBytes => items.fold(0, (s, i) => s + i.sizeBytes);
  int get selectedBytes =>
      selected ? items.fold(0, (s, i) => s + i.selectedBytes) : 0;
  bool get canClean => blockedReason == null;
}

class CleanOutcome {
  CleanOutcome({
    required this.ruleName,
    required this.driveRoot,
    this.freedBytes = 0,
    this.deletedCount = 0,
    this.failedCount = 0,
    List<String>? errors,
    this.dryRun = false,
  }) : errors = errors ?? [];

  final String ruleName;
  final String driveRoot;
  int freedBytes;
  int deletedCount;
  int failedCount;
  final List<String> errors;
  final bool dryRun;
}

class CleanReport {
  CleanReport(this.outcomes, {required this.dryRun});
  final List<CleanOutcome> outcomes;
  final bool dryRun;

  int get freedBytes => outcomes.fold(0, (s, o) => s + o.freedBytes);
  int get failedCount => outcomes.fold(0, (s, o) => s + o.failedCount);
}
