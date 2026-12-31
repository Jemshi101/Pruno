import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/data/cleanup/cleanup_repository.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/data/fs/cold_folders.dart';
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/fs/package_versions.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/platform/posix_platform_service.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocation_repository.dart';
import 'package:pruno/src/data/relocation/relocator.dart';
import 'package:pruno/src/data/settings/settings_store.dart';
import 'package:pruno/src/data/space/space_repository.dart';
import 'package:pruno/src/utils/extensions.dart';
import 'package:tuple/tuple.dart';

/// Loads the English strings the blocs use for their messages.
void setUpBlocTests() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await S.load(const Locale('en'));
  });
}

const kSystemDrive = DriveInfo(
  root: '/sys',
  label: 'System',
  totalBytes: 100 << 30,
  freeBytes: 5 << 30,
  isSystem: true,
);

const kDataDrive = DriveInfo(
  root: '/data',
  label: 'Data',
  totalBytes: 100 << 30,
  freeBytes: 60 << 30,
  isSystem: false,
  mediaType: MediaType.hdd,
);

/// A platform that records calls and never touches the real system.
class FakePlatform extends PosixPlatformService {
  List<DriveInfo> drives = [kSystemDrive, kDataDrive];
  Object? drivesError;
  int listDrivesCalls = 0;
  bool elevated = true;
  bool relaunchResult = true;
  String? scheduleError;
  final revealed = <String>[];
  final schedules = <AutomationSettings>[];

  @override
  Future<List<DriveInfo>> listDrives() async {
    listDrivesCalls++;
    if (drivesError != null) throw drivesError!;
    return drives;
  }

  @override
  Future<bool> isElevated() async => elevated;

  @override
  Future<bool> relaunchElevated() async => relaunchResult;

  @override
  Future<void> reveal(String path) async => revealed.add(path);

  @override
  Future<String?> applySchedule(
    AutomationSettings settings, {
    required bool elevated,
  }) async {
    schedules.add(settings);
    return scheduleError;
  }

  @override
  Future<List<WslDistro>> listWslDistros() async => const [];
}

/// A settings store in a fresh temp folder, deleted after the test.
SettingsStore tempSettingsStore() {
  final dir = Directory.systemTemp.createTempSync('pruno_bloc');
  addTearDown(() => dir.deleteSync(recursive: true));
  return SettingsStore(directory: dir);
}

/// An activity log whose file is a temp file.
class FakeActivityLog extends ActivityLogRepository {
  FakeActivityLog(this.file);

  final File file;

  @override
  Future<File> logFile() async => file;
}

FakeActivityLog tempActivityLog() {
  final dir = Directory.systemTemp.createTempSync('pruno_log');
  addTearDown(() => dir.deleteSync(recursive: true));
  return FakeActivityLog(File(p.join(dir.path, 'activity.log')));
}

/// The texts of [bloc]'s snackbar messages, as they arrive.
List<String> messagesOf(BaseBloc bloc) {
  final list = <String>[];
  bloc.message.listen((m) => list.add(m.item1));
  return list;
}

/// The texts of [bloc]'s dialog messages, as they arrive.
List<String> dialogsOf(BaseBloc bloc) {
  final list = <String>[];
  bloc.dialogMessage.listen(list.add);
  return list;
}

/// [bloc]'s UI events, as they arrive.
List<BaseUIEvent> uiEventsOf(BaseBloc bloc) {
  final list = <BaseUIEvent>[];
  bloc.eventStream.listen(list.add);
  return list;
}

DriveRepository fakeDriveRepository(FakePlatform platform) =>
    DriveRepository(platformService: platform);

CleanupRule testRule({String name = 'Test cache', String? warning}) =>
    CleanupRule(
      id: name.toLowerCase().replaceAll(' ', '-'),
      name: name,
      category: 'Developer caches',
      description: 'A cache for testing',
      scope: RuleScope.system,
      type: RuleType.folderContents,
      paths: const ['/sys/cache'],
      warning: warning,
    );

