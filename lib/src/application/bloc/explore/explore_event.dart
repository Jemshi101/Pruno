import 'package:pruno/src/application/core/base_bloc_event.dart';
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';

class ExploreEvent extends BaseBlocEvent {}

/// Picks the system drive when nothing is chosen yet.
class InitExplore extends ExploreEvent {}

class SetExploreRoot extends ExploreEvent {
  SetExploreRoot(this.root);

  final String root;
}

class AnalyzeSpace extends ExploreEvent {}

class FindDuplicates extends ExploreEvent {}

/// Folders or files that are gone since the analysis (moved to the Recycle
/// Bin, or replaced by a link): the space map drops them and its folder
/// sizes shrink to match, without analyzing again.
class PathsGone extends ExploreEvent {
  PathsGone(this.paths);

  final Set<String> paths;
}

class OpenFolder extends ExploreEvent {
  OpenFolder(this.node);

  final FolderNode node;
}

/// Goes back to breadcrumb [index]; -1 is the analyzed root.
class GoToCrumb extends ExploreEvent {
  GoToCrumb(this.index);

  final int index;
}

class ToggleFile extends ExploreEvent {
  ToggleFile(this.path, this.value);

  final String path;
  final bool value;
}

class ClearFileSelection extends ExploreEvent {}

/// Ticks every copy except the oldest in each duplicate group.
class SelectAllButOldest extends ExploreEvent {}

class TrashPaths extends ExploreEvent {
  TrashPaths(this.paths);

  final List<String> paths;
}

/// Ticks or unticks several files at once (a folder in the largest files).
class ToggleFiles extends ExploreEvent {
  ToggleFiles(this.paths, this.value);

  final List<String> paths;
  final bool value;
}

class SetLargestSort extends ExploreEvent {
  SetLargestSort(this.sort);

  final EntrySort sort;
}

class SetLargestByFolder extends ExploreEvent {
  SetLargestByFolder(this.value);

  final bool value;
}

/// Opens or closes a folder in the grouped largest-files list.
class ToggleLargestFolder extends ExploreEvent {
  ToggleLargestFolder(this.folder);

  final String folder;
}

class SetDuplicatesSort extends ExploreEvent {
  SetDuplicatesSort(this.sort);

  final EntrySort sort;
}

/// Opens or closes a duplicate group, by its key.
class ToggleDuplicateGroup extends ExploreEvent {
  ToggleDuplicateGroup(this.key);

  final String key;
}

/// Opens or closes a folder in place in the list beside the space map.
class ToggleMapOpen extends ExploreEvent {
  ToggleMapOpen(this.path);

  final String path;
}

class SetMapSort extends ExploreEvent {
  SetMapSort(this.sort);

  final EntrySort sort;
}

/// Ticks or unticks paths in the list beside the space map.
class ToggleMapSelected extends ExploreEvent {
  ToggleMapSelected(this.paths, {required this.value});

  final List<String> paths;
  final bool value;
}

class ClearMapSelection extends ExploreEvent {}
