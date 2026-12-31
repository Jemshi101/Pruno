import 'package:pruno/src/application/core/base_bloc_event.dart';
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocator.dart';

class RelocateEvent extends BaseBlocEvent {}

/// Reads the target, caches, moved folders and WSL distros.
class LoadRelocation extends RelocateEvent {}

class SetTargetRoot extends RelocateEvent {
  SetTargetRoot(this.root);

  final String root;
}

/// A folder the user picked: used as the target if its drive allows it.
class ChooseTargetFolder extends RelocateEvent {
  ChooseTargetFolder(this.folder);

  final String folder;
}

/// A move that can be retried with `force` after programs were reported.
abstract class ForceableRelocateEvent extends RelocateEvent {
  RelocateEvent withForce();
}

class MoveCache extends ForceableRelocateEvent {
  MoveCache(this.status, {this.force = false});

  final CacheStatus status;
  final bool force;

  @override
  MoveCache withForce() => MoveCache(status, force: true);
}

class MoveFolder extends RelocateEvent {
  MoveFolder(this.source, {this.leaveLink = true});

  final String source;
  final bool leaveLink;
}

class MoveWsl extends RelocateEvent {
  MoveWsl(this.distro);

  final WslDistro distro;
}

class UndoRelocation extends ForceableRelocateEvent {
  UndoRelocation(this.record, {this.programs = const [], this.force = false});

  final RelocationRecord record;
  final List<String> programs;
  final bool force;

  @override
  UndoRelocation withForce() =>
      UndoRelocation(record, programs: programs, force: true);
}

class FindColdFolders extends RelocateEvent {}

/// Moves several folders to the target drive, one after another.
class MoveFolders extends RelocateEvent {
  MoveFolders(this.sources, {this.leaveLink = true});

  final List<String> sources;
  final bool leaveLink;
}

/// Opens or closes a rarely used folder (reading what is inside the first
/// time) or a group.
class ToggleColdOpen extends RelocateEvent {
  ToggleColdOpen(this.key, {this.isFolder = true});

  final String key;
  final bool isFolder;
}

class SetColdSort extends RelocateEvent {
  SetColdSort(this.sort);

  final EntrySort sort;
}

/// Ticks or unticks folders for moving.
class ToggleColdSelected extends RelocateEvent {
  ToggleColdSelected(this.paths, {required this.value});

  final List<String> paths;
  final bool value;
}