RuleResult testResult({int bytes = 2048, String name = 'Test cache'}) =>
    RuleResult(
      rule: testRule(name: name),
      driveRoot: '/sys',
      items: [ScanItem(path: '/sys/cache/$name', sizeBytes: bytes)],
    );

class FakeCleanupRepository extends CleanupRepository {
  FakeCleanupRepository(FakePlatform platform)
    : super(
        platformService: platform,
        settingsStore: tempSettingsStore(),
        activityLog: tempActivityLog(),
        rulesOverride: const [],
      );

  List<RuleResult> results = [];
  Object? scanError;
  Set<String>? scannedRoots;
  Object? cleanError;
  final cleanedDryRuns = <bool>[];
  int freedBytes = 2048;

  @override
  Future<List<RuleResult>> scan({
    required List<DriveInfo> drives,
    required Set<String> selectedRoots,
    required bool elevated,
    void Function(String message)? onProgress,
  }) async {
    scannedRoots = selectedRoots;
    onProgress?.call('Scanning test cache');
    if (scanError != null) throw scanError!;
    return results;
  }

  @override
  Future<CleanReport> clean({
    required List<RuleResult> results,
    required List<DriveInfo> drives,
    required bool dryRun,
    void Function(String message)? onProgress,
  }) async {
    cleanedDryRuns.add(dryRun);
    if (cleanError != null) throw cleanError!;
    return CleanReport([
      CleanOutcome(
        ruleName: 'Test cache',
        driveRoot: '/sys',
        freedBytes: freedBytes,
        dryRun: dryRun,
      ),
    ], dryRun: dryRun);
  }

  Map<String, List<FolderEntry>> folders = {};
  final listed = <String>[];
  final deletedPaths = <String>[];
  int deleteFreed = 0;
  int deleteFailed = 0;

  @override
  Future<List<FolderEntry>> entriesOf(String path, CleanupRule rule) async {
    listed.add(path);
    return folders[path] ?? const [];
  }

  @override
  Future<DeleteResult> deleteOne({
    required RuleResult result,
    required ScanItem item,
    required String path,
    required List<DriveInfo> drives,
  }) async {
    deletedPaths.add(path);
    return DeleteResult()
      ..freedBytes = deleteFreed
      ..failed = deleteFailed;
  }

  @override
  Future<CleanReport> runAutoClean() async => CleanReport([
    CleanOutcome(ruleName: 'Auto', driveRoot: '/sys', freedBytes: freedBytes),
  ], dryRun: false);
}

FolderNode folder(
  String path,
  int size, [
  List<FolderNode> children = const [],
]) => FolderNode(
  path: path,
  name: p.basename(path),
  size: size,
  isDir: true,
  children: children,
);

class FakeSpaceRepository extends SpaceRepository {
  FakeSpaceRepository(FakePlatform platform)
    : super(platformService: platform, activityLog: tempActivityLog());

  SpaceReport? report;
  Object? analyzeError;
  List<DuplicateGroup> duplicates = [];
  Set<String> trashFails = {};
  final trashed = <String>[];
  Set<String> protected = {};
  List<ColdFolder> coldFolders = [];
  int? coldDays;
  Map<String, List<FolderEntry>> entries = {};
  ProjectUsage usage = ProjectUsage();
  List<String>? usageFolders;

  @override
  Future<SpaceReport> analyze(
    String root,
    void Function(ScanProgress) onProgress,
  ) async {
    onProgress(ScanProgress(1, 1024, root));
    if (analyzeError != null) throw analyzeError!;
    return report!;
  }

  @override
  Future<List<DuplicateGroup>> findDuplicates(
    String root,
    void Function(ScanProgress) onProgress,
  ) async => duplicates;

  @override
  bool isUserDeletable(String path, List<DriveInfo> drives) =>
      !protected.contains(path);

  @override
  Future<Tuple2<Set<String>, int>> trash(
    List<String> paths,
    List<DriveInfo> drives,
  ) async {
    final moved = paths.where((x) => !trashFails.contains(x)).toSet();
    trashed.addAll(moved);
    return Tuple2(moved, paths.length - moved.length);
  }

