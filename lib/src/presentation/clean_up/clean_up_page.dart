import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/presentation/widgets/chips.dart';
import 'package:pruno/src/utils/extensions.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.watch(scanControllerProvider);
    final drives = ref.watch(drivesProvider).value ?? const [];
    final text = Theme.of(context).textTheme;

    if (scan.status == ScanStatus.scanning) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(scan.progress),
        ]),
      );
    }
    if (scan.results.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.travel_explore, size: 48, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(
            scan.status == ScanStatus.idle ? 'Scan your drives to see what can be cleaned.' : 'Nothing to clean.',
            style: text.titleMedium,
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () => ref.read(navIndexProvider.notifier).go(0),
            child: const Text('Go to drives'),
          ),
        ]),
      );
    }

    // drive -> category -> results
    final grouped = <String, Map<String, List<RuleResult>>>{};
    for (final r in scan.results) {
      grouped.putIfAbsent(r.driveRoot, () => {}).putIfAbsent(r.rule.category, () => []).add(r);
    }
    String labelOf(String root) =>
        drives.where((d) => d.root == root).firstOrNull?.label ?? root;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Up to ${formatBytes(scan.totalBytes)} can be freed', style: text.headlineSmall),
                  const SizedBox(height: 4),
                  Text('Review what is selected, then clean. Expand an item to see its folders.',
                      style: text.bodyMedium),
                ]),
              ),
              OutlinedButton.icon(
                onPressed: scan.busy ? null : ref.read(scanControllerProvider.notifier).scan,
                icon: const Icon(Icons.refresh),
                label: const Text('Scan again'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            children: [
              for (final MapEntry(key: drive, value: categories) in grouped.entries) ...[
                _getDriveHeader(context, labelOf(drive), categories),
                for (final MapEntry(key: category, value: results) in categories.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                    child: Text(category, style: text.labelLarge),
                  ),
                  for (final r in results) _RuleTile(result: r, enabled: !scan.busy),
                ],
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
        _getActionBar(context, ref, scan),
      ],
    );
  }

  Widget _getDriveHeader(BuildContext context, String label, Map<String, List<RuleResult>> categories) {
    final total = categories.values.expand((x) => x).fold(0, (s, r) => s + r.totalBytes);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(children: [
        const Icon(Icons.storage, size: 20),
        const SizedBox(width: 8),
        Text(label, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(width: 12),
        Text(formatBytes(total), style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            )),
      ]),
    );
  }

  Widget _getActionBar(BuildContext context, WidgetRef ref, ScanState scan) {
    final controller = ref.read(scanControllerProvider.notifier);
    return Material(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(children: [
          if (scan.status == ScanStatus.cleaning) ...[
            const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 12),
            Expanded(child: Text(scan.progress, overflow: TextOverflow.ellipsis)),
          ] else ...[
            Switch(value: scan.dryRun, onChanged: scan.busy ? null : controller.setDryRun),
            const SizedBox(width: 8),
            Expanded(
              child: Text(scan.dryRun
                  ? 'Dry run: shows what would be removed, deletes nothing'
                  : 'Dry run off: files will be deleted'),
            ),
          ],
          const SizedBox(width: 12),
          FilledButton.icon(
            style: scan.dryRun
                ? null
                : FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: scan.busy || scan.selectedBytes == 0 && !_hasSelectedCommand(scan)
                ? null
                : () => _confirmAndClean(context, ref, scan),
            icon: Icon(scan.dryRun ? Icons.visibility_outlined : Icons.delete_sweep_outlined),
            label: Text('${scan.dryRun ? 'Preview' : 'Clean'} ${formatBytes(scan.selectedBytes)}'),
          ),
        ]),
      ),
    );
  }

  bool _hasSelectedCommand(ScanState scan) =>
      scan.results.any((r) => r.selected && r.canClean && r.sizeUnknown);

  Future<void> _confirmAndClean(BuildContext context, WidgetRef ref, ScanState scan) async {
    final selected = scan.results.where((r) => r.selected && r.canClean).toList();
    final warnings = {for (final r in selected) if (r.rule.warning != null) r.rule.name: r.rule.warning!};

    if (!scan.dryRun) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Delete ${formatBytes(scan.selectedBytes)}?'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${selected.length} cleanups will run. This cannot be undone.'),
                  if (warnings.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('Before you continue:', style: Theme.of(ctx).textTheme.titleSmall),
                    for (final MapEntry(key: name, value: w) in warnings.entries)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('• $name: $w'),
                      ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    final report = await ref.read(scanControllerProvider.notifier).clean();
    if (report == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(report.dryRun ? Icons.visibility_outlined : Icons.check_circle_outline),
        title: Text(report.dryRun
            ? 'Dry run: ${formatBytes(report.freedBytes)} would be freed'
            : '${formatBytes(report.freedBytes)} freed'),
        content: Text(report.failedCount > 0
            ? '${report.failedCount} files were skipped because they are in use or need more rights. See Activity for details.'
            : report.dryRun
                ? 'Nothing was deleted. Turn off dry run to clean.'
                : 'All selected items were cleaned.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(navIndexProvider.notifier).go(4);
            },
            child: const Text('View activity'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (!report.dryRun) ref.read(scanControllerProvider.notifier).scan();
            },
            child: Text(report.dryRun ? 'OK' : 'Scan again'),
          ),
        ],
      ),
    );
  }
}

class _RuleTile extends ConsumerWidget {
  const _RuleTile({required this.result, required this.enabled});

  final RuleResult result;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(scanControllerProvider.notifier);
    final rule = result.rule;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final canToggle = enabled && result.canClean;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        leading: Checkbox(
          value: result.canClean && result.selected,
          onChanged: canToggle ? (v) => controller.toggleResult(result, v ?? false) : null,
        ),
        title: Row(children: [
          Flexible(child: Text(rule.name, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          RiskChip(rule.risk),
          if (result.blockedReason != null) ...[
            const SizedBox(width: 6),
            InfoChip(result.blockedReason!, color: scheme.outline, icon: Icons.lock_outline),
          ],
        ]),
        subtitle: Text(rule.description, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Text(
          result.sizeUnknown ? 'Unknown' : formatBytes(result.totalBytes),
          style: text.titleMedium,
        ),
        children: [
          if (rule.warning != null)
            ListTile(
              dense: true,
              leading: const Icon(Icons.info_outline, size: 18),
              title: Text(rule.warning!),
            ),
          for (final item in result.items)
            CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.only(left: 56, right: 16),
              value: item.selected,
              onChanged: canToggle && result.items.length > 1
                  ? (v) => controller.toggleItem(item, v ?? false)
                  : null,
              title: Text(item.path, style: text.bodySmall, overflow: TextOverflow.ellipsis),
              subtitle: item.note == null ? null : Text(item.note!, style: text.labelSmall),
              secondary: Row(mainAxisSize: MainAxisSize.min, children: [
                if (!result.sizeUnknown) Text(formatBytes(item.sizeBytes), style: text.bodySmall),
                if (rule.type == RuleType.folderContents || rule.type == RuleType.projectArtifacts)
                  IconButton(
                    tooltip: 'Open folder',
                    icon: const Icon(Icons.folder_open, size: 18),
                    onPressed: () => ref.read(platformServiceProvider).reveal(item.path),
                  ),
              ]),
            ),
        ],
      ),
    );
  }
}
