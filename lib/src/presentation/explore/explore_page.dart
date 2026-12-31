import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/drives/drives_bloc.dart';
import 'package:pruno/src/application/bloc/drives/drives_state.dart';
import 'package:pruno/src/application/bloc/explore/explore_bloc.dart';
import 'package:pruno/src/application/bloc/explore/explore_event.dart';
import 'package:pruno/src/application/bloc/explore/explore_state.dart';
import 'package:pruno/src/application/bloc/home/home_bloc.dart';
import 'package:pruno/src/application/bloc/home/home_event.dart';
import 'package:pruno/src/application/bloc/home/home_state.dart';
import 'package:pruno/src/application/bloc/links/links_bloc.dart';
import 'package:pruno/src/application/bloc/links/links_event.dart';
import 'package:pruno/src/application/core/entry_sort.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/relocate/move_folder_dialog.dart';
import 'package:pruno/src/presentation/widgets/dialog/app_dialog.dart';
import 'package:pruno/src/presentation/widgets/sort_picker.dart';
import 'package:pruno/src/presentation/widgets/treemap.dart';
import 'package:pruno/src/utils/extensions.dart';
import 'package:pruno/src/utils/platform_words.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExploreState();
}

class _ExploreState extends BaseState<ExplorePage> {
  ExploreBloc get _bloc => context.read<ExploreBloc>();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return BlocBuilder<ExploreBloc, ExploreState>(
      builder: (context, state) {
        return DefaultTabController(
          length: 3,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Units.kXLPadding,
              Units.kXLPadding,
              Units.kXLPadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.titleExplore, style: TextStyles.headline(context)),
                Padding(
                  padding: const EdgeInsets.only(top: Units.kXSPadding),
                  child: Text(
                    s.messageExploreIntro(PlatformWords.bin),
                    style: TextStyles.bodyRegular(context),
                  ),
                ),
                _getRootPicker(context, state),
                if (state.busy) _getProgress(context, state),
                if (state.error != null)
                  Text(state.error!, style: TextStyles.error(context)),
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    Tab(text: s.labelTabSpaceMap),
                    Tab(text: s.labelTabLargestFiles),
                    Tab(text: s.labelTabDuplicates),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _getSpaceMapTab(context, state),
                      _getLargestFilesTab(context, state),
                      _getDuplicatesTab(context, state),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _getRootPicker(BuildContext context, ExploreState state) {
    return BlocBuilder<DrivesBloc, DrivesState>(
      builder: (context, drivesState) =>
          _getRootChips(context, state, drivesState.driveList),
    );
  }

  Widget _getRootChips(
    BuildContext context,
    ExploreState state,
    List<DriveInfo> drives,
  ) {
    final isFolder =
        state.root != null && !drives.any((d) => d.root == state.root);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kStandardPadding),
      child: Wrap(
        spacing: Units.kSPadding,
        runSpacing: Units.kSPadding,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final d in drives)
            ChoiceChip(
              label: Text(d.label),
              selected: state.root == d.root,
              onSelected: state.busy
                  ? null
                  : (_) => _bloc.add(SetExploreRoot(d.root)),
            ),
          ActionChip(
            avatar: const Icon(
              Icons.folder_open,
              size: Units.kAppIconSizeSmall,
            ),
            label: Text(isFolder ? state.root! : S.of(context).btnChooseFolder),
            onPressed: state.busy ? null : () => _chooseFolder(state.root),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseFolder(String? current) async {
    final dir = await getDirectoryPath(initialDirectory: current);
    if (dir != null) _bloc.add(SetExploreRoot(dir));
  }

  Widget _getProgress(BuildContext context, ExploreState state) {
    final s = S.of(context);
    final pr = state.progress;
    final text = pr == null
        ? (state.analyzing ? s.labelMeasuring : s.labelComparing)
        : state.analyzing
        ? s.labelMeasuringProgress(
            pr.files,
            formatBytes(pr.bytes),
            pr.currentPath,
          )
        : s.labelComparingProgress(pr.files, pr.bytes, pr.currentPath);
    return Padding(
      padding: const EdgeInsets.only(top: Units.kMPadding),
      child: Row(
        children: [
          const SizedBox.square(
            dimension: Units.kProgressSizeSmall,
            child: CircularProgressIndicator(
              strokeWidth: Units.kProgressStrokeWidth,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: Units.kSPadding + 2),
              child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getSpaceMapTab(BuildContext context, ExploreState state) {
    final s = S.of(context);
    final current = state.current;
    if (current == null) {
      return _getEmptyHint(
        context,
        icon: Icons.space_dashboard_outlined,
        message: state.analyzing
            ? s.messageMeasuringLarge
            : s.messageAnalyzeRoot(state.root ?? s.labelADrive),
        action: state.analyzing ? null : _getAnalyzeButton(context, state),
      );
    }
    final nodes = current.children
        .where((n) => !state.removed.contains(n.path) || n.isOther)
        .toList();
    return Padding(
      padding: const EdgeInsets.only(
        top: Units.kMPadding,
        bottom: Units.kStandardPadding,
      ),
      child: Column(
        children: [
          _getSpaceMapHeader(context, state),
          Expanded(child: _getSpaceMap(context, current, nodes)),
        ],
      ),
    );
  }

  Widget _getEmptyHint(
    BuildContext context, {
    required IconData icon,
    required String message,
    Widget? action,
  }) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: Units.kAppIconSizeLarge,
            color: Theme.of(context).colorScheme.outline,
          ),
          Padding(
            padding: const EdgeInsets.only(top: Units.kMPadding),
            child: Text(message, textAlign: TextAlign.center),
          ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: Units.kMPadding),
              child: action,
            ),
        ],
      ),
    );
  }

  Widget _getAnalyzeButton(BuildContext context, ExploreState state) {
    final s = S.of(context);
    return FilledButton.icon(
      onPressed: state.busy || state.root == null
          ? null
          : () => _bloc.add(AnalyzeSpace()),
      icon: const Icon(Icons.space_dashboard_outlined),
      label: Text(state.report == null ? s.btnAnalyze : s.btnAnalyzeAgain),
    );
  }

  Widget _getSpaceMapHeader(BuildContext context, ExploreState state) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _getBreadcrumbs(context, state)),
        _getAnalyzeButton(context, state),
      ],
    );
  }

  /// The path from the analyzed root to the open folder. It wraps onto more
  /// lines when deep, so the whole path stays visible.
  Widget _getBreadcrumbs(BuildContext context, ExploreState state) {
    final crumbs = [state.report!.root, ...state.path];
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < crumbs.length; i++)
            _getCrumb(context, crumbs, i, constraints.maxWidth),
        ],
      ),
    );
  }

  /// One step of the path; a step longer than the whole row (a deep folder
  /// chosen as the root) is shortened, with the full path on hover.
  Widget _getCrumb(
    BuildContext context,
    List<FolderNode> crumbs,
    int i,
    double maxWidth,
  ) {
    final crumb = crumbs[i];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (i > 0)
          const Icon(Icons.chevron_right, size: Units.kAppIconSizeSmall),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth - Units.kAppIconSizeSmall,
          ),
          child: Tooltip(
            message: crumb.path,
            waitDuration: const Duration(milliseconds: 600),
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: Units.kSPadding,
                ),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: i == crumbs.length - 1
                  ? null
                  : () => _bloc.add(GoToCrumb(i - 1)),
              child: Text(
                '${i == 0 ? crumb.path : crumb.name}  ${formatBytes(crumb.size)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _getSpaceMap(
    BuildContext context,
    FolderNode current,
    List<FolderNode> nodes,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: Units.kMPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Treemap(
              nodes: nodes,
              onOpen: (n) => _bloc.add(OpenFolder(n)),
              onSecondary: _showNodeMenu,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: Units.kStandardPadding),
              child: _getMapList(context, nodes),
            ),
          ),
        ],
      ),
    );
  }

  /// Beside the map: sort, ticks with one button to remove them, and the
  /// open folder's items as a tree that opens in place.
  Widget _getMapList(BuildContext context, List<FolderNode> nodes) {
    return BlocBuilder<ExploreBloc, ExploreState>(
      builder: (context, state) {
        final toTrash = state.mapToTrash;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SortPicker(
              value: state.mapSort,
              onChanged: (v) => _bloc.add(SetMapSort(v)),
            ),
            _getTrashBar(
              context,
              count: toTrash.length,
              bytes: state.mapSelectedBytes,
              onClear: () => _bloc.add(ClearMapSelection()),
              onTrash: () => _confirmAndTrash(toTrash, state.mapSelectedBytes),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final n in _sortedNodes(state, nodes))
                    ..._getMapItem(context, state, n, 0),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// [nodes] without removed ones, in the list's order; "smaller items"
  /// always last.
  static List<FolderNode> _sortedNodes(
    ExploreState state,
    List<FolderNode> nodes,
  ) {
    final shown = [
      for (final n in nodes)
        if (n.isOther || !state.removed.contains(n.path)) n,
    ];
    int order(FolderNode a, FolderNode b) {
      if (a.isOther != b.isOther) return a.isOther ? 1 : -1;
      return state.mapSort == EntrySort.size
          ? b.size.compareTo(a.size)
          : compareOldestFirst(a.modified, b.modified);
    }

    return shown..sort(order);
  }

  /// A row, and its children when opened in place.
  List<Widget> _getMapItem(
    BuildContext context,
    ExploreState state,
    FolderNode n,
    int depth,
  ) {
    final children = n.isDir && !n.isOther
        ? _sortedNodes(state, n.children)
        : const <FolderNode>[];
    final open = children.isNotEmpty && state.mapOpen.contains(n.path);
    return [
      _getMapRow(context, state, n, depth, canOpen: children.isNotEmpty),
      if (open)
        for (final c in children) ..._getMapItem(context, state, c, depth + 1),
    ];
  }

  Widget _getMapRow(
    BuildContext context,
    ExploreState state,
    FolderNode n,
    int depth, {
    required bool canOpen,
  }) {
    final s = S.of(context);
    final open = state.mapOpen.contains(n.path);
    final deletable = !n.isOther && _bloc.isDeletable(n.path);
    final covered = state.mapSelected.any((x) => p.isWithin(x, n.path));
    final ticked = covered || state.mapSelected.contains(n.path);
    final partly = state.mapSelected.any((x) => p.isWithin(n.path, x));
    final modified = n.modified;
    return GestureDetector(
      key: ValueKey('mapRow:${n.path}'),
      onSecondaryTapDown: n.isOther
          ? null
          : (d) => _showNodeMenu(n, d.globalPosition),
      child: InkWell(
        onTap: n.isDir && !n.isOther ? () => _bloc.add(OpenFolder(n)) : null,
        onLongPress: n.isOther ? null : () => _showNodeMenu(n, Offset.zero),
        child: Padding(
          padding: EdgeInsets.only(left: depth * Units.kEntryIndent),
          child: Row(
            children: [
              if (canOpen)
                IconButton(
                  tooltip: open ? s.btnHideContents : s.btnShowContents,
                  icon: Icon(open ? Icons.expand_more : Icons.chevron_right),
                  onPressed: () => _bloc.add(ToggleMapOpen(n.path)),
                )
              else
                const SizedBox(width: Units.kEntryIconSlot),
              if (n.isOther)
                const SizedBox(width: Units.kEntryIconSlot)
              else
                Checkbox(
                  tristate: true,
                  value: ticked
                      ? true
                      : partly
                      ? null
                      : false,
                  onChanged: !deletable || covered
                      ? null
                      : (v) => _bloc.add(
                          ToggleMapSelected([
                            n.path,
                          ], value: !state.mapSelected.contains(n.path)),
                        ),
                ),
              Icon(
                n.isOther
                    ? Icons.more_horiz
                    : n.isDir
                    ? Icons.folder_outlined
                    : Icons.insert_drive_file_outlined,
                size: Units.kAppIconSizeSmall,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: Units.kSPadding),
                  child: _getMapRowText(context, n, modified),
                ),
              ),
              Text(formatBytes(n.size), style: TextStyles.bodySmall(context)),
              if (!n.isOther) ...[
                _getRevealButton(context, n.path),
                IconButton(
                  tooltip: deletable
                      ? s.btnMoveToRecycleBin(PlatformWords.bin)
                      : s.labelProtectedLocation,
                  icon: const Icon(
                    Icons.delete_outline,
                    size: Units.kAppIconSizeSmall,
                  ),
                  onPressed: deletable && !covered
                      ? () => _confirmAndTrash([n.path], n.size)
                      : null,
                ),
              ] else
                const SizedBox(width: Units.kEntryIconSlot * 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getMapRowText(
    BuildContext context,
    FolderNode n,
    DateTime? modified,
  ) {
    return Tooltip(
      message: modified == null
          ? n.path
          : '${n.path}\n${S.of(context).hintLastChanged(modified.toDateTimeString())}',
      waitDuration: const Duration(milliseconds: 600),
      // Hover only: a long-press on the row opens its menu.
      triggerMode: TooltipTriggerMode.manual,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            n.name,
            style: TextStyles.bodySmall(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (modified != null)
            Text(
              changedAgo(context, modified),
              style: TextStyles.labelSmall(context),
            ),
        ],
      ),
    );
  }

  Future<void> _showNodeMenu(FolderNode node, Offset pos) async {
    final s = S.of(context);
    final deletable = _bloc.isDeletable(node.path);
    final size = MediaQuery.sizeOf(context);
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        pos.dx,
        pos.dy,
        size.width - pos.dx,
        size.height - pos.dy,
      ),
      items: [
        PopupMenuItem(value: 'reveal', child: Text(s.btnShowInFileManager)),
        if (node.isDir)
          PopupMenuItem(
            value: 'move',
            enabled: deletable,
            child: Text(s.btnMoveToAnotherDrive),
          ),
        PopupMenuItem(value: 'linkTo', child: Text(s.btnMakeLinkToThis)),
        PopupMenuItem(
          value: 'replaceWithLink',
          enabled: deletable,
          child: Text(s.btnReplaceWithLinkMenu),
        ),
        PopupMenuItem(
          value: 'trash',
          enabled: deletable,
          child: Text(
            deletable
                ? s.btnMoveToRecycleBin(PlatformWords.bin)
                : s.labelProtectedLocation,
          ),
        ),
      ],
    );
    if (!mounted) return;
    switch (choice) {
      case 'reveal':
        context.read<HomeBloc>().add(RevealInFileManager(node.path));
      case 'move':
        await openMoveFolderDialog(context, node.path);
      case 'linkTo':
        _openLinks(
          SetLinkTarget(node.path),
          s.messageNowPickLinkLocation(node.name),
        );
      case 'replaceWithLink':
        _openLinks(
          SetLinkReplacing(node.path),
          s.messageNowPickLinkTarget(node.name),
        );
      case 'trash':
        await _confirmAndTrash([node.path], node.size);
    }
  }

  /// Fills in one end of a new link and opens the Links page for the other.
  void _openLinks(LinksEvent event, String hint) {
    context.read<LinksBloc>()
      ..add(event)
      ..showMessage(hint);
    context.read<HomeBloc>().add(NavigateTo(HomeTab.links));
  }

  /// Confirms, then moves [paths] to the Recycle Bin. [extra] is added to
  /// the dialog text.
  Future<void> _confirmAndTrash(
    List<String> paths,
    int bytes, {
    String? extra,
  }) async {
    final s = S.of(context);
    final ok = await openAppDialog(
      context,
      title: paths.length == 1
          ? s.titleTrashItem(p.basename(paths.single), PlatformWords.bin)
          : s.titleTrashItems(paths.length, PlatformWords.bin),
      content: [
        ?extra,
        s.messageTrashInfo(formatBytes(bytes), PlatformWords.bin),
      ].join('\n\n'),
      negativeButtonText: s.btnCancel,
      positiveButtonText: s.btnMoveToRecycleBin(PlatformWords.bin),
    );
    if (ok == true && mounted) _bloc.add(TrashPaths(paths));
  }

  Widget _getLargestFilesTab(BuildContext context, ExploreState state) {
    final s = S.of(context);
    if (state.report == null) {
      return _getEmptyHint(
        context,
        icon: Icons.sort,
        message: s.messageRunAnalyzeFirst,
      );
    }
    final files = _sortedFiles(
      state,
      state.report!.largestFiles.where((f) => !state.removed.contains(f.path)),
    );
    if (files.isEmpty) {
      return _getEmptyHint(
        context,
        icon: Icons.check,
        message: s.messageNoLargeFiles,
      );
    }
    final selected = files
        .where((f) => state.selected.contains(f.path))
        .toList();
    final selectedBytes = selected.fold(0, (sum, f) => sum + f.size);
    final rows = state.largestByFolder
        ? [
            for (final group in _groupByFolder(state, files)) ...[
              _getFolderRow(context, state, group),
              if (state.openFolders.contains(group.folder))
                for (final f in group.files)
                  _getLargeFileRow(context, state, f, grouped: true),
            ],
          ]
        : [
            for (final f in files)
              _getLargeFileRow(context, state, f, grouped: false),
          ];
    return Column(
      children: [
        _getLargestFilesHeader(context, state),
        Expanded(
          child: ListView.builder(
            itemCount: rows.length,
            itemBuilder: (context, i) => rows[i],
          ),
        ),
        _getTrashBar(
          context,
          count: selected.length,
          bytes: selectedBytes,
          onTrash: () => _confirmAndTrash([
            for (final f in selected) f.path,
          ], selectedBytes),
        ),
      ],
    );
  }

  Widget _getLargestFilesHeader(BuildContext context, ExploreState state) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Units.kMPadding),
      child: Row(
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: true,
                label: Text(s.labelByFolder),
                icon: const Icon(Icons.folder_outlined),
              ),
              ButtonSegment(
                value: false,
                label: Text(s.labelAllFiles),
                icon: const Icon(Icons.list),
              ),
            ],
            selected: {state.largestByFolder},
            onSelectionChanged: (v) => _bloc.add(SetLargestByFolder(v.first)),
          ),
          const Spacer(),
          SortPicker(
            value: state.largestSort,
            onChanged: (v) => _bloc.add(SetLargestSort(v)),
          ),
        ],
      ),
    );
  }

  List<FileEntry> _sortedFiles(ExploreState state, Iterable<FileEntry> files) {
    final list = files.toList();
    return switch (state.largestSort) {
      EntrySort.size => list..sort((a, b) => b.size.compareTo(a.size)),
      EntrySort.changed =>
        list..sort((a, b) => compareOldestFirst(a.modified, b.modified)),
    };
  }

  /// The files grouped by their folder; [files] is already sorted, so
  /// each group's files are too.
  List<_FileGroup> _groupByFolder(ExploreState state, List<FileEntry> files) {
    final byFolder = <String, List<FileEntry>>{};
    for (final f in files) {
      byFolder.putIfAbsent(p.dirname(f.path), () => []).add(f);
    }
    final groups = [
      for (final MapEntry(key: folder, value: list) in byFolder.entries)
        _FileGroup(folder, list),
    ];
    return switch (state.largestSort) {
      EntrySort.size => groups..sort((a, b) => b.bytes.compareTo(a.bytes)),
      EntrySort.changed =>
        groups..sort((a, b) => compareOldestFirst(a.newest, b.newest)),
    };
  }

  Widget _getFolderRow(
    BuildContext context,
    ExploreState state,
    _FileGroup group,
  ) {
    final s = S.of(context);
    final deletable = [
      for (final f in group.files)
        if (_bloc.isDeletable(f.path)) f,
    ];
    final ticked = deletable.where((f) => state.selected.contains(f.path));
    final open = state.openFolders.contains(group.folder);
    final deletableBytes = deletable.fold(0, (sum, f) => sum + f.size);
    final tickedBytes = ticked.fold(0, (sum, f) => sum + f.size);
    return _getFileListRow(
      context,
      indent: 0,
      leading: IconButton(
        tooltip: open ? s.btnHideContents : s.btnShowContents,
        icon: Icon(open ? Icons.expand_more : Icons.chevron_right),
        onPressed: () => _bloc.add(ToggleLargestFolder(group.folder)),
      ),
      check: ticked.isEmpty
          ? false
          : ticked.length == deletable.length
          ? true
          : null,
      onChecked: deletable.isEmpty
          ? null
          : (v) => _bloc.add(
              ToggleFiles([for (final f in deletable) f.path], v),
            ),
      title: group.folder,
      subtitle: [
        s.labelFiles(group.files.length),
        changedAgo(context, group.newest),
        if (deletable.isEmpty) s.labelProtected,
      ].join(' · '),
      sizeText: tickedBytes == 0 || tickedBytes == group.bytes
          ? formatBytes(group.bytes)
          : s.labelSizeOf(formatBytes(tickedBytes), formatBytes(group.bytes)),
      path: group.folder,
      onTrash: deletable.isEmpty
          ? null
          : () => _confirmAndTrash(
              [for (final f in deletable) f.path],
              deletableBytes,
              extra: s.messageTrashFolderFiles(group.folder),
            ),
    );
  }

  Widget _getLargeFileRow(
    BuildContext context,
    ExploreState state,
    FileEntry f, {
    required bool grouped,
  }) {
    final s = S.of(context);
    final deletable = _bloc.isDeletable(f.path);
    return _getFileListRow(
      context,
      indent: grouped ? 1 : 0,
      leading: const SizedBox(width: Units.kEntryIconSlot),
      check: state.selected.contains(f.path),
      onChecked: deletable ? (v) => _bloc.add(ToggleFile(f.path, v)) : null,
      title: p.basename(f.path),
      subtitle: [
        if (!grouped) p.dirname(f.path),
        changedAgo(context, f.modified),
        if (!deletable) s.labelProtected,
      ].join(' · '),
      tooltip: '${f.path}\n${s.hintLastChanged(f.modified.toDateTimeString())}',
      sizeText: formatBytes(f.size),
      path: f.path,
      onTrash: deletable ? () => _confirmAndTrash([f.path], f.size) : null,
    );
  }

  /// One row of the largest files: open arrow (or space), tick box, name
  /// and details, size, and the show and Recycle Bin buttons.
  Widget _getFileListRow(
    BuildContext context, {
    required int indent,
    required Widget leading,
    required bool? check,
    required ValueChanged<bool>? onChecked,
    required String title,
    required String subtitle,
    String? tooltip,
    required String sizeText,
    required String path,
    String? trashTooltip,
    required VoidCallback? onTrash,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        left: indent * Units.kEntryIndent,
        right: Units.kSPadding,
      ),
      child: Row(
        children: [
          leading,
          Checkbox(
            tristate: true,
            value: check,
            onChanged: onChecked == null ? null : (v) => onChecked(v ?? false),
          ),
          Expanded(
            child: Tooltip(
              message: tooltip ?? title,
              waitDuration: const Duration(milliseconds: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.labelSmall(context),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: Units.kSPadding),
            child: Text(sizeText),
          ),
          _getRevealButton(context, path),
          IconButton(
            tooltip:
                trashTooltip ??
                S.of(context).btnMoveToRecycleBin(PlatformWords.bin),
            icon: Icon(
              Icons.delete_outline,
              size: Units.kAppIconSizeSmall,
              color: onTrash == null
                  ? null
                  : Theme.of(context).colorScheme.error,
            ),
            onPressed: onTrash,
          ),
        ],
      ),
    );
  }

  Widget _getRevealButton(BuildContext context, String path) {
    return IconButton(
      tooltip: S.of(context).btnShowInFileManager,
      icon: const Icon(Icons.folder_open, size: Units.kAppIconSizeSmall),
      onPressed: () => context.read<HomeBloc>().add(RevealInFileManager(path)),
    );
  }

  Widget _getTrashBar(
    BuildContext context, {
    required int count,
    required int bytes,
    required VoidCallback onTrash,
    VoidCallback? onClear,
  }) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Units.kMPadding),
      child: Row(
        children: [
          Expanded(
            child: Text(
              count == 0
                  ? s.labelTickToRemove
                  : s.labelSelectedSize(count, formatBytes(bytes)),
            ),
          ),
          if (count > 0)
            TextButton(
              onPressed: onClear ?? () => _bloc.add(ClearFileSelection()),
              child: Text(s.btnClear),
            ),
          Padding(
            padding: const EdgeInsets.only(left: Units.kSPadding),
            child: FilledButton.icon(
              onPressed: count == 0 ? null : onTrash,
              icon: const Icon(Icons.delete_outline),
              label: Text(s.btnMoveToRecycleBin(PlatformWords.bin)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getDuplicatesTab(BuildContext context, ExploreState state) {
    final s = S.of(context);
    final groups = state.duplicates;
    if (groups == null) {
      return _getEmptyHint(
        context,
        icon: Icons.copy_all_outlined,
        message: state.findingDuplicates
            ? s.labelComparing
            : s.messageFindDuplicatesIn(state.root ?? s.labelADrive),
        action: state.findingDuplicates
            ? null
            : _getFindDuplicatesButton(context, state),
      );
    }
    final visible = _sortedGroups(state, [
      for (final g in groups)
        if (_remaining(state, g).length > 1) g,
    ]);
    final selected = _selectedCopies(state, visible);
    final selectedBytes = selected.fold(0, (sum, x) => sum + x.size);
    return Column(
      children: [
        _getDuplicatesHeader(context, state, visible),
        Expanded(
          child: visible.isEmpty
              ? _getEmptyHint(
                  context,
                  icon: Icons.check,
                  message: s.messageNoDuplicates,
                )
              : ListView(
                  children: [
                    for (final g in visible)
                      ..._getDuplicateGroup(context, state, g),
                  ],
                ),
        ),
        _getTrashBar(
          context,
          count: selected.length,
          bytes: selectedBytes,
          onTrash: () => _trashDuplicates(state, selected, selectedBytes),
        ),
      ],
    );
  }

  /// Copies of [g] not yet moved to the Recycle Bin, oldest first.
  List<FileEntryLite> _remaining(ExploreState state, DuplicateGroup g) => [
    for (final f in g.files)
      if (!state.removed.contains(f.path)) f,
  ];

  /// Ticked copies in the duplicate groups (not files ticked in another
  /// tab), with their group's file size.
  List<({String path, int size})> _selectedCopies(
    ExploreState state,
    List<DuplicateGroup> groups,
  ) => [
    for (final g in groups)
      for (final f in _remaining(state, g))
        if (state.selected.contains(f.path)) (path: f.path, size: g.size),
  ];

  List<DuplicateGroup> _sortedGroups(
    ExploreState state,
    List<DuplicateGroup> groups,
  ) => switch (state.duplicatesSort) {
    EntrySort.size =>
      groups..sort((a, b) => b.wastedBytes.compareTo(a.wastedBytes)),
    EntrySort.changed =>
      groups..sort(
        (a, b) =>
            compareOldestFirst(a.files.first.modified, b.files.first.modified),
      ),
  };

  Widget _getFindDuplicatesButton(BuildContext context, ExploreState state) {
    final s = S.of(context);
    return FilledButton.icon(
      onPressed: state.busy || state.root == null
          ? null
          : () => _bloc.add(FindDuplicates()),
      icon: const Icon(Icons.copy_all_outlined),
      label: Text(
        state.duplicates == null ? s.btnFindDuplicates : s.btnSearchAgain,
      ),
    );
  }

  Widget _getDuplicatesHeader(
    BuildContext context,
    ExploreState state,
    List<DuplicateGroup> visible,
  ) {
    final s = S.of(context);
    final wasted = visible.fold(
      0,
      (sum, g) => sum + g.size * (_remaining(state, g).length - 1),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Units.kMPadding),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.labelDuplicateSummary(visible.length, formatBytes(wasted)),
                  style: TextStyles.titleMedium(context),
                ),
              ),
              _getFindDuplicatesButton(context, state),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: Units.kSPadding),
            child: Row(
              children: [
                OutlinedButton(
                  onPressed: visible.isEmpty
                      ? null
                      : () => _bloc.add(SelectAllButOldest()),
                  child: Text(s.btnSelectAllButOldest),
                ),
                const Spacer(),
                SortPicker(
                  value: state.duplicatesSort,
                  onChanged: (v) => _bloc.add(SetDuplicatesSort(v)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _getDuplicateGroup(
    BuildContext context,
    ExploreState state,
    DuplicateGroup g,
  ) {
    final remaining = _remaining(state, g);
    return [
      _getDuplicateGroupRow(context, state, g, remaining),
      if (!state.closedGroups.contains(g.key))
        for (final (i, f) in remaining.indexed)
          _getDuplicateFileRow(context, state, g, f, isOldest: i == 0),
    ];
  }

  /// The group: ticking it selects every copy but the one kept; its button
  /// keeps that copy and moves the others.
  Widget _getDuplicateGroupRow(
    BuildContext context,
    ExploreState state,
    DuplicateGroup g,
    List<FileEntryLite> remaining,
  ) {
    final s = S.of(context);
    final keep = _copyToKeep(remaining);
    final others = [
      for (final f in remaining)
        if (f != keep && _bloc.isDeletable(f.path)) f.path,
    ];
    final ticked = remaining
        .where((f) => state.selected.contains(f.path))
        .length;
    final wasted = g.size * (remaining.length - 1);
    final open = !state.closedGroups.contains(g.key);
    return _getFileListRow(
      context,
      indent: 0,
      leading: IconButton(
        tooltip: open ? s.btnHideContents : s.btnShowContents,
        icon: Icon(open ? Icons.expand_more : Icons.chevron_right),
        onPressed: () => _bloc.add(ToggleDuplicateGroup(g.key)),
      ),
      check: ticked == 0
          ? false
          : ticked >= remaining.length - 1
          ? true
          : null,
      onChecked: others.isEmpty
          ? null
          : (v) => _bloc.add(
              v
                  ? ToggleFiles(others, true)
                  : ToggleFiles([for (final f in remaining) f.path], false),
            ),
      title: p.basename(g.files.first.path),
      subtitle: [
        s.labelCopiesEach(remaining.length, formatBytes(g.size)),
        changedAgo(context, remaining.first.modified),
      ].join(' · '),
      sizeText: ticked == 0 || ticked * g.size == wasted
          ? formatBytes(wasted)
          : s.labelSizeOf(formatBytes(ticked * g.size), formatBytes(wasted)),
      path: keep.path,
      trashTooltip: s.btnKeepOldestMoveRest(PlatformWords.bin),
      onTrash: others.isEmpty
          ? null
          : () => _confirmAndTrash(
              others,
              g.size * others.length,
              extra: s.messageKeepsCopy(keep.path),
            ),
    );
  }

  /// The copy a group keeps: the oldest one that can't be moved, else the
  /// oldest.
  FileEntryLite _copyToKeep(List<FileEntryLite> remaining) =>
      remaining.where((f) => !_bloc.isDeletable(f.path)).firstOrNull ??
      remaining.first;

  Widget _getDuplicateFileRow(
    BuildContext context,
    ExploreState state,
    DuplicateGroup g,
    FileEntryLite f, {
    required bool isOldest,
  }) {
    final s = S.of(context);
    final deletable = _bloc.isDeletable(f.path);
    return _getFileListRow(
      context,
      indent: 1,
      leading: const SizedBox(width: Units.kEntryIconSlot),
      check: state.selected.contains(f.path),
      onChecked: deletable ? (v) => _bloc.add(ToggleFile(f.path, v)) : null,
      title: f.path,
      subtitle: [
        if (isOldest) s.labelOldestCopy,
        changedAgo(context, f.modified),
        if (!deletable) s.labelProtected,
      ].join(' · '),
      tooltip: '${f.path}\n${s.hintLastChanged(f.modified.toDateTimeString())}',
      sizeText: formatBytes(g.size),
      path: f.path,
      onTrash: deletable ? () => _confirmAndTrash([f.path], g.size) : null,
    );
  }

  Future<void> _trashDuplicates(
    ExploreState state,
    List<({String path, int size})> selected,
    int selectedBytes,
  ) async {
    final noneLeft = state.groupsWithNoCopyLeft;
    if (noneLeft.isNotEmpty) {
      final name = p.basename(noneLeft.first.files.first.path);
      showShortMessage(S.of(context).errKeepOneCopy(name));
      return;
    }
    await _confirmAndTrash([for (final x in selected) x.path], selectedBytes);
  }
}

/// Large files that share a folder.
class _FileGroup {
  _FileGroup(this.folder, this.files)
    : bytes = files.fold(0, (sum, f) => sum + f.size),
      newest = files
          .map((f) => f.modified)
          .reduce((a, b) => a.isAfter(b) ? a : b);

  final String folder;
  final List<FileEntry> files;
  final int bytes;
  final DateTime newest;
}
