import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/application/legacy/relocate_providers.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/relocation/relocator.dart';
import 'package:pruno/src/presentation/widgets/chips.dart';
import 'package:pruno/src/utils/extensions.dart';

class RelocateScreen extends ConsumerWidget {
  const RelocateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Move to another drive', style: text.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Free the system drive by moving developer caches and rarely used folders to another drive. '
          'Every move is copied, checked, and can be moved back.',
          style: text.bodyMedium,
        ),
        const SizedBox(height: 24),
        const _TargetSection(),
        const SizedBox(height: 28),
        const _CachesSection(),
        const SizedBox(height: 28),
        const _FoldersSection(),
        const SizedBox(height: 28),
        const _ColdFoldersSection(),
        const _WslSection(),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.subtitle);
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 2),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

class _TargetSection extends ConsumerWidget {
  const _TargetSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drives = ref.watch(drivesProvider).value ?? const [];
    final target = ref.watch(targetRootProvider).value;
    final platform = ref.read(platformServiceProvider);
    final targetDrive = target == null
        ? null
        : platform.driveOf(target, drives);
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Target drive',
          'Where moved data goes. A folder named Pruno is used on that drive.',
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final d in drives)
              _DriveChoice(
                drive: d,
                selected: d.root == targetDrive,
                problem: targetDriveProblem(d),
                onTap: () => ref
                    .read(targetRootProvider.notifier)
                    .set(p.join(d.root, 'Pruno')),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(
              target == null ? Icons.info_outline : Icons.folder,
              size: 18,
              color: scheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(target ?? 'No target picked yet.')),
            TextButton.icon(
              onPressed: () async {
                final dir = await getDirectoryPath(initialDirectory: target);
                if (dir == null) return;
                final root = platform.driveOf(dir, drives);
                final drive = drives.where((d) => d.root == root).firstOrNull;
                final problem = drive == null
                    ? 'Unknown drive'
                    : targetDriveProblem(drive);
                if (problem != null) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Can't use that folder: $problem"),
                      ),
                    );
                  }
                  return;
                }
                await ref.read(targetRootProvider.notifier).set(dir);
              },
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Choose folder…'),
            ),
          ],
        ),
      ],
    );
  }
}

class _DriveChoice extends StatelessWidget {
  const _DriveChoice({
    required this.drive,
    required this.selected,
    required this.problem,
    required this.onTap,
  });

