import 'package:pruno/src/application/core/base_bloc_event.dart';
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
