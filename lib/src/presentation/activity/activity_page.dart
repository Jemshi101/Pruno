import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/activity/activity_bloc.dart';
import 'package:pruno/src/application/bloc/activity/activity_event.dart';
import 'package:pruno/src/application/bloc/activity/activity_state.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/colors.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/widgets/chips.dart';
import 'package:pruno/src/utils/extensions.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityState();
}

class _ActivityState extends BaseState<ActivityPage> {
  final _search = TextEditingController();

  ActivityBloc get _bloc => context.read<ActivityBloc>();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActivityBloc, ActivityState>(
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.all(Units.kXLPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _getHeader(context),
              _getIntro(context),
              _getToolbar(context, state),
              Expanded(child: _getEntries(context, state)),
            ],
          ),
        );
      },
    );
  }

  Widget _getHeader(BuildContext context) {
    final s = S.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(s.titleActivity, style: TextStyles.headline(context)),
        ),
        OutlinedButton.icon(
          onPressed: () => _bloc.add(OpenLogFile()),
          icon: const Icon(Icons.description_outlined),
          label: Text(s.btnOpenLogFile),
        ),
      ],
    );
  }

  Widget _getIntro(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXSPadding),
      child: Text(
        S.of(context).messageActivityIntro,
        style: TextStyles.bodyRegular(context),
      ),
    );
  }

  /// Kind filter, search and order.
  Widget _getToolbar(BuildContext context, ActivityState state) {
    final s = S.of(context);
    final counts = state.counts;
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Units.kSPadding,
            runSpacing: Units.kSPadding,
            children: [
              _getKindChip(context, state, null, state.all.length),
              for (final k in ActivityKind.values)
                if ((counts[k] ?? 0) > 0 || state.kind == k)
                  _getKindChip(context, state, k, counts[k] ?? 0),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: Units.kMPadding),
            child: Row(
              children: [
                Expanded(child: _getSearchField(context)),
                Padding(
                  padding: const EdgeInsets.only(left: Units.kStandardPadding),
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: true,
                        label: Text(s.labelNewestFirst),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text(s.labelOldestFirst),
                      ),
                    ],
                    selected: {state.newestFirst},
                    onSelectionChanged: (v) => _bloc.add(
                      SetActivityOrder(newestFirst: v.single),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _getKindChip(
    BuildContext context,
    ActivityState state,
    ActivityKind? kind,
    int count,
  ) {
    return FilterChip(
      avatar: kind == null
          ? null
          : Icon(
              _kindIcon(kind),
              size: Units.kAppIconSizeSmall,
              color: _kindColor(kind),
            ),
      label: Text('${_kindLabel(S.of(context), kind)} · $count'),
      selected: state.kind == kind,
      onSelected: (_) => _bloc.add(SetActivityKind(kind)),
    );
  }

  Widget _getSearchField(BuildContext context) {
    return TextField(
      controller: _search,
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: const Icon(Icons.search),
        hintText: S.of(context).hintSearchActivity,
        border: const OutlineInputBorder(),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: S.of(context).btnClear,
                icon: const Icon(Icons.close),
                onPressed: () {
                  _search.clear();
                  _bloc.add(SetActivityQuery(''));
                },
              ),
      ),
      onChanged: (v) => _bloc.add(SetActivityQuery(v)),
    );
  }

  Widget _getEntries(BuildContext context, ActivityState state) {
    final s = S.of(context);
    if (state.all.isEmpty) {
      return Center(child: Text(s.messageNoActivity));
    }
    final days = state.days;
    if (days.isEmpty) {
      return Center(child: Text(s.messageNoMatchingActivity));
    }
    final newest = days
        .map((d) => d.day)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: ListView(
        children: [
          for (final d in days) ..._getDay(context, state, d, newest),
        ],
      ),
    );
  }

  /// A day's header and, when open, its entries.
  List<Widget> _getDay(
    BuildContext context,
    ActivityState state,
    ActivityDay d,
    DateTime newest,
  ) {
    final open = state.isOpen(d.day, newest);
    final full = state.fullDays.contains(d.day) || d.entries.length <= _kShown;
    final shown = full ? d.entries : d.entries.take(_kShown);
    return [
      _getDayHeader(context, d, open: open),
      if (open) ...[
        for (final e in shown) _getEntry(context, e),
        if (!full)
          Padding(
            padding: const EdgeInsets.only(left: Units.kEntryIconSlot),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _bloc.add(ShowWholeDay(d.day)),
                child: Text(S.of(context).btnShowAllEntries(d.entries.length)),
              ),
            ),
          ),
      ],
    ];
  }

  static const _kShown = 200;

  Widget _getDayHeader(
    BuildContext context,
    ActivityDay d, {
    required bool open,
  }) {
    final s = S.of(context);
    final problems = d.entries
        .where((e) => e.facts.kind == ActivityKind.errors)
        .length;
    return InkWell(
      onTap: () => _bloc.add(ToggleActivityDay(d.day)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Units.kXSPadding),
        child: Row(
          children: [
            Icon(open ? Icons.expand_more : Icons.chevron_right),
            Padding(
              padding: const EdgeInsets.only(left: Units.kSPadding),
              child: Text(
                _dayLabel(s, d.day),
                style: TextStyles.titleSmall(context),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: Units.kMPadding),
              child: Text(
                s.labelEntryCount(d.entries.length),
                style: TextStyles.bodySmall(context),
              ),
            ),
            if (problems > 0)
              Padding(
                padding: const EdgeInsets.only(left: Units.kMPadding),
                child: InfoChip(
                  '${s.labelActivityErrors} · $problems',
                  color: AppColors.crimson,
                  icon: Icons.error_outline,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _getEntry(BuildContext context, LogEntry entry) {
    final facts = entry.facts;
    final path = facts.path;
    return Padding(
      padding: const EdgeInsets.only(
        left: Units.kEntryIndent,
        top: Units.kXXSPadding,
        bottom: Units.kXXSPadding,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: Units.kTimeColumnWidth,
            child: Text(
              entry.time.toTimeString(),
              style: TextStyles.monoSmall(context),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
            ),
          ),
          Tooltip(
            message: _kindLabel(S.of(context), facts.kind),
            child: Icon(
              _kindIcon(facts.kind),
              size: Units.kAppIconSizeSmall,
              color: _kindColor(facts.kind),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: Units.kSPadding),
              child: SelectableText(
                entry.message,
                style: TextStyles.bodySmall(context),
              ),
            ),
          ),
          if (path != null)
            IconButton(
              tooltip: S.of(context).btnShowInFileManager,
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.folder_open,
                size: Units.kAppIconSizeSmall,
              ),
              onPressed: () => _bloc.add(RevealActivityPath(path)),
            ),
        ],
      ),
    );
  }

  static String _dayLabel(S s, DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return s.labelToday;
    if (day == today.subtract(const Duration(days: 1))) return s.labelYesterday;
    return day.toDateString();
  }

  static String _kindLabel(S s, ActivityKind? kind) => switch (kind) {
    null => s.labelActivityAll,
    ActivityKind.cleaning => s.labelActivityCleaning,
    ActivityKind.removed => s.labelActivityRemoved,
    ActivityKind.moves => s.labelActivityMoves,
    ActivityKind.links => s.labelActivityLinks,
    ActivityKind.analysis => s.labelActivityAnalysis,
    ActivityKind.settings => s.labelActivitySettings,
    ActivityKind.errors => s.labelActivityErrors,
    ActivityKind.other => s.labelActivityOther,
  };

  static IconData _kindIcon(ActivityKind kind) => switch (kind) {
    ActivityKind.cleaning => Icons.cleaning_services_outlined,
    ActivityKind.removed => Icons.delete_outline,
    ActivityKind.moves => Icons.drive_file_move_outline,
    ActivityKind.links => Icons.link,
    ActivityKind.analysis => Icons.space_dashboard_outlined,
    ActivityKind.settings => Icons.settings_outlined,
    ActivityKind.errors => Icons.error_outline,
    ActivityKind.other => Icons.info_outline,
  };

  static Color _kindColor(ActivityKind kind) => switch (kind) {
    ActivityKind.cleaning => AppColors.teal,
    ActivityKind.removed => AppColors.amber,
    ActivityKind.moves => AppColors.royalBlue,
    ActivityKind.links => AppColors.violet,
    ActivityKind.analysis => AppColors.teal,
    ActivityKind.settings => AppColors.slate,
    ActivityKind.errors => AppColors.crimson,
    ActivityKind.other => AppColors.slate,
  };
}