  final DriveInfo drive;
  final bool selected;
  final String? problem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final enabled = problem == null;
    return SizedBox(
      width: 240,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled ? onTap : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          drive.label,
                          style: text.titleSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (selected)
                        Icon(
                          Icons.check_circle,
                          color: scheme.primary,
                          size: 18,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      if (drive.mediaType == MediaType.ssd)
                        const InfoChip('SSD', color: Color(0xFF0F766E)),
                      if (drive.mediaType == MediaType.hdd)
                        const InfoChip('HDD', color: Color(0xFF6D28D9)),
                      if (drive.mediaType == MediaType.removable)
                        const InfoChip('Removable', color: Color(0xFF475569)),
                      if (problem != null)
                        InfoChip(problem!, color: scheme.error),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatBytes(drive.freeBytes)} free',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks before a move or undo, handles "programs still running", and shows
/// errors. [action] receives `force`.
Future<void> runRelocation(
  BuildContext context, {
  required String title,
  required List<String> details,
  required Future<void> Function(bool force) action,
  required String doneMessage,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final d in details)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(d),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Start'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;

  Future<void> attempt(bool force) async {
    try {
      await action(force);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(doneMessage)));
      }
    } on ProgramsRunningException catch (e) {
      if (!context.mounted) return;
      final again = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.warning_amber),
          title: const Text('Close these programs first'),
          content: Text(
            '${e.programs.join('\n')}\n\nThey may be using the files. '
            'Close them and try again, or continue if you are sure they are idle.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'force'),
              child: const Text('Continue anyway'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'retry'),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
      if (again != null) await attempt(again == 'force');
    } catch (e) {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.error_outline),
          title: const Text('Not moved'),
          content: Text('$e'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  await attempt(false);
}

class _CachesSection extends ConsumerWidget {
  const _CachesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statuses = ref.watch(cacheStatusesProvider);
    final target = ref.watch(targetRootProvider).value;
    final drives = ref.watch(drivesProvider).value ?? const [];
    final platform = ref.read(platformServiceProvider);
    final targetDrive = drives
        .where(
          (d) => target != null && d.root == platform.driveOf(target, drives),
        )
        .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Developer caches',
          "Moved the proper way: the files are copied, then the tool's environment variable points to the new folder.",
        ),
        statuses.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => Text('Could not read cache locations: $e'),
          data: (list) => Column(
            children: [
              for (final s in list)
                _CacheTile(
                  status: s,
                  target: target,
                  targetIsHdd: targetDrive?.mediaType == MediaType.hdd,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CacheTile extends ConsumerWidget {
  const _CacheTile({
    required this.status,
    required this.target,
    required this.targetIsHdd,
  });

  final CacheStatus status;
  final String? target;
  final bool targetIsHdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final def = status.def;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final job = ref.read(relocationJobProvider.notifier);
    final busy = ref.watch(relocationJobProvider).running;
    final size = status.exists
        ? ref.watch(folderSizeProvider(status.currentPath)).value
        : null;
    final record = status.record;

    final (label, color) = record != null
        ? ('Moved by Pruno', const Color(0xFF15803D))
        : !status.exists
        ? ('Not found', scheme.outline)
        : status.isDefault
        ? ('Default location', const Color(0xFF1D4ED8))
        : ('Custom location (${def.envVar})', const Color(0xFFB45309));

    Widget? action;
    if (record != null) {
      action = OutlinedButton(
        onPressed: busy
            ? null
            : () => runRelocation(
                context,
                title: 'Move ${def.name} back?',
                details: [
                  'From ${record.target}\nto ${record.source}',
                  'The files are copied back and checked, ${def.envVar} is restored, then the moved copy is removed.',
                  'Close: ${def.processes.join(', ')}.',
                ],
                action: (force) =>
                    job.undo(record, programs: def.processes, force: force),
                doneMessage:
                    '${def.name} moved back. Restart terminals and IDEs.',
              ),
        child: const Text('Move back'),
      );
    } else if (status.exists) {
      action = FilledButton.tonal(
        onPressed: busy || target == null
            ? null
            : () => runRelocation(
                context,
                title: 'Move ${def.name}?',
                details: [
                  'From ${status.currentPath}\nto ${p.join(target!, 'caches', def.folderName)}',
                  'Steps: copy → check every file → set ${def.envVar}'
                      '${def.pathEntries.isEmpty ? '' : ' and update PATH'} → remove the old copy. '
                      'Nothing is removed if any step fails.',
                  if (def.processes.isNotEmpty)
                    'Close first: ${def.processes.join(', ')}.',
                  if (def.slowOnHdd && targetIsHdd) '⚠ The target is a hard disk: builds that use this cache will be slower.',
                  ?def.note,
                  'Restart terminals and IDEs afterwards so they see the new location.',
                ],
                action: (force) => job.moveCache(status, force: force),
                doneMessage: '${def.name} moved. Restart terminals and IDEs.',
              ),
        child: const Text('Move'),
      );
    }

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(def.name, style: text.titleSmall),
                      InfoChip(label, color: color),
                      if (def.slowOnHdd && targetIsHdd && record == null)
                        const InfoChip(
                          'Slower on HDD',
                          color: Color(0xFFB45309),
                          icon: Icons.speed,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    status.currentPath,
                    style: text.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (record?.warning != null)
                    Text(
                      record!.warning!,
                      style: text.bodySmall?.copyWith(color: scheme.error),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 90,
              child: Text(
                size == null ? (status.exists ? '…' : '') : formatBytes(size),
                textAlign: TextAlign.right,
                style: text.titleSmall,
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 110,
              child: Align(alignment: Alignment.centerRight, child: action),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoldersSection extends ConsumerWidget {
  const _FoldersSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(relocationRecordsProvider).value ?? const [];
    final folders = records
        .where(
          (r) =>
              r.kind == RelocationKind.folder &&
              r.state == RelocationState.moved,
        )
        .toList();
    final target = ref.watch(targetRootProvider).value;
    final busy = ref.watch(relocationJobProvider).running;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: _SectionTitle(
                'Moved folders',
                'Old projects, installers, media… A link is left behind so existing paths keep working.',
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: busy || target == null
                  ? null
                  : () async {
                      final dir = await getDirectoryPath();
                      if (dir != null && context.mounted) {
                        await moveFolderWithPrompt(context, ref, dir);
                      }
                    },
              icon: const Icon(Icons.drive_file_move_outline),
              label: const Text('Move a folder…'),
            ),
          ],
        ),
        if (folders.isEmpty)
          Text(
            'No folders moved yet. You can also right-click a folder in Explore → Space map.',
            style: text.bodySmall,
          )
        else
          for (final r in folders)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(r.linkLeft ? Icons.link : Icons.folder_outlined),
              title: Text(r.source, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                '→ ${r.target} · ${formatBytes(r.bytes)}'
                '${r.warning == null ? '' : '\n${r.warning}'}',
              ),
              trailing: OutlinedButton(
                onPressed: busy
                    ? null
                    : () => runRelocation(
                        context,
                        title: 'Move this folder back?',
                        details: [
                          'From ${r.target}\nto ${r.source}',
                          'The link is replaced by the real folder again.',
                        ],
                        action: (force) => ref
                            .read(relocationJobProvider.notifier)
                            .undo(r, force: force),
                        doneMessage: 'Folder moved back.',
                      ),
                child: const Text('Move back'),
              ),
            ),
      ],
    );
  }
}

/// Asks whether to leave a link, then moves [source] to the target drive.
Future<void> moveFolderWithPrompt(
  BuildContext context,
  WidgetRef ref,
  String source,
) async {
  final target = await ref.read(targetRootProvider.future);
  if (!context.mounted) return;
  if (target == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pick a target drive on the Relocate page first.'),
      ),
    );
    return;
  }
  var leaveLink = true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text('Move ${p.basename(source)}?'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('From $source\nto a folder under $target.'),
              const SizedBox(height: 8),
              const Text(
                'Steps: copy → check every file → remove the original. '
                'If any file is in use, nothing is removed.',
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: leaveLink,
                onChanged: (v) => setState(() => leaveLink = v ?? true),
                title: const Text(
                  'Leave a link at the old location (recommended)',
                ),
                subtitle: const Text(
                  'Shortcuts, scripts and apps that use the old path keep working.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Move'),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    await ref
        .read(relocationJobProvider.notifier)
        .moveFolder(source, leaveLink: leaveLink);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Moved ${p.basename(source)}')));
    }
  } catch (e) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.error_outline),
        title: const Text('Not moved'),
        content: Text('$e'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

/// Covers the app while a move runs, showing the current step.
class RelocationOverlay extends ConsumerWidget {
  const RelocationOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = ref.watch(relocationJobProvider);
    if (!job.running) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black26,
        child: Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      job.title,
                      style: text.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(job.step, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(
                      'Please keep Pruno open until this finishes.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ColdFoldersSection extends ConsumerWidget {
  const _ColdFoldersSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cold = ref.watch(coldFoldersProvider);
    final days = ref.watch(automationProvider).value?.coldDays ?? 90;
    final target = ref.watch(targetRootProvider).value;
    final busy = ref.watch(relocationJobProvider).running;
    final text = Theme.of(context).textTheme;
    final folders = cold.folders;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
          child: _SectionTitle(
            'Rarely used folders',
            'Folders over 500 MB on the system drive with nothing used for $days+ days (change this in Settings).',
          ),
        ),
        FilledButton.tonalIcon(
          onPressed: cold.searching ? null : ref.read(coldFoldersProvider.notifier).find,
          icon: cold.searching
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.manage_search),
          label: Text(folders == null ? 'Find' : 'Search again'),
        ),
      ]),
      if (cold.error != null) Text(cold.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      if (cold.searching) Text('Searching… this reads every folder on the drive.', style: text.bodySmall),
      if (folders != null && folders.isEmpty) Text('Nothing found.', style: text.bodySmall),
      if (folders != null)
        for (final f in folders.take(50))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.inventory_2_outlined),
            title: Text(f.path, overflow: TextOverflow.ellipsis),
            subtitle: Text('${formatBytes(f.bytes)} · last used ${f.lastUsed.toString().substring(0, 10)}'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: 'Show in file manager',
                icon: const Icon(Icons.folder_open, size: 18),
                onPressed: () => ref.read(platformServiceProvider).reveal(f.path),
              ),
              FilledButton.tonal(
                onPressed: busy || target == null
                    ? null
                    : () async {
                        await moveFolderWithPrompt(context, ref, f.path);
                        if (!Directory(f.path).existsSync() ||
                            FileSystemEntity.isLinkSync(f.path)) {
                          ref.read(coldFoldersProvider.notifier).forget(f.path);
                        }
                      },
                child: const Text('Move'),
              ),
            ]),
          ),
      const SizedBox(height: 28),
    ]);
  }
}

