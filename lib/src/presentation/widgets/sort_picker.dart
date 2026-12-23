import 'package:flutter/material.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/core/entry_sort.dart';

/// "Size | Oldest change first".
class SortPicker extends StatelessWidget {
  const SortPicker({super.key, required this.value, required this.onChanged});

  final EntrySort value;
  final ValueChanged<EntrySort> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SegmentedButton<EntrySort>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: EntrySort.size,
          label: Text(s.labelSortSize),
          icon: const Icon(Icons.sort),
        ),
        ButtonSegment(
          value: EntrySort.changed,
          label: Text(s.labelSortChanged),
          icon: const Icon(Icons.history),
        ),
      ],
      selected: {value},
      onSelectionChanged: (v) => onChanged(v.first),
    );
  }
}

/// "Changed today", "Changed 5 days ago", "Changed 3 months ago", ...
String changedAgo(BuildContext context, DateTime time) {
  final s = S.of(context);
  final days = DateTime.now().difference(time).inDays;
  if (days < 1) return s.labelChangedToday;
  if (days < 60) return s.labelChangedDaysAgo(days);
  if (days < 730) return s.labelChangedMonthsAgo(days ~/ 30);
  return s.labelChangedYearsAgo(days ~/ 365);
}
