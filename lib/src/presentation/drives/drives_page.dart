import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/presentation/widgets/drive_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drives = ref.watch(drivesProvider);
    final selection = ref.watch(effectiveSelectionProvider);
    final scan = ref.watch(scanControllerProvider);
    final elevated = ref.watch(elevatedProvider).value ?? true;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Your drives', style: text.headlineSmall)),
              IconButton(
                tooltip: 'Refresh',
                onPressed: () => ref.invalidate(drivesProvider),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Pick the drives to scan. Nothing is deleted until you review the results.',
            style: text.bodyMedium,
          ),
          if (!elevated) ...[
            const SizedBox(height: 16),
            _getAdminBanner(context, ref),
          ],
          if (scan.error != null) ...[
            const SizedBox(height: 16),
            Text(scan.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 16),
          Expanded(
            child: drives.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Could not read drives: $e')),
              data: (list) => GridView(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 340,
                  mainAxisExtent: 176,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                children: [
                  for (final d in list)
                    DriveCard(
                      drive: d,
                      selected: selection.contains(d.root),
                      onChanged: scan.busy
                          ? (_) {}
                          : (_) => ref.read(selectedDrivesProvider.notifier).toggle(d.root, selection),
                    ),
                ],
              ),
            ),
          ),
          _getScanBar(context, ref, selection.length),
        ],
      ),
    );
  }

  Widget _getAdminBanner(BuildContext context, WidgetRef ref) => Card(
    elevation: 0,
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: ListTile(
      leading: const Icon(Icons.admin_panel_settings_outlined),
      title: const Text('Some cleanups need administrator rights'),
      subtitle: const Text(
        'Windows temp files, update downloads, hibernation and WinSxS are skipped until you restart as administrator.',
      ),
      trailing: FilledButton.tonal(
        onPressed: () async {
          final ok = await ref.read(platformServiceProvider).relaunchElevated();
          if (!ok && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not restart as administrator.')),
            );
          }
        },
        child: const Text('Restart as administrator'),
      ),
    ),
  );

  Widget _getScanBar(BuildContext context, WidgetRef ref, int selectedCount) {
    final scan = ref.watch(scanControllerProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          if (scan.status == ScanStatus.scanning) ...[
            const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 12),
            Expanded(child: Text(scan.progress, overflow: TextOverflow.ellipsis)),
          ] else
            const Spacer(),
          FilledButton.icon(
            onPressed: scan.busy || selectedCount == 0
                ? null
                : ref.read(scanControllerProvider.notifier).scan,
            icon: const Icon(Icons.search),
            label: Text(selectedCount == 1 ? 'Scan 1 drive' : 'Scan $selectedCount drives'),
          ),
        ],
      ),
    );
  }
}