class _WslSection extends ConsumerWidget {
  const _WslSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final distros = ref.watch(wslDistrosProvider).value ?? const [];
    if (distros.isEmpty) return const SizedBox.shrink();
    final records = ref.watch(relocationRecordsProvider).value ?? const [];
    final target = ref.watch(targetRootProvider).value;
    final busy = ref.watch(relocationJobProvider).running;
    final job = ref.read(relocationJobProvider.notifier);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle(
        'WSL distributions',
        'Moves the Linux disk with "wsl --manage --move" (WSL 2.3 or newer). The distro keeps working as before.',
      ),
      for (final d in distros)
        () {
          final record = records
              .where((r) => r.kind == RelocationKind.wsl && r.cacheId == d.name && r.state == RelocationState.moved)
              .lastOrNull;
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.terminal),
            title: Text(d.name),
            subtitle: Text('${d.basePath} · ${formatBytes(d.diskBytes)}'),
            trailing: record != null
                ? OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => runRelocation(
                              context,
                              title: 'Move ${d.name} back?',
                              details: ['To ${record.source}', 'WSL will be shut down.'],
                              action: (_) => job.undo(record),
                              doneMessage: '${d.name} moved back.',
                            ),
                    child: const Text('Move back'),
                  )
                : FilledButton.tonal(
                    onPressed: busy || target == null
                        ? null
                        : () => runRelocation(
                              context,
                              title: 'Move ${d.name}?',
                              details: [
                                'To ${p.join(target, 'wsl', d.name)}',
                                'All WSL distros and Docker Desktop are shut down while it moves. Save your work first.',
                              ],
                              action: (_) => job.moveWsl(d),
                              doneMessage: '${d.name} moved.',
                            ),
                    child: const Text('Move'),
                  ),
          );
        }(),
    ]);
  }
}
