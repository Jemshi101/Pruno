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
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/relocate/move_folder_dialog.dart';
import 'package:pruno/src/presentation/widgets/dialog/app_dialog.dart';
import 'package:pruno/src/presentation/widgets/treemap.dart';
import 'package:pruno/src/utils/extensions.dart';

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
                    s.messageExploreIntro,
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
        if (state.removed.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: Units.kMPadding),
            child: Text(
              S.of(context).labelSizesChange,
              style: TextStyles.labelSmall(context),
            ),
          ),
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
            flex: 3,
            child: Treemap(
              nodes: nodes,
              onOpen: (n) => _bloc.add(OpenFolder(n)),
              onSecondary: _showNodeMenu,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: Units.kStandardPadding),
            child: SizedBox(
              width: Units.kSideListWidth,
              child: ListView(
                children: [
                  for (final n in nodes) _getNodeTile(context, current, n),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getNodeTile(BuildContext context, FolderNode current, FolderNode n) {
    return ListTile(
      dense: true,
      leading: Icon(
        n.isOther
            ? Icons.more_horiz
            : n.isDir
            ? Icons.folder_outlined
            : Icons.insert_drive_file_outlined,
      ),
      title: Text(n.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: ClipRRect(
        borderRadius: BorderRadius.circular(Units.kXXSPadding),
        child: LinearProgressIndicator(
          value: current.size == 0 ? 0 : n.size / current.size,
          minHeight: Units.kShareBarHeight,
        ),
      ),
      trailing: Text(formatBytes(n.size)),
      onTap: n.isDir && !n.isOther ? () => _bloc.add(OpenFolder(n)) : null,
      onLongPress: n.isOther ? null : () => _showNodeMenu(n, Offset.zero),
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
        PopupMenuItem(
          value: 'trash',
          enabled: deletable,
          child: Text(
            deletable ? s.btnMoveToRecycleBin : s.labelProtectedLocation,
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
      case 'trash':
        await _confirmAndTrash([node.path], node.size);
    }
  }

  /// Confirms, then moves [paths] to the Recycle Bin.
  Future<void> _confirmAndTrash(List<String> paths, int bytes) async {
    final s = S.of(context);
    final ok = await openAppDialog(
      context,
      title: paths.length == 1
          ? s.titleTrashItem(p.basename(paths.single))
          : s.titleTrashItems(paths.length),
      content: s.messageTrashInfo(formatBytes(bytes)),
      negativeButtonText: s.btnCancel,
      positiveButtonText: s.btnMoveToRecycleBin,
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
    final files = state.report!.largestFiles
        .where((f) => !state.removed.contains(f.path))
        .toList();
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
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: files.length,
            itemBuilder: (context, i) =>
                _getLargeFileTile(context, state, files[i]),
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

  Widget _getLargeFileTile(
    BuildContext context,
    ExploreState state,
    FileEntry f,
  ) {
    final s = S.of(context);
    final deletable = _bloc.isDeletable(f.path);
    final folder = p.dirname(f.path);
    final date = f.modified.toDateString();
    return CheckboxListTile(
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
      value: state.selected.contains(f.path),
      onChanged: deletable
          ? (v) => _bloc.add(ToggleFile(f.path, v ?? false))
          : null,
      title: Text(
        p.basename(f.path),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        deletable
            ? s.labelFileDetails(folder, date)
            : s.labelFileDetailsProtected(folder, date),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyles.labelSmall(context),
      ),
      secondary: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(formatBytes(f.size)),
          _getRevealButton(context, f.path),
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
              onPressed: () => _bloc.add(ClearFileSelection()),
              child: Text(s.btnClear),
            ),
          Padding(
            padding: const EdgeInsets.only(left: Units.kSPadding),
            child: FilledButton.icon(
              onPressed: count == 0 ? null : onTrash,
              icon: const Icon(Icons.delete_outline),
              label: Text(s.btnMoveToRecycleBin),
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
    final visible = [
      for (final g in groups)
        if (g.files.where((f) => !state.removed.contains(f.path)).length > 1) g,
    ];
    final selectedFiles = [
      for (final g in visible)
        for (final f in g.files)
          if (state.selected.contains(f.path)) g.size,
    ];
    final selectedBytes = selectedFiles.fold(0, (sum, x) => sum + x);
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
                      _getDuplicateGroup(context, state, g),
                  ],
                ),
        ),
        _getTrashBar(
          context,
          count: selectedFiles.length,
          bytes: selectedBytes,
          onTrash: () => _trashDuplicates(state, selectedBytes),
        ),
      ],
    );
  }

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
    final wasted = visible.fold(0, (sum, g) => sum + g.wastedBytes);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Units.kMPadding),
      child: Row(
        children: [
          Expanded(
            child: Text(
              s.labelDuplicateSummary(visible.length, formatBytes(wasted)),
              style: TextStyles.titleMedium(context),
            ),
          ),
          OutlinedButton(
            onPressed: visible.isEmpty
                ? null
                : () => _bloc.add(SelectAllButOldest()),
            child: Text(s.btnSelectAllButOldest),
          ),
          Padding(
            padding: const EdgeInsets.only(left: Units.kSPadding),
            child: _getFindDuplicatesButton(context, state),
          ),
        ],
      ),
    );
  }

  Widget _getDuplicateGroup(
    BuildContext context,
    ExploreState state,
    DuplicateGroup g,
  ) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: Units.kXSPadding),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Units.kTileBorderRadius),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Units.kStandardPadding,
              Units.kMPadding,
              Units.kStandardPadding,
              Units.kXSPadding,
            ),
            child: Text(
              S
                  .of(context)
                  .labelDuplicateGroup(
                    p.basename(g.files.first.path),
                    g.files.length,
                    formatBytes(g.size),
                  ),
              style: TextStyles.titleSmall(context),
            ),
          ),
          for (final (i, f) in g.files.indexed)
            if (!state.removed.contains(f.path))
              _getDuplicateTile(context, state, f, isOldest: i == 0),
        ],
      ),
    );
  }

  Widget _getDuplicateTile(
    BuildContext context,
    ExploreState state,
    FileEntryLite f, {
    required bool isOldest,
  }) {
    final s = S.of(context);
    final date = f.modified.toDateTimeString();
    return CheckboxListTile(
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
      value: state.selected.contains(f.path),
      onChanged: _bloc.isDeletable(f.path)
          ? (v) => _bloc.add(ToggleFile(f.path, v ?? false))
          : null,
      title: Text(
        f.path,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyles.bodySmall(context),
      ),
      subtitle: Text(
        isOldest ? s.labelOldestModified(date) : s.labelModified(date),
        style: TextStyles.labelSmall(context),
      ),
      secondary: _getRevealButton(context, f.path),
    );
  }

  Future<void> _trashDuplicates(ExploreState state, int selectedBytes) async {
    final noneLeft = state.groupsWithNoCopyLeft;
    if (noneLeft.isNotEmpty) {
      final name = p.basename(noneLeft.first.files.first.path);
      showShortMessage(S.of(context).errKeepOneCopy(name));
      return;
    }
    await _confirmAndTrash(state.selected.toList(), selectedBytes);
  }
}
