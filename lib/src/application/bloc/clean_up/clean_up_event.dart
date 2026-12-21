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
