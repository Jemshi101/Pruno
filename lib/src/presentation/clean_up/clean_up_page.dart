import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_bloc.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_event.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_state.dart';
import 'package:pruno/src/application/bloc/clean_up/keep_selection.dart';
import 'package:pruno/src/application/bloc/drives/drives_bloc.dart';
import 'package:pruno/src/application/bloc/home/home_bloc.dart';
import 'package:pruno/src/application/bloc/home/home_event.dart';
import 'package:pruno/src/application/bloc/home/home_state.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/fs/fs_ops.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/widgets/chips.dart';
import 'package:pruno/src/presentation/widgets/dialog/app_dialog.dart';
import 'package:pruno/src/presentation/widgets/sort_picker.dart';
import 'package:pruno/src/utils/extensions.dart';
import 'package:pruno/src/utils/platform_words.dart';

class CleanUpPage extends StatefulWidget {
  const CleanUpPage({super.key});

  @override
  State<CleanUpPage> createState() => _CleanUpState();
}

class _CleanUpState extends BaseState<CleanUpPage> {
  CleanUpBloc? _bloc;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bloc != null) return;
    _bloc = BlocProvider.of<CleanUpBloc>(context);
    addSubscription(
      _bloc!.eventStream.listen((event) {
        if (event is CleanCompleted) _showReport(event.report);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CleanUpBloc, CleanUpState>(
      builder: (context, state) {
        if (state.status == ScanStatus.scanning) {
          return _getScanning(context, state);
        }
        if (state.results.isEmpty) return _getEmpty(context, state);
        return Column(
          children: [
            _getHeader(context, state),
            Expanded(child: _getResults(context, state)),
            _getActionBar(context, state),
          ],
        );
      },
    );
  }

  Widget _getScanning(BuildContext context, CleanUpState state) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          Padding(
            padding: const EdgeInsets.only(top: Units.kStandardPadding),
            child: Text(state.progress),
          ),
        ],
      ),
    );
  }

  Widget _getEmpty(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.travel_explore,
            size: Units.kAppIconSizeLarge + 4,
            color: Theme.of(context).colorScheme.outline,
          ),
          Padding(
            padding: const EdgeInsets.only(top: Units.kMPadding),
            child: Text(
              state.status == ScanStatus.idle
                  ? s.messageScanToSeeResults
                  : s.messageNothingToClean,
              style: TextStyles.titleMedium(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: Units.kMPadding),
            child: FilledButton.tonal(
              onPressed: () =>
                  context.read<HomeBloc>().add(NavigateTo(HomeTab.drives)),
              child: Text(s.btnGoToDrives),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getHeader(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Units.kXLPadding,
        Units.kXLPadding,
        Units.kXLPadding,
        Units.kSPadding,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _getSummary(context, state)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: state.busy
                    ? null
                    : () => context.read<CleanUpBloc>().add(ScanAgain()),
                icon: const Icon(Icons.refresh),
                label: Text(s.btnScanAgain),
              ),
              Padding(
                padding: const EdgeInsets.only(top: Units.kSPadding),
                child: _getSortPicker(context, state),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _getSortPicker(BuildContext context, CleanUpState state) {
    return SortPicker(
      value: state.sort,
      onChanged: (v) => context.read<CleanUpBloc>().add(SetEntrySort(v)),
    );
  }

  Widget _getSummary(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.titleCanBeFreed(formatBytes(state.totalBytes)),
          style: TextStyles.headline(context),
        ),
        Padding(
          padding: const EdgeInsets.only(top: Units.kXSPadding),
          child: Text(
            s.messageReviewResults,
            style: TextStyles.bodyRegular(context),
          ),
        ),
      ],
    );
  }

  Widget _getResults(BuildContext context, CleanUpState state) {
    // drive -> category -> results
    final grouped = <String, Map<String, List<RuleResult>>>{};
    for (final r in state.results) {
      grouped
          .putIfAbsent(r.driveRoot, () => {})
          .putIfAbsent(r.rule.category, () => [])
          .add(r);
    }
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: Units.kXLPadding,
        vertical: Units.kSPadding,
      ),
      children: [
        for (final MapEntry(key: drive, value: categories) in grouped.entries)
          ..._getDriveGroup(context, state, drive, categories),
      ],
    );
  }

  List<Widget> _getDriveGroup(
    BuildContext context,
    CleanUpState state,
    String drive,
    Map<String, List<RuleResult>> categories,
  ) {
    return [
      _getDriveHeader(context, drive, categories),
      for (final MapEntry(key: category, value: results) in categories.entries)
        ..._getCategory(context, state, category, results),
    ];
  }

  Widget _getDriveHeader(
    BuildContext context,
    String drive,
    Map<String, List<RuleResult>> categories,
  ) {
    final drives = context.read<DrivesBloc>().state.driveList;
    final label =
        drives.where((d) => d.root == drive).firstOrNull?.label ?? drive;
    final total = categories.values
        .expand((x) => x)
        .fold(0, (s, r) => s + r.totalBytes);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kSPadding),
      child: Row(
        children: [
          const Icon(Icons.storage, size: Units.kAppIconSizeSmall + 2),
          Padding(
            padding: const EdgeInsets.only(left: Units.kSPadding),
            child: Text(label, style: TextStyles.titleLarge(context)),
          ),
          Padding(
            padding: const EdgeInsets.only(left: Units.kMPadding),
            child: Text(
              formatBytes(total),
              style: TextStyles.titleMedium(
                context,
              )?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _getCategory(
    BuildContext context,
    CleanUpState state,
    String category,
    List<RuleResult> results,
  ) {
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Units.kXSPadding,
          Units.kMPadding,
          Units.kXSPadding,
          Units.kXSPadding,
        ),
        child: Text(category, style: TextStyles.labelLarge(context)),
      ),
      for (final r in results) _getRuleTile(context, state, r),
    ];
  }

  Widget _getRuleTile(
    BuildContext context,
    CleanUpState state,
    RuleResult result,
  ) {
    final rule = result.rule;
    final canToggle = !state.busy && result.canClean;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: Units.kXSPadding),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Units.kTileBorderRadius),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        leading: Checkbox(
          tristate: true,
          value: _ruleCheck(result),
          onChanged: canToggle
              ? (v) => context.read<CleanUpBloc>().add(
                  ToggleResult(result, v ?? false),
                )
              : null,
        ),
        title: _getRuleTitle(context, result),
        subtitle: Text(
          rule.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          result.sizeUnknown
              ? S.of(context).labelSizeUnknown
              : _sizeText(context, result.selectedBytes, result.totalBytes),
          style: TextStyles.titleMedium(context),
        ),
        children: [
          if (rule.warning != null) _getRuleWarning(context, rule.warning!),
          if (result.info != null) _getRuleInfo(context, result.info!),
          if (rule.type == RuleType.unusedVersions && result.items.isEmpty)
            _getAddProjectFolders(context),
          ..._getItems(context, state, result, canToggle: canToggle),
        ],
      ),
    );
  }

  Widget _getRuleTitle(BuildContext context, RuleResult result) {
    return Row(
      children: [
        Flexible(
          child: Text(result.rule.name, overflow: TextOverflow.ellipsis),
        ),
        Padding(
          padding: const EdgeInsets.only(left: Units.kSPadding),
          child: RiskChip(result.rule.risk),
        ),
        if (result.blockedReason != null)
          Padding(
            padding: const EdgeInsets.only(left: Units.kChipSpacing),
            child: InfoChip(
              result.blockedReason!,
              color: Theme.of(context).colorScheme.outline,
              icon: Icons.lock_outline,
            ),
          ),
      ],
    );
  }

  Widget _getRuleWarning(BuildContext context, String warning) {
    return ListTile(
      dense: true,
      leading: const Icon(Icons.info_outline, size: Units.kAppIconSizeSmall),
      title: Text(warning),
    );
  }

  Widget _getRuleInfo(BuildContext context, String info) {
    return ListTile(
      dense: true,
      leading: const Icon(
        Icons.fact_check_outlined,
        size: Units.kAppIconSizeSmall,
      ),
      title: Text(info),
    );
  }

  Widget _getAddProjectFolders(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: Units.kResultIndent,
        bottom: Units.kSPadding,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: () =>
              context.read<HomeBloc>().add(NavigateTo(HomeTab.settings)),
          icon: const Icon(Icons.create_new_folder_outlined),
          label: Text(S.of(context).btnAddProjectFolders),
        ),
      ),
    );
  }

  /// The rule's items; items with a group (one package's versions) are
  /// shown under a row per group, closed until opened.
  List<Widget> _getItems(
    BuildContext context,
    CleanUpState state,
    RuleResult result, {
    required bool canToggle,
  }) {
    final items = _sortedItems(state, result.items);
    if (items.every((i) => i.group == null)) {
      return [
        for (final item in items)
          _getItemTile(context, state, result, item, canToggle: canToggle),
      ];
    }
    final groups = <String, List<ScanItem>>{};
    for (final item in items) {
      groups.putIfAbsent(item.group ?? item.path, () => []).add(item);
    }
    final ordered = groups.entries.toList();
    switch (state.sort) {
      case EntrySort.size:
        ordered.sort((a, b) => _bytesOf(b.value).compareTo(_bytesOf(a.value)));
      case EntrySort.changed:
        ordered.sort(
          (a, b) => compareOldestFirst(
            a.value.first.lastModified,
            b.value.first.lastModified,
          ),
        );
    }
    return [
      for (final MapEntry(key: name, value: members) in ordered) ...[
        _getGroupRow(context, state, result, name, members, canToggle),
        if (state.openGroups.contains(groupKey(result, name)))
          for (final item in members)
            _getItemTile(
              context,
              state,
              result,
              item,
              canToggle: canToggle,
              depth: 1,
            ),
      ],
    ];
  }

  int _bytesOf(List<ScanItem> items) =>
      items.fold(0, (s, i) => s + i.sizeBytes);

  Widget _getGroupRow(
    BuildContext context,
    CleanUpState state,
    RuleResult result,
    String name,
    List<ScanItem> members,
    bool canToggle,
  ) {
    final s = S.of(context);
    final key = groupKey(result, name);
    final open = state.openGroups.contains(key);
    final total = _bytesOf(members);
    final selected = members.fold(
      0,
      (sum, i) =>
          sum +
          KeepSelection(i, state.entries).selectedBytesOf(
            i.path,
            i.sizeBytes,
          ),
    );
    final check = selected == 0
        ? false
        : selected == total
        ? true
        : null;
    final deleting = members.any((i) => state.deleting.contains(i.path));
    return Padding(
      padding: const EdgeInsets.only(
        left: Units.kResultIndent - Units.kEntryIconSlot,
        right: Units.kSPadding,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: open ? s.btnHideContents : s.btnShowContents,
            icon: Icon(open ? Icons.expand_more : Icons.chevron_right),
            onPressed: () => context.read<CleanUpBloc>().add(ToggleGroup(key)),
          ),
          Checkbox(
            tristate: true,
            value: check,
            onChanged: canToggle
                ? (v) => context.read<CleanUpBloc>().add(
                    ToggleItems(members, v ?? false),
                  )
                : null,
          ),
          Expanded(
            child: _getEntryText(
              context,
              name,
              s.labelUnusedVersions(members.length),
              null,
            ),
          ),
          Text(
            _sizeText(context, selected, total),
            style: TextStyles.bodySmall(context),
          ),
          if (deleting)
            const SizedBox.square(
              dimension: Units.kEntryIconSlot,
              child: Padding(
                padding: EdgeInsets.all(Units.kMPadding),
                child: CircularProgressIndicator(
                  strokeWidth: Units.kProgressStrokeWidth,
                ),
              ),
            )
          else
            IconButton(
              tooltip: s.btnDeleteGroup,
              icon: Icon(
                Icons.delete_outline,
                size: Units.kAppIconSizeSmall,
                color: Theme.of(context).colorScheme.error,
              ),
              onPressed: state.busy || !result.canClean
                  ? null
                  : () => _confirmDeleteGroup(
                      context,
                      result,
                      name,
                      members,
                      total,
                    ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteGroup(
    BuildContext context,
    RuleResult result,
    String name,
    List<ScanItem> members,
    int bytes,
  ) async {
    final s = S.of(context);
    final bloc = context.read<CleanUpBloc>();
    final ok = await openAppDialog(
      context,
      icon: Icons.delete_outline,
      title: s.titleDeleteGroup(members.length, name),
      content: [
        s.messageDeleteGroup(formatBytes(bytes), members.length),
        members.map((i) => i.title ?? i.path).join(', '),
        ?result.rule.warning,
      ].join('\n\n'),
      positiveButtonText: s.btnDeleteNow,
      negativeButtonText: s.btnCancel,
      isDestructive: true,
    );
    if (ok ?? false) bloc.add(DeleteItems(result, members, name));
  }

  bool? _ruleCheck(RuleResult result) {
    if (!result.canClean || !result.selected) return false;
    final full = result.items.every((i) => i.selected && i.kept.isEmpty);
    return full ? true : null;
  }

  /// "2 GB" or, when only part is selected, "1.5 GB of 2 GB".
  String _sizeText(BuildContext context, int selected, int total) =>
      selected == total || selected == 0
      ? formatBytes(total)
      : S.of(context).labelSizeOf(formatBytes(selected), formatBytes(total));

  List<ScanItem> _sortedItems(CleanUpState state, List<ScanItem> items) =>
      switch (state.sort) {
        EntrySort.size => [
          ...items,
        ]..sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes)),
        EntrySort.changed => [
          ...items,
        ]..sort((a, b) => compareOldestFirst(a.lastModified, b.lastModified)),
      };

  List<FolderEntry> _sortedEntries(
    CleanUpState state,
    List<FolderEntry> entries,
  ) => switch (state.sort) {
    EntrySort.size => entries,
    EntrySort.changed => [
      ...entries,
    ]..sort((a, b) => compareOldestFirst(a.newest, b.newest)),
  };

  Widget _getItemTile(
    BuildContext context,
    CleanUpState state,
    RuleResult result,
    ScanItem item, {
    required bool canToggle,
    int depth = 0,
  }) {
    final type = result.rule.type;
    final isFolder =
        type == RuleType.folderContents ||
        type == RuleType.projectArtifacts ||
        type == RuleType.unusedVersions;
    final keep = KeepSelection(item, state.entries);
    return Column(
      children: [
        _getEntryRow(
          context,
          state,
          result,
          item,
          path: item.path,
          title: item.title ?? item.path,
          hint: item.title == null ? null : item.path,
          bytes: item.sizeBytes,
          depth: depth,
          check: keep.stateOf(item.path),
          canToggle: canToggle,
          subtitle: _itemSubtitle(context, item),
          lastModified: item.lastModified,
          isFolder: isFolder,
          sizeKnown: !result.sizeUnknown,
          onChanged: (v) =>
              context.read<CleanUpBloc>().add(ToggleItem(item, v)),
        ),
        if (isFolder && state.expanded.contains(item.path))
          _getEntryChildren(context, state, result, item, item.path, depth + 1),
      ],
    );
  }

  String? _itemSubtitle(BuildContext context, ScanItem item) {
    final parts = [
      ?item.note,
      if (item.lastModified != null) changedAgo(context, item.lastModified!),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Widget _getEntryChildren(
    BuildContext context,
    CleanUpState state,
    RuleResult result,
    ScanItem item,
    String folder,
    int depth,
  ) {
    final indent = EdgeInsets.only(
      left: Units.kResultIndent + depth * Units.kEntryIndent,
      right: Units.kStandardPadding,
      bottom: Units.kSPadding,
    );
    final entries = state.entries[folder];
    if (entries == null) {
      return Padding(padding: indent, child: const LinearProgressIndicator());
    }
    if (entries.isEmpty) {
      return Padding(
        padding: indent,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            S.of(context).messageNothingInside,
            style: TextStyles.labelSmall(context),
          ),
        ),
      );
    }
    final sorted = _sortedEntries(state, entries);
    final showAll =
        state.showAll.contains(folder) || sorted.length <= Units.kEntriesShown;
    final shown = showAll ? sorted : sorted.take(Units.kEntriesShown);
    return Column(
      children: [
        for (final e in shown)
          _getEntryTile(context, state, result, item, e, depth),
        if (!showAll)
          Padding(
            padding: indent,
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () =>
                    context.read<CleanUpBloc>().add(ShowAllEntries(folder)),
                child: Text(S.of(context).btnShowAllEntries(sorted.length)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _getEntryTile(
    BuildContext context,
    CleanUpState state,
    RuleResult result,
    ScanItem item,
    FolderEntry entry,
    int depth,
  ) {
    final keep = KeepSelection(item, state.entries);
    return Column(
      children: [
        _getEntryRow(
          context,
          state,
          result,
          item,
          path: entry.path,
          title: p.basename(entry.path),
          bytes: entry.bytes,
          depth: depth,
          check: keep.stateOf(entry.path),
          canToggle: !state.busy && result.canClean,
          subtitle: [
            if (entry.isDir) S.of(context).labelFiles(entry.files),
            if (entry.newest != null) changedAgo(context, entry.newest!),
          ].join(' · '),
          lastModified: entry.newest,
          isFolder: entry.isDir,
          sizeKnown: true,
          onChanged: (v) => context.read<CleanUpBloc>().add(
            ToggleEntry(item, entry.path, entry.bytes, v),
          ),
        ),
        if (entry.isDir && state.expanded.contains(entry.path))
          _getEntryChildren(
            context,
            state,
            result,
            item,
            entry.path,
            depth + 1,
          ),
      ],
    );
  }

  /// One row: open arrow, tick box, name with size details, size, and the
  /// open-folder and delete buttons.
  Widget _getEntryRow(
    BuildContext context,
    CleanUpState state,
    RuleResult result,
    ScanItem item, {
    required String path,
    required String title,
    String? hint,
    required int bytes,
    required int depth,
    required bool? check,
    required bool canToggle,
    required String? subtitle,
    required DateTime? lastModified,
    required bool isFolder,
    required bool sizeKnown,
    required ValueChanged<bool> onChanged,
  }) {
    final selected = KeepSelection(
      item,
      state.entries,
    ).selectedBytesOf(path, bytes);
    return Padding(
      padding: EdgeInsets.only(
        left:
            Units.kResultIndent -
            Units.kEntryIconSlot +
            depth * Units.kEntryIndent,
        right: Units.kSPadding,
      ),
      child: Row(
        children: [
          _getExpandButton(context, state, result, path, isFolder: isFolder),
          Checkbox(
            tristate: true,
            value: check,
            onChanged: canToggle ? (v) => onChanged(v ?? false) : null,
          ),
          Expanded(
            child: _getEntryText(
              context,
              title,
              subtitle,
              lastModified,
              hint: hint,
            ),
          ),
          if (sizeKnown)
            Text(
              _sizeText(context, selected, bytes),
              style: TextStyles.bodySmall(context),
            ),
          if (isFolder)
            IconButton(
              tooltip: S.of(context).btnOpenFolder,
              icon: const Icon(
                Icons.folder_open,
                size: Units.kAppIconSizeSmall,
              ),
              onPressed: () =>
                  context.read<HomeBloc>().add(RevealInFileManager(path)),
            ),
          if (isFolder || depth > 0)
            _getDeleteButton(context, state, result, item, path, bytes),
        ],
      ),
    );
  }

  Widget _getExpandButton(
    BuildContext context,
    CleanUpState state,
    RuleResult result,
    String path, {
    required bool isFolder,
  }) {
    if (!isFolder) return const SizedBox(width: Units.kEntryIconSlot);
    final expanded = state.expanded.contains(path);
    final s = S.of(context);
    return IconButton(
      tooltip: expanded ? s.btnHideContents : s.btnShowContents,
      icon: Icon(expanded ? Icons.expand_more : Icons.chevron_right),
      onPressed: () =>
          context.read<CleanUpBloc>().add(ToggleExpanded(result, path)),
    );
  }

  Widget _getEntryText(
    BuildContext context,
    String title,
    String? subtitle,
    DateTime? lastModified, {
    String? hint,
  }) {
    final label = hint ?? title;
    return Tooltip(
      message: lastModified == null
          ? label
          : '$label\n${S.of(context).hintLastChanged(lastModified.toDateTimeString())}',
      waitDuration: const Duration(milliseconds: 600),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyles.bodySmall(context),
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null && subtitle.isNotEmpty)
            Text(subtitle, style: TextStyles.labelSmall(context)),
        ],
      ),
    );
  }

  Widget _getDeleteButton(
    BuildContext context,
    CleanUpState state,
    RuleResult result,
    ScanItem item,
    String path,
    int bytes,
  ) {
    if (state.deleting.contains(path)) {
      return const SizedBox.square(
        dimension: Units.kEntryIconSlot,
        child: Padding(
          padding: EdgeInsets.all(Units.kMPadding),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return IconButton(
      tooltip: S.of(context).btnDelete,
      icon: Icon(
        Icons.delete_outline,
        size: Units.kAppIconSizeSmall,
        color: Theme.of(context).colorScheme.error,
      ),
      onPressed: state.busy || !result.canClean
          ? null
          : () => _confirmDelete(context, result, item, path, bytes),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    RuleResult result,
    ScanItem item,
    String path,
    int bytes,
  ) async {
    final s = S.of(context);
    final bloc = context.read<CleanUpBloc>();
    final isItem = path == item.path;
    final keptInside = item.kept.keys.any(
      (k) => p.isWithin(path, k) || (isItem && k != path),
    );
    final lines = [
      s.messageDeleteEntry(formatBytes(bytes), path, PlatformWords.bin),
      if (isItem && result.rule.type == RuleType.folderContents)
        s.messageDeleteItemContents,
      if (keptInside) s.messageDeleteKeepsKept,
      ?result.rule.warning,
    ];
    final ok = await openAppDialog(
      context,
      icon: Icons.delete_outline,
      title: s.titleDeleteName(p.basename(path)),
      content: lines.join('\n\n'),
      positiveButtonText: s.btnDeleteNow,
      negativeButtonText: s.btnCancel,
      isDestructive: true,
    );
    if (ok ?? false) bloc.add(DeleteEntry(result, item, path));
  }

  Widget _getActionBar(BuildContext context, CleanUpState state) {
    return Material(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Units.kXLPadding,
          vertical: Units.kMPadding,
        ),
        child: Row(
          children: [
            if (state.status == ScanStatus.cleaning)
              ..._getCleaningProgress(context, state)
            else
              ..._getDryRunSwitch(context, state),
            Padding(
              padding: const EdgeInsets.only(left: Units.kMPadding),
              child: _getCleanButton(context, state),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _getCleaningProgress(BuildContext context, CleanUpState state) {
    return [
      const SizedBox.square(
        dimension: Units.kProgressSize,
        child: CircularProgressIndicator(
          strokeWidth: Units.kProgressStrokeWidth,
        ),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(left: Units.kMPadding),
          child: Text(state.progress, overflow: TextOverflow.ellipsis),
        ),
      ),
    ];
  }

  List<Widget> _getDryRunSwitch(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    return [
      Switch(
        value: state.dryRun,
        onChanged: state.busy
            ? null
            : (v) => context.read<CleanUpBloc>().add(SetDryRun(v)),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(left: Units.kSPadding),
          child: Text(state.dryRun ? s.labelDryRunOn : s.labelDryRunOff),
        ),
      ),
    ];
  }

  Widget _getCleanButton(BuildContext context, CleanUpState state) {
    final s = S.of(context);
    final size = formatBytes(state.selectedBytes);
    return FilledButton.icon(
      style: state.dryRun
          ? null
          : FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
      onPressed: state.canClean ? () => _confirmAndClean(state) : null,
      icon: Icon(
        state.dryRun ? Icons.visibility_outlined : Icons.delete_sweep_outlined,
      ),
      label: Text(state.dryRun ? s.btnPreviewSize(size) : s.btnCleanSize(size)),
    );
  }

  Future<void> _confirmAndClean(CleanUpState state) async {
    if (!state.dryRun) {
      final ok = await openAppDialog(
        context,
        title: S.of(context).titleDeleteSize(formatBytes(state.selectedBytes)),
        child: _getDeleteWarnings(context, state.selectedResults),
        negativeButtonText: S.of(context).btnCancel,
        positiveButtonText: S.of(context).btnDelete,
        isDestructive: true,
      );
      if (ok != true || !mounted) return;
    }
    _bloc!.add(CleanSelected());
  }

  Widget _getDeleteWarnings(BuildContext context, List<RuleResult> selected) {
    final s = S.of(context);
    final warnings = {
      for (final r in selected)
        if (r.rule.warning != null) r.rule.name: r.rule.warning!,
    };
    return SizedBox(
      width: Units.kDialogWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.messageCleanupsWillRun(selected.length)),
          if (warnings.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Units.kStandardPadding),
              child: Text(
                s.labelBeforeYouContinue,
                style: TextStyles.titleSmall(context),
              ),
            ),
          for (final MapEntry(key: name, value: w) in warnings.entries)
            Padding(
              padding: const EdgeInsets.only(top: Units.kSPadding),
              child: Text(s.labelBulletWarning(name, w)),
            ),
        ],
      ),
    );
  }

  Future<void> _showReport(CleanReport report) async {
    if (!mounted) return;
    final s = S.of(context);
    final freed = formatBytes(report.freedBytes);
    final scanAgain = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          report.dryRun
              ? Icons.visibility_outlined
              : Icons.check_circle_outline,
        ),
        title: Text(
          report.dryRun ? s.titleDryRunFreed(freed) : s.titleFreed(freed),
        ),
        content: Text(
          report.failedCount > 0
              ? s.messageFilesSkipped(report.failedCount)
              : report.dryRun
              ? s.messageNothingDeleted
              : s.messageAllCleaned,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<HomeBloc>().add(NavigateTo(HomeTab.activity));
            },
            child: Text(s.btnViewActivity),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, !report.dryRun),
            child: Text(report.dryRun ? s.btnOk : s.btnScanAgain),
          ),
        ],
      ),
    );
    if (scanAgain == true) _bloc?.add(ScanAgain());
  }
}
