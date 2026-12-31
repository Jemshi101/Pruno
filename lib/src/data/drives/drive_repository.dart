import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:rxdart/rxdart.dart';

/// The drives on this machine. Anything that changes free space calls
/// [refresh], and every listener of [drives] sees the new list.
class DriveRepository {
  DriveRepository({required this.platformService});

  final PlatformService platformService;
  final _drives = BehaviorSubject<List<DriveInfo>>();
  bool? _elevated;

  Stream<List<DriveInfo>> get drives => _drives;

  /// The last known drives, or none before the first read.
  List<DriveInfo> get lastDrives => _drives.valueOrNull ?? const [];

  /// The last known drives, read once if needed.
  Future<List<DriveInfo>> currentDrives() async =>
      _drives.valueOrNull ?? await refresh();

  Future<List<DriveInfo>> refresh() async {
    try {
      final list = await platformService.listDrives();
      _drives.add(list);
      return list;
    } catch (e, s) {
      _drives.addError(e, s);
      rethrow;
    }
  }

  Future<bool> isElevated() async =>
      _elevated ??= await platformService.isElevated();

  /// False where admin cleanups need the app restarted as administrator
  /// first (Windows, when not already elevated).
  Future<bool> canRunAdminCleanups() async =>
      platformService.elevatesPerAction || await isElevated();

  Future<bool> relaunchElevated() => platformService.relaunchElevated();

  /// macOS: whether Pruno may read every folder. Null elsewhere.
  Future<bool?> hasFullDiskAccess() => platformService.hasFullDiskAccess();

  Future<void> openFullDiskAccessSettings() =>
      platformService.openFullDiskAccessSettings();

  Future<void> reveal(String path) => platformService.reveal(path);
}
