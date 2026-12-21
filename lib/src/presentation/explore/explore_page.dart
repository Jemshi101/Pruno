import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/legacy/explore_providers.dart';
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';
import 'package:pruno/src/presentation/relocate/relocate_page.dart';
import 'package:pruno/src/presentation/widgets/treemap.dart';
import 'package:pruno/src/utils/extensions.dart';

class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(exploreControllerProvider);
    final drives = ref.watch(drivesProvider).value ?? const [];
    final controller = ref.read(exploreControllerProvider.notifier);
    final text = Theme.of(context).textTheme;

    // Default to the system drive.
    final root = state.root ?? drives.where((d) => d.isSystem).firstOrNull?.root;
    if (state.root == null && root != null) {
      Future.microtask(() => controller.setRoot(root));
    }

    return DefaultTabController(
      length: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Explore', style: text.headlineSmall),
            const SizedBox(height: 4),
            Text('See what takes up space, find big and duplicate files, and move them to the Recycle Bin.',
                style: text.bodyMedium),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final d in drives)
                  ChoiceChip(
                    label: Text(d.label),
                    selected: state.root == d.root,
                    onSelected: state.busy ? null : (_) => controller.setRoot(d.root),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.folder_open, size: 18),
                  label: Text(state.root != null && !drives.any((d) => d.root == state.root)
                      ? state.root!
                      : 'Choose folder…'),
                  onPressed: state.busy
                      ? null
                      : () async {
                          final dir = await getDirectoryPath(initialDirectory: state.root);
                          if (dir != null) controller.setRoot(dir);
                        },
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (state.busy) _getProgress(context, state),
            if (state.error != null)
              Text(state.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Space map'),
                Tab(text: 'Largest files'),
                Tab(text: 'Duplicates'),
              ],
            ),
            const Expanded(
              child: TabBarView(children: [_SpaceMapTab(), _LargestFilesTab(), _DuplicatesTab()]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getProgress(BuildContext context, ExploreState state) {
    final pr = state.progress;
    final what = state.analyzing ? 'Measuring' : 'Comparing files';
    final detail = pr == null
        ? ''
        : state.analyzing
            ? '${pr.files} files, ${formatBytes(pr.bytes)} · ${pr.currentPath}'
            : '${pr.files} files checked, ${pr.bytes} hashed · ${pr.currentPath}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        const SizedBox(width: 10),
        Expanded(child: Text('$what… $detail', maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}

/// Confirms, moves [paths] to the trash and reports the outcome.
Future<void> confirmAndTrash(BuildContext context, WidgetRef ref, List<String> paths, int bytes) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Move ${paths.length == 1 ? p.basename(paths.single) : '${paths.length} items'} to the Recycle Bin?'),
      content: Text('${formatBytes(bytes)} will be freed once the Recycle Bin is emptied. '
          'You can restore items from the Recycle Bin until then.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Move to Recycle Bin')),
      ],
    ),
  );
  if (ok != true) return;
  final (moved, failed) = await ref.read(exploreControllerProvider.notifier).trash(paths);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(failed == 0
        ? 'Moved $moved items to the Recycle Bin'
        : 'Moved $moved items; $failed could not be moved (protected or in use, see Activity)'),
  ));
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.icon, required this.message, this.action});
  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 44, color: Theme.of(context).colorScheme.outline),
      const SizedBox(height: 12),
      Text(message, textAlign: TextAlign.center),
      if (action != null) ...[const SizedBox(height: 12), action!],
    ]),
  );
}

class _SpaceMapTab extends ConsumerWidget {
  const _SpaceMapTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(exploreControllerProvider);
    final controller = ref.read(exploreControllerProvider.notifier);
    final current = state.current;
    final analyzeButton = FilledButton.icon(
      onPressed: state.busy || state.root == null ? null : controller.analyze,
      icon: const Icon(Icons.space_dashboard_outlined),
      label: Text(state.report == null ? 'Analyze' : 'Analyze again'),
    );

    if (current == null) {
      return _EmptyHint(
        icon: Icons.space_dashboard_outlined,
        message: state.analyzing
            ? 'Measuring… large drives can take a few minutes.'
            : 'Analyze ${state.root ?? 'a drive'} to see what takes up space.',
        action: state.analyzing ? null : analyzeButton,
      );
    }

