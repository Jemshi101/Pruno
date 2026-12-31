import 'package:pruno/src/application/bloc/clean_up/clean_up_state.dart';
import 'package:pruno/src/application/core/base_bloc_event.dart';
import 'package:pruno/src/data/model/models.dart';

class CleanUpEvent extends BaseBlocEvent {}

class ScanDrives extends CleanUpEvent {
  ScanDrives(this.roots);

  final Set<String> roots;
}

/// Scans the drives of the last scan again.
class ScanAgain extends CleanUpEvent {}

class SetDryRun extends CleanUpEvent {
  SetDryRun(this.value);

  final bool value;
}

class ToggleResult extends CleanUpEvent {
  ToggleResult(this.result, this.value);

  final RuleResult result;
  final bool value;
}

class ToggleItem extends CleanUpEvent {
  ToggleItem(this.item, this.value);

  final ScanItem item;
  final bool value;
}

class CleanSelected extends CleanUpEvent {}

/// Opens or closes [path]: [item] itself or a folder inside it.
class ToggleExpanded extends CleanUpEvent {
  ToggleExpanded(this.result, this.path);

  final RuleResult result;
  final String path;
}

/// Ticks or unticks a file or folder inside [item].
class ToggleEntry extends CleanUpEvent {
  ToggleEntry(this.item, this.path, this.bytes, this.value);

  final ScanItem item;
  final String path;
  final int bytes;
  final bool value;
}

class ShowAllEntries extends CleanUpEvent {
  ShowAllEntries(this.path);

  final String path;
}

class SetEntrySort extends CleanUpEvent {
  SetEntrySort(this.sort);

  final EntrySort sort;
}

/// Deletes [path] ([item] itself or something inside it) now. The page
/// asks for confirmation first.
class DeleteEntry extends CleanUpEvent {
  DeleteEntry(this.result, this.item, this.path);

  final RuleResult result;
  final ScanItem item;
  final String path;
}

/// Opens or closes a group of items (see [groupKey]).
class ToggleGroup extends CleanUpEvent {
  ToggleGroup(this.key);

  final String key;
}

/// Ticks or unticks every item in [items].
class ToggleItems extends CleanUpEvent {
  ToggleItems(this.items, this.value);

  final List<ScanItem> items;
  final bool value;
}

/// Deletes [items] of [result] now, one after another, as one action
/// called [label]. The page asks for confirmation first.
class DeleteItems extends CleanUpEvent {
  DeleteItems(this.result, this.items, this.label);

  final RuleResult result;
  final List<ScanItem> items;
  final String label;
}
