import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/drives/drives_bloc.dart';
import 'package:pruno/src/application/bloc/drives/drives_state.dart';
import 'package:pruno/src/application/bloc/home/home_bloc.dart';
import 'package:pruno/src/application/bloc/home/home_event.dart';
import 'package:pruno/src/application/bloc/relocate/cold_view.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_bloc.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_event.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_state.dart';
import 'package:pruno/src/application/bloc/settings/settings_bloc.dart';
import 'package:pruno/src/application/bloc/settings/settings_state.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocation_repository.dart';
import 'package:pruno/src/data/relocation/relocator.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/colors.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/relocate/move_folder_dialog.dart';
import 'package:pruno/src/presentation/widgets/chips.dart';
import 'package:pruno/src/presentation/widgets/dialog/app_dialog.dart';
import 'package:pruno/src/presentation/widgets/sort_picker.dart';
import 'package:pruno/src/utils/extensions.dart';

class RelocatePage extends StatefulWidget {
  const RelocatePage({super.key});

  @override
  State<RelocatePage> createState() => _RelocateState();
}

class _RelocateState extends BaseState<RelocatePage> {
  RelocateBloc get _bloc => context.read<RelocateBloc>();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return BlocBuilder<DrivesBloc, DrivesState>(
      builder: (context, drivesState) {
        return BlocBuilder<RelocateBloc, RelocateState>(
          builder: (context, state) {
            final drives = drivesState.driveList;
            return ListView(
              padding: const EdgeInsets.all(Units.kXLPadding),
              children: [
                Text(s.titleRelocate, style: TextStyles.headline(context)),
                Padding(
                  padding: const EdgeInsets.only(top: Units.kXSPadding),
                  child: Text(
                    s.messageRelocateIntro,
                    style: TextStyles.bodyRegular(context),
                  ),
                ),
                _getTargetSection(context, state, drives),
                _getCachesSection(context, state, drives),
                _getFoldersSection(context, state),
                _getColdFoldersSection(context, state),
                if (state.wslDistros.isNotEmpty) _getWslSection(context, state),
              ],
            );
          },
        );
      },
    );
  }

  Widget _getSectionTitle(
    BuildContext context,
    String title,
    String subtitle,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Units.kMPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyles.titleLarge(context)),
          Padding(
            padding: const EdgeInsets.only(top: Units.kXXSPadding),
            child: Text(subtitle, style: TextStyles.bodySmall(context)),
          ),
        ],
      ),
    );
  }

  Widget _getTargetSection(
    BuildContext context,
    RelocateState state,
    List<DriveInfo> drives,
  ) {
    final s = S.of(context);
    final target = state.targetRoot;
    final targetDrive = target == null ? null : _bloc.driveOf(target, drives);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _getSectionTitle(context, s.titleTargetDrive, s.messageTargetDrive),
          Wrap(
            spacing: Units.kMPadding,
            runSpacing: Units.kMPadding,
            children: [
              for (final d in drives)
                _getDriveChoice(context, d, selected: d.root == targetDrive),
            ],
          ),
          _getTargetFolder(context, target),
        ],
      ),
    );
  }

  Widget _getDriveChoice(
    BuildContext context,
    DriveInfo drive, {
    required bool selected,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final problem = targetDriveProblem(drive);
    final enabled = problem == null;
    return SizedBox(
      width: Units.kTargetDriveWidth,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Units.kCardBorderRadius),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Units.kCardBorderRadius),
          onTap: enabled
              ? () => _bloc.add(SetTargetRoot(p.join(drive.root, 'Pruno')))
              : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Padding(
              padding: const EdgeInsets.all(Units.kMPadding),
              child: _getDriveChoiceContent(
                context,
                drive,
                problem,
                selected: selected,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _getDriveChoiceContent(
    BuildContext context,
    DriveInfo drive,
    TargetDriveProblem? problem, {
    required bool selected,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                drive.label,
                style: TextStyles.titleSmall(context),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (selected)
              Icon(
                Icons.check_circle,
                color: scheme.primary,
                size: Units.kAppIconSizeSmall,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: Units.kChipSpacing),
          child: Wrap(
            spacing: Units.kChipSpacing,
            children: [
              MediaChip(drive.mediaType),
              if (problem != null) InfoChip(problem.label, color: scheme.error),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: Units.kChipSpacing),
          child: Text(
            S.of(context).labelFree(formatBytes(drive.freeBytes)),
            style: TextStyles.bodySmall(context),
          ),
        ),
      ],
    );
  }

  Widget _getTargetFolder(BuildContext context, String? target) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kMPadding),
      child: Row(
        children: [
          Icon(
            target == null ? Icons.info_outline : Icons.folder,
            size: Units.kAppIconSizeSmall,
            color: Theme.of(context).colorScheme.primary,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: Units.kSPadding),
              child: Text(target ?? s.messageNoTarget),
            ),
          ),
          TextButton.icon(
            onPressed: () => _chooseTargetFolder(target),
            icon: const Icon(
              Icons.edit_outlined,
              size: Units.kAppIconSizeSmall,
            ),
            label: Text(s.btnChooseFolder),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseTargetFolder(String? current) async {
    final dir = await getDirectoryPath(initialDirectory: current);
    if (dir != null) _bloc.add(ChooseTargetFolder(dir));
  }

  Widget _getCachesSection(
    BuildContext context,
    RelocateState state,
    List<DriveInfo> drives,
  ) {
    final s = S.of(context);
    final target = state.targetRoot;
    final targetRoot = target == null ? null : _bloc.driveOf(target, drives);
    final targetIsHdd =
        drives.where((d) => d.root == targetRoot).firstOrNull?.mediaType ==
        MediaType.hdd;
    final statuses = state.statuses;
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _getSectionTitle(context, s.titleDevCaches, s.messageDevCaches),
          if (statuses == null)
            const Padding(
              padding: EdgeInsets.all(Units.kStandardPadding),
              child: LinearProgressIndicator(),
            )
          else if (state.statusError != null)
            Text(s.errReadCaches(state.statusError!))
          else
            for (final status in statuses)
              _getCacheTile(context, state, status, targetIsHdd: targetIsHdd),
        ],
      ),
    );
  }

  Widget _getCacheTile(
    BuildContext context,
    RelocateState state,
    CacheStatus status, {
    required bool targetIsHdd,
  }) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: Units.kXSPadding),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Units.kTileBorderRadius),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Units.kStandardPadding,
          vertical: Units.kMPadding,
        ),
        child: Row(
          children: [
            Expanded(
              child: _getCacheInfo(
                context,
                status,
                targetIsHdd: targetIsHdd,
              ),
            ),
            _getCacheSize(context, state, status),
            Padding(
              padding: const EdgeInsets.only(left: Units.kStandardPadding),
              child: SizedBox(
                width: Units.kActionColumnWidth,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _getCacheAction(
                    context,
                    state,
                    status,
                    targetIsHdd: targetIsHdd,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getCacheInfo(
    BuildContext context,
    CacheStatus status, {
    required bool targetIsHdd,
  }) {
    final s = S.of(context);
    final def = status.def;
    final record = status.record;
    final (label, color) = record != null
        ? (s.labelMovedByPruno, AppColors.forestGreen)
        : !status.exists
        ? (s.labelNotFound, Theme.of(context).colorScheme.outline)
        : status.isDefault
        ? (s.labelDefaultLocation, AppColors.royalBlue)
        : (s.labelCustomLocation(def.envVar), AppColors.amber);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Units.kSPadding,
          runSpacing: Units.kXSPadding,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(def.name, style: TextStyles.titleSmall(context)),
            InfoChip(label, color: color),
            if (def.slowOnHdd && targetIsHdd && record == null)
              InfoChip(
                s.labelSlowerOnHdd,
                color: AppColors.amber,
                icon: Icons.speed,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: Units.kXSPadding),
          child: Text(
            status.currentPath,
            style: TextStyles.bodySmall(context),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (record?.warning != null)
          Text(
            record!.warning!,
            style: TextStyles.bodySmall(
              context,
            )?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }

  Widget _getCacheSize(
    BuildContext context,
    RelocateState state,
    CacheStatus status,
  ) {
    final size = status.exists ? state.sizes[status.currentPath] : null;
    return SizedBox(
      width: Units.kSizeColumnWidth,
      child: Text(
        size == null ? (status.exists ? '…' : '') : formatBytes(size),
        textAlign: TextAlign.right,
        style: TextStyles.titleSmall(context),
      ),
    );
  }

  Widget? _getCacheAction(
    BuildContext context,
    RelocateState state,
    CacheStatus status, {
    required bool targetIsHdd,
  }) {
    final s = S.of(context);
    final def = status.def;
    final record = status.record;
    final busy = state.jobRunning;
    if (record != null) {
      return OutlinedButton(
        onPressed: busy
            ? null
            : () => _confirmAndRun(
                title: s.titleMoveBackName(def.name),
                details: [
                  s.messageFromTo(record.target, record.source),
                  s.messageUndoCache(def.envVar),
                  s.messageCloseProcesses(def.processes.join(', ')),
                ],
                event: UndoRelocation(record, programs: def.processes),
              ),
        child: Text(s.btnMoveBack),
      );
    }
    final target = state.targetRoot;
    if (!status.exists) return null;
    return FilledButton.tonal(
      onPressed: busy || target == null
          ? null
          : () => _confirmAndRun(
              title: s.titleMoveName(def.name),
              details: [
                s.messageFromTo(
                  status.currentPath,
                  p.join(target, 'caches', def.folderName),
                ),
                if (def.pathEntries.isEmpty)
                  s.messageCacheSteps(def.envVar)
                else
                  s.messageCacheStepsPath(def.envVar),
                if (def.processes.isNotEmpty)
                  s.messageCloseFirst(def.processes.join(', ')),
                if (def.slowOnHdd && targetIsHdd) s.messageHddSlower,
                ?def.note,
                s.messageRestartTools,
              ],
              event: MoveCache(status),
            ),
      child: Text(s.btnMove),
    );
  }

  /// Asks before a move or move back, then starts it.
  Future<void> _confirmAndRun({
    required String title,
    required List<String> details,
    required RelocateEvent event,
  }) async {
    final s = S.of(context);
    final ok = await openAppDialog(
      context,
      title: title,
      child: SizedBox(
        width: Units.kDialogWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final d in details)
              Padding(
                padding: const EdgeInsets.only(bottom: Units.kSPadding),
                child: Text(d),
              ),
          ],
        ),
      ),
      negativeButtonText: s.btnCancel,
      positiveButtonText: s.btnStart,
    );
    if (ok == true && mounted) _bloc.add(event);
  }

  Widget _getFoldersSection(BuildContext context, RelocateState state) {
    final s = S.of(context);
    final folders = state.movedFolders;
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _getSectionTitle(
                  context,
                  s.titleMovedFolders,
                  s.messageMovedFolders,
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: state.jobRunning || state.targetRoot == null
                    ? null
                    : _pickFolderToMove,
                icon: const Icon(Icons.drive_file_move_outline),
                label: Text(s.btnMoveAFolder),
              ),
            ],
          ),
          if (folders.isEmpty)
            Text(
              s.messageNoFoldersMoved,
              style: TextStyles.bodySmall(context),
            )
          else
            for (final r in folders) _getMovedFolderTile(context, state, r),
        ],
      ),
    );
  }

  Future<void> _pickFolderToMove() async {
    final dir = await getDirectoryPath();
    if (dir != null && mounted) await openMoveFolderDialog(context, dir);
  }

  Widget _getMovedFolderTile(
    BuildContext context,
    RelocateState state,
    RelocationRecord r,
  ) {
    final s = S.of(context);
    final moved = s.labelMovedTo(r.target, formatBytes(r.bytes));
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(r.linkLeft ? Icons.link : Icons.folder_outlined),
      title: Text(r.source, overflow: TextOverflow.ellipsis),
      subtitle: Text(r.warning == null ? moved : '$moved\n${r.warning}'),
      trailing: OutlinedButton(
        onPressed: state.jobRunning
            ? null
            : () => _confirmAndRun(
                title: s.titleMoveFolderBack,
                details: [
                  s.messageFromTo(r.target, r.source),
                  s.messageLinkReplaced,
                ],
                event: UndoRelocation(r),
              ),
        child: Text(s.btnMoveBack),
      ),
    );
  }

  Widget _getColdFoldersSection(BuildContext context, RelocateState state) {
    final s = S.of(context);
    final folders = state.coldFolders;
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _getColdFoldersTitle(context)),
              FilledButton.tonalIcon(
                onPressed: state.coldSearching
                    ? null
                    : () => _bloc.add(FindColdFolders()),
                icon: state.coldSearching
                    ? const SizedBox.square(
                        dimension: Units.kProgressSizeSmall,
                        child: CircularProgressIndicator(
                          strokeWidth: Units.kProgressStrokeWidth,
                        ),
                      )
                    : const Icon(Icons.manage_search),
                label: Text(folders == null ? s.btnFind : s.btnSearchAgain),
              ),
            ],
          ),
          if (state.coldError != null)
            Text(state.coldError!, style: TextStyles.error(context)),
          if (state.coldSearching)
            Text(
              s.messageSearchingCold,
              style: TextStyles.bodySmall(context),
            ),
          if (folders != null && folders.isEmpty)
            Text(s.messageNothingFound, style: TextStyles.bodySmall(context)),
          if (folders != null && folders.isNotEmpty) ...[
            _getColdToolbar(context, state),
            if (state.coldUsage == null)
              Text(
                s.messageAddProjectFoldersForUsage,
                style: TextStyles.bodySmall(context),
              ),
            for (final g in groupColdItems(
              [
                for (final f in folders.take(50))
                  ColdItem.folder(f, state.coldUsage),
              ],
              state.coldSort,
              bySiblings: true,
            ))
              ..._getColdGroup(context, state, g, 0),
          ],
        ],
      ),
    );
  }

  Widget _getColdFoldersTitle(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      buildWhen: (a, b) => a.saved?.coldDays != b.saved?.coldDays,
      builder: (context, settings) {
        final s = S.of(context);
        return _getSectionTitle(
          context,
          s.titleColdFolders,
          s.messageColdFolders(settings.saved?.coldDays ?? 90),
        );
      },
    );
  }

  Widget _getColdToolbar(BuildContext context, RelocateState state) {
    final s = S.of(context);
    final toMove = state.coldToMove;
    return Padding(
      padding: const EdgeInsets.only(top: Units.kSPadding),
      child: Wrap(
        spacing: Units.kStandardPadding,
        runSpacing: Units.kSPadding,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SortPicker(
            value: state.coldSort,
            onChanged: (v) => _bloc.add(SetColdSort(v)),
          ),
          FilledButton.icon(
            onPressed:
                toMove.isEmpty || state.jobRunning || state.targetRoot == null
                ? null
                : () => openMoveFoldersDialog(context, toMove),
            icon: const Icon(Icons.drive_file_move_outline),
            label: Text(
              s.btnMoveSelected(
                toMove.length,
                formatBytes(state.coldSelectedBytes),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A group row with its items when open, or a single item.
  List<Widget> _getColdGroup(
    BuildContext context,
    RelocateState state,
    ColdGroup g,
    int depth,
  ) {
    if (!g.isGroup) {
      return _getColdItem(
        context,
        state,
        g.items.single,
        depth,
        grouped: false,
      );
    }
    final open = state.coldOpen.contains(g.key);
    return [
      _getColdGroupRow(context, state, g, depth, open: open),
      if (open)
        for (final item in g.items)
          ..._getColdItem(context, state, item, depth + 1, grouped: true),
    ];
  }

  Widget _getColdGroupRow(
    BuildContext context,
    RelocateState state,
    ColdGroup g,
    int depth, {
    required bool open,
  }) {
    final s = S.of(context);
    final paths = [
      for (final i in g.items)
        if (i.isDir) i.path,
    ];
    final ticked = paths.where((x) => _isTicked(state, x)).length;
    final count = g.isPackage
        ? s.labelVersionCount(g.items.length)
        : s.labelFolderCount(g.items.length);
    final used = g.isPackage && g.items.any((i) => i.tag?.used != null)
        ? ' · ${s.labelUsedCount(g.usedCount)}'
        : '';
    final newest = g.newest;
    return Padding(
      padding: EdgeInsets.only(left: depth * Units.kEntryIndent),
      child: Row(
        children: [
          IconButton(
            tooltip: open ? s.btnHideContents : s.btnShowContents,
            icon: Icon(open ? Icons.expand_more : Icons.chevron_right),
            onPressed: () => _bloc.add(ToggleColdOpen(g.key, isFolder: false)),
          ),
          Checkbox(
            tristate: true,
            value: ticked == 0
                ? false
                : ticked == paths.length
                ? true
                : null,
            onChanged: paths.isEmpty
                ? null
                : (v) => _bloc.add(
                    ToggleColdSelected(paths, value: ticked < paths.length),
                  ),
          ),
          Expanded(
            child: _getColdText(
              context,
              g.label,
              [
                '$count$used',
                if (newest != null) changedAgo(context, newest),
              ].join(' · '),
              hint: g.label,
              changed: newest,
            ),
          ),
          Text(formatBytes(g.bytes), style: TextStyles.bodySmall(context)),
        ],
      ),
    );
  }

  /// One folder or file, and what is inside it when open.
  List<Widget> _getColdItem(
    BuildContext context,
    RelocateState state,
    ColdItem item,
    int depth, {
    required bool grouped,
  }) {
    final open = item.isDir && state.coldOpen.contains(item.path);
    final entries = state.coldEntries[item.path];
    return [
      _getColdItemRow(
        context,
        state,
        item,
        depth,
        grouped: grouped,
        open: open,
      ),
      if (open && state.coldLoading.contains(item.path))
        _getColdNote(
          context,
          depth + 1,
          child: const SizedBox.square(
            dimension: Units.kProgressSizeSmall,
            child: CircularProgressIndicator(
              strokeWidth: Units.kProgressStrokeWidth,
            ),
          ),
        ),
      if (open && entries != null && entries.isEmpty)
        _getColdNote(
          context,
          depth + 1,
          child: Text(
            S.of(context).labelEmptyFolder,
            style: TextStyles.bodySmall(context),
          ),
        ),
      if (open && entries != null && entries.isNotEmpty) ...[
        for (final g in groupColdItems(
          [
            for (final e in entries.take(_kEntriesShown))
              ColdItem.entry(e, state.coldUsage),
          ],
          state.coldSort,
        ))
          ..._getColdGroup(context, state, g, depth + 1),
        if (entries.length > _kEntriesShown)
          _getColdNote(
            context,
            depth + 1,
            child: Text(
              S.of(context).labelMoreEntries(entries.length - _kEntriesShown),
              style: TextStyles.bodySmall(context),
            ),
          ),
      ],
    ];
  }

  static const _kEntriesShown = 100;

  Widget _getColdItemRow(
    BuildContext context,
    RelocateState state,
    ColdItem item,
    int depth, {
    required bool grouped,
    required bool open,
  }) {
    final s = S.of(context);
    final tag = item.tag;
    final title = grouped && tag != null
        ? tag.version
        : depth == 0 && !grouped
        ? item.path
        : p.basename(item.path);
    final changed = item.changed;
    final inTicked = _insideTicked(state, item.path);
    final partly = state.coldSelected.any((x) => p.isWithin(item.path, x));
    return Padding(
      padding: EdgeInsets.only(left: depth * Units.kEntryIndent),
      child: Row(
        children: [
          if (item.isDir)
            IconButton(
              tooltip: open ? s.btnHideContents : s.btnShowContents,
              icon: Icon(open ? Icons.expand_more : Icons.chevron_right),
              onPressed: () => _bloc.add(ToggleColdOpen(item.path)),
            )
          else
            const SizedBox(width: Units.kEntryIconSlot),
          Checkbox(
            tristate: true,
            value: inTicked || state.coldSelected.contains(item.path)
                ? true
                : partly
                ? null
                : false,
            onChanged: !item.isDir || inTicked
                ? null
                : (v) => _bloc.add(
                    ToggleColdSelected([
                      item.path,
                    ], value: !state.coldSelected.contains(item.path)),
                  ),
          ),
          Expanded(
            child: _getColdText(
              context,
              title,
              changed == null ? null : changedAgo(context, changed),
              hint: item.path,
              changed: changed,
            ),
          ),
          if (tag?.used != null) _getUsageChip(context, used: tag!.used!),
          Padding(
            padding: const EdgeInsets.only(left: Units.kSPadding),
            child: Text(
              formatBytes(item.bytes),
              style: TextStyles.bodySmall(context),
            ),
          ),
          IconButton(
            tooltip: s.btnShowInFileManager,
            icon: const Icon(Icons.folder_open, size: Units.kAppIconSizeSmall),
            onPressed: () =>
                context.read<HomeBloc>().add(RevealInFileManager(item.path)),
          ),
          if (item.isDir)
            TextButton(
              onPressed:
                  state.jobRunning || state.targetRoot == null || inTicked
                  ? null
                  : () => openMoveFolderDialog(context, item.path),
              child: Text(s.btnMove),
            ),
        ],
      ),
    );
  }

  Widget _getUsageChip(BuildContext context, {required bool used}) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: Units.kSPadding),
      child: InfoChip(
        used ? s.labelUsedByProject : s.labelNotUsedByProject,
        color: used ? AppColors.forestGreen : AppColors.slate,
        icon: used ? Icons.check_circle_outline : Icons.remove_circle_outline,
      ),
    );
  }

  Widget _getColdText(
    BuildContext context,
    String title,
    String? subtitle, {
    required String hint,
    DateTime? changed,
  }) {
    return Tooltip(
      message: changed == null
          ? hint
          : '$hint\n${S.of(context).hintLastChanged(changed.toDateTimeString())}',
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

  Widget _getColdNote(
    BuildContext context,
    int depth, {
    required Widget child,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        left: depth * Units.kEntryIndent + Units.kEntryIconSlot * 2,
        top: Units.kXSPadding,
        bottom: Units.kXSPadding,
      ),
      child: Align(alignment: Alignment.centerLeft, child: child),
    );
  }

  /// Ticked itself, or inside a ticked folder.
  static bool _isTicked(RelocateState state, String path) =>
      state.coldSelected.contains(path) || _insideTicked(state, path);

  /// Inside a ticked folder: moved with it.
  static bool _insideTicked(RelocateState state, String path) =>
      state.coldSelected.any((x) => p.isWithin(x, path));

  Widget _getWslSection(BuildContext context, RelocateState state) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kXXLPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _getSectionTitle(context, s.titleWsl, s.messageWsl),
          for (final d in state.wslDistros) _getWslTile(context, state, d),
        ],
      ),
    );
  }

  Widget _getWslTile(BuildContext context, RelocateState state, WslDistro d) {
    final s = S.of(context);
    final record = state.wslRecord(d.name);
    final target = state.targetRoot;
    final busy = state.jobRunning;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.terminal),
      title: Text(d.name),
      subtitle: Text(s.labelWslDetails(d.basePath, formatBytes(d.diskBytes))),
      trailing: record != null
          ? OutlinedButton(
              onPressed: busy
                  ? null
                  : () => _confirmAndRun(
                      title: s.titleMoveBackName(d.name),
                      details: [
                        s.messageToPath(record.source),
                        s.messageWslShutdown,
                      ],
                      event: UndoRelocation(record),
                    ),
              child: Text(s.btnMoveBack),
            )
          : FilledButton.tonal(
              onPressed: busy || target == null
                  ? null
                  : () => _confirmAndRun(
                      title: s.titleMoveName(d.name),
                      details: [
                        s.messageToPath(p.join(target, 'wsl', d.name)),
                        s.messageWslMoveWarning,
                      ],
                      event: MoveWsl(d),
                    ),
              child: Text(s.btnMove),
            ),
    );
  }
}
