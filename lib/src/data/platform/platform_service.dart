import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pruno/src/data/links/link_models.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/linux_platform_service.dart';
import 'package:pruno/src/data/platform/mac_platform_service.dart';
import 'package:pruno/src/data/platform/posix/system_info.dart';
import 'package:pruno/src/data/platform/windows_platform_service.dart';
import 'package:pruno/src/data/settings/settings_store.dart';

/// Everything OS-specific lives behind this interface. The UI and the rule
/// engine only talk to it, so porting to a new OS means a new implementation
/// plus a rules file, not UI changes.
abstract class PlatformService {
  /// Asset holding this OS's cleanup rules.
  String get rulesAsset;

  /// Asset listing the developer caches that can be moved.
  String get relocationAsset =>
      rulesAsset.replaceFirst('/rules/', '/relocate/');

  bool get caseInsensitivePaths;

  Future<List<DriveInfo>> listDrives();

  /// Paths that may never be deleted or be the parent of a deletion.
  List<String> protectedPaths(List<DriveInfo> drives);

  /// Where to search a drive for project build folders.
  List<String> walkRoots(DriveInfo drive);

  /// Folder names never descended into while walking a drive.
  Set<String> get walkExcludes;

  /// Expands `%VAR%` / `$VAR` / `~`. Returns null if a variable is unset.
  String? expandVariables(String input);

  Future<bool> isElevated();

  /// Restarts the app with admin rights. Returns false if unsupported.
  Future<bool> relaunchElevated();

  /// True where admin work is done by asking for a password at the moment
  /// it runs (macOS, Linux), instead of restarting the app as admin.
  bool get elevatesPerAction => false;

  /// Runs each shell script in [scripts] with admin rights, after one
  /// password prompt. Returns each script's exit code, or null for all if
  /// the user cancelled or elevation is unavailable.
  Future<List<int>?> runElevated(List<String> scripts) async => null;

  /// macOS: whether Pruno may read every folder (Full Disk Access). Null
  /// where the question does not apply.
  Future<bool?> hasFullDiskAccess() async => null;

  /// macOS: opens System Settings at Full Disk Access.
  Future<void> openFullDiskAccessSettings() async {}

  /// Linux: installed kernels other than the running and the newest one.
  Future<List<OldKernel>> oldKernels() async => const [];

  Future<bool> toolExists(String tool);

  /// Size of the drive's recycle bin, or null if unavailable.
  Future<int?> recycleBinSize(DriveInfo drive);

  Future<void> emptyRecycleBin(DriveInfo drive);

  /// Opens a file or folder in the OS file manager.
  Future<void> reveal(String path);

  /// OS folders that user-driven deletes (space map, duplicates) never touch,
  /// not even their contents.
  List<String> systemRoots();

  /// Moves files or folders to the Recycle Bin / Trash. Returns the paths
  /// that failed, mapped to a reason.
  Future<Map<String, String>> moveToTrash(List<String> paths);

  /// Shuts down WSL (and Docker's WSL backend) so virtual disks can be
  /// compacted. Returns an error message, or null on success.
  Future<String?> prepareVirtualDiskCompaction() async =>
      'Not supported on this OS';

  /// Compacts a .vhdx file. Returns an error message, or null on success.
  Future<String?> compactVirtualDisk(String path) async =>
      'Not supported on this OS';

  /// Folders the user excluded: never cleaned, trashed or moved, and
  /// neither is anything inside them.
  final List<String> userExclusions = [];

  String _norm(String s) {
    final n = p.normalize(p.absolute(s));
    return caseInsensitivePaths ? n.toLowerCase() : n;
  }

  /// [path] is an excluded folder or inside one.
  bool isExcluded(String path) {
    final t = _norm(path);
    return userExclusions.any((x) {
      final e = _norm(x);
      return t == e || p.isWithin(e, t);
    });
  }

  /// [path] is excluded, inside an excluded folder, or contains one.
  bool touchesExclusion(String path) {
    final t = _norm(path);
    return isExcluded(path) ||
        userExclusions.any((x) => p.isWithin(t, _norm(x)));
  }

  /// Values set by Pruno during this session. The app's own process
  /// environment is fixed at launch, so rules consult these first.
  final Map<String, String?> envOverrides = {};

  /// Raw (unexpanded) per-user environment variables, null when unset.
  Future<Map<String, String?>> getUserEnvironment(List<String> names);

  /// Sets per-user environment variables (null removes one) and tells
  /// running programs that the environment changed.
  Future<void> setUserEnvironment(Map<String, String?> values);

  /// Separator of PATH entries.
  String get pathListSeparator;

  /// Name of the per-user PATH variable.
  String get pathVariable;

  /// Creates a directory junction (Windows) or symlink at [link] pointing
  /// to [target]. Returns an error message, or null on success.
  Future<String?> createDirectoryLink(String link, String target);

  /// Creates a link at [link] to the file [target]: a symbolic link, or a
  /// hard link when [hard] (same drive only). Returns an error message, or
  /// null on success. Throws [FileLinkNotAllowedException] when Windows
  /// refuses a symbolic link for lack of rights.
  Future<String?> createFileLink(
    String link,
    String target, {
    required bool hard,
  });

  /// Lower-case names of running programs (e.g. `studio64.exe`).
  Future<Set<String>> runningProcessNames();

  /// Registers (or removes) the scheduled cleanup and the low-space check,
  /// which run this app with `--auto-clean` / `--check-space`. Returns an
  /// error message, or null on success.
  Future<String?> applySchedule(
    AutomationSettings settings, {
    required bool elevated,
  });

  /// WSL distributions and where their disks live (Windows only).
  Future<List<WslDistro>> listWslDistros() async => const [];

  /// Moves a WSL distribution's disk to [targetDir]. Returns an error
  /// message, or null on success.
  Future<String?> moveWslDistro(String name, String targetDir) async =>
      'Not supported on this OS';

  /// Whether a user may send [path] to the trash from the space map or the
  /// duplicate finder.
  bool isUserDeletable(String path, List<DriveInfo> drives) {
    if (touchesExclusion(path)) return false;
    String norm(String s) {
      final n = p.normalize(p.absolute(s));
      return caseInsensitivePaths ? n.toLowerCase() : n;
    }

    final t = norm(path);
    for (final prot in protectedPaths(drives)) {
      final pp = norm(prot);
      if (t == pp || p.isWithin(t, pp)) return false;
    }
    for (final sys in systemRoots()) {
      final sr = norm(sys);
      if (t == sr || p.isWithin(sr, t)) return false;
    }
    return true;
  }

  /// The drive (from [drives]) holding [path]: the longest matching root.
  String? driveOf(String path, List<DriveInfo> drives) {
    String norm(String s) {
      final n = p.normalize(s);
      return caseInsensitivePaths ? n.toLowerCase() : n;
    }

    final target = norm(path);
    DriveInfo? best;
    for (final d in drives) {
      final root = norm(d.root);
      if ((target == root || p.isWithin(root, target)) &&
          (best == null || d.root.length > best.root.length)) {
        best = d;
      }
    }
    return best?.root;
  }
}

PlatformService createPlatformService() {
  if (Platform.isWindows) return WindowsPlatformService();
  if (Platform.isMacOS) return MacPlatformService();
  return LinuxPlatformService();
}

class WslDistro {
  const WslDistro({
    required this.name,
    required this.basePath,
    required this.diskBytes,
  });
  final String name;

  /// Folder holding the distro's ext4.vhdx.
  final String basePath;
  final int diskBytes;
}