    final nodes = current.children.where((n) => !state.removed.contains(n.path) || n.isOther).toList();
    void showMenuFor(FolderNode node, Offset pos) => _showNodeMenu(context, ref, node, pos);

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      child: Column(children: [
        Row(children: [
          Expanded(child: _getBreadcrumbs(context, state, controller)),
          if (state.removed.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text('Sizes change after Analyze again',
                  style: Theme.of(context).textTheme.labelSmall),
            ),
          analyzeButton,
        ]),
        const SizedBox(height: 12),
        Expanded(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              flex: 3,
              child: Treemap(nodes: nodes, onOpen: controller.open, onSecondary: showMenuFor),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 320,
              child: ListView(children: [
                for (final n in nodes)
                  ListTile(
                    dense: true,
                    leading: Icon(n.isOther
                        ? Icons.more_horiz
                        : n.isDir
                            ? Icons.folder_outlined
                            : Icons.insert_drive_file_outlined),
                    title: Text(n.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: current.size == 0 ? 0 : n.size / current.size,
                        minHeight: 4,
                      ),
                    ),
                    trailing: Text(formatBytes(n.size)),
                    onTap: n.isDir && !n.isOther ? () => controller.open(n) : null,
                    onLongPress: n.isOther ? null : () => showMenuFor(n, Offset.zero),
                  ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _getBreadcrumbs(BuildContext context, ExploreState state, ExploreController controller) {
    final crumbs = [state.report!.root, ...state.path];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (var i = 0; i < crumbs.length; i++) ...[
          if (i > 0) const Icon(Icons.chevron_right, size: 18),
          TextButton(
            onPressed: i == crumbs.length - 1 ? null : () => controller.goTo(i - 1),
            child: Text('${i == 0 ? crumbs[i].path : crumbs[i].name}  ${formatBytes(crumbs[i].size)}'),
          ),
        ],
      ]),
    );
  }

  Future<void> _showNodeMenu(BuildContext context, WidgetRef ref, FolderNode node, Offset pos) async {
    final platform = ref.read(platformServiceProvider);
    final drives = ref.read(drivesProvider).value ?? const [];
    final deletable = platform.isUserDeletable(node.path, drives);
    final size = MediaQuery.sizeOf(context);
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(pos.dx, pos.dy, size.width - pos.dx, size.height - pos.dy),
      items: [
        const PopupMenuItem(value: 'reveal', child: Text('Show in file manager')),
        if (node.isDir)
          PopupMenuItem(
            value: 'move',
            enabled: deletable,
            child: const Text('Move to another drive…'),
          ),
        PopupMenuItem(
          value: 'trash',
          enabled: deletable,
          child: Text(deletable ? 'Move to Recycle Bin' : 'Protected system location'),
        ),
      ],
    );
    if (!context.mounted) return;
    if (choice == 'reveal') {
      await platform.reveal(node.path);
    } else if (choice == 'move') {
      await moveFolderWithPrompt(context, ref, node.path);
    } else if (choice == 'trash') {
      await confirmAndTrash(context, ref, [node.path], node.size);
    }
  }
}

class _LargestFilesTab extends ConsumerWidget {
  const _LargestFilesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(exploreControllerProvider);
    final controller = ref.read(exploreControllerProvider.notifier);
    final platform = ref.read(platformServiceProvider);
    final drives = ref.watch(drivesProvider).value ?? const [];
    final text = Theme.of(context).textTheme;

    final files = (state.report?.largestFiles ?? const <FileEntry>[])
        .where((f) => !state.removed.contains(f.path))
        .toList();
    if (state.report == null) {
      return const _EmptyHint(
        icon: Icons.sort,
        message: 'Run Analyze on the Space map tab to list the largest files.',
      );
    }
    if (files.isEmpty) return const _EmptyHint(icon: Icons.check, message: 'No files over 10 MB.');

    final selected = files.where((f) => state.selected.contains(f.path)).toList();
    final selectedBytes = selected.fold(0, (s, f) => s + f.size);

    return Column(children: [
      Expanded(
        child: ListView.builder(
          itemCount: files.length,
          itemBuilder: (_, i) {
            final f = files[i];
            final deletable = platform.isUserDeletable(f.path, drives);
            return CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: state.selected.contains(f.path),
              onChanged: deletable ? (v) => controller.toggle(f.path, v ?? false) : null,
              title: Text(p.basename(f.path), maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                '${p.dirname(f.path)} · modified ${f.modified.toString().substring(0, 10)}'
                '${deletable ? '' : ' · protected'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelSmall,
              ),
              secondary: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(formatBytes(f.size)),
                IconButton(
                  tooltip: 'Show in file manager',
                  icon: const Icon(Icons.folder_open, size: 18),
                  onPressed: () => platform.reveal(f.path),
                ),
              ]),
            );
          },
        ),
      ),
      _TrashBar(
        count: selected.length,
        bytes: selectedBytes,
        onClear: () => controller.setSelection(const {}),
        onTrash: () => confirmAndTrash(context, ref, [for (final f in selected) f.path], selectedBytes),
      ),
    ]);
  }
}

