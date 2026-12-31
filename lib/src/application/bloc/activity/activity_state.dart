import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';

/// Entries of one day, in the chosen order.
class ActivityDay {
  ActivityDay(this.day, this.entries);

  final DateTime day;
  final List<LogEntry> entries;
}

class ActivityState extends BaseBlocState {
  ActivityState({
    this.entries = const [],
    this.earlier = const [],
    this.kind,
    this.query = '',
    this.newestFirst = true,
    this.toggledDays = const {},
    this.fullDays = const {},
  });

  /// This session's entries, oldest first.
  final List<LogEntry> entries;

  /// Earlier sessions' entries from the log file, oldest first.
  final List<LogEntry> earlier;

  /// Only entries of this kind; all when null.
  final ActivityKind? kind;

  /// Only entries containing this text, ignoring case.
  final String query;
  final bool newestFirst;

  /// Days opened or closed by the user. The newest day starts open, the
  /// others closed.
  final Set<DateTime> toggledDays;

  /// Days showing all their entries, not just the first ones.
  final Set<DateTime> fullDays;

  List<LogEntry> get all => [...earlier, ...entries];

  /// How many entries of each kind there are, before the filter.
  Map<ActivityKind, int> get counts {
    final out = <ActivityKind, int>{};
    for (final e in all) {
      out[e.facts.kind] = (out[e.facts.kind] ?? 0) + 1;
    }
    return out;
  }

  /// The entries that match the filter and search, grouped by day.
  List<ActivityDay> get days {
    final q = query.trim().toLowerCase();
    final byDay = <DateTime, List<LogEntry>>{};
    for (final e in all) {
      if (kind != null && e.facts.kind != kind) continue;
      if (q.isNotEmpty && !e.message.toLowerCase().contains(q)) continue;
      final t = e.time;
      byDay.putIfAbsent(DateTime(t.year, t.month, t.day), () => []).add(e);
    }
    final days =
        [
          for (final MapEntry(:key, :value) in byDay.entries)
            ActivityDay(key, newestFirst ? value.reversed.toList() : value),
        ]..sort(
          (a, b) =>
              newestFirst ? b.day.compareTo(a.day) : a.day.compareTo(b.day),
        );
    return days;
  }

  /// Whether [day] is open; [newest] is the most recent day shown.
  bool isOpen(DateTime day, DateTime newest) =>
      (day == newest) != toggledDays.contains(day);

  @override
  ActivityState copyWith({
    List<LogEntry>? entries,
    List<LogEntry>? earlier,
    ActivityKind? kind,
    bool clearKind = false,
    String? query,
    bool? newestFirst,
    Set<DateTime>? toggledDays,
    Set<DateTime>? fullDays,
  }) {
    return ActivityState(
      entries: entries ?? this.entries,
      earlier: earlier ?? this.earlier,
      kind: clearKind ? null : (kind ?? this.kind),
      query: query ?? this.query,
      newestFirst: newestFirst ?? this.newestFirst,
      toggledDays: toggledDays ?? this.toggledDays,
      fullDays: fullDays ?? this.fullDays,
    );
  }
}