  @override
  Future<List<ColdFolder>> findColdFolders(
    DriveInfo systemDrive,
    List<DriveInfo> drives,
    int days,
  ) async {
    coldDays = days;
    return coldFolders;
  }

  @override
  Future<List<FolderEntry>> folderEntries(String path) async =>
      entries[path] ?? const [];

  @override
  Future<ProjectUsage> projectUsage(List<String> projectFolders) async {
    usageFolders = projectFolders;
    return usage;
  }
}

CacheLocationDef testCacheDef() => const CacheLocationDef(
  id: 'gradle',
  name: 'Gradle home',
  envVar: 'GRADLE_USER_HOME',
  defaultPath: '/sys/home/.gradle',
  folderName: 'gradle',
  processes: ['java'],
);

CacheStatus testCacheStatus({RelocationRecord? record}) => CacheStatus(
  def: testCacheDef(),
  currentPath: '/sys/home/.gradle',
  exists: true,
  isDefault: record == null,
  record: record,
);

/// A relocation repository with canned answers; each move runs [onMove],
/// which can throw or wait.
class FakeRelocationRepository extends RelocationRepository {
  FakeRelocationRepository(FakePlatform platform)
    : super(
        platformService: platform,
        settingsStore: tempSettingsStore(),
        activityLog: tempActivityLog(),
      );

  String? target;
  List<CacheStatus> statuses = [testCacheStatus()];
  List<RelocationRecord> recordList = [];
  List<WslDistro> distros = [];
  Future<void> Function(String what)? onMove;
  final moves = <String>[];
  final forced = <bool>[];

  @override
  Future<String?> targetRoot() async => target;

  @override
  Future<void> setTargetRoot(String? root) async => target = root;

  @override
  String? driveOf(String path, List<DriveInfo> drives) =>
      path.startsWith('/data') ? '/data' : '/sys';

  @override
  Future<List<CacheStatus>> cacheStatuses() async => statuses;

  @override
  Future<int> folderSize(String path) async => 4096;

  @override
  Future<List<RelocationRecord>> records() async => recordList;

  @override
  Future<List<WslDistro>> wslDistros() async => distros;

  Future<RelocationRecord> _move(
    String what,
    StepCallback onStep, {
    bool force = false,
  }) async {
    moves.add(what);
    forced.add(force);
    onStep('Copying…');
    await onMove?.call(what);
    return RelocationRecord(
      id: what,
      kind: RelocationKind.cache,
      source: what,
      target: '/data/Pruno/$what',
      movedAt: DateTime(2026),
      state: RelocationState.moved,
    );
  }

  @override
  Future<RelocationRecord> moveCache(
    CacheStatus status,
    String target,
    List<DriveInfo> drives, {
    bool force = false,
    required StepCallback onStep,
  }) => _move(status.def.id, onStep, force: force);

  @override
  Future<RelocationRecord> moveFolder(
    String source,
    String target,
    List<DriveInfo> drives, {
    bool leaveLink = true,
    required StepCallback onStep,
  }) => _move(source, onStep);

  @override
  Future<RelocationRecord> moveWsl(
    WslDistro distro,
    String target,
    List<DriveInfo> drives, {
    required StepCallback onStep,
  }) => _move(distro.name, onStep);

  @override
  Future<void> undo(
    RelocationRecord record,
    List<DriveInfo> drives, {
    List<String> programs = const [],
    bool force = false,
    required StepCallback onStep,
  }) => _move('undo ${record.id}', onStep, force: force);
}

String bytesText(int bytes) => formatBytes(bytes);

/// Lets queued bloc work and stream callbacks run.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

/// Waits until [done] holds (real file IO can be slow on CI), failing
/// after 10 seconds.
Future<void> waitFor(bool Function() done) async {
  final stop = DateTime.now().add(const Duration(seconds: 10));
  while (!done()) {
    if (DateTime.now().isAfter(stop)) fail('Timed out waiting');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