class _DuplicatesTab extends ConsumerWidget {
  const _DuplicatesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(exploreControllerProvider);
    final controller = ref.read(exploreControllerProvider.notifier);
    final platform = ref.read(platformServiceProvider);
    final drives = ref.watch(drivesProvider).value ?? const [];
    final text = Theme.of(context).textTheme;
    final groups = state.duplicates;

    final findButton = FilledButton.icon(
      onPressed: state.busy || state.root == null ? null : controller.findDuplicates,
      icon: const Icon(Icons.copy_all_outlined),
      label: Text(groups == null ? 'Find duplicates' : 'Search again'),
    );

    if (groups == null) {
      return _EmptyHint(
        icon: Icons.copy_all_outlined,
        message: state.findingDuplicates
            ? 'Comparing files…'
            : 'Find files over 1 MB with identical content in ${state.root ?? 'a drive'}.',
        action: state.findingDuplicates ? null : findButton,
      );
    }

    final visible = [
      for (final g in groups)
        if (g.files.where((f) => !state.removed.contains(f.path)).length > 1) g,
    ];
    final wasted = visible.fold(0, (s, g) => s + g.wastedBytes);
    final selectedPaths = state.selected;
    final selectedBytes = [
      for (final g in visible)
        for (final f in g.files)
          if (selectedPaths.contains(f.path)) g.size,
    ].fold(0, (s, x) => s + x);
    final selectedCount = visible.expand((g) => g.files).where((f) => selectedPaths.contains(f.path)).length;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Expanded(
            child: Text('${visible.length} groups · ${formatBytes(wasted)} in extra copies',
                style: text.titleMedium),
          ),
          OutlinedButton(
            onPressed: visible.isEmpty ? null : controller.selectAllButOldest,
            child: const Text('Select all but the oldest copy'),
          ),
          const SizedBox(width: 8),
          findButton,
        ]),
      ),
      Expanded(
        child: visible.isEmpty
            ? const _EmptyHint(icon: Icons.check, message: 'No duplicates found.')
            : ListView(children: [
                for (final g in visible)
                  Card(
                    elevation: 0,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          '${p.basename(g.files.first.path)} · ${g.files.length} copies · '
                          '${formatBytes(g.size)} each',
                          style: text.titleSmall,
                        ),
                      ),
                      for (final (i, f) in g.files.indexed)
                        if (!state.removed.contains(f.path))
                          CheckboxListTile(
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: selectedPaths.contains(f.path),
                            onChanged: platform.isUserDeletable(f.path, drives)
                                ? (v) => controller.toggle(f.path, v ?? false)
                                : null,
                            title: Text(f.path, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                            subtitle: Text(
                              '${i == 0 ? 'Oldest · ' : ''}modified ${f.modified.toString().substring(0, 16)}',
                              style: text.labelSmall,
                            ),
                            secondary: IconButton(
                              tooltip: 'Show in file manager',
                              icon: const Icon(Icons.folder_open, size: 18),
                              onPressed: () => platform.reveal(f.path),
                            ),
                          ),
                    ]),
                  ),
              ]),
      ),
      _TrashBar(
        count: selectedCount,
        bytes: selectedBytes,
        onClear: () => controller.setSelection(const {}),
        onTrash: () {
          final noneLeft = controller.groupsWithNoCopyLeft(selectedPaths);
          if (noneLeft.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Every copy of ${p.basename(noneLeft.first.files.first.path)} is selected. '
                  'Keep at least one copy of each file.'),
            ));
            return;
          }
          confirmAndTrash(context, ref, selectedPaths.toList(), selectedBytes);
        },
      ),
    ]);
  }
}

class _TrashBar extends StatelessWidget {
  const _TrashBar({required this.count, required this.bytes, required this.onClear, required this.onTrash});

  final int count;
  final int bytes;
  final VoidCallback onClear;
  final VoidCallback onTrash;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(children: [
      Expanded(child: Text(count == 0 ? 'Tick files to remove them' : '$count selected · ${formatBytes(bytes)}')),
      if (count > 0) TextButton(onPressed: onClear, child: const Text('Clear')),
      const SizedBox(width: 8),
      FilledButton.icon(
        onPressed: count == 0 ? null : onTrash,
        icon: const Icon(Icons.delete_outline),
        label: const Text('Move to Recycle Bin'),
      ),
    ]),
  );
}
